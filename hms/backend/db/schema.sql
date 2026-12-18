-- =====================================================================
--  Shivashankara Hospital — HMS database schema (PostgreSQL 14+)
--  ---------------------------------------------------------------
--  Design principles
--   1. ONE patient master (UHID). Everything hangs off patients.
--   2. ONE "encounter" spine. Every OPD visit and every admission is an
--      encounter; investigations, notes, prescriptions, procedures, bills
--      all point at encounter_id. Nothing clinical is stored twice.
--   3. Money is stored as INTEGER PAISE (4 bytes, exact, no float errors).
--   4. Status/stage columns are ENUMs (4 bytes, self-documenting).
--   5. High-volume, append-only tables (timeline events, clinical notes,
--      audit, WhatsApp log) are PARTITIONED BY MONTH. Old partitions can
--      be detached + archived (compressed dump) without touching live data.
--   6. Big text/JSON is TOAST-compressed with lz4 (fast) where available.
--   7. Report files/images are kept in object storage; DB keeps the key.
-- =====================================================================

BEGIN;

-- ---------- Enums ----------------------------------------------------
CREATE TYPE staff_role        AS ENUM ('admin','doctor','receptionist','nurse','lab_tech','radiology_tech','pharmacist','billing');
CREATE TYPE gender_t          AS ENUM ('M','F','O');
CREATE TYPE encounter_kind    AS ENUM ('OP','IP');
CREATE TYPE encounter_stage   AS ENUM (
  -- OPD path
  'registered','waiting','in_consult','investigations','revisit_waiting','in_revisit','pharmacy',
  -- IP path
  'admitted','procedure_planned','pre_op','in_procedure','post_op','discharge_initiated',
  -- terminal
  'closed','discharged','referred','cancelled');
CREATE TYPE encounter_outcome AS ENUM ('home','admitted','referred','lama','death','cancelled');
CREATE TYPE admission_source  AS ENUM ('opd','emergency','direct');
CREATE TYPE inv_category      AS ENUM ('lab','usg','xray','ct','mri','ecg','other');
CREATE TYPE inv_phase         AS ENUM ('primary','pre_op');              -- "INV" vs "INV (sec)"
CREATE TYPE inv_status        AS ENUM ('ordered','billed','sample_collected','in_progress','reported','cancelled');
CREATE TYPE note_type         AS ENUM ('consult','revisit','ip_daily','pre_op','op_note','post_op','nursing','discharge_summary');
CREATE TYPE procedure_status  AS ENUM ('planned','pre_op','in_progress','done','cancelled');
CREATE TYPE bed_status        AS ENUM ('free','occupied','cleaning','blocked');
CREATE TYPE bill_kind         AS ENUM ('OP','IP','PHARMACY');
CREATE TYPE bill_status       AS ENUM ('open','final','cancelled');
CREATE TYPE bill_item_kind    AS ENUM ('consult','investigation','procedure','package','bed','pharmacy','misc');
CREATE TYPE pay_mode          AS ENUM ('cash','upi','card','insurance','bank');
CREATE TYPE pay_kind          AS ENUM ('payment','advance','refund');
CREATE TYPE ivf_cycle_status  AS ENUM ('planned','stimulation','trigger','opu','fertilization','culture','transfer','luteal','beta_hcg','completed','cancelled');
CREATE TYPE ivf_outcome       AS ENUM ('positive','negative','biochemical','clinical','ongoing','miscarriage','live_birth');
CREATE TYPE embryo_status     AS ENUM ('culturing','transferred','frozen','thawed','discarded');
CREATE TYPE recurrence_t      AS ENUM ('once','daily','weekly','every_n_days','cycle');
CREATE TYPE delivery_status   AS ENUM ('pending','delivered','snoozed','acknowledged','dismissed','missed');
CREATE TYPE appt_status       AS ENUM ('requested','confirmed','checked_in','cancelled','no_show');

-- ---------- Organisation --------------------------------------------
CREATE TABLE departments (
  id          smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  code        varchar(12) NOT NULL UNIQUE,          -- ORTHO, IVF, PAED
  name        varchar(60) NOT NULL,
  name_te     varchar(60),                          -- Telugu label for patients
  theme_color char(7)     NOT NULL DEFAULT '#38BDF8',
  consult_fee integer     NOT NULL DEFAULT 50000,   -- paise
  revisit_free_days smallint NOT NULL DEFAULT 7,    -- revisit within N days is free
  is_active   boolean     NOT NULL DEFAULT true,
  id_prefix   varchar(4)                            -- patient IDs: OR0000001, IV0000001, PD0000001
);

-- Running number per patient-ID prefix (OR / IV / PD)
CREATE TABLE id_counters (prefix varchar(4) PRIMARY KEY, last_no integer NOT NULL DEFAULT 0);

CREATE TABLE staff (
  id            integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  role          staff_role  NOT NULL,
  dept_id       smallint    REFERENCES departments(id),   -- null = hospital-wide
  full_name     varchar(80) NOT NULL,
  phone         varchar(15) NOT NULL UNIQUE,
  email         varchar(120) UNIQUE,
  password_hash varchar(100) NOT NULL,
  reg_no        varchar(30),                -- medical council registration (doctors)
  qualification varchar(80),
  designation   varchar(60),
  consult_fee   integer,                    -- override of dept fee (paise)
  photo_key     varchar(200),
  is_active     boolean NOT NULL DEFAULT true,
  created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX staff_role_dept_idx ON staff(role, dept_id) WHERE is_active;

-- ---------- Patients -------------------------------------------------
CREATE SEQUENCE uhid_seq START 1;

CREATE TABLE patients (
  id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  uhid           varchar(16) NOT NULL UNIQUE,        -- OR0000123 / IV0000123 / PD0000123 (printed on card)
  full_name      varchar(80) NOT NULL,
  gender         gender_t    NOT NULL,
  dob            date,
  phone          varchar(15) NOT NULL,
  alt_phone      varchar(15),
  email          varchar(120),
  address        varchar(250),
  city           varchar(60),
  blood_group    varchar(3),
  allergies      varchar(250),
  preferred_lang char(2)     NOT NULL DEFAULT 'te',  -- te | en
  abha_id        varchar(20),                        -- ABDM, reserved for later
  portal_enabled boolean     NOT NULL DEFAULT true,
  created_by     integer REFERENCES staff(id),
  reg_dept_id    smallint REFERENCES departments(id),   -- department the patient ID was issued for
  created_at     timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX patients_phone_idx ON patients(phone);
CREATE INDEX patients_name_idx ON patients USING btree (lower(full_name) varchar_pattern_ops);

-- IVF couple: either partner may be missing (single-partner registration allowed)
CREATE TABLE couples (
  id                integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  female_patient_id bigint REFERENCES patients(id),
  male_patient_id   bigint REFERENCES patients(id),
  married_years     smallint,
  infertility_type  varchar(20),          -- primary | secondary
  notes             varchar(500),
  created_at        timestamptz NOT NULL DEFAULT now(),
  CHECK (female_patient_id IS NOT NULL OR male_patient_id IS NOT NULL)
);
CREATE INDEX couples_f_idx ON couples(female_patient_id);
CREATE INDEX couples_m_idx ON couples(male_patient_id);

-- ---------- Online appointments (from website / patient portal) -----
CREATE TABLE appointments (
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  patient_id   bigint REFERENCES patients(id),       -- null if new person booking from website
  name         varchar(80) NOT NULL,
  phone        varchar(15) NOT NULL,
  dept_id      smallint NOT NULL REFERENCES departments(id),
  doctor_id    integer REFERENCES staff(id),
  appt_date    date NOT NULL,
  slot         varchar(12),                          -- 'morning' | '10:30'
  reason       varchar(250),
  status       appt_status NOT NULL DEFAULT 'requested',
  source       varchar(10) NOT NULL DEFAULT 'website',
  encounter_id bigint,                               -- set at check-in
  created_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX appt_date_idx ON appointments(appt_date, dept_id);

-- ---------- Encounter spine -----------------------------------------
CREATE TABLE encounters (
  id               bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  patient_id       bigint   NOT NULL REFERENCES patients(id),
  couple_id        integer  REFERENCES couples(id),
  dept_id          smallint NOT NULL REFERENCES departments(id),
  doctor_id        integer  REFERENCES staff(id),
  kind             encounter_kind  NOT NULL,
  stage            encounter_stage NOT NULL,
  outcome          encounter_outcome,
  parent_id        bigint REFERENCES encounters(id),   -- IP created from this OP visit
  visit_date       date     NOT NULL DEFAULT (now() AT TIME ZONE 'Asia/Kolkata')::date,
  token_no         smallint,                           -- per doctor per day
  queued_at        timestamptz,                        -- queue ordering (re-set on revisit)
  is_emergency     boolean  NOT NULL DEFAULT false,
  chief_complaint  varchar(250),
  referred_to      varchar(150),
  opened_at        timestamptz NOT NULL DEFAULT now(),
  closed_at        timestamptz,
  created_by       integer REFERENCES staff(id)
);
CREATE INDEX enc_patient_idx  ON encounters(patient_id, opened_at DESC);
-- Live queue: tiny partial index, only rows that are actually waiting today
CREATE INDEX enc_queue_idx    ON encounters(doctor_id, visit_date, queued_at)
  WHERE stage IN ('waiting','in_consult','revisit_waiting','in_revisit');
CREATE INDEX enc_active_idx   ON encounters(dept_id, stage) WHERE closed_at IS NULL;
CREATE INDEX enc_date_brin    ON encounters USING brin(opened_at);

CREATE TABLE token_counters (            -- atomic token issue: UPSERT ... RETURNING
  doctor_id  integer NOT NULL REFERENCES staff(id),
  day        date    NOT NULL,
  last_token smallint NOT NULL DEFAULT 0,
  PRIMARY KEY (doctor_id, day)
);

-- Timeline of every stage change (partitioned monthly, append-only)
CREATE TABLE encounter_events (
  id           bigint GENERATED ALWAYS AS IDENTITY,
  encounter_id bigint NOT NULL,
  stage        encounter_stage NOT NULL,
  by_staff     integer,
  note         varchar(250),
  at           timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (id, at)
) PARTITION BY RANGE (at);
CREATE INDEX ON encounter_events(encounter_id);

-- ---------- Clinical notes (consult / revisit / IP daily / OT) ------
CREATE TABLE clinical_notes (
  id           bigint GENERATED ALWAYS AS IDENTITY,
  encounter_id bigint   NOT NULL,
  patient_id   bigint   NOT NULL,                 -- denormalised for one-hop history
  author_id    integer  NOT NULL,
  note_type    note_type NOT NULL,
  vitals       jsonb,       -- {"bp":"120/80","pulse":78,"temp":98.4,"spo2":99,"wt":64,"ht":162}
  complaints   text,
  findings     text,
  diagnosis    text,
  icd10        varchar(10)[],
  plan         text,
  created_at   timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (id, created_at)
) PARTITION BY RANGE (created_at);
CREATE INDEX ON clinical_notes(patient_id, created_at DESC);
CREATE INDEX ON clinical_notes(encounter_id);

-- ---------- Investigations ------------------------------------------
CREATE TABLE investigation_catalog (
  id        integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  category  inv_category NOT NULL,
  code      varchar(16)  NOT NULL UNIQUE,
  name      varchar(100) NOT NULL,
  price     integer      NOT NULL,          -- paise
  tat_hours smallint     NOT NULL DEFAULT 4,
  ref_range varchar(100),
  is_active boolean      NOT NULL DEFAULT true
);

CREATE TABLE investigation_orders (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  encounter_id  bigint  NOT NULL REFERENCES encounters(id),
  patient_id    bigint  NOT NULL REFERENCES patients(id),
  item_id       integer NOT NULL REFERENCES investigation_catalog(id),
  category      inv_category NOT NULL,          -- copied: worklists filter without join
  phase         inv_phase   NOT NULL DEFAULT 'primary',
  status        inv_status  NOT NULL DEFAULT 'ordered',
  is_urgent     boolean     NOT NULL DEFAULT false,
  clinical_note varchar(200),
  ordered_by    integer NOT NULL REFERENCES staff(id),
  ordered_at    timestamptz NOT NULL DEFAULT now(),
  result_text   text,
  result_values jsonb,                           -- {"Hb":"12.4 g/dL", ...}
  report_key    varchar(200),                    -- object-storage key of PDF/DICOM
  reported_by   integer REFERENCES staff(id),
  reported_at   timestamptz
);
CREATE INDEX inv_worklist_idx ON investigation_orders(category, status, ordered_at)
  WHERE status NOT IN ('reported','cancelled');
CREATE INDEX inv_patient_idx  ON investigation_orders(patient_id, ordered_at DESC);
CREATE INDEX inv_enc_idx      ON investigation_orders(encounter_id);

-- ---------- Pharmacy -------------------------------------------------
CREATE TABLE medicines (
  id            integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name          varchar(100) NOT NULL,
  generic_name  varchar(100),
  form          varchar(20),        -- tab, cap, inj, syp, oint
  strength      varchar(30),
  unit_price    integer NOT NULL,   -- paise per unit (MRP)
  gst_rate      smallint NOT NULL DEFAULT 12,
  stock         integer  NOT NULL DEFAULT 0,  -- running total; batches below for expiry
  reorder_level integer  NOT NULL DEFAULT 20,
  is_active     boolean  NOT NULL DEFAULT true
);
CREATE INDEX med_name_idx ON medicines(lower(name) varchar_pattern_ops);

CREATE TABLE medicine_batches (
  id          integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  medicine_id integer NOT NULL REFERENCES medicines(id),
  batch_no    varchar(30) NOT NULL,
  expiry      date        NOT NULL,
  qty         integer     NOT NULL,
  received_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX batch_fefo_idx ON medicine_batches(medicine_id, expiry) WHERE qty > 0;  -- first-expiry-first-out

CREATE TABLE prescriptions (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  encounter_id  bigint  NOT NULL REFERENCES encounters(id),
  patient_id    bigint  NOT NULL REFERENCES patients(id),
  prescribed_by integer NOT NULL REFERENCES staff(id),
  advice        varchar(500),
  follow_up_on  date,
  dispensed     boolean NOT NULL DEFAULT false,
  created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX rx_pending_idx ON prescriptions(created_at) WHERE NOT dispensed;
CREATE INDEX rx_patient_idx ON prescriptions(patient_id, created_at DESC);

CREATE TABLE prescription_items (
  id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  prescription_id bigint  NOT NULL REFERENCES prescriptions(id) ON DELETE CASCADE,
  medicine_id     integer REFERENCES medicines(id),   -- null = outside brand typed free-text
  drug_text       varchar(120) NOT NULL,
  dose            varchar(30),        -- 1 tab
  frequency       varchar(20),        -- 1-0-1
  duration_days   smallint,
  route           varchar(15),
  instructions    varchar(120),       -- after food
  qty             smallint NOT NULL DEFAULT 1,
  dispensed_qty   smallint NOT NULL DEFAULT 0
);
CREATE INDEX rxi_rx_idx ON prescription_items(prescription_id);

-- ---------- In-patient ----------------------------------------------
CREATE TABLE wards (
  id         smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name       varchar(40) NOT NULL,
  ward_type  varchar(15) NOT NULL,          -- general | semi | private | icu | er
  dept_id    smallint REFERENCES departments(id),
  daily_rate integer NOT NULL               -- paise
);

CREATE TABLE beds (
  id      smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  ward_id smallint NOT NULL REFERENCES wards(id),
  bed_no  varchar(10) NOT NULL,
  status  bed_status NOT NULL DEFAULT 'free',
  current_encounter_id bigint,
  UNIQUE (ward_id, bed_no)
);

CREATE TABLE admissions (
  encounter_id     bigint PRIMARY KEY REFERENCES encounters(id),   -- 1:1 with IP encounter
  source           admission_source NOT NULL,
  bed_id           smallint REFERENCES beds(id),
  admitted_at      timestamptz NOT NULL DEFAULT now(),
  provisional_dx   varchar(250),
  attendant_name   varchar(80),
  attendant_phone  varchar(15),
  expected_discharge date,
  discharged_at    timestamptz,
  discharge_type   encounter_outcome,
  referred_to      varchar(150),
  discharge_summary text
);

CREATE TABLE bed_movements (               -- bed-day billing & transfer history
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  encounter_id bigint   NOT NULL REFERENCES encounters(id),
  bed_id       smallint NOT NULL REFERENCES beds(id),
  from_at      timestamptz NOT NULL DEFAULT now(),
  to_at        timestamptz
);
CREATE INDEX bedmov_enc_idx ON bed_movements(encounter_id);

CREATE TABLE procedure_catalog (
  id            integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  dept_id       smallint NOT NULL REFERENCES departments(id),
  name          varchar(100) NOT NULL,
  package_price integer NOT NULL,              -- paise
  package_days  smallint,                      -- bed days included
  includes      varchar(300),
  is_active     boolean NOT NULL DEFAULT true
);

CREATE TABLE procedures (
  id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  encounter_id    bigint  NOT NULL REFERENCES encounters(id),
  catalog_id      integer REFERENCES procedure_catalog(id),
  name            varchar(100) NOT NULL,
  status          procedure_status NOT NULL DEFAULT 'planned',
  scheduled_at    timestamptz,
  started_at      timestamptz,
  ended_at        timestamptz,
  surgeon_id      integer REFERENCES staff(id),
  anaesthetist    varchar(80),
  anaesthesia     varchar(30),
  op_notes        text,
  post_op_orders  text,
  created_by      integer REFERENCES staff(id),
  created_at      timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX proc_enc_idx   ON procedures(encounter_id);
CREATE INDEX proc_sched_idx ON procedures(scheduled_at) WHERE status IN ('planned','pre_op');

-- ---------- IVF -------------------------------------------------------
CREATE TABLE ivf_cycles (
  id         integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  couple_id  integer NOT NULL REFERENCES couples(id),
  cycle_no   smallint NOT NULL,
  protocol   varchar(30),            -- antagonist | long agonist | natural | FET | IUI
  status     ivf_cycle_status NOT NULL DEFAULT 'planned',
  lmp        date,
  start_date date,
  doctor_id  integer REFERENCES staff(id),
  outcome    ivf_outcome,
  notes      varchar(500),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (couple_id, cycle_no)
);

CREATE TABLE ivf_cycle_events (           -- scans, trigger, OPU, transfer, beta-hCG...
  id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  cycle_id   integer NOT NULL REFERENCES ivf_cycles(id) ON DELETE CASCADE,
  event_type varchar(20) NOT NULL,
  event_date date NOT NULL,
  data       jsonb,                      -- {"follicles_r":[18,16],"e2":1450,"eggs":9}
  by_staff   integer REFERENCES staff(id),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ivfe_cycle_idx ON ivf_cycle_events(cycle_id, event_date);

CREATE TABLE embryos (
  id          integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  cycle_id    integer NOT NULL REFERENCES ivf_cycles(id) ON DELETE CASCADE,
  embryo_no   smallint NOT NULL,
  day         smallint,                 -- D3 / D5
  grade       varchar(10),              -- 4AA, 8-cell G1
  status      embryo_status NOT NULL DEFAULT 'culturing',
  frozen_on   date,
  tank        varchar(10),
  canister    varchar(10),
  straw       varchar(15),
  UNIQUE (cycle_id, embryo_no)
);
CREATE INDEX embryo_frozen_idx ON embryos(tank) WHERE status = 'frozen';

-- ---------- Billing --------------------------------------------------
CREATE SEQUENCE bill_seq START 1;

CREATE TABLE bills (
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  bill_no      varchar(16) NOT NULL UNIQUE,         -- B2612-000045
  patient_id   bigint NOT NULL REFERENCES patients(id),
  encounter_id bigint REFERENCES encounters(id),
  kind         bill_kind   NOT NULL,
  status       bill_status NOT NULL DEFAULT 'open',
  gross        integer NOT NULL DEFAULT 0,
  discount     integer NOT NULL DEFAULT 0,
  net          integer NOT NULL DEFAULT 0,
  paid         integer NOT NULL DEFAULT 0,          -- payments + advances - refunds
  created_by   integer REFERENCES staff(id),
  created_at   timestamptz NOT NULL DEFAULT now(),
  finalized_at timestamptz
);
CREATE INDEX bills_patient_idx ON bills(patient_id, created_at DESC);
CREATE INDEX bills_due_idx     ON bills(created_at) WHERE status <> 'cancelled' AND paid < net;
CREATE INDEX bills_enc_idx     ON bills(encounter_id);

CREATE TABLE bill_items (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  bill_id     bigint NOT NULL REFERENCES bills(id) ON DELETE CASCADE,
  kind        bill_item_kind NOT NULL,
  ref_id      bigint,                    -- investigation_orders.id / procedures.id / ...
  description varchar(120) NOT NULL,
  qty         smallint NOT NULL DEFAULT 1,
  unit_price  integer  NOT NULL,
  amount      integer  NOT NULL,
  created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX billitems_bill_idx ON bill_items(bill_id);

CREATE TABLE payments (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  bill_id     bigint NOT NULL REFERENCES bills(id),
  kind        pay_kind NOT NULL DEFAULT 'payment',
  mode        pay_mode NOT NULL,
  amount      integer  NOT NULL CHECK (amount > 0),
  ref_no      varchar(40),
  received_by integer REFERENCES staff(id),
  at          timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX pay_bill_idx ON payments(bill_id);
CREATE INDEX pay_day_brin ON payments USING brin(at);

-- Keep bills.gross/net/paid always in sync (no app-side drift)
CREATE OR REPLACE FUNCTION trg_bill_totals() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE b bigint := COALESCE(NEW.bill_id, OLD.bill_id);
BEGIN
  UPDATE bills SET
    gross = COALESCE((SELECT sum(amount) FROM bill_items WHERE bill_id = b),0),
    net   = GREATEST(COALESCE((SELECT sum(amount) FROM bill_items WHERE bill_id = b),0) - discount, 0),
    paid  = COALESCE((SELECT sum(CASE WHEN kind='refund' THEN -amount ELSE amount END) FROM payments WHERE bill_id = b),0)
  WHERE id = b;
  RETURN NULL;
END $$;
CREATE TRIGGER bill_items_totals AFTER INSERT OR UPDATE OR DELETE ON bill_items FOR EACH ROW EXECUTE FUNCTION trg_bill_totals();
CREATE TRIGGER payments_totals   AFTER INSERT OR UPDATE OR DELETE ON payments   FOR EACH ROW EXECUTE FUNCTION trg_bill_totals();

-- ---------- Reminders / alarms --------------------------------------
CREATE TABLE reminders (
  id              integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  title           varchar(80)  NOT NULL,
  message         varchar(300),
  created_by      integer NOT NULL REFERENCES staff(id),
  -- who receives it (any combination; all null = only the creator)
  target_dept_id  smallint REFERENCES departments(id),
  target_role     staff_role,
  target_staff_id integer  REFERENCES staff(id),
  target_patient_id bigint REFERENCES patients(id),  -- e.g. IVF injection reminder via WhatsApp
  -- schedule
  recurrence      recurrence_t NOT NULL DEFAULT 'once',
  times_of_day    time[]   NOT NULL,                 -- {08:00,20:00}
  weekdays        smallint NOT NULL DEFAULT 127,     -- bitmask Mon=1,Tue=2,...Sun=64
  interval_days   smallint NOT NULL DEFAULT 1,       -- every_n_days: 2 = alternate day
  cycle_on_days   smallint,                          -- cycle: run N days...
  cycle_off_days  smallint,                          -- ...then pause M days, repeat
  start_date      date NOT NULL,
  end_date        date,
  max_occurrences integer,
  fired_count     integer NOT NULL DEFAULT 0,
  tz              varchar(40) NOT NULL DEFAULT 'Asia/Kolkata',
  -- delivery
  sound           varchar(12) NOT NULL DEFAULT 'chime',   -- chime | alarm | bell | none
  vibrate         boolean NOT NULL DEFAULT true,
  whatsapp        boolean NOT NULL DEFAULT false,
  priority        smallint NOT NULL DEFAULT 1,            -- 1 normal, 2 high (full-screen alarm)
  is_paused       boolean NOT NULL DEFAULT false,
  paused_until    date,
  next_fire_at    timestamptz,
  created_at      timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX rem_due_idx ON reminders(next_fire_at) WHERE NOT is_paused AND next_fire_at IS NOT NULL;

CREATE TABLE reminder_deliveries (
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  reminder_id  integer NOT NULL REFERENCES reminders(id) ON DELETE CASCADE,
  staff_id     integer REFERENCES staff(id),
  fire_at      timestamptz NOT NULL,
  status       delivery_status NOT NULL DEFAULT 'pending',
  snooze_until timestamptz,
  snooze_count smallint NOT NULL DEFAULT 0,
  acted_at     timestamptz
);
CREATE INDEX remd_staff_open_idx ON reminder_deliveries(staff_id) WHERE status IN ('pending','delivered','snoozed');
CREATE INDEX remd_snooze_idx     ON reminder_deliveries(snooze_until) WHERE status = 'snoozed';

-- ---------- Logs (partitioned, prunable) -----------------------------
CREATE TABLE notification_log (
  id         bigint GENERATED ALWAYS AS IDENTITY,
  channel    varchar(10) NOT NULL DEFAULT 'whatsapp',
  to_phone   varchar(15) NOT NULL,
  template   varchar(40) NOT NULL,
  payload    jsonb,
  status     varchar(12) NOT NULL,     -- sent | failed | simulated
  provider_id varchar(80),
  at         timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (id, at)
) PARTITION BY RANGE (at);

CREATE TABLE audit_log (
  id        bigint GENERATED ALWAYS AS IDENTITY,
  staff_id  integer,
  action    varchar(40) NOT NULL,
  entity    varchar(30) NOT NULL,
  entity_id bigint,
  detail    jsonb,
  at        timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (id, at)
) PARTITION BY RANGE (at);

CREATE TABLE otp_codes (                       -- patient portal WhatsApp OTP
  phone      varchar(15) PRIMARY KEY,
  code_hash  varchar(100) NOT NULL,
  expires_at timestamptz NOT NULL,
  attempts   smallint NOT NULL DEFAULT 0
);

-- ---------- Partition maintenance ----------------------------------
-- Creates monthly partitions from (current month - back) to (current month + ahead).
CREATE OR REPLACE FUNCTION ensure_month_partitions(back int DEFAULT 1, ahead int DEFAULT 3)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE t text; m date; nm date; pname text;
BEGIN
  FOREACH t IN ARRAY ARRAY['encounter_events','clinical_notes','notification_log','audit_log'] LOOP
    FOR i IN -back..ahead LOOP
      m  := (date_trunc('month', now()) + make_interval(months => i))::date;
      nm := (m + interval '1 month')::date;
      pname := t || '_' || to_char(m, 'YYYYMM');
      IF to_regclass(pname) IS NULL THEN
        EXECUTE format('CREATE TABLE %I PARTITION OF %I FOR VALUES FROM (%L) TO (%L)', pname, t, m, nm);
      END IF;
    END LOOP;
  END LOOP;
END $$;
SELECT ensure_month_partitions(1, 3);

-- Archive helper: detach a month so it can be dumped (pg_dump -Fc = compressed) and dropped.
CREATE OR REPLACE FUNCTION detach_month(tbl text, month date) RETURNS text LANGUAGE plpgsql AS $$
DECLARE pname text := tbl || '_' || to_char(month, 'YYYYMM');
BEGIN
  EXECUTE format('ALTER TABLE %I DETACH PARTITION %I', tbl, pname);
  RETURN pname;
END $$;

-- lz4 TOAST compression for long text / json (PG14+ built with lz4). Silently skipped otherwise.
DO $$ BEGIN
  ALTER TABLE clinical_notes       ALTER COLUMN findings      SET COMPRESSION lz4;
  ALTER TABLE clinical_notes       ALTER COLUMN plan          SET COMPRESSION lz4;
  ALTER TABLE clinical_notes       ALTER COLUMN vitals        SET COMPRESSION lz4;
  ALTER TABLE investigation_orders ALTER COLUMN result_text   SET COMPRESSION lz4;
  ALTER TABLE investigation_orders ALTER COLUMN result_values SET COMPRESSION lz4;
  ALTER TABLE admissions           ALTER COLUMN discharge_summary SET COMPRESSION lz4;
  ALTER TABLE procedures           ALTER COLUMN op_notes      SET COMPRESSION lz4;
EXCEPTION WHEN others THEN RAISE NOTICE 'lz4 not available, using default pglz';
END $$;

-- ---------- Read models ---------------------------------------------
-- Live queue (what doctors, reception and the TV screen read)
CREATE VIEW v_live_queue AS
SELECT e.id AS encounter_id, e.patient_id, e.doctor_id, e.dept_id, e.token_no, e.stage, e.queued_at,
       e.is_emergency, p.uhid, p.full_name, p.gender,
       date_part('year', age(p.dob))::int AS age,
       (e.stage IN ('revisit_waiting','in_revisit')) AS is_revisit
FROM encounters e JOIN patients p ON p.id = e.patient_id
WHERE e.visit_date = (now() AT TIME ZONE 'Asia/Kolkata')::date
  AND e.stage IN ('waiting','in_consult','revisit_waiting','in_revisit');

CREATE VIEW v_bed_board AS
SELECT b.id AS bed_id, w.name AS ward, w.ward_type, b.bed_no, b.status, w.dept_id,
       e.id AS encounter_id, p.uhid, p.full_name, a.admitted_at, e.stage
FROM beds b JOIN wards w ON w.id = b.ward_id
LEFT JOIN encounters e ON e.id = b.current_encounter_id
LEFT JOIN patients  p ON p.id = e.patient_id
LEFT JOIN admissions a ON a.encounter_id = e.id;

COMMIT;

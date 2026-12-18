-- =====================================================================
--  Shivashankara Hospital HMS — EMPTY hospital, ready for real use
--  All tables + master data only: 3 departments, 16 staff logins (5 doctors),
--  test and procedure price lists, 27 medicines, 7 wards with 100 beds. No patients.
--
--  Run ONCE in an EMPTY database (Supabase / Neon SQL editor, pgAdmin, or: psql "<url>" -f this-file)
--  All staff passwords: Shiva@123 — change them in Admin → Staff after the first login.
-- =====================================================================
--
-- PostgreSQL database dump
--


-- Dumped from database version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)
-- Dumped by pg_dump version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: admission_source; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.admission_source AS ENUM (
    'opd',
    'emergency',
    'direct'
);


--
-- Name: appt_status; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.appt_status AS ENUM (
    'requested',
    'confirmed',
    'checked_in',
    'cancelled',
    'no_show'
);


--
-- Name: bed_status; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.bed_status AS ENUM (
    'free',
    'occupied',
    'cleaning',
    'blocked'
);


--
-- Name: bill_item_kind; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.bill_item_kind AS ENUM (
    'consult',
    'investigation',
    'procedure',
    'package',
    'bed',
    'pharmacy',
    'misc'
);


--
-- Name: bill_kind; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.bill_kind AS ENUM (
    'OP',
    'IP',
    'PHARMACY'
);


--
-- Name: bill_status; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.bill_status AS ENUM (
    'open',
    'final',
    'cancelled'
);


--
-- Name: delivery_status; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.delivery_status AS ENUM (
    'pending',
    'delivered',
    'snoozed',
    'acknowledged',
    'dismissed',
    'missed'
);


--
-- Name: embryo_status; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.embryo_status AS ENUM (
    'culturing',
    'transferred',
    'frozen',
    'thawed',
    'discarded'
);


--
-- Name: encounter_kind; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.encounter_kind AS ENUM (
    'OP',
    'IP'
);


--
-- Name: encounter_outcome; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.encounter_outcome AS ENUM (
    'home',
    'admitted',
    'referred',
    'lama',
    'death',
    'cancelled'
);


--
-- Name: encounter_stage; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.encounter_stage AS ENUM (
    'registered',
    'waiting',
    'in_consult',
    'investigations',
    'revisit_waiting',
    'in_revisit',
    'pharmacy',
    'admitted',
    'procedure_planned',
    'pre_op',
    'in_procedure',
    'post_op',
    'discharge_initiated',
    'closed',
    'discharged',
    'referred',
    'cancelled'
);


--
-- Name: gender_t; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.gender_t AS ENUM (
    'M',
    'F',
    'O'
);


--
-- Name: inv_category; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.inv_category AS ENUM (
    'lab',
    'usg',
    'xray',
    'ct',
    'mri',
    'ecg',
    'other'
);


--
-- Name: inv_phase; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.inv_phase AS ENUM (
    'primary',
    'pre_op'
);


--
-- Name: inv_status; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.inv_status AS ENUM (
    'ordered',
    'billed',
    'sample_collected',
    'in_progress',
    'reported',
    'cancelled'
);


--
-- Name: ivf_cycle_status; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.ivf_cycle_status AS ENUM (
    'planned',
    'stimulation',
    'trigger',
    'opu',
    'fertilization',
    'culture',
    'transfer',
    'luteal',
    'beta_hcg',
    'completed',
    'cancelled'
);


--
-- Name: ivf_outcome; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.ivf_outcome AS ENUM (
    'positive',
    'negative',
    'biochemical',
    'clinical',
    'ongoing',
    'miscarriage',
    'live_birth'
);


--
-- Name: note_type; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.note_type AS ENUM (
    'consult',
    'revisit',
    'ip_daily',
    'pre_op',
    'op_note',
    'post_op',
    'nursing',
    'discharge_summary'
);


--
-- Name: pay_kind; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.pay_kind AS ENUM (
    'payment',
    'advance',
    'refund'
);


--
-- Name: pay_mode; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.pay_mode AS ENUM (
    'cash',
    'upi',
    'card',
    'insurance',
    'bank'
);


--
-- Name: procedure_status; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.procedure_status AS ENUM (
    'planned',
    'pre_op',
    'in_progress',
    'done',
    'cancelled'
);


--
-- Name: recurrence_t; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.recurrence_t AS ENUM (
    'once',
    'daily',
    'weekly',
    'every_n_days',
    'cycle'
);


--
-- Name: staff_role; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.staff_role AS ENUM (
    'admin',
    'doctor',
    'receptionist',
    'nurse',
    'lab_tech',
    'radiology_tech',
    'pharmacist',
    'billing'
);


--
-- Name: demo_shift_to_today(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.demo_shift_to_today() RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE d int;
BEGIN
  SELECT (now() AT TIME ZONE 'Asia/Kolkata')::date - snapshot_date INTO d FROM demo_meta LIMIT 1;
  IF d IS NULL OR d = 0 THEN RETURN 0; END IF;
  PERFORM shift_all_dates(d);
  UPDATE demo_meta SET snapshot_date = (now() AT TIME ZONE 'Asia/Kolkata')::date;
  -- reminders: recompute is done by the app; push stale ones to "now" so they fire once
  UPDATE reminders SET next_fire_at = now() + interval '2 minutes' WHERE next_fire_at < now() AND NOT is_paused;
  RETURN d;
END $$;


--
-- Name: detach_month(text, date); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.detach_month(tbl text, month date) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE pname text := tbl || '_' || to_char(month, 'YYYYMM');
BEGIN
  EXECUTE format('ALTER TABLE %I DETACH PARTITION %I', tbl, pname);
  RETURN pname;
END $$;


--
-- Name: ensure_month_partitions(integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.ensure_month_partitions(back integer DEFAULT 1, ahead integer DEFAULT 3) RETURNS void
    LANGUAGE plpgsql
    AS $$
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


--
-- Name: shift_all_dates(integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.shift_all_dates(days integer) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE r record;
BEGIN
  IF days = 0 THEN RETURN; END IF;
  PERFORM ensure_month_partitions(1, 3);
  FOR r IN
    SELECT c.relname, string_agg(
             CASE WHEN a.atttypid = 'date'::regtype
                  THEN format('%I = %I + %s', a.attname, a.attname, days)
                  ELSE format('%I = %I + make_interval(days => %s)', a.attname, a.attname, days) END, ', ') AS sets
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace AND n.nspname = 'public'
    JOIN pg_attribute a ON a.attrelid = c.oid AND a.attnum > 0 AND NOT a.attisdropped
    WHERE c.relkind IN ('r','p') AND NOT c.relispartition
      AND a.atttypid IN ('date'::regtype, 'timestamptz'::regtype, 'timestamp'::regtype)
      AND c.relname NOT IN ('demo_meta','token_counters')
      AND NOT (c.relname = 'patients' AND a.attname = 'dob')
      AND NOT (c.relname = 'medicine_batches' AND a.attname = 'expiry')
      AND NOT (c.relname = 'otp_codes')
    GROUP BY c.relname
  LOOP
    EXECUTE format('UPDATE %I SET %s', r.relname, r.sets);
  END LOOP;
  -- token counters are rebuilt from the visits (shifting a date primary key in place can collide)
  DELETE FROM token_counters;
  INSERT INTO token_counters(doctor_id, day, last_token)
    SELECT doctor_id, visit_date, max(token_no) FROM encounters
    WHERE token_no IS NOT NULL AND doctor_id IS NOT NULL GROUP BY 1, 2;
END $$;


--
-- Name: trg_bill_totals(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_bill_totals() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE b bigint := COALESCE(NEW.bill_id, OLD.bill_id);
BEGIN
  UPDATE bills SET
    gross = COALESCE((SELECT sum(amount) FROM bill_items WHERE bill_id = b),0),
    net   = GREATEST(COALESCE((SELECT sum(amount) FROM bill_items WHERE bill_id = b),0) - discount, 0),
    paid  = COALESCE((SELECT sum(CASE WHEN kind='refund' THEN -amount ELSE amount END) FROM payments WHERE bill_id = b),0)
  WHERE id = b;
  RETURN NULL;
END $$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: admissions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.admissions (
    encounter_id bigint NOT NULL,
    source public.admission_source NOT NULL,
    bed_id smallint,
    admitted_at timestamp with time zone DEFAULT now() NOT NULL,
    provisional_dx character varying(250),
    attendant_name character varying(80),
    attendant_phone character varying(15),
    expected_discharge date,
    discharged_at timestamp with time zone,
    discharge_type public.encounter_outcome,
    referred_to character varying(150),
    discharge_summary text
);


--
-- Name: appointments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.appointments (
    id bigint NOT NULL,
    patient_id bigint,
    name character varying(80) NOT NULL,
    phone character varying(15) NOT NULL,
    dept_id smallint NOT NULL,
    doctor_id integer,
    appt_date date NOT NULL,
    slot character varying(12),
    reason character varying(250),
    status public.appt_status DEFAULT 'requested'::public.appt_status NOT NULL,
    source character varying(10) DEFAULT 'website'::character varying NOT NULL,
    encounter_id bigint,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: appointments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.appointments ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.appointments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: audit_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_log (
    id bigint NOT NULL,
    staff_id integer,
    action character varying(40) NOT NULL,
    entity character varying(30) NOT NULL,
    entity_id bigint,
    detail jsonb,
    at timestamp with time zone DEFAULT now() NOT NULL
)
PARTITION BY RANGE (at);


--
-- Name: audit_log_202611; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_log_202611 (
    id bigint NOT NULL,
    staff_id integer,
    action character varying(40) NOT NULL,
    entity character varying(30) NOT NULL,
    entity_id bigint,
    detail jsonb,
    at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: audit_log_202612; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_log_202612 (
    id bigint NOT NULL,
    staff_id integer,
    action character varying(40) NOT NULL,
    entity character varying(30) NOT NULL,
    entity_id bigint,
    detail jsonb,
    at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: audit_log_202701; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_log_202701 (
    id bigint NOT NULL,
    staff_id integer,
    action character varying(40) NOT NULL,
    entity character varying(30) NOT NULL,
    entity_id bigint,
    detail jsonb,
    at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: audit_log_202702; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_log_202702 (
    id bigint NOT NULL,
    staff_id integer,
    action character varying(40) NOT NULL,
    entity character varying(30) NOT NULL,
    entity_id bigint,
    detail jsonb,
    at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: audit_log_202703; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_log_202703 (
    id bigint NOT NULL,
    staff_id integer,
    action character varying(40) NOT NULL,
    entity character varying(30) NOT NULL,
    entity_id bigint,
    detail jsonb,
    at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: audit_log_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.audit_log ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.audit_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: bed_movements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bed_movements (
    id bigint NOT NULL,
    encounter_id bigint NOT NULL,
    bed_id smallint NOT NULL,
    from_at timestamp with time zone DEFAULT now() NOT NULL,
    to_at timestamp with time zone
);


--
-- Name: bed_movements_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.bed_movements ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.bed_movements_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: beds; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.beds (
    id smallint NOT NULL,
    ward_id smallint NOT NULL,
    bed_no character varying(10) NOT NULL,
    status public.bed_status DEFAULT 'free'::public.bed_status NOT NULL,
    current_encounter_id bigint
);


--
-- Name: beds_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.beds ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.beds_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: bill_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bill_items (
    id bigint NOT NULL,
    bill_id bigint NOT NULL,
    kind public.bill_item_kind NOT NULL,
    ref_id bigint,
    description character varying(120) NOT NULL,
    qty smallint DEFAULT 1 NOT NULL,
    unit_price integer NOT NULL,
    amount integer NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: bill_items_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.bill_items ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.bill_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: bill_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bill_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bills; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bills (
    id bigint NOT NULL,
    bill_no character varying(16) NOT NULL,
    patient_id bigint NOT NULL,
    encounter_id bigint,
    kind public.bill_kind NOT NULL,
    status public.bill_status DEFAULT 'open'::public.bill_status NOT NULL,
    gross integer DEFAULT 0 NOT NULL,
    discount integer DEFAULT 0 NOT NULL,
    net integer DEFAULT 0 NOT NULL,
    paid integer DEFAULT 0 NOT NULL,
    created_by integer,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    finalized_at timestamp with time zone
);


--
-- Name: bills_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.bills ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.bills_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: clinical_notes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.clinical_notes (
    id bigint NOT NULL,
    encounter_id bigint NOT NULL,
    patient_id bigint NOT NULL,
    author_id integer NOT NULL,
    note_type public.note_type NOT NULL,
    vitals jsonb,
    complaints text,
    findings text,
    diagnosis text,
    icd10 character varying(10)[],
    plan text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
)
PARTITION BY RANGE (created_at);


--
-- Name: clinical_notes_202611; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.clinical_notes_202611 (
    id bigint NOT NULL,
    encounter_id bigint NOT NULL,
    patient_id bigint NOT NULL,
    author_id integer NOT NULL,
    note_type public.note_type NOT NULL,
    vitals jsonb,
    complaints text,
    findings text,
    diagnosis text,
    icd10 character varying(10)[],
    plan text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: clinical_notes_202612; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.clinical_notes_202612 (
    id bigint NOT NULL,
    encounter_id bigint NOT NULL,
    patient_id bigint NOT NULL,
    author_id integer NOT NULL,
    note_type public.note_type NOT NULL,
    vitals jsonb,
    complaints text,
    findings text,
    diagnosis text,
    icd10 character varying(10)[],
    plan text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: clinical_notes_202701; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.clinical_notes_202701 (
    id bigint NOT NULL,
    encounter_id bigint NOT NULL,
    patient_id bigint NOT NULL,
    author_id integer NOT NULL,
    note_type public.note_type NOT NULL,
    vitals jsonb,
    complaints text,
    findings text,
    diagnosis text,
    icd10 character varying(10)[],
    plan text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: clinical_notes_202702; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.clinical_notes_202702 (
    id bigint NOT NULL,
    encounter_id bigint NOT NULL,
    patient_id bigint NOT NULL,
    author_id integer NOT NULL,
    note_type public.note_type NOT NULL,
    vitals jsonb,
    complaints text,
    findings text,
    diagnosis text,
    icd10 character varying(10)[],
    plan text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: clinical_notes_202703; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.clinical_notes_202703 (
    id bigint NOT NULL,
    encounter_id bigint NOT NULL,
    patient_id bigint NOT NULL,
    author_id integer NOT NULL,
    note_type public.note_type NOT NULL,
    vitals jsonb,
    complaints text,
    findings text,
    diagnosis text,
    icd10 character varying(10)[],
    plan text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: clinical_notes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.clinical_notes ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.clinical_notes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: couples; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.couples (
    id integer NOT NULL,
    female_patient_id bigint,
    male_patient_id bigint,
    married_years smallint,
    infertility_type character varying(20),
    notes character varying(500),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT couples_check CHECK (((female_patient_id IS NOT NULL) OR (male_patient_id IS NOT NULL)))
);


--
-- Name: couples_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.couples ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.couples_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: departments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.departments (
    id smallint NOT NULL,
    code character varying(12) NOT NULL,
    name character varying(60) NOT NULL,
    name_te character varying(60),
    theme_color character(7) DEFAULT '#38BDF8'::bpchar NOT NULL,
    consult_fee integer DEFAULT 50000 NOT NULL,
    revisit_free_days smallint DEFAULT 7 NOT NULL,
    is_active boolean DEFAULT true NOT NULL
);


--
-- Name: departments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.departments ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.departments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: embryos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.embryos (
    id integer NOT NULL,
    cycle_id integer NOT NULL,
    embryo_no smallint NOT NULL,
    day smallint,
    grade character varying(10),
    status public.embryo_status DEFAULT 'culturing'::public.embryo_status NOT NULL,
    frozen_on date,
    tank character varying(10),
    canister character varying(10),
    straw character varying(15)
);


--
-- Name: embryos_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.embryos ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.embryos_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: encounter_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.encounter_events (
    id bigint NOT NULL,
    encounter_id bigint NOT NULL,
    stage public.encounter_stage NOT NULL,
    by_staff integer,
    note character varying(250),
    at timestamp with time zone DEFAULT now() NOT NULL
)
PARTITION BY RANGE (at);


--
-- Name: encounter_events_202611; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.encounter_events_202611 (
    id bigint NOT NULL,
    encounter_id bigint NOT NULL,
    stage public.encounter_stage NOT NULL,
    by_staff integer,
    note character varying(250),
    at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: encounter_events_202612; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.encounter_events_202612 (
    id bigint NOT NULL,
    encounter_id bigint NOT NULL,
    stage public.encounter_stage NOT NULL,
    by_staff integer,
    note character varying(250),
    at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: encounter_events_202701; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.encounter_events_202701 (
    id bigint NOT NULL,
    encounter_id bigint NOT NULL,
    stage public.encounter_stage NOT NULL,
    by_staff integer,
    note character varying(250),
    at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: encounter_events_202702; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.encounter_events_202702 (
    id bigint NOT NULL,
    encounter_id bigint NOT NULL,
    stage public.encounter_stage NOT NULL,
    by_staff integer,
    note character varying(250),
    at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: encounter_events_202703; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.encounter_events_202703 (
    id bigint NOT NULL,
    encounter_id bigint NOT NULL,
    stage public.encounter_stage NOT NULL,
    by_staff integer,
    note character varying(250),
    at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: encounter_events_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.encounter_events ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.encounter_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: encounters; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.encounters (
    id bigint NOT NULL,
    patient_id bigint NOT NULL,
    couple_id integer,
    dept_id smallint NOT NULL,
    doctor_id integer,
    kind public.encounter_kind NOT NULL,
    stage public.encounter_stage NOT NULL,
    outcome public.encounter_outcome,
    parent_id bigint,
    visit_date date DEFAULT ((now() AT TIME ZONE 'Asia/Kolkata'::text))::date NOT NULL,
    token_no smallint,
    queued_at timestamp with time zone,
    is_emergency boolean DEFAULT false NOT NULL,
    chief_complaint character varying(250),
    referred_to character varying(150),
    opened_at timestamp with time zone DEFAULT now() NOT NULL,
    closed_at timestamp with time zone,
    created_by integer
);


--
-- Name: encounters_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.encounters ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.encounters_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: investigation_catalog; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.investigation_catalog (
    id integer NOT NULL,
    category public.inv_category NOT NULL,
    code character varying(16) NOT NULL,
    name character varying(100) NOT NULL,
    price integer NOT NULL,
    tat_hours smallint DEFAULT 4 NOT NULL,
    ref_range character varying(100),
    is_active boolean DEFAULT true NOT NULL
);


--
-- Name: investigation_catalog_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.investigation_catalog ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.investigation_catalog_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: investigation_orders; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.investigation_orders (
    id bigint NOT NULL,
    encounter_id bigint NOT NULL,
    patient_id bigint NOT NULL,
    item_id integer NOT NULL,
    category public.inv_category NOT NULL,
    phase public.inv_phase DEFAULT 'primary'::public.inv_phase NOT NULL,
    status public.inv_status DEFAULT 'ordered'::public.inv_status NOT NULL,
    is_urgent boolean DEFAULT false NOT NULL,
    clinical_note character varying(200),
    ordered_by integer NOT NULL,
    ordered_at timestamp with time zone DEFAULT now() NOT NULL,
    result_text text,
    result_values jsonb,
    report_key character varying(200),
    reported_by integer,
    reported_at timestamp with time zone
);


--
-- Name: investigation_orders_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.investigation_orders ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.investigation_orders_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: ivf_cycle_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ivf_cycle_events (
    id bigint NOT NULL,
    cycle_id integer NOT NULL,
    event_type character varying(20) NOT NULL,
    event_date date NOT NULL,
    data jsonb,
    by_staff integer,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: ivf_cycle_events_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.ivf_cycle_events ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ivf_cycle_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: ivf_cycles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ivf_cycles (
    id integer NOT NULL,
    couple_id integer NOT NULL,
    cycle_no smallint NOT NULL,
    protocol character varying(30),
    status public.ivf_cycle_status DEFAULT 'planned'::public.ivf_cycle_status NOT NULL,
    lmp date,
    start_date date,
    doctor_id integer,
    outcome public.ivf_outcome,
    notes character varying(500),
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: ivf_cycles_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.ivf_cycles ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ivf_cycles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: medicine_batches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.medicine_batches (
    id integer NOT NULL,
    medicine_id integer NOT NULL,
    batch_no character varying(30) NOT NULL,
    expiry date NOT NULL,
    qty integer NOT NULL,
    received_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: medicine_batches_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.medicine_batches ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.medicine_batches_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: medicines; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.medicines (
    id integer NOT NULL,
    name character varying(100) NOT NULL,
    generic_name character varying(100),
    form character varying(20),
    strength character varying(30),
    unit_price integer NOT NULL,
    gst_rate smallint DEFAULT 12 NOT NULL,
    stock integer DEFAULT 0 NOT NULL,
    reorder_level integer DEFAULT 20 NOT NULL,
    is_active boolean DEFAULT true NOT NULL
);


--
-- Name: medicines_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.medicines ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.medicines_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: notification_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_log (
    id bigint NOT NULL,
    channel character varying(10) DEFAULT 'whatsapp'::character varying NOT NULL,
    to_phone character varying(15) NOT NULL,
    template character varying(40) NOT NULL,
    payload jsonb,
    status character varying(12) NOT NULL,
    provider_id character varying(80),
    at timestamp with time zone DEFAULT now() NOT NULL
)
PARTITION BY RANGE (at);


--
-- Name: notification_log_202611; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_log_202611 (
    id bigint NOT NULL,
    channel character varying(10) DEFAULT 'whatsapp'::character varying NOT NULL,
    to_phone character varying(15) NOT NULL,
    template character varying(40) NOT NULL,
    payload jsonb,
    status character varying(12) NOT NULL,
    provider_id character varying(80),
    at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: notification_log_202612; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_log_202612 (
    id bigint NOT NULL,
    channel character varying(10) DEFAULT 'whatsapp'::character varying NOT NULL,
    to_phone character varying(15) NOT NULL,
    template character varying(40) NOT NULL,
    payload jsonb,
    status character varying(12) NOT NULL,
    provider_id character varying(80),
    at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: notification_log_202701; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_log_202701 (
    id bigint NOT NULL,
    channel character varying(10) DEFAULT 'whatsapp'::character varying NOT NULL,
    to_phone character varying(15) NOT NULL,
    template character varying(40) NOT NULL,
    payload jsonb,
    status character varying(12) NOT NULL,
    provider_id character varying(80),
    at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: notification_log_202702; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_log_202702 (
    id bigint NOT NULL,
    channel character varying(10) DEFAULT 'whatsapp'::character varying NOT NULL,
    to_phone character varying(15) NOT NULL,
    template character varying(40) NOT NULL,
    payload jsonb,
    status character varying(12) NOT NULL,
    provider_id character varying(80),
    at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: notification_log_202703; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_log_202703 (
    id bigint NOT NULL,
    channel character varying(10) DEFAULT 'whatsapp'::character varying NOT NULL,
    to_phone character varying(15) NOT NULL,
    template character varying(40) NOT NULL,
    payload jsonb,
    status character varying(12) NOT NULL,
    provider_id character varying(80),
    at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: notification_log_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.notification_log ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.notification_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: otp_codes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.otp_codes (
    phone character varying(15) NOT NULL,
    code_hash character varying(100) NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    attempts smallint DEFAULT 0 NOT NULL
);


--
-- Name: patients; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.patients (
    id bigint NOT NULL,
    uhid character varying(16) NOT NULL,
    full_name character varying(80) NOT NULL,
    gender public.gender_t NOT NULL,
    dob date,
    phone character varying(15) NOT NULL,
    alt_phone character varying(15),
    email character varying(120),
    address character varying(250),
    city character varying(60),
    blood_group character varying(3),
    allergies character varying(250),
    preferred_lang character(2) DEFAULT 'te'::bpchar NOT NULL,
    abha_id character varying(20),
    portal_enabled boolean DEFAULT true NOT NULL,
    created_by integer,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: patients_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.patients ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.patients_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: payments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.payments (
    id bigint NOT NULL,
    bill_id bigint NOT NULL,
    kind public.pay_kind DEFAULT 'payment'::public.pay_kind NOT NULL,
    mode public.pay_mode NOT NULL,
    amount integer NOT NULL,
    ref_no character varying(40),
    received_by integer,
    at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT payments_amount_check CHECK ((amount > 0))
);


--
-- Name: payments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.payments ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.payments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: prescription_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.prescription_items (
    id bigint NOT NULL,
    prescription_id bigint NOT NULL,
    medicine_id integer,
    drug_text character varying(120) NOT NULL,
    dose character varying(30),
    frequency character varying(20),
    duration_days smallint,
    route character varying(15),
    instructions character varying(120),
    qty smallint DEFAULT 1 NOT NULL,
    dispensed_qty smallint DEFAULT 0 NOT NULL
);


--
-- Name: prescription_items_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.prescription_items ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.prescription_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: prescriptions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.prescriptions (
    id bigint NOT NULL,
    encounter_id bigint NOT NULL,
    patient_id bigint NOT NULL,
    prescribed_by integer NOT NULL,
    advice character varying(500),
    follow_up_on date,
    dispensed boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: prescriptions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.prescriptions ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.prescriptions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: procedure_catalog; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.procedure_catalog (
    id integer NOT NULL,
    dept_id smallint NOT NULL,
    name character varying(100) NOT NULL,
    package_price integer NOT NULL,
    package_days smallint,
    includes character varying(300),
    is_active boolean DEFAULT true NOT NULL
);


--
-- Name: procedure_catalog_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.procedure_catalog ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.procedure_catalog_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: procedures; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.procedures (
    id bigint NOT NULL,
    encounter_id bigint NOT NULL,
    catalog_id integer,
    name character varying(100) NOT NULL,
    status public.procedure_status DEFAULT 'planned'::public.procedure_status NOT NULL,
    scheduled_at timestamp with time zone,
    started_at timestamp with time zone,
    ended_at timestamp with time zone,
    surgeon_id integer,
    anaesthetist character varying(80),
    anaesthesia character varying(30),
    op_notes text,
    post_op_orders text,
    created_by integer,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: procedures_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.procedures ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.procedures_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: reminder_deliveries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.reminder_deliveries (
    id bigint NOT NULL,
    reminder_id integer NOT NULL,
    staff_id integer,
    fire_at timestamp with time zone NOT NULL,
    status public.delivery_status DEFAULT 'pending'::public.delivery_status NOT NULL,
    snooze_until timestamp with time zone,
    snooze_count smallint DEFAULT 0 NOT NULL,
    acted_at timestamp with time zone
);


--
-- Name: reminder_deliveries_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.reminder_deliveries ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.reminder_deliveries_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: reminders; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.reminders (
    id integer NOT NULL,
    title character varying(80) NOT NULL,
    message character varying(300),
    created_by integer NOT NULL,
    target_dept_id smallint,
    target_role public.staff_role,
    target_staff_id integer,
    target_patient_id bigint,
    recurrence public.recurrence_t DEFAULT 'once'::public.recurrence_t NOT NULL,
    times_of_day time without time zone[] NOT NULL,
    weekdays smallint DEFAULT 127 NOT NULL,
    interval_days smallint DEFAULT 1 NOT NULL,
    cycle_on_days smallint,
    cycle_off_days smallint,
    start_date date NOT NULL,
    end_date date,
    max_occurrences integer,
    fired_count integer DEFAULT 0 NOT NULL,
    tz character varying(40) DEFAULT 'Asia/Kolkata'::character varying NOT NULL,
    sound character varying(12) DEFAULT 'chime'::character varying NOT NULL,
    vibrate boolean DEFAULT true NOT NULL,
    whatsapp boolean DEFAULT false NOT NULL,
    priority smallint DEFAULT 1 NOT NULL,
    is_paused boolean DEFAULT false NOT NULL,
    paused_until date,
    next_fire_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: reminders_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.reminders ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.reminders_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: staff; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.staff (
    id integer NOT NULL,
    role public.staff_role NOT NULL,
    dept_id smallint,
    full_name character varying(80) NOT NULL,
    phone character varying(15) NOT NULL,
    email character varying(120),
    password_hash character varying(100) NOT NULL,
    reg_no character varying(30),
    qualification character varying(80),
    designation character varying(60),
    consult_fee integer,
    photo_key character varying(200),
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: staff_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.staff ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.staff_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: token_counters; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.token_counters (
    doctor_id integer NOT NULL,
    day date NOT NULL,
    last_token smallint DEFAULT 0 NOT NULL
);


--
-- Name: uhid_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.uhid_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: wards; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.wards (
    id smallint NOT NULL,
    name character varying(40) NOT NULL,
    ward_type character varying(15) NOT NULL,
    dept_id smallint,
    daily_rate integer NOT NULL
);


--
-- Name: v_bed_board; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_bed_board AS
 SELECT b.id AS bed_id,
    w.name AS ward,
    w.ward_type,
    b.bed_no,
    b.status,
    w.dept_id,
    e.id AS encounter_id,
    p.uhid,
    p.full_name,
    a.admitted_at,
    e.stage
   FROM ((((public.beds b
     JOIN public.wards w ON ((w.id = b.ward_id)))
     LEFT JOIN public.encounters e ON ((e.id = b.current_encounter_id)))
     LEFT JOIN public.patients p ON ((p.id = e.patient_id)))
     LEFT JOIN public.admissions a ON ((a.encounter_id = e.id)));


--
-- Name: v_live_queue; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_live_queue AS
 SELECT e.id AS encounter_id,
    e.patient_id,
    e.doctor_id,
    e.dept_id,
    e.token_no,
    e.stage,
    e.queued_at,
    e.is_emergency,
    p.uhid,
    p.full_name,
    p.gender,
    (date_part('year'::text, age((p.dob)::timestamp with time zone)))::integer AS age,
    (e.stage = ANY (ARRAY['revisit_waiting'::public.encounter_stage, 'in_revisit'::public.encounter_stage])) AS is_revisit
   FROM (public.encounters e
     JOIN public.patients p ON ((p.id = e.patient_id)))
  WHERE ((e.visit_date = ((now() AT TIME ZONE 'Asia/Kolkata'::text))::date) AND (e.stage = ANY (ARRAY['waiting'::public.encounter_stage, 'in_consult'::public.encounter_stage, 'revisit_waiting'::public.encounter_stage, 'in_revisit'::public.encounter_stage])));


--
-- Name: wards_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.wards ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.wards_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: audit_log_202611; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_log ATTACH PARTITION public.audit_log_202611 FOR VALUES FROM ('2026-11-01 00:00:00+05:30') TO ('2026-12-01 00:00:00+05:30');


--
-- Name: audit_log_202612; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_log ATTACH PARTITION public.audit_log_202612 FOR VALUES FROM ('2026-12-01 00:00:00+05:30') TO ('2027-01-01 00:00:00+05:30');


--
-- Name: audit_log_202701; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_log ATTACH PARTITION public.audit_log_202701 FOR VALUES FROM ('2027-01-01 00:00:00+05:30') TO ('2027-02-01 00:00:00+05:30');


--
-- Name: audit_log_202702; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_log ATTACH PARTITION public.audit_log_202702 FOR VALUES FROM ('2027-02-01 00:00:00+05:30') TO ('2027-03-01 00:00:00+05:30');


--
-- Name: audit_log_202703; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_log ATTACH PARTITION public.audit_log_202703 FOR VALUES FROM ('2027-03-01 00:00:00+05:30') TO ('2027-04-01 00:00:00+05:30');


--
-- Name: clinical_notes_202611; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clinical_notes ATTACH PARTITION public.clinical_notes_202611 FOR VALUES FROM ('2026-11-01 00:00:00+05:30') TO ('2026-12-01 00:00:00+05:30');


--
-- Name: clinical_notes_202612; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clinical_notes ATTACH PARTITION public.clinical_notes_202612 FOR VALUES FROM ('2026-12-01 00:00:00+05:30') TO ('2027-01-01 00:00:00+05:30');


--
-- Name: clinical_notes_202701; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clinical_notes ATTACH PARTITION public.clinical_notes_202701 FOR VALUES FROM ('2027-01-01 00:00:00+05:30') TO ('2027-02-01 00:00:00+05:30');


--
-- Name: clinical_notes_202702; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clinical_notes ATTACH PARTITION public.clinical_notes_202702 FOR VALUES FROM ('2027-02-01 00:00:00+05:30') TO ('2027-03-01 00:00:00+05:30');


--
-- Name: clinical_notes_202703; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clinical_notes ATTACH PARTITION public.clinical_notes_202703 FOR VALUES FROM ('2027-03-01 00:00:00+05:30') TO ('2027-04-01 00:00:00+05:30');


--
-- Name: encounter_events_202611; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounter_events ATTACH PARTITION public.encounter_events_202611 FOR VALUES FROM ('2026-11-01 00:00:00+05:30') TO ('2026-12-01 00:00:00+05:30');


--
-- Name: encounter_events_202612; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounter_events ATTACH PARTITION public.encounter_events_202612 FOR VALUES FROM ('2026-12-01 00:00:00+05:30') TO ('2027-01-01 00:00:00+05:30');


--
-- Name: encounter_events_202701; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounter_events ATTACH PARTITION public.encounter_events_202701 FOR VALUES FROM ('2027-01-01 00:00:00+05:30') TO ('2027-02-01 00:00:00+05:30');


--
-- Name: encounter_events_202702; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounter_events ATTACH PARTITION public.encounter_events_202702 FOR VALUES FROM ('2027-02-01 00:00:00+05:30') TO ('2027-03-01 00:00:00+05:30');


--
-- Name: encounter_events_202703; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounter_events ATTACH PARTITION public.encounter_events_202703 FOR VALUES FROM ('2027-03-01 00:00:00+05:30') TO ('2027-04-01 00:00:00+05:30');


--
-- Name: notification_log_202611; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_log ATTACH PARTITION public.notification_log_202611 FOR VALUES FROM ('2026-11-01 00:00:00+05:30') TO ('2026-12-01 00:00:00+05:30');


--
-- Name: notification_log_202612; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_log ATTACH PARTITION public.notification_log_202612 FOR VALUES FROM ('2026-12-01 00:00:00+05:30') TO ('2027-01-01 00:00:00+05:30');


--
-- Name: notification_log_202701; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_log ATTACH PARTITION public.notification_log_202701 FOR VALUES FROM ('2027-01-01 00:00:00+05:30') TO ('2027-02-01 00:00:00+05:30');


--
-- Name: notification_log_202702; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_log ATTACH PARTITION public.notification_log_202702 FOR VALUES FROM ('2027-02-01 00:00:00+05:30') TO ('2027-03-01 00:00:00+05:30');


--
-- Name: notification_log_202703; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_log ATTACH PARTITION public.notification_log_202703 FOR VALUES FROM ('2027-03-01 00:00:00+05:30') TO ('2027-04-01 00:00:00+05:30');


--
-- Data for Name: admissions; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: appointments; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: audit_log_202611; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: audit_log_202612; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: audit_log_202701; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: audit_log_202702; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: audit_log_202703; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: bed_movements; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: beds; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (1, 1, 'OG-01', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (2, 1, 'OG-02', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (3, 1, 'OG-03', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (4, 1, 'OG-04', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (5, 1, 'OG-05', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (6, 1, 'OG-06', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (7, 1, 'OG-07', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (8, 1, 'OG-08', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (9, 1, 'OG-09', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (10, 1, 'OG-10', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (11, 1, 'OG-11', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (12, 1, 'OG-12', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (13, 1, 'OG-13', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (14, 1, 'OG-14', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (15, 1, 'OG-15', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (16, 1, 'OG-16', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (17, 1, 'OG-17', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (18, 1, 'OG-18', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (19, 1, 'OG-19', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (20, 1, 'OG-20', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (21, 1, 'OG-21', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (22, 1, 'OG-22', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (23, 1, 'OG-23', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (24, 1, 'OG-24', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (25, 1, 'OG-25', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (26, 1, 'OG-26', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (27, 1, 'OG-27', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (28, 1, 'OG-28', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (29, 1, 'OG-29', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (30, 1, 'OG-30', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (31, 2, 'IW-01', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (32, 2, 'IW-02', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (33, 2, 'IW-03', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (34, 2, 'IW-04', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (35, 2, 'IW-05', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (36, 2, 'IW-06', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (37, 2, 'IW-07', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (38, 2, 'IW-08', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (39, 2, 'IW-09', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (40, 2, 'IW-10', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (41, 2, 'IW-11', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (42, 2, 'IW-12', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (43, 2, 'IW-13', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (44, 2, 'IW-14', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (45, 2, 'IW-15', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (46, 2, 'IW-16', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (47, 2, 'IW-17', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (48, 2, 'IW-18', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (49, 2, 'IW-19', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (50, 2, 'IW-20', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (51, 3, 'PW-01', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (52, 3, 'PW-02', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (53, 3, 'PW-03', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (54, 3, 'PW-04', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (55, 3, 'PW-05', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (56, 3, 'PW-06', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (57, 3, 'PW-07', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (58, 3, 'PW-08', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (59, 3, 'PW-09', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (60, 3, 'PW-10', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (61, 3, 'PW-11', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (62, 3, 'PW-12', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (63, 3, 'PW-13', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (64, 3, 'PW-14', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (65, 3, 'PW-15', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (66, 4, 'SP-01', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (67, 4, 'SP-02', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (68, 4, 'SP-03', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (69, 4, 'SP-04', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (70, 4, 'SP-05', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (71, 4, 'SP-06', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (72, 4, 'SP-07', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (73, 4, 'SP-08', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (74, 4, 'SP-09', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (75, 4, 'SP-10', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (76, 4, 'SP-11', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (77, 4, 'SP-12', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (78, 5, 'PR-01', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (79, 5, 'PR-02', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (80, 5, 'PR-03', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (81, 5, 'PR-04', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (82, 5, 'PR-05', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (83, 5, 'PR-06', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (84, 5, 'PR-07', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (85, 5, 'PR-08', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (86, 5, 'PR-09', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (87, 5, 'PR-10', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (88, 6, 'ICU-01', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (89, 6, 'ICU-02', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (90, 6, 'ICU-03', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (91, 6, 'ICU-04', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (92, 6, 'ICU-05', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (93, 6, 'ICU-06', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (94, 6, 'ICU-07', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (95, 6, 'ICU-08', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (96, 7, 'ER-01', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (97, 7, 'ER-02', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (98, 7, 'ER-03', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (99, 7, 'ER-04', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (100, 7, 'ER-05', 'free', NULL);


--
-- Data for Name: bill_items; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: bills; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: clinical_notes_202611; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: clinical_notes_202612; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: clinical_notes_202701; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: clinical_notes_202702; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: clinical_notes_202703; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: couples; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: departments; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.departments (id, code, name, name_te, theme_color, consult_fee, revisit_free_days, is_active) OVERRIDING SYSTEM VALUE VALUES (1, 'ORTHO', 'Orthopaedics', 'ఎముకల వైద్యం', '#0EA5E9', 50000, 7, true);
INSERT INTO public.departments (id, code, name, name_te, theme_color, consult_fee, revisit_free_days, is_active) OVERRIDING SYSTEM VALUE VALUES (2, 'IVF', 'IVF & Fertility', 'ఐవీఎఫ్ & సంతాన సాఫల్యం', '#EC4899', 70000, 7, true);
INSERT INTO public.departments (id, code, name, name_te, theme_color, consult_fee, revisit_free_days, is_active) OVERRIDING SYSTEM VALUE VALUES (3, 'PAED', 'Paediatrics', 'పిల్లల వైద్యం', '#8B5CF6', 40000, 7, true);


--
-- Data for Name: embryos; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: encounter_events_202611; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: encounter_events_202612; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: encounter_events_202701; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: encounter_events_202702; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: encounter_events_202703; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: encounters; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: investigation_catalog; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (1, 'lab', 'CBC', 'Complete Blood Count', 30000, 4, 'Hb 12–16 g/dL', true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (2, 'lab', 'ESR', 'ESR', 15000, 4, '0–20 mm/hr', true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (3, 'lab', 'CRP', 'C-Reactive Protein', 45000, 4, '< 6 mg/L', true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (4, 'lab', 'RBS', 'Random Blood Sugar', 10000, 4, '70–140 mg/dL', true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (5, 'lab', 'HBA1C', 'HbA1c', 50000, 4, '< 5.7 %', true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (6, 'lab', 'LFT', 'Liver Function Test', 70000, 4, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (7, 'lab', 'RFT', 'Renal Function Test', 65000, 4, 'Creat 0.6–1.2', true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (8, 'lab', 'ELEC', 'Serum Electrolytes', 50000, 4, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (9, 'lab', 'VITD', 'Vitamin D (25-OH)', 120000, 4, '30–100 ng/mL', true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (10, 'lab', 'CALC', 'Serum Calcium', 25000, 4, '8.5–10.5 mg/dL', true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (11, 'lab', 'URIC', 'Uric Acid', 25000, 4, '3.5–7.2 mg/dL', true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (12, 'lab', 'RAF', 'RA Factor', 40000, 4, '< 14 IU/mL', true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (13, 'lab', 'PTINR', 'PT / INR', 45000, 4, 'INR 0.8–1.2', true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (14, 'lab', 'BGRP', 'Blood Group & Rh', 15000, 4, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (15, 'lab', 'VIRAL', 'HIV, HBsAg, HCV (screen)', 90000, 4, 'Non-reactive', true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (16, 'lab', 'TSH', 'TSH', 35000, 4, '0.4–4.0 mIU/L', true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (17, 'lab', 'AMH', 'Anti-Müllerian Hormone', 180000, 4, '1.0–3.5 ng/mL', true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (18, 'lab', 'FSH', 'FSH', 60000, 4, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (19, 'lab', 'LH', 'LH', 60000, 4, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (20, 'lab', 'PRL', 'Prolactin', 60000, 4, '< 25 ng/mL', true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (21, 'lab', 'E2', 'Estradiol (E2)', 80000, 4, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (22, 'lab', 'BHCG', 'Beta hCG (quantitative)', 90000, 4, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (23, 'lab', 'SEMEN', 'Semen Analysis (WHO 2021)', 70000, 4, 'Conc ≥ 16 M/mL', true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (24, 'lab', 'URINE', 'Urine Routine', 15000, 4, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (25, 'usg', 'USG-ABD', 'USG Abdomen', 100000, 2, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (26, 'usg', 'USG-TVS', 'USG Pelvis (TVS)', 100000, 2, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (27, 'usg', 'USG-FOLL', 'Follicular Study (per scan)', 60000, 2, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (28, 'usg', 'USG-OBS', 'USG Obstetric (early pregnancy)', 120000, 2, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (29, 'usg', 'USG-MSK', 'USG Musculoskeletal', 120000, 2, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (30, 'xray', 'XR-KNEE', 'X-Ray Knee AP/Lat', 45000, 2, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (31, 'xray', 'XR-LSS', 'X-Ray LS Spine AP/Lat', 55000, 2, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (32, 'xray', 'XR-CHEST', 'X-Ray Chest PA', 35000, 2, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (33, 'xray', 'XR-HIP', 'X-Ray Pelvis with Both Hips', 50000, 2, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (34, 'xray', 'XR-SHLD', 'X-Ray Shoulder', 45000, 2, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (35, 'xray', 'HSG', 'Hysterosalpingography (HSG)', 350000, 2, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (36, 'ct', 'CT-KNEE', 'CT Knee', 450000, 6, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (37, 'ct', 'CT-SPINE', 'CT Lumbar Spine', 500000, 6, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (38, 'ct', 'CT-BRAIN', 'CT Brain (plain)', 300000, 6, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (39, 'mri', 'MRI-KNEE', 'MRI Knee', 650000, 6, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (40, 'mri', 'MRI-LSS', 'MRI LS Spine', 700000, 6, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (41, 'mri', 'MRI-SHLD', 'MRI Shoulder', 650000, 6, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (42, 'mri', 'MRI-PELV', 'MRI Pelvis', 750000, 6, NULL, true);
INSERT INTO public.investigation_catalog (id, category, code, name, price, tat_hours, ref_range, is_active) OVERRIDING SYSTEM VALUE VALUES (43, 'ecg', 'ECG', 'ECG (12-lead)', 30000, 2, NULL, true);


--
-- Data for Name: investigation_orders; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: ivf_cycle_events; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: ivf_cycles; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: medicine_batches; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (1, 1, 'B1001', '2028-01-22', 500, '2026-12-18 09:15:37.460113+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (2, 2, 'B1002', '2028-01-22', 500, '2026-12-18 09:15:37.461169+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (3, 3, 'B1003', '2028-01-22', 500, '2026-12-18 09:15:37.461679+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (4, 4, 'B1004', '2028-01-22', 500, '2026-12-18 09:15:37.462082+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (5, 5, 'B1005', '2028-01-22', 500, '2026-12-18 09:15:37.462657+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (6, 6, 'B1006', '2028-01-22', 500, '2026-12-18 09:15:37.463636+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (7, 7, 'B1007', '2028-01-22', 500, '2026-12-18 09:15:37.464273+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (8, 8, 'B1008', '2028-01-22', 500, '2026-12-18 09:15:37.464763+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (9, 9, 'B1009', '2028-01-22', 500, '2026-12-18 09:15:37.465108+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (10, 10, 'B1010', '2028-01-22', 500, '2026-12-18 09:15:37.465431+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (11, 11, 'B1011', '2028-01-22', 500, '2026-12-18 09:15:37.465782+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (12, 12, 'B1012', '2028-01-22', 500, '2026-12-18 09:15:37.466097+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (13, 13, 'B1013', '2028-01-22', 500, '2026-12-18 09:15:37.46641+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (14, 14, 'B1014', '2028-01-22', 500, '2026-12-18 09:15:37.466754+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (15, 15, 'B1015', '2028-01-22', 500, '2026-12-18 09:15:37.467086+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (16, 16, 'B1016', '2028-01-22', 500, '2026-12-18 09:15:37.467603+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (17, 17, 'B1017', '2028-01-22', 500, '2026-12-18 09:15:37.468075+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (18, 18, 'B1018', '2028-01-22', 500, '2026-12-18 09:15:37.468474+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (19, 19, 'B1019', '2028-01-22', 500, '2026-12-18 09:15:37.468878+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (20, 20, 'B1020', '2028-01-22', 500, '2026-12-18 09:15:37.469357+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (21, 21, 'B1021', '2028-01-22', 500, '2026-12-18 09:15:37.469733+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (22, 22, 'B1022', '2028-01-22', 500, '2026-12-18 09:15:37.470097+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (23, 23, 'B1023', '2028-01-22', 500, '2026-12-18 09:15:37.470419+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (24, 24, 'B1024', '2028-01-22', 500, '2026-12-18 09:15:37.470769+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (25, 25, 'B1025', '2028-01-22', 500, '2026-12-18 09:15:37.471092+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (26, 26, 'B1026', '2028-01-22', 500, '2026-12-18 09:15:37.471495+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (27, 27, 'B1027', '2028-01-22', 500, '2026-12-18 09:15:37.471892+05:30');


--
-- Data for Name: medicines; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (1, 'Paracetamol', 'Paracetamol', 'tab', '650 mg', 200, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (2, 'Aceclofenac + Paracetamol', 'Aceclofenac', 'tab', '100/325 mg', 600, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (3, 'Etoricoxib', 'Etoricoxib', 'tab', '90 mg', 1400, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (4, 'Pantoprazole', 'Pantoprazole', 'tab', '40 mg', 800, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (5, 'Calcium + Vit D3', 'Calcium carbonate', 'tab', '500 mg/250 IU', 700, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (6, 'Cholecalciferol', 'Vitamin D3', 'cap', '60000 IU', 3500, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (7, 'Amoxicillin + Clavulanate', 'Co-amoxiclav', 'tab', '625 mg', 2200, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (8, 'Cefuroxime', 'Cefuroxime', 'tab', '500 mg', 3000, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (9, 'Ceftriaxone', 'Ceftriaxone', 'inj', '1 g', 6500, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (10, 'Tramadol', 'Tramadol', 'cap', '50 mg', 900, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (11, 'Diclofenac Gel', 'Diclofenac', 'oint', '30 g', 9500, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (12, 'Thiocolchicoside', 'Thiocolchicoside', 'cap', '4 mg', 1200, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (13, 'Enoxaparin', 'Enoxaparin', 'inj', '40 mg', 42000, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (14, 'Ondansetron', 'Ondansetron', 'inj', '4 mg', 1800, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (15, 'Folic Acid', 'Folic acid', 'tab', '5 mg', 200, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (16, 'Progesterone (micronised)', 'Progesterone', 'cap', '200 mg', 3800, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (17, 'Letrozole', 'Letrozole', 'tab', '2.5 mg', 1500, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (18, 'Recombinant FSH', 'Follitropin', 'inj', '75 IU', 145000, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (19, 'hMG', 'Menotropin', 'inj', '75 IU', 85000, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (20, 'Cetrorelix', 'Cetrorelix', 'inj', '0.25 mg', 190000, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (21, 'hCG Trigger', 'Choriogonadotropin', 'inj', '5000 IU', 65000, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (22, 'Estradiol Valerate', 'Estradiol', 'tab', '2 mg', 900, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (23, 'Paracetamol Syrup', 'Paracetamol', 'syp', '250 mg/5 ml', 4500, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (24, 'Amoxicillin Syrup', 'Amoxicillin', 'syp', '125 mg/5 ml', 6000, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (25, 'ORS', 'Oral rehydration salts', 'sachet', '21 g', 2000, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (26, 'Salbutamol Respules', 'Salbutamol', 'neb', '2.5 mg', 1200, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (27, 'Cetirizine Syrup', 'Cetirizine', 'syp', '5 mg/5 ml', 4000, 12, 500, 20, true);


--
-- Data for Name: notification_log_202611; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: notification_log_202612; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: notification_log_202701; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: notification_log_202702; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: notification_log_202703; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: otp_codes; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: patients; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: payments; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: prescription_items; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: prescriptions; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: procedure_catalog; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.procedure_catalog (id, dept_id, name, package_price, package_days, includes, is_active) OVERRIDING SYSTEM VALUE VALUES (1, 1, 'Total Knee Replacement (unilateral)', 18500000, 5, 'Implant, OT, 5 bed-days, physio', true);
INSERT INTO public.procedure_catalog (id, dept_id, name, package_price, package_days, includes, is_active) OVERRIDING SYSTEM VALUE VALUES (2, 1, 'Total Hip Replacement', 21000000, 5, 'Implant, OT, 5 bed-days', true);
INSERT INTO public.procedure_catalog (id, dept_id, name, package_price, package_days, includes, is_active) OVERRIDING SYSTEM VALUE VALUES (3, 1, 'ACL Reconstruction (arthroscopic)', 9500000, 2, 'Graft fixation, OT, 2 bed-days', true);
INSERT INTO public.procedure_catalog (id, dept_id, name, package_price, package_days, includes, is_active) OVERRIDING SYSTEM VALUE VALUES (4, 1, 'Fracture Fixation – ORIF', 6500000, 3, 'Plate/screws, OT, 3 bed-days', true);
INSERT INTO public.procedure_catalog (id, dept_id, name, package_price, package_days, includes, is_active) OVERRIDING SYSTEM VALUE VALUES (5, 1, 'Knee Arthroscopy (diagnostic)', 4000000, 1, NULL, true);
INSERT INTO public.procedure_catalog (id, dept_id, name, package_price, package_days, includes, is_active) OVERRIDING SYSTEM VALUE VALUES (6, 1, 'Lumbar Discectomy', 12000000, 4, NULL, true);
INSERT INTO public.procedure_catalog (id, dept_id, name, package_price, package_days, includes, is_active) OVERRIDING SYSTEM VALUE VALUES (7, 1, 'Closed Reduction & POP', 800000, 0, NULL, true);
INSERT INTO public.procedure_catalog (id, dept_id, name, package_price, package_days, includes, is_active) OVERRIDING SYSTEM VALUE VALUES (8, 2, 'IVF / ICSI Cycle (OPU + Culture + ET)', 16500000, 1, 'Retrieval, ICSI, culture to D5, transfer', true);
INSERT INTO public.procedure_catalog (id, dept_id, name, package_price, package_days, includes, is_active) OVERRIDING SYSTEM VALUE VALUES (9, 2, 'Frozen Embryo Transfer (FET)', 4500000, 0, NULL, true);
INSERT INTO public.procedure_catalog (id, dept_id, name, package_price, package_days, includes, is_active) OVERRIDING SYSTEM VALUE VALUES (10, 2, 'IUI', 800000, 0, NULL, true);
INSERT INTO public.procedure_catalog (id, dept_id, name, package_price, package_days, includes, is_active) OVERRIDING SYSTEM VALUE VALUES (11, 2, 'Diagnostic Hysteroscopy', 2500000, 1, NULL, true);
INSERT INTO public.procedure_catalog (id, dept_id, name, package_price, package_days, includes, is_active) OVERRIDING SYSTEM VALUE VALUES (12, 2, 'Diagnostic Laparoscopy', 4500000, 1, NULL, true);
INSERT INTO public.procedure_catalog (id, dept_id, name, package_price, package_days, includes, is_active) OVERRIDING SYSTEM VALUE VALUES (13, 2, 'Embryo Freezing (vitrification, 1 yr storage)', 2500000, 0, NULL, true);
INSERT INTO public.procedure_catalog (id, dept_id, name, package_price, package_days, includes, is_active) OVERRIDING SYSTEM VALUE VALUES (14, 3, 'Paediatric Admission Package (3 days)', 1500000, 3, 'Bed, nursing, consultant visits', true);
INSERT INTO public.procedure_catalog (id, dept_id, name, package_price, package_days, includes, is_active) OVERRIDING SYSTEM VALUE VALUES (15, 3, 'Nebulisation & Observation (day care)', 250000, 0, NULL, true);


--
-- Data for Name: procedures; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: reminder_deliveries; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: reminders; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: staff; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (1, 'admin', NULL, 'Hospital Admin', '9000000001', 'admin@shivashankara.in', '$2b$10$JmaG3LhdUGRCC7ZO7hFXH.gMTqGPz9YCV2FWaUsELjuw0jMNZaqG6', NULL, NULL, 'Administrator', NULL, NULL, true, '2026-12-18 09:15:37.437715+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (2, 'doctor', 1, 'Dr. Shivashankar Rao', '9000000010', 'ortho1@shivashankara.in', '$2b$10$JmaG3LhdUGRCC7ZO7hFXH.gMTqGPz9YCV2FWaUsELjuw0jMNZaqG6', 'KMC-45120', 'MS (Ortho), FIJR', 'Chief Orthopaedic Surgeon', NULL, NULL, true, '2026-12-18 09:15:37.438564+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (3, 'doctor', 1, 'Dr. Kiran Kumar', '9000000011', 'ortho2@shivashankara.in', '$2b$10$JmaG3LhdUGRCC7ZO7hFXH.gMTqGPz9YCV2FWaUsELjuw0jMNZaqG6', 'APMC-77881', 'DNB (Ortho)', 'Consultant – Arthroscopy & Sports', NULL, NULL, true, '2026-12-18 09:15:37.439323+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (4, 'doctor', 2, 'Dr. Lakshmi Priya', '9000000020', 'ivf1@shivashankara.in', '$2b$10$JmaG3LhdUGRCC7ZO7hFXH.gMTqGPz9YCV2FWaUsELjuw0jMNZaqG6', 'APMC-66210', 'MS (OBG), FRM', 'Chief Fertility Specialist', NULL, NULL, true, '2026-12-18 09:15:37.439789+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (5, 'doctor', 2, 'Dr. Swathi Reddy', '9000000021', 'ivf2@shivashankara.in', '$2b$10$JmaG3LhdUGRCC7ZO7hFXH.gMTqGPz9YCV2FWaUsELjuw0jMNZaqG6', 'TSMC-33201', 'DGO, DNB, Fellowship IVF', 'Consultant – Reproductive Medicine', NULL, NULL, true, '2026-12-18 09:15:37.44035+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (6, 'doctor', 3, 'Dr. Ravi Teja', '9000000030', 'paed1@shivashankara.in', '$2b$10$JmaG3LhdUGRCC7ZO7hFXH.gMTqGPz9YCV2FWaUsELjuw0jMNZaqG6', 'APMC-55102', 'MD (Paed)', 'Consultant Paediatrician', NULL, NULL, true, '2026-12-18 09:15:37.44089+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (7, 'receptionist', NULL, 'Anitha (Front Desk)', '9000000040', 'reception@shivashankara.in', '$2b$10$JmaG3LhdUGRCC7ZO7hFXH.gMTqGPz9YCV2FWaUsELjuw0jMNZaqG6', NULL, NULL, 'Front Office', NULL, NULL, true, '2026-12-18 09:15:37.441279+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (8, 'receptionist', NULL, 'Suresh (Front Desk)', '9000000041', 'reception2@shivashankara.in', '$2b$10$JmaG3LhdUGRCC7ZO7hFXH.gMTqGPz9YCV2FWaUsELjuw0jMNZaqG6', NULL, NULL, 'Front Office', NULL, NULL, true, '2026-12-18 09:15:37.441549+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (9, 'nurse', 1, 'Sr. Mary (Ortho Ward)', '9000000050', 'nurse.ortho@shivashankara.in', '$2b$10$JmaG3LhdUGRCC7ZO7hFXH.gMTqGPz9YCV2FWaUsELjuw0jMNZaqG6', NULL, 'BSc Nursing', 'Ward In-charge', NULL, NULL, true, '2026-12-18 09:15:37.44185+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (10, 'nurse', 2, 'Sr. Padma (IVF)', '9000000051', 'nurse.ivf@shivashankara.in', '$2b$10$JmaG3LhdUGRCC7ZO7hFXH.gMTqGPz9YCV2FWaUsELjuw0jMNZaqG6', NULL, 'GNM', 'IVF Coordinator', NULL, NULL, true, '2026-12-18 09:15:37.442144+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (11, 'nurse', 3, 'Sr. Kavya (Paeds)', '9000000052', 'nurse.paed@shivashankara.in', '$2b$10$JmaG3LhdUGRCC7ZO7hFXH.gMTqGPz9YCV2FWaUsELjuw0jMNZaqG6', NULL, 'BSc Nursing', 'Staff Nurse', NULL, NULL, true, '2026-12-18 09:15:37.442355+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (12, 'lab_tech', NULL, 'Ramesh (Lab)', '9000000060', 'lab@shivashankara.in', '$2b$10$JmaG3LhdUGRCC7ZO7hFXH.gMTqGPz9YCV2FWaUsELjuw0jMNZaqG6', NULL, 'DMLT', 'Lab Technician', NULL, NULL, true, '2026-12-18 09:15:37.442539+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (13, 'lab_tech', 2, 'Divya (Embryology)', '9000000061', 'embryo@shivashankara.in', '$2b$10$JmaG3LhdUGRCC7ZO7hFXH.gMTqGPz9YCV2FWaUsELjuw0jMNZaqG6', NULL, 'MSc Clinical Embryology', 'Embryologist', NULL, NULL, true, '2026-12-18 09:15:37.44281+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (14, 'radiology_tech', NULL, 'Venkat (Radiology)', '9000000070', 'radiology@shivashankara.in', '$2b$10$JmaG3LhdUGRCC7ZO7hFXH.gMTqGPz9YCV2FWaUsELjuw0jMNZaqG6', NULL, 'BSc MIT', 'Radiographer', NULL, NULL, true, '2026-12-18 09:15:37.444008+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (15, 'pharmacist', NULL, 'Prasad (Pharmacy)', '9000000080', 'pharmacy@shivashankara.in', '$2b$10$JmaG3LhdUGRCC7ZO7hFXH.gMTqGPz9YCV2FWaUsELjuw0jMNZaqG6', NULL, 'B.Pharm', 'Pharmacist', NULL, NULL, true, '2026-12-18 09:15:37.444495+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (16, 'billing', NULL, 'Neelima (Accounts)', '9000000090', 'billing@shivashankara.in', '$2b$10$JmaG3LhdUGRCC7ZO7hFXH.gMTqGPz9YCV2FWaUsELjuw0jMNZaqG6', NULL, 'B.Com', 'Billing Executive', NULL, NULL, true, '2026-12-18 09:15:37.444765+05:30');


--
-- Data for Name: token_counters; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: wards; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.wards (id, name, ward_type, dept_id, daily_rate) OVERRIDING SYSTEM VALUE VALUES (1, 'Ortho General Ward', 'general', 1, 120000);
INSERT INTO public.wards (id, name, ward_type, dept_id, daily_rate) OVERRIDING SYSTEM VALUE VALUES (2, 'IVF & Women''s Ward', 'general', 2, 150000);
INSERT INTO public.wards (id, name, ward_type, dept_id, daily_rate) OVERRIDING SYSTEM VALUE VALUES (3, 'Paediatric Ward', 'general', 3, 100000);
INSERT INTO public.wards (id, name, ward_type, dept_id, daily_rate) OVERRIDING SYSTEM VALUE VALUES (4, 'Semi-Private', 'semi', NULL, 250000);
INSERT INTO public.wards (id, name, ward_type, dept_id, daily_rate) OVERRIDING SYSTEM VALUE VALUES (5, 'Private Suite', 'private', NULL, 450000);
INSERT INTO public.wards (id, name, ward_type, dept_id, daily_rate) OVERRIDING SYSTEM VALUE VALUES (6, 'ICU', 'icu', NULL, 800000);
INSERT INTO public.wards (id, name, ward_type, dept_id, daily_rate) OVERRIDING SYSTEM VALUE VALUES (7, 'Emergency', 'er', NULL, 150000);


--
-- Name: appointments_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.appointments_id_seq', 1, false);


--
-- Name: audit_log_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.audit_log_id_seq', 1, false);


--
-- Name: bed_movements_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.bed_movements_id_seq', 1, false);


--
-- Name: beds_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.beds_id_seq', 100, true);


--
-- Name: bill_items_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.bill_items_id_seq', 1, false);


--
-- Name: bill_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.bill_seq', 1, false);


--
-- Name: bills_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.bills_id_seq', 1, false);


--
-- Name: clinical_notes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.clinical_notes_id_seq', 1, false);


--
-- Name: couples_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.couples_id_seq', 1, false);


--
-- Name: departments_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.departments_id_seq', 3, true);


--
-- Name: embryos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.embryos_id_seq', 1, false);


--
-- Name: encounter_events_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.encounter_events_id_seq', 1, false);


--
-- Name: encounters_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.encounters_id_seq', 1, false);


--
-- Name: investigation_catalog_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.investigation_catalog_id_seq', 43, true);


--
-- Name: investigation_orders_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.investigation_orders_id_seq', 1, false);


--
-- Name: ivf_cycle_events_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.ivf_cycle_events_id_seq', 1, false);


--
-- Name: ivf_cycles_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.ivf_cycles_id_seq', 1, false);


--
-- Name: medicine_batches_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.medicine_batches_id_seq', 27, true);


--
-- Name: medicines_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.medicines_id_seq', 27, true);


--
-- Name: notification_log_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.notification_log_id_seq', 1, false);


--
-- Name: patients_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.patients_id_seq', 1, false);


--
-- Name: payments_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.payments_id_seq', 1, false);


--
-- Name: prescription_items_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.prescription_items_id_seq', 1, false);


--
-- Name: prescriptions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.prescriptions_id_seq', 1, false);


--
-- Name: procedure_catalog_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.procedure_catalog_id_seq', 15, true);


--
-- Name: procedures_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.procedures_id_seq', 1, false);


--
-- Name: reminder_deliveries_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.reminder_deliveries_id_seq', 1, false);


--
-- Name: reminders_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.reminders_id_seq', 1, false);


--
-- Name: staff_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.staff_id_seq', 16, true);


--
-- Name: uhid_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.uhid_seq', 1, false);


--
-- Name: wards_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.wards_id_seq', 7, true);


--
-- Name: admissions admissions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admissions
    ADD CONSTRAINT admissions_pkey PRIMARY KEY (encounter_id);


--
-- Name: appointments appointments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.appointments
    ADD CONSTRAINT appointments_pkey PRIMARY KEY (id);


--
-- Name: audit_log audit_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_log
    ADD CONSTRAINT audit_log_pkey PRIMARY KEY (id, at);


--
-- Name: audit_log_202611 audit_log_202611_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_log_202611
    ADD CONSTRAINT audit_log_202611_pkey PRIMARY KEY (id, at);


--
-- Name: audit_log_202612 audit_log_202612_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_log_202612
    ADD CONSTRAINT audit_log_202612_pkey PRIMARY KEY (id, at);


--
-- Name: audit_log_202701 audit_log_202701_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_log_202701
    ADD CONSTRAINT audit_log_202701_pkey PRIMARY KEY (id, at);


--
-- Name: audit_log_202702 audit_log_202702_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_log_202702
    ADD CONSTRAINT audit_log_202702_pkey PRIMARY KEY (id, at);


--
-- Name: audit_log_202703 audit_log_202703_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_log_202703
    ADD CONSTRAINT audit_log_202703_pkey PRIMARY KEY (id, at);


--
-- Name: bed_movements bed_movements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bed_movements
    ADD CONSTRAINT bed_movements_pkey PRIMARY KEY (id);


--
-- Name: beds beds_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.beds
    ADD CONSTRAINT beds_pkey PRIMARY KEY (id);


--
-- Name: beds beds_ward_id_bed_no_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.beds
    ADD CONSTRAINT beds_ward_id_bed_no_key UNIQUE (ward_id, bed_no);


--
-- Name: bill_items bill_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bill_items
    ADD CONSTRAINT bill_items_pkey PRIMARY KEY (id);


--
-- Name: bills bills_bill_no_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bills
    ADD CONSTRAINT bills_bill_no_key UNIQUE (bill_no);


--
-- Name: bills bills_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bills
    ADD CONSTRAINT bills_pkey PRIMARY KEY (id);


--
-- Name: clinical_notes clinical_notes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clinical_notes
    ADD CONSTRAINT clinical_notes_pkey PRIMARY KEY (id, created_at);


--
-- Name: clinical_notes_202611 clinical_notes_202611_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clinical_notes_202611
    ADD CONSTRAINT clinical_notes_202611_pkey PRIMARY KEY (id, created_at);


--
-- Name: clinical_notes_202612 clinical_notes_202612_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clinical_notes_202612
    ADD CONSTRAINT clinical_notes_202612_pkey PRIMARY KEY (id, created_at);


--
-- Name: clinical_notes_202701 clinical_notes_202701_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clinical_notes_202701
    ADD CONSTRAINT clinical_notes_202701_pkey PRIMARY KEY (id, created_at);


--
-- Name: clinical_notes_202702 clinical_notes_202702_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clinical_notes_202702
    ADD CONSTRAINT clinical_notes_202702_pkey PRIMARY KEY (id, created_at);


--
-- Name: clinical_notes_202703 clinical_notes_202703_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clinical_notes_202703
    ADD CONSTRAINT clinical_notes_202703_pkey PRIMARY KEY (id, created_at);


--
-- Name: couples couples_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.couples
    ADD CONSTRAINT couples_pkey PRIMARY KEY (id);


--
-- Name: departments departments_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.departments
    ADD CONSTRAINT departments_code_key UNIQUE (code);


--
-- Name: departments departments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.departments
    ADD CONSTRAINT departments_pkey PRIMARY KEY (id);


--
-- Name: embryos embryos_cycle_id_embryo_no_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.embryos
    ADD CONSTRAINT embryos_cycle_id_embryo_no_key UNIQUE (cycle_id, embryo_no);


--
-- Name: embryos embryos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.embryos
    ADD CONSTRAINT embryos_pkey PRIMARY KEY (id);


--
-- Name: encounter_events encounter_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounter_events
    ADD CONSTRAINT encounter_events_pkey PRIMARY KEY (id, at);


--
-- Name: encounter_events_202611 encounter_events_202611_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounter_events_202611
    ADD CONSTRAINT encounter_events_202611_pkey PRIMARY KEY (id, at);


--
-- Name: encounter_events_202612 encounter_events_202612_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounter_events_202612
    ADD CONSTRAINT encounter_events_202612_pkey PRIMARY KEY (id, at);


--
-- Name: encounter_events_202701 encounter_events_202701_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounter_events_202701
    ADD CONSTRAINT encounter_events_202701_pkey PRIMARY KEY (id, at);


--
-- Name: encounter_events_202702 encounter_events_202702_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounter_events_202702
    ADD CONSTRAINT encounter_events_202702_pkey PRIMARY KEY (id, at);


--
-- Name: encounter_events_202703 encounter_events_202703_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounter_events_202703
    ADD CONSTRAINT encounter_events_202703_pkey PRIMARY KEY (id, at);


--
-- Name: encounters encounters_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounters
    ADD CONSTRAINT encounters_pkey PRIMARY KEY (id);


--
-- Name: investigation_catalog investigation_catalog_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investigation_catalog
    ADD CONSTRAINT investigation_catalog_code_key UNIQUE (code);


--
-- Name: investigation_catalog investigation_catalog_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investigation_catalog
    ADD CONSTRAINT investigation_catalog_pkey PRIMARY KEY (id);


--
-- Name: investigation_orders investigation_orders_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investigation_orders
    ADD CONSTRAINT investigation_orders_pkey PRIMARY KEY (id);


--
-- Name: ivf_cycle_events ivf_cycle_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ivf_cycle_events
    ADD CONSTRAINT ivf_cycle_events_pkey PRIMARY KEY (id);


--
-- Name: ivf_cycles ivf_cycles_couple_id_cycle_no_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ivf_cycles
    ADD CONSTRAINT ivf_cycles_couple_id_cycle_no_key UNIQUE (couple_id, cycle_no);


--
-- Name: ivf_cycles ivf_cycles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ivf_cycles
    ADD CONSTRAINT ivf_cycles_pkey PRIMARY KEY (id);


--
-- Name: medicine_batches medicine_batches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.medicine_batches
    ADD CONSTRAINT medicine_batches_pkey PRIMARY KEY (id);


--
-- Name: medicines medicines_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.medicines
    ADD CONSTRAINT medicines_pkey PRIMARY KEY (id);


--
-- Name: notification_log notification_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_log
    ADD CONSTRAINT notification_log_pkey PRIMARY KEY (id, at);


--
-- Name: notification_log_202611 notification_log_202611_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_log_202611
    ADD CONSTRAINT notification_log_202611_pkey PRIMARY KEY (id, at);


--
-- Name: notification_log_202612 notification_log_202612_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_log_202612
    ADD CONSTRAINT notification_log_202612_pkey PRIMARY KEY (id, at);


--
-- Name: notification_log_202701 notification_log_202701_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_log_202701
    ADD CONSTRAINT notification_log_202701_pkey PRIMARY KEY (id, at);


--
-- Name: notification_log_202702 notification_log_202702_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_log_202702
    ADD CONSTRAINT notification_log_202702_pkey PRIMARY KEY (id, at);


--
-- Name: notification_log_202703 notification_log_202703_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_log_202703
    ADD CONSTRAINT notification_log_202703_pkey PRIMARY KEY (id, at);


--
-- Name: otp_codes otp_codes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.otp_codes
    ADD CONSTRAINT otp_codes_pkey PRIMARY KEY (phone);


--
-- Name: patients patients_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.patients
    ADD CONSTRAINT patients_pkey PRIMARY KEY (id);


--
-- Name: patients patients_uhid_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.patients
    ADD CONSTRAINT patients_uhid_key UNIQUE (uhid);


--
-- Name: payments payments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_pkey PRIMARY KEY (id);


--
-- Name: prescription_items prescription_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prescription_items
    ADD CONSTRAINT prescription_items_pkey PRIMARY KEY (id);


--
-- Name: prescriptions prescriptions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prescriptions
    ADD CONSTRAINT prescriptions_pkey PRIMARY KEY (id);


--
-- Name: procedure_catalog procedure_catalog_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.procedure_catalog
    ADD CONSTRAINT procedure_catalog_pkey PRIMARY KEY (id);


--
-- Name: procedures procedures_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.procedures
    ADD CONSTRAINT procedures_pkey PRIMARY KEY (id);


--
-- Name: reminder_deliveries reminder_deliveries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reminder_deliveries
    ADD CONSTRAINT reminder_deliveries_pkey PRIMARY KEY (id);


--
-- Name: reminders reminders_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reminders
    ADD CONSTRAINT reminders_pkey PRIMARY KEY (id);


--
-- Name: staff staff_email_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.staff
    ADD CONSTRAINT staff_email_key UNIQUE (email);


--
-- Name: staff staff_phone_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.staff
    ADD CONSTRAINT staff_phone_key UNIQUE (phone);


--
-- Name: staff staff_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.staff
    ADD CONSTRAINT staff_pkey PRIMARY KEY (id);


--
-- Name: token_counters token_counters_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.token_counters
    ADD CONSTRAINT token_counters_pkey PRIMARY KEY (doctor_id, day);


--
-- Name: wards wards_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wards
    ADD CONSTRAINT wards_pkey PRIMARY KEY (id);


--
-- Name: appt_date_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX appt_date_idx ON public.appointments USING btree (appt_date, dept_id);


--
-- Name: batch_fefo_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX batch_fefo_idx ON public.medicine_batches USING btree (medicine_id, expiry) WHERE (qty > 0);


--
-- Name: bedmov_enc_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX bedmov_enc_idx ON public.bed_movements USING btree (encounter_id);


--
-- Name: billitems_bill_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX billitems_bill_idx ON public.bill_items USING btree (bill_id);


--
-- Name: bills_due_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX bills_due_idx ON public.bills USING btree (created_at) WHERE ((status <> 'cancelled'::public.bill_status) AND (paid < net));


--
-- Name: bills_enc_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX bills_enc_idx ON public.bills USING btree (encounter_id);


--
-- Name: bills_patient_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX bills_patient_idx ON public.bills USING btree (patient_id, created_at DESC);


--
-- Name: clinical_notes_encounter_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX clinical_notes_encounter_id_idx ON ONLY public.clinical_notes USING btree (encounter_id);


--
-- Name: clinical_notes_202611_encounter_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX clinical_notes_202611_encounter_id_idx ON public.clinical_notes_202611 USING btree (encounter_id);


--
-- Name: clinical_notes_patient_id_created_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX clinical_notes_patient_id_created_at_idx ON ONLY public.clinical_notes USING btree (patient_id, created_at DESC);


--
-- Name: clinical_notes_202611_patient_id_created_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX clinical_notes_202611_patient_id_created_at_idx ON public.clinical_notes_202611 USING btree (patient_id, created_at DESC);


--
-- Name: clinical_notes_202612_encounter_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX clinical_notes_202612_encounter_id_idx ON public.clinical_notes_202612 USING btree (encounter_id);


--
-- Name: clinical_notes_202612_patient_id_created_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX clinical_notes_202612_patient_id_created_at_idx ON public.clinical_notes_202612 USING btree (patient_id, created_at DESC);


--
-- Name: clinical_notes_202701_encounter_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX clinical_notes_202701_encounter_id_idx ON public.clinical_notes_202701 USING btree (encounter_id);


--
-- Name: clinical_notes_202701_patient_id_created_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX clinical_notes_202701_patient_id_created_at_idx ON public.clinical_notes_202701 USING btree (patient_id, created_at DESC);


--
-- Name: clinical_notes_202702_encounter_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX clinical_notes_202702_encounter_id_idx ON public.clinical_notes_202702 USING btree (encounter_id);


--
-- Name: clinical_notes_202702_patient_id_created_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX clinical_notes_202702_patient_id_created_at_idx ON public.clinical_notes_202702 USING btree (patient_id, created_at DESC);


--
-- Name: clinical_notes_202703_encounter_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX clinical_notes_202703_encounter_id_idx ON public.clinical_notes_202703 USING btree (encounter_id);


--
-- Name: clinical_notes_202703_patient_id_created_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX clinical_notes_202703_patient_id_created_at_idx ON public.clinical_notes_202703 USING btree (patient_id, created_at DESC);


--
-- Name: couples_f_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX couples_f_idx ON public.couples USING btree (female_patient_id);


--
-- Name: couples_m_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX couples_m_idx ON public.couples USING btree (male_patient_id);


--
-- Name: embryo_frozen_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX embryo_frozen_idx ON public.embryos USING btree (tank) WHERE (status = 'frozen'::public.embryo_status);


--
-- Name: enc_active_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX enc_active_idx ON public.encounters USING btree (dept_id, stage) WHERE (closed_at IS NULL);


--
-- Name: enc_date_brin; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX enc_date_brin ON public.encounters USING brin (opened_at);


--
-- Name: enc_patient_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX enc_patient_idx ON public.encounters USING btree (patient_id, opened_at DESC);


--
-- Name: enc_queue_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX enc_queue_idx ON public.encounters USING btree (doctor_id, visit_date, queued_at) WHERE (stage = ANY (ARRAY['waiting'::public.encounter_stage, 'in_consult'::public.encounter_stage, 'revisit_waiting'::public.encounter_stage, 'in_revisit'::public.encounter_stage]));


--
-- Name: encounter_events_encounter_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX encounter_events_encounter_id_idx ON ONLY public.encounter_events USING btree (encounter_id);


--
-- Name: encounter_events_202611_encounter_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX encounter_events_202611_encounter_id_idx ON public.encounter_events_202611 USING btree (encounter_id);


--
-- Name: encounter_events_202612_encounter_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX encounter_events_202612_encounter_id_idx ON public.encounter_events_202612 USING btree (encounter_id);


--
-- Name: encounter_events_202701_encounter_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX encounter_events_202701_encounter_id_idx ON public.encounter_events_202701 USING btree (encounter_id);


--
-- Name: encounter_events_202702_encounter_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX encounter_events_202702_encounter_id_idx ON public.encounter_events_202702 USING btree (encounter_id);


--
-- Name: encounter_events_202703_encounter_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX encounter_events_202703_encounter_id_idx ON public.encounter_events_202703 USING btree (encounter_id);


--
-- Name: inv_enc_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX inv_enc_idx ON public.investigation_orders USING btree (encounter_id);


--
-- Name: inv_patient_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX inv_patient_idx ON public.investigation_orders USING btree (patient_id, ordered_at DESC);


--
-- Name: inv_worklist_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX inv_worklist_idx ON public.investigation_orders USING btree (category, status, ordered_at) WHERE (status <> ALL (ARRAY['reported'::public.inv_status, 'cancelled'::public.inv_status]));


--
-- Name: ivfe_cycle_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ivfe_cycle_idx ON public.ivf_cycle_events USING btree (cycle_id, event_date);


--
-- Name: med_name_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX med_name_idx ON public.medicines USING btree (lower((name)::text) varchar_pattern_ops);


--
-- Name: patients_name_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX patients_name_idx ON public.patients USING btree (lower((full_name)::text) varchar_pattern_ops);


--
-- Name: patients_phone_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX patients_phone_idx ON public.patients USING btree (phone);


--
-- Name: pay_bill_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX pay_bill_idx ON public.payments USING btree (bill_id);


--
-- Name: pay_day_brin; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX pay_day_brin ON public.payments USING brin (at);


--
-- Name: proc_enc_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX proc_enc_idx ON public.procedures USING btree (encounter_id);


--
-- Name: proc_sched_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX proc_sched_idx ON public.procedures USING btree (scheduled_at) WHERE (status = ANY (ARRAY['planned'::public.procedure_status, 'pre_op'::public.procedure_status]));


--
-- Name: rem_due_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX rem_due_idx ON public.reminders USING btree (next_fire_at) WHERE ((NOT is_paused) AND (next_fire_at IS NOT NULL));


--
-- Name: remd_snooze_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX remd_snooze_idx ON public.reminder_deliveries USING btree (snooze_until) WHERE (status = 'snoozed'::public.delivery_status);


--
-- Name: remd_staff_open_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX remd_staff_open_idx ON public.reminder_deliveries USING btree (staff_id) WHERE (status = ANY (ARRAY['pending'::public.delivery_status, 'delivered'::public.delivery_status, 'snoozed'::public.delivery_status]));


--
-- Name: rx_patient_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX rx_patient_idx ON public.prescriptions USING btree (patient_id, created_at DESC);


--
-- Name: rx_pending_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX rx_pending_idx ON public.prescriptions USING btree (created_at) WHERE (NOT dispensed);


--
-- Name: rxi_rx_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX rxi_rx_idx ON public.prescription_items USING btree (prescription_id);


--
-- Name: staff_role_dept_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX staff_role_dept_idx ON public.staff USING btree (role, dept_id) WHERE is_active;


--
-- Name: audit_log_202611_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.audit_log_pkey ATTACH PARTITION public.audit_log_202611_pkey;


--
-- Name: audit_log_202612_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.audit_log_pkey ATTACH PARTITION public.audit_log_202612_pkey;


--
-- Name: audit_log_202701_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.audit_log_pkey ATTACH PARTITION public.audit_log_202701_pkey;


--
-- Name: audit_log_202702_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.audit_log_pkey ATTACH PARTITION public.audit_log_202702_pkey;


--
-- Name: audit_log_202703_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.audit_log_pkey ATTACH PARTITION public.audit_log_202703_pkey;


--
-- Name: clinical_notes_202611_encounter_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.clinical_notes_encounter_id_idx ATTACH PARTITION public.clinical_notes_202611_encounter_id_idx;


--
-- Name: clinical_notes_202611_patient_id_created_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.clinical_notes_patient_id_created_at_idx ATTACH PARTITION public.clinical_notes_202611_patient_id_created_at_idx;


--
-- Name: clinical_notes_202611_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.clinical_notes_pkey ATTACH PARTITION public.clinical_notes_202611_pkey;


--
-- Name: clinical_notes_202612_encounter_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.clinical_notes_encounter_id_idx ATTACH PARTITION public.clinical_notes_202612_encounter_id_idx;


--
-- Name: clinical_notes_202612_patient_id_created_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.clinical_notes_patient_id_created_at_idx ATTACH PARTITION public.clinical_notes_202612_patient_id_created_at_idx;


--
-- Name: clinical_notes_202612_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.clinical_notes_pkey ATTACH PARTITION public.clinical_notes_202612_pkey;


--
-- Name: clinical_notes_202701_encounter_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.clinical_notes_encounter_id_idx ATTACH PARTITION public.clinical_notes_202701_encounter_id_idx;


--
-- Name: clinical_notes_202701_patient_id_created_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.clinical_notes_patient_id_created_at_idx ATTACH PARTITION public.clinical_notes_202701_patient_id_created_at_idx;


--
-- Name: clinical_notes_202701_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.clinical_notes_pkey ATTACH PARTITION public.clinical_notes_202701_pkey;


--
-- Name: clinical_notes_202702_encounter_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.clinical_notes_encounter_id_idx ATTACH PARTITION public.clinical_notes_202702_encounter_id_idx;


--
-- Name: clinical_notes_202702_patient_id_created_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.clinical_notes_patient_id_created_at_idx ATTACH PARTITION public.clinical_notes_202702_patient_id_created_at_idx;


--
-- Name: clinical_notes_202702_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.clinical_notes_pkey ATTACH PARTITION public.clinical_notes_202702_pkey;


--
-- Name: clinical_notes_202703_encounter_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.clinical_notes_encounter_id_idx ATTACH PARTITION public.clinical_notes_202703_encounter_id_idx;


--
-- Name: clinical_notes_202703_patient_id_created_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.clinical_notes_patient_id_created_at_idx ATTACH PARTITION public.clinical_notes_202703_patient_id_created_at_idx;


--
-- Name: clinical_notes_202703_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.clinical_notes_pkey ATTACH PARTITION public.clinical_notes_202703_pkey;


--
-- Name: encounter_events_202611_encounter_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.encounter_events_encounter_id_idx ATTACH PARTITION public.encounter_events_202611_encounter_id_idx;


--
-- Name: encounter_events_202611_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.encounter_events_pkey ATTACH PARTITION public.encounter_events_202611_pkey;


--
-- Name: encounter_events_202612_encounter_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.encounter_events_encounter_id_idx ATTACH PARTITION public.encounter_events_202612_encounter_id_idx;


--
-- Name: encounter_events_202612_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.encounter_events_pkey ATTACH PARTITION public.encounter_events_202612_pkey;


--
-- Name: encounter_events_202701_encounter_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.encounter_events_encounter_id_idx ATTACH PARTITION public.encounter_events_202701_encounter_id_idx;


--
-- Name: encounter_events_202701_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.encounter_events_pkey ATTACH PARTITION public.encounter_events_202701_pkey;


--
-- Name: encounter_events_202702_encounter_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.encounter_events_encounter_id_idx ATTACH PARTITION public.encounter_events_202702_encounter_id_idx;


--
-- Name: encounter_events_202702_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.encounter_events_pkey ATTACH PARTITION public.encounter_events_202702_pkey;


--
-- Name: encounter_events_202703_encounter_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.encounter_events_encounter_id_idx ATTACH PARTITION public.encounter_events_202703_encounter_id_idx;


--
-- Name: encounter_events_202703_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.encounter_events_pkey ATTACH PARTITION public.encounter_events_202703_pkey;


--
-- Name: notification_log_202611_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.notification_log_pkey ATTACH PARTITION public.notification_log_202611_pkey;


--
-- Name: notification_log_202612_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.notification_log_pkey ATTACH PARTITION public.notification_log_202612_pkey;


--
-- Name: notification_log_202701_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.notification_log_pkey ATTACH PARTITION public.notification_log_202701_pkey;


--
-- Name: notification_log_202702_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.notification_log_pkey ATTACH PARTITION public.notification_log_202702_pkey;


--
-- Name: notification_log_202703_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.notification_log_pkey ATTACH PARTITION public.notification_log_202703_pkey;


--
-- Name: bill_items bill_items_totals; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER bill_items_totals AFTER INSERT OR DELETE OR UPDATE ON public.bill_items FOR EACH ROW EXECUTE FUNCTION public.trg_bill_totals();


--
-- Name: payments payments_totals; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER payments_totals AFTER INSERT OR DELETE OR UPDATE ON public.payments FOR EACH ROW EXECUTE FUNCTION public.trg_bill_totals();


--
-- Name: admissions admissions_bed_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admissions
    ADD CONSTRAINT admissions_bed_id_fkey FOREIGN KEY (bed_id) REFERENCES public.beds(id);


--
-- Name: admissions admissions_encounter_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admissions
    ADD CONSTRAINT admissions_encounter_id_fkey FOREIGN KEY (encounter_id) REFERENCES public.encounters(id);


--
-- Name: appointments appointments_dept_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.appointments
    ADD CONSTRAINT appointments_dept_id_fkey FOREIGN KEY (dept_id) REFERENCES public.departments(id);


--
-- Name: appointments appointments_doctor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.appointments
    ADD CONSTRAINT appointments_doctor_id_fkey FOREIGN KEY (doctor_id) REFERENCES public.staff(id);


--
-- Name: appointments appointments_patient_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.appointments
    ADD CONSTRAINT appointments_patient_id_fkey FOREIGN KEY (patient_id) REFERENCES public.patients(id);


--
-- Name: bed_movements bed_movements_bed_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bed_movements
    ADD CONSTRAINT bed_movements_bed_id_fkey FOREIGN KEY (bed_id) REFERENCES public.beds(id);


--
-- Name: bed_movements bed_movements_encounter_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bed_movements
    ADD CONSTRAINT bed_movements_encounter_id_fkey FOREIGN KEY (encounter_id) REFERENCES public.encounters(id);


--
-- Name: beds beds_ward_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.beds
    ADD CONSTRAINT beds_ward_id_fkey FOREIGN KEY (ward_id) REFERENCES public.wards(id);


--
-- Name: bill_items bill_items_bill_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bill_items
    ADD CONSTRAINT bill_items_bill_id_fkey FOREIGN KEY (bill_id) REFERENCES public.bills(id) ON DELETE CASCADE;


--
-- Name: bills bills_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bills
    ADD CONSTRAINT bills_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.staff(id);


--
-- Name: bills bills_encounter_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bills
    ADD CONSTRAINT bills_encounter_id_fkey FOREIGN KEY (encounter_id) REFERENCES public.encounters(id);


--
-- Name: bills bills_patient_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bills
    ADD CONSTRAINT bills_patient_id_fkey FOREIGN KEY (patient_id) REFERENCES public.patients(id);


--
-- Name: couples couples_female_patient_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.couples
    ADD CONSTRAINT couples_female_patient_id_fkey FOREIGN KEY (female_patient_id) REFERENCES public.patients(id);


--
-- Name: couples couples_male_patient_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.couples
    ADD CONSTRAINT couples_male_patient_id_fkey FOREIGN KEY (male_patient_id) REFERENCES public.patients(id);


--
-- Name: embryos embryos_cycle_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.embryos
    ADD CONSTRAINT embryos_cycle_id_fkey FOREIGN KEY (cycle_id) REFERENCES public.ivf_cycles(id) ON DELETE CASCADE;


--
-- Name: encounters encounters_couple_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounters
    ADD CONSTRAINT encounters_couple_id_fkey FOREIGN KEY (couple_id) REFERENCES public.couples(id);


--
-- Name: encounters encounters_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounters
    ADD CONSTRAINT encounters_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.staff(id);


--
-- Name: encounters encounters_dept_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounters
    ADD CONSTRAINT encounters_dept_id_fkey FOREIGN KEY (dept_id) REFERENCES public.departments(id);


--
-- Name: encounters encounters_doctor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounters
    ADD CONSTRAINT encounters_doctor_id_fkey FOREIGN KEY (doctor_id) REFERENCES public.staff(id);


--
-- Name: encounters encounters_parent_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounters
    ADD CONSTRAINT encounters_parent_id_fkey FOREIGN KEY (parent_id) REFERENCES public.encounters(id);


--
-- Name: encounters encounters_patient_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.encounters
    ADD CONSTRAINT encounters_patient_id_fkey FOREIGN KEY (patient_id) REFERENCES public.patients(id);


--
-- Name: investigation_orders investigation_orders_encounter_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investigation_orders
    ADD CONSTRAINT investigation_orders_encounter_id_fkey FOREIGN KEY (encounter_id) REFERENCES public.encounters(id);


--
-- Name: investigation_orders investigation_orders_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investigation_orders
    ADD CONSTRAINT investigation_orders_item_id_fkey FOREIGN KEY (item_id) REFERENCES public.investigation_catalog(id);


--
-- Name: investigation_orders investigation_orders_ordered_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investigation_orders
    ADD CONSTRAINT investigation_orders_ordered_by_fkey FOREIGN KEY (ordered_by) REFERENCES public.staff(id);


--
-- Name: investigation_orders investigation_orders_patient_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investigation_orders
    ADD CONSTRAINT investigation_orders_patient_id_fkey FOREIGN KEY (patient_id) REFERENCES public.patients(id);


--
-- Name: investigation_orders investigation_orders_reported_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investigation_orders
    ADD CONSTRAINT investigation_orders_reported_by_fkey FOREIGN KEY (reported_by) REFERENCES public.staff(id);


--
-- Name: ivf_cycle_events ivf_cycle_events_by_staff_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ivf_cycle_events
    ADD CONSTRAINT ivf_cycle_events_by_staff_fkey FOREIGN KEY (by_staff) REFERENCES public.staff(id);


--
-- Name: ivf_cycle_events ivf_cycle_events_cycle_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ivf_cycle_events
    ADD CONSTRAINT ivf_cycle_events_cycle_id_fkey FOREIGN KEY (cycle_id) REFERENCES public.ivf_cycles(id) ON DELETE CASCADE;


--
-- Name: ivf_cycles ivf_cycles_couple_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ivf_cycles
    ADD CONSTRAINT ivf_cycles_couple_id_fkey FOREIGN KEY (couple_id) REFERENCES public.couples(id);


--
-- Name: ivf_cycles ivf_cycles_doctor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ivf_cycles
    ADD CONSTRAINT ivf_cycles_doctor_id_fkey FOREIGN KEY (doctor_id) REFERENCES public.staff(id);


--
-- Name: medicine_batches medicine_batches_medicine_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.medicine_batches
    ADD CONSTRAINT medicine_batches_medicine_id_fkey FOREIGN KEY (medicine_id) REFERENCES public.medicines(id);


--
-- Name: patients patients_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.patients
    ADD CONSTRAINT patients_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.staff(id);


--
-- Name: payments payments_bill_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_bill_id_fkey FOREIGN KEY (bill_id) REFERENCES public.bills(id);


--
-- Name: payments payments_received_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_received_by_fkey FOREIGN KEY (received_by) REFERENCES public.staff(id);


--
-- Name: prescription_items prescription_items_medicine_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prescription_items
    ADD CONSTRAINT prescription_items_medicine_id_fkey FOREIGN KEY (medicine_id) REFERENCES public.medicines(id);


--
-- Name: prescription_items prescription_items_prescription_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prescription_items
    ADD CONSTRAINT prescription_items_prescription_id_fkey FOREIGN KEY (prescription_id) REFERENCES public.prescriptions(id) ON DELETE CASCADE;


--
-- Name: prescriptions prescriptions_encounter_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prescriptions
    ADD CONSTRAINT prescriptions_encounter_id_fkey FOREIGN KEY (encounter_id) REFERENCES public.encounters(id);


--
-- Name: prescriptions prescriptions_patient_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prescriptions
    ADD CONSTRAINT prescriptions_patient_id_fkey FOREIGN KEY (patient_id) REFERENCES public.patients(id);


--
-- Name: prescriptions prescriptions_prescribed_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prescriptions
    ADD CONSTRAINT prescriptions_prescribed_by_fkey FOREIGN KEY (prescribed_by) REFERENCES public.staff(id);


--
-- Name: procedure_catalog procedure_catalog_dept_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.procedure_catalog
    ADD CONSTRAINT procedure_catalog_dept_id_fkey FOREIGN KEY (dept_id) REFERENCES public.departments(id);


--
-- Name: procedures procedures_catalog_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.procedures
    ADD CONSTRAINT procedures_catalog_id_fkey FOREIGN KEY (catalog_id) REFERENCES public.procedure_catalog(id);


--
-- Name: procedures procedures_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.procedures
    ADD CONSTRAINT procedures_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.staff(id);


--
-- Name: procedures procedures_encounter_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.procedures
    ADD CONSTRAINT procedures_encounter_id_fkey FOREIGN KEY (encounter_id) REFERENCES public.encounters(id);


--
-- Name: procedures procedures_surgeon_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.procedures
    ADD CONSTRAINT procedures_surgeon_id_fkey FOREIGN KEY (surgeon_id) REFERENCES public.staff(id);


--
-- Name: reminder_deliveries reminder_deliveries_reminder_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reminder_deliveries
    ADD CONSTRAINT reminder_deliveries_reminder_id_fkey FOREIGN KEY (reminder_id) REFERENCES public.reminders(id) ON DELETE CASCADE;


--
-- Name: reminder_deliveries reminder_deliveries_staff_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reminder_deliveries
    ADD CONSTRAINT reminder_deliveries_staff_id_fkey FOREIGN KEY (staff_id) REFERENCES public.staff(id);


--
-- Name: reminders reminders_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reminders
    ADD CONSTRAINT reminders_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.staff(id);


--
-- Name: reminders reminders_target_dept_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reminders
    ADD CONSTRAINT reminders_target_dept_id_fkey FOREIGN KEY (target_dept_id) REFERENCES public.departments(id);


--
-- Name: reminders reminders_target_patient_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reminders
    ADD CONSTRAINT reminders_target_patient_id_fkey FOREIGN KEY (target_patient_id) REFERENCES public.patients(id);


--
-- Name: reminders reminders_target_staff_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reminders
    ADD CONSTRAINT reminders_target_staff_id_fkey FOREIGN KEY (target_staff_id) REFERENCES public.staff(id);


--
-- Name: staff staff_dept_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.staff
    ADD CONSTRAINT staff_dept_id_fkey FOREIGN KEY (dept_id) REFERENCES public.departments(id);


--
-- Name: token_counters token_counters_doctor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.token_counters
    ADD CONSTRAINT token_counters_doctor_id_fkey FOREIGN KEY (doctor_id) REFERENCES public.staff(id);


--
-- Name: wards wards_dept_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wards
    ADD CONSTRAINT wards_dept_id_fkey FOREIGN KEY (dept_id) REFERENCES public.departments(id);


--
-- PostgreSQL database dump complete
--



SET search_path = public;

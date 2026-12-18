-- =====================================================================
--  Shivashankara Hospital HMS — complete database with sample data
--  Schema + 2 doctors + one login for every role + 50 patients + a month of history
--
--  Load:   createdb ssh_hms
--          psql -d ssh_hms -f shivashankara_hms_sample.sql
--  pgAdmin: create database "ssh_hms" → Query Tool → open this file → Execute
--
--  The last line moves all dates forward so "today" in the data = the day you load it.
--  The HMS server repeats this automatically each day while sample data is loaded.
--  All staff passwords: Shiva@123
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
-- Name: demo_meta; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.demo_meta (
    snapshot_date date NOT NULL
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
    is_active boolean DEFAULT true NOT NULL,
    id_prefix character varying(4)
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
-- Name: id_counters; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.id_counters (
    prefix character varying(4) NOT NULL,
    last_no integer DEFAULT 0 NOT NULL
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
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    reg_dept_id smallint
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

INSERT INTO public.admissions (encounter_id, source, bed_id, admitted_at, provisional_dx, attendant_name, attendant_phone, expected_discharge, discharged_at, discharge_type, referred_to, discharge_summary) OVERRIDING SYSTEM VALUE VALUES (18, 'opd', 1, '2026-11-25 06:55:30.492173+05:30', 'Primary OA right knee, grade IV', 'Son', '9849010017', NULL, '2026-11-29 06:55:30.550898+05:30', 'home', NULL, 'Total Knee Replacement done. Walking with walker. Suture removal on day 14. Physio daily.');
INSERT INTO public.admissions (encounter_id, source, bed_id, admitted_at, provisional_dx, attendant_name, attendant_phone, expected_discharge, discharged_at, discharge_type, referred_to, discharge_summary) OVERRIDING SYSTEM VALUE VALUES (20, 'opd', 1, '2026-11-29 06:55:30.600891+05:30', 'Fracture neck of femur (left)', 'Son', '9849010018', NULL, '2026-12-04 06:55:30.651552+05:30', 'home', NULL, 'Total Hip Replacement done. Walking with walker. Suture removal on day 14. Physio daily.');
INSERT INTO public.admissions (encounter_id, source, bed_id, admitted_at, provisional_dx, attendant_name, attendant_phone, expected_discharge, discharged_at, discharge_type, referred_to, discharge_summary) OVERRIDING SYSTEM VALUE VALUES (22, 'opd', 1, '2026-12-10 06:55:30.69952+05:30', 'Fracture neck of femur with cardiac concerns', 'Son', '9849010019', NULL, '2026-12-11 06:55:30.723989+05:30', 'referred', 'NIMS Hyderabad – cardiology clearance & surgery', 'Stabilised, referred with records');
INSERT INTO public.admissions (encounter_id, source, bed_id, admitted_at, provisional_dx, attendant_name, attendant_phone, expected_discharge, discharged_at, discharge_type, referred_to, discharge_summary) OVERRIDING SYSTEM VALUE VALUES (28, 'opd', 1, '2026-12-15 06:55:31.045413+05:30', 'Primary OA left knee', 'Wife', '9849020028', NULL, NULL, NULL, NULL, NULL);
INSERT INTO public.admissions (encounter_id, source, bed_id, admitted_at, provisional_dx, attendant_name, attendant_phone, expected_discharge, discharged_at, discharge_type, referred_to, discharge_summary) OVERRIDING SYSTEM VALUE VALUES (30, 'opd', 66, '2026-12-17 06:55:31.129554+05:30', 'ACL tear right knee', 'Wife', '9849020029', NULL, NULL, NULL, NULL, NULL);
INSERT INTO public.admissions (encounter_id, source, bed_id, admitted_at, provisional_dx, attendant_name, attendant_phone, expected_discharge, discharged_at, discharge_type, referred_to, discharge_summary) OVERRIDING SYSTEM VALUE VALUES (41, 'opd', 2, '2026-12-18 10:17:31.497938+05:30', 'Distal radius fracture', 'Husband', '9849088001', NULL, NULL, NULL, NULL, NULL);
INSERT INTO public.admissions (encounter_id, source, bed_id, admitted_at, provisional_dx, attendant_name, attendant_phone, expected_discharge, discharged_at, discharge_type, referred_to, discharge_summary) OVERRIDING SYSTEM VALUE VALUES (42, 'emergency', 96, '2026-12-18 10:29:31.525512+05:30', 'Closed fracture shaft of tibia (right)', 'Brother', '9849077002', NULL, NULL, NULL, NULL, NULL);


--
-- Data for Name: appointments; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.appointments (id, patient_id, name, phone, dept_id, doctor_id, appt_date, slot, reason, status, source, encounter_id, created_at) OVERRIDING SYSTEM VALUE VALUES (1, NULL, 'Ganesh Rao', '9701100001', 1, 2, '2026-12-18', 'evening', 'Knee pain', 'requested', 'website', NULL, '2026-12-18 06:55:31.717189+05:30');
INSERT INTO public.appointments (id, patient_id, name, phone, dept_id, doctor_id, appt_date, slot, reason, status, source, encounter_id, created_at) OVERRIDING SYSTEM VALUE VALUES (2, NULL, 'Pooja Sharma', '9701100002', 2, 3, '2026-12-18', 'afternoon', 'Fertility consultation', 'requested', 'website', NULL, '2026-12-18 06:55:31.720373+05:30');
INSERT INTO public.appointments (id, patient_id, name, phone, dept_id, doctor_id, appt_date, slot, reason, status, source, encounter_id, created_at) OVERRIDING SYSTEM VALUE VALUES (3, NULL, 'Kumari Devi', '9701100003', 1, 2, '2026-12-19', 'morning', 'Back pain', 'requested', 'website', NULL, '2026-12-18 06:55:31.722565+05:30');
INSERT INTO public.appointments (id, patient_id, name, phone, dept_id, doctor_id, appt_date, slot, reason, status, source, encounter_id, created_at) OVERRIDING SYSTEM VALUE VALUES (4, NULL, 'Ramya Krishna', '9701100004', 2, 3, '2026-12-19', 'morning', 'IVF second opinion', 'requested', 'website', NULL, '2026-12-18 06:55:31.7246+05:30');
INSERT INTO public.appointments (id, patient_id, name, phone, dept_id, doctor_id, appt_date, slot, reason, status, source, encounter_id, created_at) OVERRIDING SYSTEM VALUE VALUES (5, NULL, 'Sunil Kumar', '9701100005', 1, 2, '2026-12-20', 'evening', 'Sports injury', 'requested', 'website', NULL, '2026-12-18 06:55:31.727815+05:30');
INSERT INTO public.appointments (id, patient_id, name, phone, dept_id, doctor_id, appt_date, slot, reason, status, source, encounter_id, created_at) OVERRIDING SYSTEM VALUE VALUES (6, 50, 'Lokesh Varma', '9849010045', 1, 2, '2026-12-19', 'morning', 'Shoulder dislocation follow-up', 'requested', 'website', NULL, '2026-12-18 06:55:31.729663+05:30');


--
-- Data for Name: audit_log_202611; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (11, 4, 'register', 'patient', 1, NULL, '2026-11-22 06:55:29.705001+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (12, 4, 'opd_register', 'encounter', 1, NULL, '2026-11-22 06:55:29.730735+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (13, 2, 'consult', 'encounter', 1, '{"decision": "close"}', '2026-11-22 06:55:29.742169+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (14, 4, 'register', 'patient', 2, NULL, '2026-11-24 06:55:29.744304+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (15, 4, 'opd_register', 'encounter', 2, NULL, '2026-11-24 06:55:29.750264+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (16, 2, 'consult', 'encounter', 2, '{"decision": "close"}', '2026-11-24 06:55:29.758725+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (17, 4, 'register', 'patient', 3, NULL, '2026-11-27 06:55:29.760755+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (18, 4, 'opd_register', 'encounter', 3, NULL, '2026-11-27 06:55:29.766581+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (19, 2, 'consult', 'encounter', 3, '{"decision": "close"}', '2026-11-27 06:55:29.775507+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (29, 4, 'register', 'patient', 7, NULL, '2026-11-21 06:55:29.827793+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (30, 4, 'opd_register', 'encounter', 7, NULL, '2026-11-21 06:55:29.833524+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (31, 2, 'consult', 'encounter', 7, '{"decision": "investigations"}', '2026-11-21 06:55:29.844859+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (33, 2, 'consult', 'encounter', 7, '{"decision": "pharmacy"}', '2026-11-21 06:55:29.883009+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (35, 4, 'register', 'patient', 8, NULL, '2026-11-23 06:55:29.900617+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (36, 4, 'opd_register', 'encounter', 8, NULL, '2026-11-23 06:55:29.907519+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (37, 2, 'consult', 'encounter', 8, '{"decision": "investigations"}', '2026-11-23 06:55:29.918003+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (39, 2, 'consult', 'encounter', 8, '{"decision": "pharmacy"}', '2026-11-23 06:55:29.953609+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (41, 4, 'register', 'patient', 9, NULL, '2026-11-26 06:55:29.967417+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (42, 4, 'opd_register', 'encounter', 9, NULL, '2026-11-26 06:55:29.978773+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (43, 2, 'consult', 'encounter', 9, '{"decision": "investigations"}', '2026-11-26 06:55:29.987522+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (45, 2, 'consult', 'encounter', 9, '{"decision": "pharmacy"}', '2026-11-26 06:55:30.048277+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (47, 4, 'register', 'patient', 10, NULL, '2026-11-28 06:55:30.067523+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (48, 4, 'opd_register', 'encounter', 10, NULL, '2026-11-28 06:55:30.073659+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (49, 2, 'consult', 'encounter', 10, '{"decision": "investigations"}', '2026-11-28 06:55:30.081056+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (51, 2, 'consult', 'encounter', 10, '{"decision": "pharmacy"}', '2026-11-28 06:55:30.114153+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (89, 4, 'register', 'patient', 17, NULL, '2026-11-29 06:55:30.457266+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (90, 4, 'opd_register', 'encounter', 17, NULL, '2026-11-29 06:55:30.461476+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (91, 2, 'consult', 'encounter', 17, '{"decision": "investigations"}', '2026-11-29 06:55:30.468784+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (93, 2, 'consult', 'encounter', 17, '{"decision": "admit"}', '2026-11-29 06:55:30.498579+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (95, 2, 'discharge', 'encounter', 18, '{"type": "home"}', '2026-11-15 06:55:30.554899+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (97, 4, 'register', 'patient', 18, NULL, '2026-11-15 06:55:30.561186+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (99, 2, 'consult', 'encounter', 19, '{"decision": "investigations"}', '2026-11-27 06:55:30.575787+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (101, 2, 'consult', 'encounter', 19, '{"decision": "admit"}', '2026-11-27 06:55:30.606364+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (105, 4, 'register', 'patient', 19, NULL, '2026-11-27 06:55:30.660294+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (98, 4, 'opd_register', 'encounter', 19, NULL, '2026-11-27 06:55:30.567519+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (113, 4, 'opd_register', 'encounter', 23, NULL, '2026-11-24 06:55:30.750942+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (103, 2, 'discharge', 'encounter', 20, '{"type": "home"}', '2026-11-10 06:55:30.654723+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (114, 3, 'consult', 'encounter', 23, '{"decision": "investigations"}', '2026-11-24 06:55:30.762386+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (116, 3, 'consult', 'encounter', 23, '{"decision": "pharmacy"}', '2026-11-24 06:55:30.798891+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (112, 4, 'register', 'patient', 20, NULL, '2026-11-10 06:55:30.743893+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (130, 3, 'consult', 'encounter', 25, '{"decision": "pharmacy"}', '2026-11-28 06:55:30.940975+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (120, 4, 'opd_register', 'encounter', 24, NULL, '2026-11-18 06:55:30.82752+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (127, 4, 'opd_register', 'encounter', 25, NULL, '2026-11-28 06:55:30.89626+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (128, 3, 'consult', 'encounter', 25, '{"decision": "investigations"}', '2026-11-28 06:55:30.903136+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (121, 3, 'consult', 'encounter', 24, '{"decision": "investigations"}', '2026-11-18 06:55:30.835507+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (123, 3, 'consult', 'encounter', 24, '{"decision": "pharmacy"}', '2026-11-18 06:55:30.871195+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (126, 4, 'register', 'patient', 24, NULL, '2026-11-18 06:55:30.891439+05:30');


--
-- Data for Name: audit_log_202612; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (1, 4, 'login', 'staff', 4, NULL, '2026-12-18 06:55:29.047138+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (2, 2, 'login', 'staff', 2, NULL, '2026-12-18 06:55:29.123519+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (3, 3, 'login', 'staff', 3, NULL, '2026-12-18 06:55:29.194063+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (4, 9, 'login', 'staff', 9, NULL, '2026-12-18 06:55:29.269281+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (5, 10, 'login', 'staff', 10, NULL, '2026-12-18 06:55:29.338377+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (6, 11, 'login', 'staff', 11, NULL, '2026-12-18 06:55:29.406828+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (7, 12, 'login', 'staff', 12, NULL, '2026-12-18 06:55:29.476039+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (8, 6, 'login', 'staff', 6, NULL, '2026-12-18 06:55:29.545427+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (9, 7, 'login', 'staff', 7, NULL, '2026-12-18 06:55:29.618112+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (10, 1, 'login', 'staff', 1, NULL, '2026-12-18 06:55:29.687167+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (32, 4, 'payment', 'bill', 8, '{"mode": "card"}', '2026-12-18 06:55:29.853066+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (34, 12, 'dispense', 'prescription', 7, NULL, '2026-12-18 06:55:29.898459+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (38, 4, 'payment', 'bill', 11, '{"mode": "cash"}', '2026-12-18 06:55:29.927875+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (40, 12, 'dispense', 'prescription', 8, NULL, '2026-12-18 06:55:29.964656+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (44, 4, 'payment', 'bill', 14, '{"mode": "upi"}', '2026-12-18 06:55:29.994303+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (46, 12, 'dispense', 'prescription', 9, NULL, '2026-12-18 06:55:30.065722+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (50, 4, 'payment', 'bill', 17, '{"mode": "upi"}', '2026-12-18 06:55:30.085986+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (52, 12, 'dispense', 'prescription', 10, NULL, '2026-12-18 06:55:30.130511+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (56, 4, 'payment', 'bill', 20, '{"mode": "upi"}', '2026-12-18 06:55:30.151105+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (58, 12, 'dispense', 'prescription', 11, NULL, '2026-12-18 06:55:30.178622+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (62, 4, 'payment', 'bill', 23, '{"mode": "upi"}', '2026-12-18 06:55:30.201374+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (64, 12, 'dispense', 'prescription', 12, NULL, '2026-12-18 06:55:30.237718+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (68, 4, 'payment', 'bill', 26, '{"mode": "card"}', '2026-12-18 06:55:30.256977+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (70, 12, 'dispense', 'prescription', 13, NULL, '2026-12-18 06:55:30.285931+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (74, 4, 'payment', 'bill', 29, '{"mode": "upi"}', '2026-12-18 06:55:30.308411+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (76, 12, 'dispense', 'prescription', 14, NULL, '2026-12-18 06:55:30.345689+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (80, 4, 'payment', 'bill', 32, '{"mode": "upi"}', '2026-12-18 06:55:30.363842+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (82, 12, 'dispense', 'prescription', 15, NULL, '2026-12-18 06:55:30.400467+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (86, 4, 'payment', 'bill', 35, '{"mode": "cash"}', '2026-12-18 06:55:30.422024+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (88, 12, 'dispense', 'prescription', 16, NULL, '2026-12-18 06:55:30.454514+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (20, 4, 'register', 'patient', 4, NULL, '2026-12-03 06:55:29.778913+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (21, 4, 'opd_register', 'encounter', 4, NULL, '2026-12-03 06:55:29.784404+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (22, 2, 'consult', 'encounter', 4, '{"decision": "close"}', '2026-12-03 06:55:29.791495+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (23, 4, 'register', 'patient', 5, NULL, '2026-12-06 06:55:29.793734+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (24, 4, 'opd_register', 'encounter', 5, NULL, '2026-12-06 06:55:29.800569+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (25, 3, 'consult', 'encounter', 5, '{"decision": "close"}', '2026-12-06 06:55:29.80672+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (26, 4, 'register', 'patient', 6, NULL, '2026-12-09 06:55:29.809246+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (27, 4, 'opd_register', 'encounter', 6, NULL, '2026-12-09 06:55:29.817161+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (28, 2, 'consult', 'encounter', 6, '{"decision": "close"}', '2026-12-09 06:55:29.825268+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (53, 4, 'register', 'patient', 11, NULL, '2026-12-01 06:55:30.134176+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (54, 4, 'opd_register', 'encounter', 11, NULL, '2026-12-01 06:55:30.139506+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (55, 2, 'consult', 'encounter', 11, '{"decision": "investigations"}', '2026-12-01 06:55:30.146647+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (57, 2, 'consult', 'encounter', 11, '{"decision": "pharmacy"}', '2026-12-01 06:55:30.169883+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (59, 4, 'register', 'patient', 12, NULL, '2026-12-02 06:55:30.181363+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (60, 4, 'opd_register', 'encounter', 12, NULL, '2026-12-02 06:55:30.18831+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (61, 3, 'consult', 'encounter', 12, '{"decision": "investigations"}', '2026-12-02 06:55:30.196283+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (63, 3, 'consult', 'encounter', 12, '{"decision": "pharmacy"}', '2026-12-02 06:55:30.230084+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (65, 4, 'register', 'patient', 13, NULL, '2026-12-05 06:55:30.239997+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (66, 4, 'opd_register', 'encounter', 13, NULL, '2026-12-05 06:55:30.244505+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (67, 2, 'consult', 'encounter', 13, '{"decision": "investigations"}', '2026-12-05 06:55:30.252364+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (69, 2, 'consult', 'encounter', 13, '{"decision": "pharmacy"}', '2026-12-05 06:55:30.278373+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (71, 4, 'register', 'patient', 14, NULL, '2026-12-07 06:55:30.28752+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (72, 4, 'opd_register', 'encounter', 14, NULL, '2026-12-07 06:55:30.292888+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (73, 3, 'consult', 'encounter', 14, '{"decision": "investigations"}', '2026-12-07 06:55:30.302318+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (75, 3, 'consult', 'encounter', 14, '{"decision": "pharmacy"}', '2026-12-07 06:55:30.338001+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (77, 4, 'register', 'patient', 15, NULL, '2026-12-10 06:55:30.34738+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (78, 4, 'opd_register', 'encounter', 15, NULL, '2026-12-10 06:55:30.351501+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (79, 2, 'consult', 'encounter', 15, '{"decision": "investigations"}', '2026-12-10 06:55:30.360321+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (81, 2, 'consult', 'encounter', 15, '{"decision": "pharmacy"}', '2026-12-10 06:55:30.38332+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (83, 4, 'register', 'patient', 16, NULL, '2026-12-14 06:55:30.401529+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (84, 4, 'opd_register', 'encounter', 16, NULL, '2026-12-14 06:55:30.407816+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (85, 2, 'consult', 'encounter', 16, '{"decision": "investigations"}', '2026-12-14 06:55:30.416398+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (87, 2, 'consult', 'encounter', 16, '{"decision": "pharmacy"}', '2026-12-14 06:55:30.444806+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (96, 4, 'payment', 'bill', 39, '{"mode": "upi", "amount": 145140}', '2026-12-18 06:55:30.558003+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (100, 4, 'payment', 'bill', 41, '{"mode": "upi"}', '2026-12-18 06:55:30.581043+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (104, 4, 'payment', 'bill', 42, '{"mode": "upi", "amount": 171340}', '2026-12-18 06:55:30.657762+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (125, 3, 'ivf_cycle', 'ivf_cycles', 2, NULL, '2026-12-18 06:55:30.880721+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (129, 4, 'payment', 'bill', 53, '{"mode": "card"}', '2026-12-18 06:55:30.910084+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (132, 3, 'ivf_cycle', 'ivf_cycles', 3, NULL, '2026-12-18 06:55:30.951108+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (139, 3, 'ivf_cycle', 'ivf_cycles', 4, NULL, '2026-12-18 06:55:31.026191+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (106, 4, 'opd_register', 'encounter', 21, NULL, '2026-12-11 06:55:30.666743+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (107, 2, 'consult', 'encounter', 21, '{"decision": "investigations"}', '2026-12-11 06:55:30.675449+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (109, 2, 'consult', 'encounter', 21, '{"decision": "admit"}', '2026-12-11 06:55:30.707526+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (110, 2, 'discharge', 'encounter', 22, '{"type": "referred"}', '2026-12-01 06:55:30.729449+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (137, 3, 'consult', 'encounter', 26, '{"decision": "pharmacy"}', '2026-12-15 06:55:31.01364+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (144, 4, 'register', 'patient', 29, NULL, '2026-12-17 06:55:31.118622+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (145, 4, 'opd_register', 'encounter', 29, NULL, '2026-12-17 06:55:31.12301+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (150, 12, 'dispense', 'prescription', 25, NULL, '2026-12-18 06:55:31.30873+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (154, 12, 'dispense', 'prescription', 26, NULL, '2026-12-18 06:55:31.326703+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (164, 4, 'payment', 'bill', 69, '{"mode": "cash"}', '2026-12-18 06:55:31.366542+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (172, 4, 'payment', 'bill', 73, '{"mode": "cash"}', '2026-12-18 06:55:31.423928+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (176, 4, 'payment', 'bill', 75, '{"mode": "card"}', '2026-12-18 06:55:31.452548+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (147, 4, 'register', 'patient', 30, NULL, '2026-12-18 08:29:31.287577+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (158, 4, 'register', 'patient', 33, NULL, '2026-12-18 11:03:31.339757+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (159, 4, 'opd_register', 'encounter', 34, NULL, '2026-12-18 11:27:31.343998+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (161, 4, 'register', 'patient', 34, NULL, '2026-12-18 11:27:31.35174+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (162, 4, 'opd_register', 'encounter', 35, NULL, '2026-12-18 11:51:31.355539+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (165, 4, 'register', 'patient', 35, NULL, '2026-12-18 11:51:31.379409+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (166, 4, 'opd_register', 'encounter', 36, NULL, '2026-12-18 12:15:31.383276+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (167, 3, 'consult', 'encounter', 36, '{"decision": "investigations"}', '2026-12-18 12:15:31.389175+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (177, 4, 'register', 'patient', 38, NULL, '2026-12-18 13:03:31.464791+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (178, 4, 'opd_register', 'encounter', 39, NULL, '2026-12-18 13:27:31.469361+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (179, 2, 'consult', 'encounter', 39, '{"decision": "investigations"}', '2026-12-18 13:27:31.477652+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (182, 2, 'consult', 'encounter', 40, '{"decision": "admit"}', '2026-12-18 13:51:31.502685+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (188, 4, 'register', 'patient', 43, NULL, '2026-12-18 14:51:31.553357+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (189, 4, 'opd_register', 'encounter', 45, NULL, '2026-12-18 15:39:31.557919+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (192, 4, 'register', 'patient', 45, NULL, '2026-12-18 15:39:31.567437+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (194, 4, 'register', 'patient', 46, NULL, '2026-12-18 16:03:31.574506+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (193, 4, 'opd_register', 'encounter', 47, NULL, '2026-12-18 16:27:31.571331+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (195, 4, 'opd_register', 'encounter', 48, NULL, '2026-12-18 16:51:31.579278+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (201, 4, 'opd_register', 'encounter', 51, NULL, '2026-12-18 12:17:31.60088+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (200, 4, 'register', 'patient', 49, NULL, '2026-12-18 17:15:31.596623+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (92, 4, 'payment', 'bill', 38, '{"mode": "card"}', '2026-12-18 06:55:30.4733+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (94, 12, 'dispense', 'prescription', 17, NULL, '2026-12-18 06:55:30.543136+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (102, 12, 'dispense', 'prescription', 18, NULL, '2026-12-18 06:55:30.648091+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (108, 4, 'payment', 'bill', 44, '{"mode": "card"}', '2026-12-18 06:55:30.682411+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (111, 4, 'payment', 'bill', 45, '{"mode": "cash", "amount": 6250}', '2026-12-18 06:55:30.738105+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (115, 4, 'payment', 'bill', 47, '{"mode": "cash"}', '2026-12-18 06:55:30.768302+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (117, 12, 'dispense', 'prescription', 19, NULL, '2026-12-18 06:55:30.805682+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (118, 3, 'ivf_cycle', 'ivf_cycles', 1, NULL, '2026-12-18 06:55:30.809359+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (122, 4, 'payment', 'bill', 50, '{"mode": "upi"}', '2026-12-18 06:55:30.83969+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (124, 12, 'dispense', 'prescription', 20, NULL, '2026-12-18 06:55:30.878311+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (131, 12, 'dispense', 'prescription', 21, NULL, '2026-12-18 06:55:30.947808+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (136, 4, 'payment', 'bill', 56, '{"mode": "card"}', '2026-12-18 06:55:30.985351+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (138, 12, 'dispense', 'prescription', 22, NULL, '2026-12-18 06:55:31.020334+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (143, 12, 'dispense', 'prescription', 23, NULL, '2026-12-18 06:55:31.114765+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (119, 4, 'register', 'patient', 22, NULL, '2026-12-01 06:55:30.822676+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (133, 4, 'register', 'patient', 26, NULL, '2026-12-15 06:55:30.965179+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (134, 4, 'opd_register', 'encounter', 26, NULL, '2026-12-15 06:55:30.97009+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (135, 3, 'consult', 'encounter', 26, '{"decision": "investigations"}', '2026-12-15 06:55:30.977085+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (140, 4, 'register', 'patient', 28, NULL, '2026-12-15 06:55:31.033929+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (141, 4, 'opd_register', 'encounter', 27, NULL, '2026-12-15 06:55:31.038396+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (142, 2, 'consult', 'encounter', 27, '{"decision": "admit"}', '2026-12-15 06:55:31.061651+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (146, 2, 'consult', 'encounter', 29, '{"decision": "admit"}', '2026-12-17 06:55:31.135525+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (168, 4, 'payment', 'bill', 71, '{"mode": "upi"}', '2026-12-18 06:55:31.392885+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (148, 4, 'opd_register', 'encounter', 31, NULL, '2026-12-18 10:15:31.293167+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (149, 2, 'consult', 'encounter', 31, '{"decision": "pharmacy"}', '2026-12-18 10:15:31.298724+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (151, 4, 'register', 'patient', 31, NULL, '2026-12-18 10:15:31.310598+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (152, 4, 'opd_register', 'encounter', 32, NULL, '2026-12-18 10:39:31.314684+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (153, 2, 'consult', 'encounter', 32, '{"decision": "pharmacy"}', '2026-12-18 10:39:31.319825+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (155, 4, 'register', 'patient', 32, NULL, '2026-12-18 10:39:31.32833+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (156, 4, 'opd_register', 'encounter', 33, NULL, '2026-12-18 11:03:31.332235+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (157, 2, 'consult', 'encounter', 33, '{"decision": "pharmacy"}', '2026-12-18 11:03:31.338263+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (160, 3, 'consult', 'encounter', 34, '{"decision": "pharmacy"}', '2026-12-18 11:27:31.350128+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (163, 2, 'consult', 'encounter', 35, '{"decision": "investigations"}', '2026-12-18 11:51:31.362082+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (169, 4, 'register', 'patient', 36, NULL, '2026-12-18 12:15:31.408298+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (170, 4, 'opd_register', 'encounter', 37, NULL, '2026-12-18 12:39:31.414694+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (171, 2, 'consult', 'encounter', 37, '{"decision": "investigations"}', '2026-12-18 12:39:31.420272+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (173, 4, 'register', 'patient', 37, NULL, '2026-12-18 12:39:31.43254+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (174, 4, 'opd_register', 'encounter', 38, NULL, '2026-12-18 13:03:31.436511+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (175, 3, 'consult', 'encounter', 38, '{"decision": "investigations"}', '2026-12-18 13:03:31.44255+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (180, 4, 'register', 'patient', 39, NULL, '2026-12-18 13:27:31.480926+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (181, 4, 'opd_register', 'encounter', 40, NULL, '2026-12-18 13:51:31.487237+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (184, 4, 'register', 'patient', 41, NULL, '2026-12-18 14:03:31.536567+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (183, 4, 'emergency_admit', 'encounter', 42, NULL, '2026-12-18 14:27:31.528499+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (186, 4, 'register', 'patient', 42, NULL, '2026-12-18 14:27:31.546413+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (185, 4, 'opd_register', 'encounter', 43, NULL, '2026-12-18 14:51:31.542334+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (187, 4, 'opd_register', 'encounter', 44, NULL, '2026-12-18 15:15:31.551448+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (190, 4, 'register', 'patient', 44, NULL, '2026-12-18 15:15:31.560085+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (191, 4, 'opd_register', 'encounter', 46, NULL, '2026-12-18 16:03:31.565587+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (196, 4, 'register', 'patient', 47, NULL, '2026-12-18 16:27:31.58092+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (199, 4, 'opd_register', 'encounter', 50, NULL, '2026-12-18 12:05:31.590696+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (202, 4, 'register', 'patient', 50, NULL, '2026-12-18 12:05:31.607938+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (198, 4, 'register', 'patient', 48, NULL, '2026-12-18 16:51:31.58665+05:30');
INSERT INTO public.audit_log (id, staff_id, action, entity, entity_id, detail, at) OVERRIDING SYSTEM VALUE VALUES (197, 4, 'opd_register', 'encounter', 49, NULL, '2026-12-18 17:15:31.584601+05:30');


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

INSERT INTO public.bed_movements (id, encounter_id, bed_id, from_at, to_at) OVERRIDING SYSTEM VALUE VALUES (1, 18, 1, '2026-11-25 06:55:30.492173+05:30', '2026-11-29 06:55:30.550898+05:30');
INSERT INTO public.bed_movements (id, encounter_id, bed_id, from_at, to_at) OVERRIDING SYSTEM VALUE VALUES (2, 20, 1, '2026-11-29 06:55:30.600891+05:30', '2026-12-04 06:55:30.651552+05:30');
INSERT INTO public.bed_movements (id, encounter_id, bed_id, from_at, to_at) OVERRIDING SYSTEM VALUE VALUES (3, 22, 1, '2026-12-10 06:55:30.69952+05:30', '2026-12-11 06:55:30.723989+05:30');
INSERT INTO public.bed_movements (id, encounter_id, bed_id, from_at, to_at) OVERRIDING SYSTEM VALUE VALUES (4, 28, 1, '2026-12-15 06:55:31.045413+05:30', NULL);
INSERT INTO public.bed_movements (id, encounter_id, bed_id, from_at, to_at) OVERRIDING SYSTEM VALUE VALUES (5, 30, 66, '2026-12-17 06:55:31.129554+05:30', NULL);
INSERT INTO public.bed_movements (id, encounter_id, bed_id, from_at, to_at) OVERRIDING SYSTEM VALUE VALUES (6, 41, 2, '2026-12-18 10:17:31.497938+05:30', NULL);
INSERT INTO public.bed_movements (id, encounter_id, bed_id, from_at, to_at) OVERRIDING SYSTEM VALUE VALUES (7, 42, 96, '2026-12-18 10:29:31.525512+05:30', NULL);


--
-- Data for Name: beds; Type: TABLE DATA; Schema: public; Owner: -
--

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
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (97, 7, 'ER-02', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (98, 7, 'ER-03', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (99, 7, 'ER-04', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (100, 7, 'ER-05', 'free', NULL);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (1, 1, 'OG-01', 'occupied', 28);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (66, 4, 'SP-01', 'occupied', 30);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (2, 1, 'OG-02', 'occupied', 41);
INSERT INTO public.beds (id, ward_id, bed_no, status, current_encounter_id) OVERRIDING SYSTEM VALUE VALUES (96, 7, 'ER-01', 'occupied', 42);


--
-- Data for Name: bill_items; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (2, 2, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-11-24 06:55:29.745048+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (3, 3, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-11-27 06:55:29.761599+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (4, 4, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-03 06:55:29.779508+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (5, 5, 'consult', NULL, 'Consultation – Dr. Lakshmi Priya', 1, 70000, 70000, '2026-12-06 06:55:29.794334+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (6, 6, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-09 06:55:29.809748+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (7, 7, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-11-21 06:55:29.828384+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (14, 10, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-11-23 06:55:29.901404+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (15, 11, 'investigation', 4, 'Complete Blood Count', 1, 30000, 30000, '2026-11-23 06:55:29.91282+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (16, 11, 'investigation', 5, 'MRI LS Spine', 1, 700000, 700000, '2026-11-23 06:55:29.91282+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (17, 12, 'pharmacy', 15, 'Aceclofenac + Paracetamol 100/325 mg', 10, 600, 6000, '2026-11-23 06:55:29.956679+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (18, 12, 'pharmacy', 16, 'Pantoprazole 40 mg', 5, 800, 4000, '2026-11-23 06:55:29.956679+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (19, 12, 'pharmacy', 17, 'Calcium + Vit D3 500 mg/250 IU', 30, 700, 21000, '2026-11-23 06:55:29.956679+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (20, 13, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-11-26 06:55:29.968139+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (21, 14, 'investigation', 6, 'Complete Blood Count', 1, 30000, 30000, '2026-11-26 06:55:29.982414+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (22, 14, 'investigation', 7, 'ESR', 1, 15000, 15000, '2026-11-26 06:55:29.982414+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (23, 14, 'investigation', 8, 'C-Reactive Protein', 1, 45000, 45000, '2026-11-26 06:55:29.982414+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (24, 14, 'investigation', 9, 'RA Factor', 1, 40000, 40000, '2026-11-26 06:55:29.982414+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (25, 14, 'investigation', 10, 'Uric Acid', 1, 25000, 25000, '2026-11-26 06:55:29.982414+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (26, 15, 'pharmacy', 18, 'Aceclofenac + Paracetamol 100/325 mg', 10, 600, 6000, '2026-11-26 06:55:30.051614+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (29, 16, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-11-28 06:55:30.068645+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (30, 17, 'investigation', 11, 'X-Ray LS Spine AP/Lat', 1, 55000, 55000, '2026-11-28 06:55:30.077072+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (31, 17, 'investigation', 12, 'Vitamin D (25-OH)', 1, 120000, 120000, '2026-11-28 06:55:30.077072+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (32, 17, 'investigation', 13, 'Complete Blood Count', 1, 30000, 30000, '2026-11-28 06:55:30.077072+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (33, 18, 'pharmacy', 21, 'Aceclofenac + Paracetamol 100/325 mg', 10, 600, 6000, '2026-11-28 06:55:30.116958+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (34, 18, 'pharmacy', 22, 'Pantoprazole 40 mg', 5, 800, 4000, '2026-11-28 06:55:30.116958+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (35, 18, 'pharmacy', 23, 'Calcium + Vit D3 500 mg/250 IU', 30, 700, 21000, '2026-11-28 06:55:30.116958+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (36, 19, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-01 06:55:30.13587+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (37, 20, 'investigation', 14, 'X-Ray Shoulder', 1, 45000, 45000, '2026-12-01 06:55:30.143399+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (38, 20, 'investigation', 15, 'Random Blood Sugar', 1, 10000, 10000, '2026-12-01 06:55:30.143399+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (39, 21, 'pharmacy', 24, 'Aceclofenac + Paracetamol 100/325 mg', 10, 600, 6000, '2026-12-01 06:55:30.172457+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (40, 21, 'pharmacy', 25, 'Pantoprazole 40 mg', 5, 800, 4000, '2026-12-01 06:55:30.172457+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (41, 21, 'pharmacy', 26, 'Calcium + Vit D3 500 mg/250 IU', 30, 700, 21000, '2026-12-01 06:55:30.172457+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (42, 22, 'consult', NULL, 'Consultation – Dr. Lakshmi Priya', 1, 70000, 70000, '2026-12-02 06:55:30.183857+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (43, 23, 'investigation', 16, 'Anti-Müllerian Hormone', 1, 180000, 180000, '2026-12-02 06:55:30.191943+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (44, 23, 'investigation', 17, 'TSH', 1, 35000, 35000, '2026-12-02 06:55:30.191943+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (45, 23, 'investigation', 18, 'Prolactin', 1, 60000, 60000, '2026-12-02 06:55:30.191943+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (46, 23, 'investigation', 19, 'USG Pelvis (TVS)', 1, 100000, 100000, '2026-12-02 06:55:30.191943+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (47, 24, 'pharmacy', 27, 'Folic Acid 5 mg', 30, 200, 6000, '2026-12-02 06:55:30.232173+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (48, 24, 'pharmacy', 28, 'Letrozole 2.5 mg', 5, 1500, 7500, '2026-12-02 06:55:30.232173+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (49, 25, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-05 06:55:30.240607+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (50, 26, 'investigation', 20, 'Complete Blood Count', 1, 30000, 30000, '2026-12-05 06:55:30.248945+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (51, 26, 'investigation', 21, 'X-Ray Knee AP/Lat', 1, 45000, 45000, '2026-12-05 06:55:30.248945+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (52, 26, 'investigation', 22, 'Uric Acid', 1, 25000, 25000, '2026-12-05 06:55:30.248945+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (53, 27, 'pharmacy', 29, 'Aceclofenac + Paracetamol 100/325 mg', 10, 600, 6000, '2026-12-05 06:55:30.280516+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (54, 27, 'pharmacy', 30, 'Pantoprazole 40 mg', 5, 800, 4000, '2026-12-05 06:55:30.280516+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (55, 27, 'pharmacy', 31, 'Calcium + Vit D3 500 mg/250 IU', 30, 700, 21000, '2026-12-05 06:55:30.280516+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (56, 28, 'consult', NULL, 'Consultation – Dr. Lakshmi Priya', 1, 70000, 70000, '2026-12-07 06:55:30.289595+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (57, 29, 'investigation', 23, 'Anti-Müllerian Hormone', 1, 180000, 180000, '2026-12-07 06:55:30.296428+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (58, 29, 'investigation', 24, 'FSH', 1, 60000, 60000, '2026-12-07 06:55:30.296428+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (59, 29, 'investigation', 25, 'LH', 1, 60000, 60000, '2026-12-07 06:55:30.296428+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (60, 29, 'investigation', 26, 'USG Pelvis (TVS)', 1, 100000, 100000, '2026-12-07 06:55:30.296428+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (61, 30, 'pharmacy', 32, 'Folic Acid 5 mg', 30, 200, 6000, '2026-12-07 06:55:30.340044+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (62, 30, 'pharmacy', 33, 'Letrozole 2.5 mg', 5, 1500, 7500, '2026-12-07 06:55:30.340044+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (63, 31, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-10 06:55:30.347994+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (64, 32, 'investigation', 27, 'MRI Knee', 1, 650000, 650000, '2026-12-10 06:55:30.354525+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (65, 33, 'pharmacy', 34, 'Aceclofenac + Paracetamol 100/325 mg', 10, 600, 6000, '2026-12-10 06:55:30.393362+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (66, 33, 'pharmacy', 35, 'Pantoprazole 40 mg', 5, 800, 4000, '2026-12-10 06:55:30.393362+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (67, 33, 'pharmacy', 36, 'Calcium + Vit D3 500 mg/250 IU', 30, 700, 21000, '2026-12-10 06:55:30.393362+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (68, 34, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-14 06:55:30.402802+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (69, 35, 'investigation', 28, 'Complete Blood Count', 1, 30000, 30000, '2026-12-14 06:55:30.412256+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (70, 35, 'investigation', 29, 'Random Blood Sugar', 1, 10000, 10000, '2026-12-14 06:55:30.412256+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (71, 36, 'pharmacy', 37, 'Aceclofenac + Paracetamol 100/325 mg', 10, 600, 6000, '2026-12-14 06:55:30.447175+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (72, 36, 'pharmacy', 38, 'Pantoprazole 40 mg', 5, 800, 4000, '2026-12-14 06:55:30.447175+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (73, 36, 'pharmacy', 39, 'Calcium + Vit D3 500 mg/250 IU', 30, 700, 21000, '2026-12-14 06:55:30.447175+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (74, 37, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-11-29 06:55:30.457954+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (75, 38, 'investigation', 30, 'Complete Blood Count', 1, 30000, 30000, '2026-11-29 06:55:30.465184+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (76, 38, 'investigation', 31, 'X-Ray Knee AP/Lat', 1, 45000, 45000, '2026-11-29 06:55:30.465184+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (77, 39, 'investigation', 32, 'HIV, HBsAg, HCV (screen)', 1, 90000, 90000, '2026-11-29 06:55:30.492173+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (78, 39, 'investigation', 33, 'PT / INR', 1, 45000, 45000, '2026-11-29 06:55:30.492173+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (79, 39, 'investigation', 34, 'ECG (12-lead)', 1, 30000, 30000, '2026-11-29 06:55:30.492173+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (84, 40, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-04 06:55:30.562567+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (85, 41, 'investigation', 35, 'X-Ray Pelvis with Both Hips', 1, 50000, 50000, '2026-12-04 06:55:30.571568+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (86, 41, 'investigation', 36, 'Complete Blood Count', 1, 30000, 30000, '2026-12-04 06:55:30.571568+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (87, 42, 'investigation', 37, 'HIV, HBsAg, HCV (screen)', 1, 90000, 90000, '2026-12-04 06:55:30.600891+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (88, 42, 'investigation', 38, 'PT / INR', 1, 45000, 45000, '2026-12-04 06:55:30.600891+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (89, 42, 'investigation', 39, 'ECG (12-lead)', 1, 30000, 30000, '2026-12-04 06:55:30.600891+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (95, 44, 'investigation', 40, 'X-Ray Pelvis with Both Hips', 1, 50000, 50000, '2026-12-11 06:55:30.671963+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (96, 44, 'investigation', 41, 'ECG (12-lead)', 1, 30000, 30000, '2026-12-11 06:55:30.671963+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (97, 45, 'investigation', 42, 'HIV, HBsAg, HCV (screen)', 1, 90000, 90000, '2026-12-11 06:55:30.69952+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (98, 45, 'investigation', 43, 'PT / INR', 1, 45000, 45000, '2026-12-11 06:55:30.69952+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (112, 52, 'consult', NULL, 'Consultation – Dr. Lakshmi Priya', 1, 70000, 70000, '2026-11-28 06:55:30.892394+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (118, 55, 'consult', NULL, 'Consultation – Dr. Lakshmi Priya', 1, 70000, 70000, '2026-12-15 06:55:30.965885+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (124, 58, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-15 06:55:31.034632+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (137, 61, 'package', 4, 'ACL Reconstruction (arthroscopic) (package)', 1, 9500000, 9500000, '2026-12-17 06:55:31.157353+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (138, 62, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-18 08:29:31.288633+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (139, 63, 'pharmacy', 51, 'Aceclofenac + Paracetamol 100/325 mg', 10, 600, 6000, '2026-12-18 08:29:31.3029+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (140, 63, 'pharmacy', 52, 'Pantoprazole 40 mg', 5, 800, 4000, '2026-12-18 08:29:31.3029+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (141, 64, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-18 08:41:31.311202+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (142, 65, 'pharmacy', 53, 'Aceclofenac + Paracetamol 100/325 mg', 10, 600, 6000, '2026-12-18 08:41:31.322175+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (143, 65, 'pharmacy', 54, 'Pantoprazole 40 mg', 5, 800, 4000, '2026-12-18 08:41:31.322175+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (144, 66, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-18 08:53:31.328896+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (150, 71, 'investigation', 70, 'TSH', 1, 35000, 35000, '2026-12-18 09:29:31.385956+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (151, 71, 'investigation', 71, 'Prolactin', 1, 60000, 60000, '2026-12-18 09:29:31.385956+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (152, 71, 'investigation', 72, 'USG Pelvis (TVS)', 1, 100000, 100000, '2026-12-18 09:29:31.385956+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (153, 72, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-18 09:41:31.408858+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (156, 74, 'consult', NULL, 'Consultation – Dr. Lakshmi Priya', 1, 70000, 70000, '2026-12-18 09:53:31.433092+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (162, 77, 'investigation', 79, 'X-Ray Pelvis with Both Hips', 1, 50000, 50000, '2026-12-18 10:05:31.473146+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (163, 77, 'investigation', 80, 'Complete Blood Count', 1, 30000, 30000, '2026-12-18 10:05:31.473146+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (164, 77, 'investigation', 81, 'ESR', 1, 15000, 15000, '2026-12-18 10:05:31.473146+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (165, 78, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-18 10:17:31.481526+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (166, 79, 'investigation', 82, 'Complete Blood Count', 1, 30000, 30000, '2026-12-18 10:17:31.497938+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (167, 79, 'investigation', 83, 'HIV, HBsAg, HCV (screen)', 1, 90000, 90000, '2026-12-18 10:17:31.497938+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (168, 79, 'investigation', 84, 'PT / INR', 1, 45000, 45000, '2026-12-18 10:17:31.497938+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (172, 81, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-18 10:41:31.537305+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (173, 82, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-18 10:53:31.54719+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (175, 84, 'consult', NULL, 'Consultation – Dr. Lakshmi Priya', 1, 70000, 70000, '2026-12-18 11:17:31.560695+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (178, 87, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-18 11:53:31.581555+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (179, 88, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-18 12:05:31.587201+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (1, 1, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-11-22 06:55:29.715858+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (8, 8, 'investigation', 1, 'Complete Blood Count', 1, 30000, 30000, '2026-11-21 06:55:29.83677+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (9, 8, 'investigation', 2, 'X-Ray Knee AP/Lat', 1, 45000, 45000, '2026-11-21 06:55:29.83677+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (10, 8, 'investigation', 3, 'Vitamin D (25-OH)', 1, 120000, 120000, '2026-11-21 06:55:29.83677+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (11, 9, 'pharmacy', 12, 'Aceclofenac + Paracetamol 100/325 mg', 10, 600, 6000, '2026-11-21 06:55:29.887439+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (12, 9, 'pharmacy', 13, 'Pantoprazole 40 mg', 5, 800, 4000, '2026-11-21 06:55:29.887439+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (13, 9, 'pharmacy', 14, 'Calcium + Vit D3 500 mg/250 IU', 30, 700, 21000, '2026-11-21 06:55:29.887439+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (27, 15, 'pharmacy', 19, 'Pantoprazole 40 mg', 5, 800, 4000, '2026-11-26 06:55:30.051614+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (28, 15, 'pharmacy', 20, 'Calcium + Vit D3 500 mg/250 IU', 30, 700, 21000, '2026-11-26 06:55:30.051614+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (80, 39, 'package', 1, 'Total Knee Replacement (unilateral) (package)', 1, 18500000, 18500000, '2026-11-29 06:55:30.518035+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (81, 39, 'pharmacy', 40, 'Enoxaparin 40 mg', 5, 42000, 210000, '2026-11-29 06:55:30.538263+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (82, 39, 'pharmacy', 41, 'Ceftriaxone 1 g', 6, 6500, 39000, '2026-11-29 06:55:30.538263+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (83, 39, 'bed', 1, 'Ortho General Ward – Bed OG-01 (5 days)', 5, 120000, 600000, '2026-11-29 06:55:30.550898+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (90, 42, 'package', 2, 'Total Hip Replacement (package)', 1, 21000000, 21000000, '2026-12-04 06:55:30.625121+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (91, 42, 'pharmacy', 42, 'Enoxaparin 40 mg', 5, 42000, 210000, '2026-12-04 06:55:30.642605+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (92, 42, 'pharmacy', 43, 'Ceftriaxone 1 g', 6, 6500, 39000, '2026-12-04 06:55:30.642605+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (93, 42, 'bed', 2, 'Ortho General Ward – Bed OG-01 (6 days)', 6, 120000, 720000, '2026-12-04 06:55:30.651552+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (94, 43, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-11 06:55:30.660974+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (99, 45, 'bed', 3, 'Ortho General Ward – Bed OG-01 (2 days)', 2, 120000, 240000, '2026-12-11 06:55:30.723989+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (100, 46, 'consult', NULL, 'Consultation – Dr. Lakshmi Priya', 1, 70000, 70000, '2026-11-24 06:55:30.745119+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (101, 47, 'investigation', 44, 'Anti-Müllerian Hormone', 1, 180000, 180000, '2026-11-24 06:55:30.756672+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (102, 47, 'investigation', 45, 'TSH', 1, 35000, 35000, '2026-11-24 06:55:30.756672+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (103, 47, 'investigation', 46, 'USG Pelvis (TVS)', 1, 100000, 100000, '2026-11-24 06:55:30.756672+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (104, 47, 'investigation', 47, 'Semen Analysis (WHO 2021)', 1, 70000, 70000, '2026-11-24 06:55:30.756672+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (105, 48, 'pharmacy', 44, 'Folic Acid 5 mg', 30, 200, 6000, '2026-11-24 06:55:30.801785+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (106, 49, 'consult', NULL, 'Consultation – Dr. Lakshmi Priya', 1, 70000, 70000, '2026-12-08 06:55:30.823799+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (107, 50, 'investigation', 48, 'Anti-Müllerian Hormone', 1, 180000, 180000, '2026-12-08 06:55:30.830917+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (108, 50, 'investigation', 49, 'TSH', 1, 35000, 35000, '2026-12-08 06:55:30.830917+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (109, 50, 'investigation', 50, 'USG Pelvis (TVS)', 1, 100000, 100000, '2026-12-08 06:55:30.830917+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (110, 50, 'investigation', 51, 'Semen Analysis (WHO 2021)', 1, 70000, 70000, '2026-12-08 06:55:30.830917+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (111, 51, 'pharmacy', 45, 'Folic Acid 5 mg', 30, 200, 6000, '2026-12-08 06:55:30.873969+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (113, 53, 'investigation', 52, 'Anti-Müllerian Hormone', 1, 180000, 180000, '2026-11-28 06:55:30.899158+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (114, 53, 'investigation', 53, 'TSH', 1, 35000, 35000, '2026-11-28 06:55:30.899158+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (115, 53, 'investigation', 54, 'USG Pelvis (TVS)', 1, 100000, 100000, '2026-11-28 06:55:30.899158+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (116, 53, 'investigation', 55, 'Semen Analysis (WHO 2021)', 1, 70000, 70000, '2026-11-28 06:55:30.899158+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (117, 54, 'pharmacy', 46, 'Folic Acid 5 mg', 30, 200, 6000, '2026-11-28 06:55:30.943524+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (119, 56, 'investigation', 56, 'Anti-Müllerian Hormone', 1, 180000, 180000, '2026-12-15 06:55:30.973526+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (120, 56, 'investigation', 57, 'TSH', 1, 35000, 35000, '2026-12-15 06:55:30.973526+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (121, 56, 'investigation', 58, 'USG Pelvis (TVS)', 1, 100000, 100000, '2026-12-15 06:55:30.973526+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (122, 56, 'investigation', 59, 'Semen Analysis (WHO 2021)', 1, 70000, 70000, '2026-12-15 06:55:30.973526+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (123, 57, 'pharmacy', 47, 'Folic Acid 5 mg', 30, 200, 6000, '2026-12-15 06:55:31.016048+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (125, 59, 'investigation', 60, 'Complete Blood Count', 1, 30000, 30000, '2026-12-15 06:55:31.045413+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (126, 59, 'investigation', 61, 'HIV, HBsAg, HCV (screen)', 1, 90000, 90000, '2026-12-15 06:55:31.045413+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (127, 59, 'investigation', 62, 'PT / INR', 1, 45000, 45000, '2026-12-15 06:55:31.045413+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (128, 59, 'investigation', 63, 'ECG (12-lead)', 1, 30000, 30000, '2026-12-15 06:55:31.045413+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (129, 59, 'package', 3, 'Total Knee Replacement (unilateral) (package)', 1, 18500000, 18500000, '2026-12-15 06:55:31.089317+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (130, 59, 'pharmacy', 48, 'Enoxaparin 40 mg', 5, 42000, 210000, '2026-12-15 06:55:31.110985+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (131, 59, 'pharmacy', 49, 'Paracetamol 650 mg', 15, 200, 3000, '2026-12-15 06:55:31.110985+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (132, 60, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-17 06:55:31.11932+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (133, 61, 'investigation', 64, 'Complete Blood Count', 1, 30000, 30000, '2026-12-17 06:55:31.129554+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (134, 61, 'investigation', 65, 'HIV, HBsAg, HCV (screen)', 1, 90000, 90000, '2026-12-17 06:55:31.129554+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (135, 61, 'investigation', 66, 'PT / INR', 1, 45000, 45000, '2026-12-17 06:55:31.129554+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (136, 61, 'investigation', 67, 'ECG (12-lead)', 1, 30000, 30000, '2026-12-17 06:55:31.129554+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (145, 67, 'consult', NULL, 'Consultation – Dr. Lakshmi Priya', 1, 70000, 70000, '2026-12-18 09:05:31.340843+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (146, 68, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-18 09:17:31.352487+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (147, 69, 'investigation', 68, 'Complete Blood Count', 1, 30000, 30000, '2026-12-18 09:17:31.359089+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (148, 69, 'investigation', 69, 'X-Ray Knee AP/Lat', 1, 45000, 45000, '2026-12-18 09:17:31.359089+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (149, 70, 'consult', NULL, 'Consultation – Dr. Lakshmi Priya', 1, 70000, 70000, '2026-12-18 09:29:31.380008+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (154, 73, 'investigation', 73, 'Complete Blood Count', 1, 30000, 30000, '2026-12-18 09:41:31.417438+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (155, 73, 'investigation', 74, 'MRI LS Spine', 1, 700000, 700000, '2026-12-18 09:41:31.417438+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (157, 75, 'investigation', 75, 'Anti-Müllerian Hormone', 1, 180000, 180000, '2026-12-18 09:53:31.439078+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (158, 75, 'investigation', 76, 'FSH', 1, 60000, 60000, '2026-12-18 09:53:31.439078+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (159, 75, 'investigation', 77, 'LH', 1, 60000, 60000, '2026-12-18 09:53:31.439078+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (160, 75, 'investigation', 78, 'Follicular Study (per scan)', 1, 60000, 60000, '2026-12-18 09:53:31.439078+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (161, 76, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-18 10:05:31.465366+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (169, 79, 'package', 5, 'Fracture Fixation – ORIF (package)', 1, 6500000, 6500000, '2026-12-18 10:17:31.506325+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (170, 80, 'investigation', 85, 'X-Ray Knee AP/Lat', 1, 45000, 45000, '2026-12-18 10:29:31.530498+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (171, 80, 'investigation', 86, 'Complete Blood Count', 1, 30000, 30000, '2026-12-18 10:29:31.530498+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (174, 83, 'consult', NULL, 'Consultation – Dr. Shivashankar Rao', 1, 50000, 50000, '2026-12-18 11:05:31.55392+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (176, 85, 'consult', NULL, 'Consultation – Dr. Lakshmi Priya', 1, 70000, 70000, '2026-12-18 11:29:31.568057+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (177, 86, 'consult', NULL, 'Consultation – Dr. Lakshmi Priya', 1, 70000, 70000, '2026-12-18 11:41:31.575177+05:30');
INSERT INTO public.bill_items (id, bill_id, kind, ref_id, description, qty, unit_price, amount, created_at) OVERRIDING SYSTEM VALUE VALUES (180, 89, 'consult', NULL, 'Consultation – Dr. Lakshmi Priya', 1, 70000, 70000, '2026-12-18 12:17:31.597026+05:30');


--
-- Data for Name: bills; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (10, 'B2612-000010', 8, 8, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-11-23 06:55:29.901404+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (13, 'B2612-000013', 9, 9, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-11-26 06:55:29.968139+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (16, 'B2612-000016', 10, 10, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-11-28 06:55:30.068645+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (19, 'B2612-000019', 11, 11, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-01 06:55:30.13587+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (22, 'B2612-000022', 12, 12, 'OP', 'open', 70000, 0, 70000, 70000, 4, '2026-12-02 06:55:30.183857+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (25, 'B2612-000025', 13, 13, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-05 06:55:30.240607+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (28, 'B2612-000028', 14, 14, 'OP', 'open', 70000, 0, 70000, 70000, 4, '2026-12-07 06:55:30.289595+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (31, 'B2612-000031', 15, 15, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-10 06:55:30.347994+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (34, 'B2612-000034', 16, 16, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-14 06:55:30.402802+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (46, 'B2612-000046', 20, 23, 'OP', 'open', 70000, 0, 70000, 70000, 4, '2026-11-24 06:55:30.745119+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (49, 'B2612-000049', 22, 24, 'OP', 'open', 70000, 0, 70000, 70000, 4, '2026-12-08 06:55:30.823799+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (52, 'B2612-000052', 24, 25, 'OP', 'open', 70000, 0, 70000, 70000, 4, '2026-11-28 06:55:30.892394+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (55, 'B2612-000055', 26, 26, 'OP', 'open', 70000, 0, 70000, 70000, 4, '2026-12-15 06:55:30.965885+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (26, 'B2612-000026', 13, 13, 'OP', 'final', 100000, 0, 100000, 100000, 2, '2026-12-05 06:55:30.248945+05:30', '2026-12-05 06:55:30.254487+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (1, 'B2612-000001', 1, 1, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-11-22 06:55:29.715858+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (27, 'B2612-000027', 13, 13, 'PHARMACY', 'final', 31000, 0, 31000, 31000, 12, '2026-12-05 06:55:30.280516+05:30', '2026-12-05 06:55:30.280516+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (2, 'B2612-000002', 2, 2, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-11-24 06:55:29.745048+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (3, 'B2612-000003', 3, 3, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-11-27 06:55:29.761599+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (38, 'B2612-000038', 17, 17, 'OP', 'final', 75000, 0, 75000, 75000, 2, '2026-11-29 06:55:30.465184+05:30', '2026-11-29 06:55:30.470962+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (4, 'B2612-000004', 4, 4, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-03 06:55:29.779508+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (14, 'B2612-000014', 9, 9, 'OP', 'final', 155000, 0, 155000, 155000, 2, '2026-11-26 06:55:29.982414+05:30', '2026-11-26 06:55:29.989969+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (5, 'B2612-000005', 5, 5, 'OP', 'open', 70000, 0, 70000, 70000, 4, '2026-12-06 06:55:29.794334+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (15, 'B2612-000015', 9, 9, 'PHARMACY', 'final', 31000, 0, 31000, 31000, 12, '2026-11-26 06:55:30.051614+05:30', '2026-11-26 06:55:30.051614+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (6, 'B2612-000006', 6, 6, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-09 06:55:29.809748+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (39, 'B2612-000039', 17, 18, 'IP', 'final', 19514000, 0, 19514000, 19514000, 2, '2026-11-29 06:55:30.492173+05:30', '2026-11-29 06:55:30.550898+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (37, 'B2612-000037', 17, 17, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-11-29 06:55:30.457954+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (7, 'B2612-000007', 7, 7, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-11-21 06:55:29.828384+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (8, 'B2612-000008', 7, 7, 'OP', 'final', 195000, 0, 195000, 195000, 2, '2026-11-21 06:55:29.83677+05:30', '2026-11-21 06:55:29.848723+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (9, 'B2612-000009', 7, 7, 'PHARMACY', 'final', 31000, 0, 31000, 31000, 12, '2026-11-21 06:55:29.887439+05:30', '2026-11-21 06:55:29.887439+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (17, 'B2612-000017', 10, 10, 'OP', 'final', 205000, 0, 205000, 205000, 2, '2026-11-28 06:55:30.077072+05:30', '2026-11-28 06:55:30.083302+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (18, 'B2612-000018', 10, 10, 'PHARMACY', 'final', 31000, 0, 31000, 31000, 12, '2026-11-28 06:55:30.116958+05:30', '2026-11-28 06:55:30.116958+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (29, 'B2612-000029', 14, 14, 'OP', 'final', 400000, 0, 400000, 400000, 3, '2026-12-07 06:55:30.296428+05:30', '2026-12-07 06:55:30.306449+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (11, 'B2612-000011', 8, 8, 'OP', 'final', 730000, 0, 730000, 730000, 2, '2026-11-23 06:55:29.91282+05:30', '2026-11-23 06:55:29.924946+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (12, 'B2612-000012', 8, 8, 'PHARMACY', 'final', 31000, 0, 31000, 31000, 12, '2026-11-23 06:55:29.956679+05:30', '2026-11-23 06:55:29.956679+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (30, 'B2612-000030', 14, 14, 'PHARMACY', 'final', 13500, 0, 13500, 13500, 12, '2026-12-07 06:55:30.340044+05:30', '2026-12-07 06:55:30.340044+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (53, 'B2612-000053', 24, 25, 'OP', 'final', 385000, 0, 385000, 385000, 3, '2026-11-28 06:55:30.899158+05:30', '2026-11-28 06:55:30.907894+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (54, 'B2612-000054', 24, 25, 'PHARMACY', 'final', 6000, 0, 6000, 6000, 12, '2026-11-28 06:55:30.943524+05:30', '2026-11-28 06:55:30.943524+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (32, 'B2612-000032', 15, 15, 'OP', 'final', 650000, 0, 650000, 650000, 2, '2026-12-10 06:55:30.354525+05:30', '2026-12-10 06:55:30.362022+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (20, 'B2612-000020', 11, 11, 'OP', 'final', 55000, 0, 55000, 55000, 2, '2026-12-01 06:55:30.143399+05:30', '2026-12-01 06:55:30.148857+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (21, 'B2612-000021', 11, 11, 'PHARMACY', 'final', 31000, 0, 31000, 31000, 12, '2026-12-01 06:55:30.172457+05:30', '2026-12-01 06:55:30.172457+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (33, 'B2612-000033', 15, 15, 'PHARMACY', 'final', 31000, 0, 31000, 31000, 12, '2026-12-10 06:55:30.393362+05:30', '2026-12-10 06:55:30.393362+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (48, 'B2612-000048', 20, 23, 'PHARMACY', 'final', 6000, 0, 6000, 6000, 12, '2026-11-24 06:55:30.801785+05:30', '2026-11-24 06:55:30.801785+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (23, 'B2612-000023', 12, 12, 'OP', 'final', 375000, 0, 375000, 375000, 3, '2026-12-02 06:55:30.191943+05:30', '2026-12-02 06:55:30.198649+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (24, 'B2612-000024', 12, 12, 'PHARMACY', 'final', 13500, 0, 13500, 13500, 12, '2026-12-02 06:55:30.232173+05:30', '2026-12-02 06:55:30.232173+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (47, 'B2612-000047', 20, 23, 'OP', 'final', 385000, 0, 385000, 385000, 3, '2026-11-24 06:55:30.756672+05:30', '2026-11-24 06:55:30.766071+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (35, 'B2612-000035', 16, 16, 'OP', 'final', 40000, 0, 40000, 40000, 2, '2026-12-14 06:55:30.412256+05:30', '2026-12-14 06:55:30.419618+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (36, 'B2612-000036', 16, 16, 'PHARMACY', 'final', 31000, 0, 31000, 31000, 12, '2026-12-14 06:55:30.447175+05:30', '2026-12-14 06:55:30.447175+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (59, 'B2612-000059', 28, 28, 'IP', 'open', 18908000, 0, 18908000, 6000000, 2, '2026-12-15 06:55:31.045413+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (41, 'B2612-000041', 18, 19, 'OP', 'final', 80000, 0, 80000, 80000, 2, '2026-12-04 06:55:30.571568+05:30', '2026-12-04 06:55:30.578639+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (42, 'B2612-000042', 18, 20, 'IP', 'final', 22134000, 0, 22134000, 22134000, 2, '2026-12-04 06:55:30.600891+05:30', '2026-12-04 06:55:30.651552+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (40, 'B2612-000040', 18, 19, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-04 06:55:30.562567+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (58, 'B2612-000058', 28, 27, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-15 06:55:31.034632+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (50, 'B2612-000050', 22, 24, 'OP', 'final', 385000, 0, 385000, 385000, 3, '2026-12-08 06:55:30.830917+05:30', '2026-12-08 06:55:30.837758+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (51, 'B2612-000051', 22, 24, 'PHARMACY', 'final', 6000, 0, 6000, 6000, 12, '2026-12-08 06:55:30.873969+05:30', '2026-12-08 06:55:30.873969+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (44, 'B2612-000044', 19, 21, 'OP', 'final', 80000, 0, 80000, 80000, 2, '2026-12-11 06:55:30.671963+05:30', '2026-12-11 06:55:30.680337+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (45, 'B2612-000045', 19, 22, 'IP', 'final', 375000, 0, 375000, 375000, 2, '2026-12-11 06:55:30.69952+05:30', '2026-12-11 06:55:30.723989+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (43, 'B2612-000043', 19, 21, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-11 06:55:30.660974+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (56, 'B2612-000056', 26, 26, 'OP', 'final', 385000, 0, 385000, 385000, 3, '2026-12-15 06:55:30.973526+05:30', '2026-12-15 06:55:30.982799+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (57, 'B2612-000057', 26, 26, 'PHARMACY', 'final', 6000, 0, 6000, 6000, 12, '2026-12-15 06:55:31.016048+05:30', '2026-12-15 06:55:31.016048+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (60, 'B2612-000060', 29, 29, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-17 06:55:31.11932+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (61, 'B2612-000061', 29, 30, 'IP', 'open', 9695000, 0, 9695000, 6000000, 2, '2026-12-17 06:55:31.129554+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (67, 'B2612-000067', 33, 34, 'OP', 'open', 70000, 0, 70000, 70000, 4, '2026-12-18 09:05:31.340843+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (68, 'B2612-000068', 34, 35, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-18 09:17:31.352487+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (70, 'B2612-000070', 35, 36, 'OP', 'open', 70000, 0, 70000, 70000, 4, '2026-12-18 09:29:31.380008+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (69, 'B2612-000069', 34, 35, 'OP', 'final', 75000, 0, 75000, 75000, 2, '2026-12-18 09:17:31.359089+05:30', '2026-12-18 09:17:31.364503+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (76, 'B2612-000076', 38, 39, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-18 10:05:31.465366+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (73, 'B2612-000073', 36, 37, 'OP', 'final', 730000, 0, 730000, 730000, 2, '2026-12-18 09:41:31.417438+05:30', '2026-12-18 09:41:31.422085+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (75, 'B2612-000075', 37, 38, 'OP', 'final', 360000, 0, 360000, 360000, 3, '2026-12-18 09:53:31.439078+05:30', '2026-12-18 09:53:31.444455+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (83, 'B2612-000083', 43, 45, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-18 11:05:31.55392+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (80, 'B2612-000080', 40, 42, 'IP', 'open', 75000, 0, 75000, 1000000, 4, '2026-12-18 10:29:31.525512+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (85, 'B2612-000085', 45, 47, 'OP', 'open', 70000, 0, 70000, 70000, 4, '2026-12-18 11:29:31.568057+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (86, 'B2612-000086', 46, 48, 'OP', 'open', 70000, 0, 70000, 70000, 4, '2026-12-18 11:41:31.575177+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (89, 'B2612-000089', 49, 51, 'OP', 'open', 70000, 0, 70000, 70000, 4, '2026-12-18 12:17:31.597026+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (62, 'B2612-000062', 30, 31, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-18 08:29:31.288633+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (87, 'B2612-000087', 47, 49, 'OP', 'open', 50000, 0, 50000, 0, 4, '2026-12-18 11:53:31.581555+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (63, 'B2612-000063', 30, 31, 'PHARMACY', 'final', 10000, 0, 10000, 10000, 12, '2026-12-18 08:29:31.3029+05:30', '2026-12-18 08:29:31.3029+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (88, 'B2612-000088', 48, 50, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-18 12:05:31.587201+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (64, 'B2612-000064', 31, 32, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-18 08:41:31.311202+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (65, 'B2612-000065', 31, 32, 'PHARMACY', 'final', 10000, 0, 10000, 10000, 12, '2026-12-18 08:41:31.322175+05:30', '2026-12-18 08:41:31.322175+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (66, 'B2612-000066', 32, 33, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-18 08:53:31.328896+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (71, 'B2612-000071', 35, 36, 'OP', 'final', 195000, 0, 195000, 195000, 3, '2026-12-18 09:29:31.385956+05:30', '2026-12-18 09:29:31.39098+05:30');
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (72, 'B2612-000072', 36, 37, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-18 09:41:31.408858+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (74, 'B2612-000074', 37, 38, 'OP', 'open', 70000, 0, 70000, 70000, 4, '2026-12-18 09:53:31.433092+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (77, 'B2612-000077', 38, 39, 'OP', 'open', 95000, 0, 95000, 0, 2, '2026-12-18 10:05:31.473146+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (78, 'B2612-000078', 39, 40, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-18 10:17:31.481526+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (79, 'B2612-000079', 39, 41, 'IP', 'open', 6665000, 0, 6665000, 2000000, 2, '2026-12-18 10:17:31.497938+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (81, 'B2612-000081', 41, 43, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-18 10:41:31.537305+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (82, 'B2612-000082', 42, 44, 'OP', 'open', 50000, 0, 50000, 50000, 4, '2026-12-18 10:53:31.54719+05:30', NULL);
INSERT INTO public.bills (id, bill_no, patient_id, encounter_id, kind, status, gross, discount, net, paid, created_by, created_at, finalized_at) OVERRIDING SYSTEM VALUE VALUES (84, 'B2612-000084', 44, 46, 'OP', 'open', 70000, 0, 70000, 70000, 4, '2026-12-18 11:17:31.560695+05:30', NULL);


--
-- Data for Name: clinical_notes_202611; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (1, 1, 1, 2, 'consult', '{"bp": "124/80", "pulse": 78}', 'Neck pain for 3 weeks', NULL, 'Cervical spondylosis', NULL, 'Medicines and exercises', '2026-11-22 06:55:29.737596+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (2, 2, 2, 2, 'consult', '{"bp": "124/80", "pulse": 78}', 'Heel pain on waking', NULL, 'Plantar fasciitis', NULL, 'Medicines and exercises', '2026-11-24 06:55:29.755646+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (3, 3, 3, 2, 'consult', '{"bp": "124/80", "pulse": 78}', 'Ankle twisted while playing', NULL, 'Grade I ankle sprain', NULL, 'Medicines and exercises', '2026-11-27 06:55:29.770726+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (7, 7, 7, 2, 'consult', '{"bp": "130/84", "pulse": 80}', 'Both knees pain on climbing stairs', 'Examined', 'Osteoarthritis both knees, Vit D deficiency?', NULL, NULL, '2026-11-21 06:55:29.83677+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (8, 7, 7, 2, 'revisit', NULL, NULL, NULL, 'Osteoarthritis both knees, Vit D deficiency', NULL, 'Medicines, review in 2 weeks', '2026-11-21 06:55:29.879304+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (9, 8, 8, 2, 'consult', '{"bp": "130/84", "pulse": 80}', 'Low back pain radiating to left leg', 'Examined', 'L4-L5 disc prolapse?', NULL, NULL, '2026-11-23 06:55:29.91282+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (10, 8, 8, 2, 'revisit', NULL, NULL, NULL, 'L4-L5 disc prolapse – conservative', NULL, 'Medicines, review in 2 weeks', '2026-11-23 06:55:29.950055+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (11, 9, 9, 2, 'consult', '{"bp": "130/84", "pulse": 80}', 'Joint pains, morning stiffness', 'Examined', 'Inflammatory arthritis?', NULL, NULL, '2026-11-26 06:55:29.982414+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (12, 9, 9, 2, 'revisit', NULL, NULL, NULL, 'Inflammatory arthritis – rule out RA', NULL, 'Medicines, review in 2 weeks', '2026-11-26 06:55:30.044766+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (13, 10, 10, 2, 'consult', '{"bp": "130/84", "pulse": 80}', 'Back pain, height loss', 'Examined', 'Osteoporotic spine?', NULL, NULL, '2026-11-28 06:55:30.077072+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (14, 10, 10, 2, 'revisit', NULL, NULL, NULL, 'Osteoporotic spine', NULL, 'Medicines, review in 2 weeks', '2026-11-28 06:55:30.110775+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (27, 17, 17, 2, 'consult', NULL, 'Right knee pain 2 years, unable to walk 200 m', NULL, 'Primary OA right knee, grade IV', NULL, NULL, '2026-11-29 06:55:30.465184+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (28, 17, 17, 2, 'revisit', NULL, NULL, NULL, 'Primary OA right knee, grade IV', NULL, 'Admit for Total Knee Replacement', '2026-11-29 06:55:30.492173+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (29, 18, 17, 2, 'op_note', NULL, NULL, 'Total Knee Replacement done under spinal anaesthesia. Uneventful.', NULL, NULL, 'IV antibiotics 48 h, DVT prophylaxis, physio from day 1', '2026-11-29 06:55:30.527111+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (30, 18, 17, 2, 'ip_daily', '{"bp": "128/78", "temp": 99, "pulse": 82}', NULL, 'POD1: comfortable, drain 90 ml, started physio', NULL, NULL, 'Continue antibiotics', '2026-11-29 06:55:30.530336+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (31, 18, 17, 6, 'nursing', '{"bp": "122/76", "spo2": 98, "pulse": 76}', NULL, 'Wound dry, mobilised with walker', NULL, NULL, NULL, '2026-11-29 06:55:30.532485+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (32, 18, 17, 2, 'discharge_summary', NULL, NULL, NULL, 'Primary OA right knee, grade IV', NULL, 'Total Knee Replacement done. Walking with walker. Suture removal on day 14. Physio daily.', '2026-11-29 06:55:30.550898+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (42, 23, 20, 3, 'consult', NULL, 'Infertility 6 yrs', NULL, 'primary infertility – evaluate', NULL, NULL, '2026-11-24 06:55:30.756672+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (43, 23, 20, 3, 'revisit', NULL, NULL, NULL, 'Primary infertility', NULL, 'antagonist protocol IVF', '2026-11-24 06:55:30.796597+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (46, 25, 24, 3, 'consult', NULL, 'Infertility 8 yrs', NULL, 'secondary infertility – evaluate', NULL, NULL, '2026-11-28 06:55:30.899158+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (47, 25, 24, 3, 'revisit', NULL, NULL, NULL, 'Secondary infertility', NULL, 'long agonist protocol IVF', '2026-11-28 06:55:30.938672+05:30');


--
-- Data for Name: clinical_notes_202612; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (4, 4, 4, 2, 'consult', '{"bp": "124/80", "pulse": 78}', 'Shoulder pain lifting arm', NULL, 'Frozen shoulder (early)', NULL, 'Medicines and exercises', '2026-12-03 06:55:29.788671+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (5, 5, 5, 3, 'consult', '{"bp": "124/80", "pulse": 78}', 'Irregular periods, planning pregnancy', NULL, 'PCOS – lifestyle and ovulation induction plan', NULL, 'Medicines and exercises', '2026-12-06 06:55:29.803667+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (6, 6, 6, 2, 'consult', '{"bp": "124/80", "pulse": 78}', 'Tennis elbow pain', NULL, 'Lateral epicondylitis', NULL, 'Medicines and exercises', '2026-12-09 06:55:29.821132+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (15, 11, 11, 2, 'consult', '{"bp": "130/84", "pulse": 80}', 'Shoulder pain at night', 'Examined', 'Rotator cuff tendinitis?', NULL, NULL, '2026-12-01 06:55:30.143399+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (16, 11, 11, 2, 'revisit', NULL, NULL, NULL, 'Rotator cuff tendinitis', NULL, 'Medicines, review in 2 weeks', '2026-12-01 06:55:30.166868+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (17, 12, 12, 3, 'consult', '{"bp": "130/84", "pulse": 80}', 'Unable to conceive 3 years', 'Examined', 'Primary infertility?', NULL, NULL, '2026-12-02 06:55:30.191943+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (18, 12, 12, 3, 'revisit', NULL, NULL, NULL, 'Primary infertility – evaluation complete, plan IUI', NULL, 'Medicines, review in 2 weeks', '2026-12-02 06:55:30.227756+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (19, 13, 13, 2, 'consult', '{"bp": "130/84", "pulse": 80}', 'Knee swelling', 'Examined', 'Gouty arthritis knee?', NULL, NULL, '2026-12-05 06:55:30.248945+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (20, 13, 13, 2, 'revisit', NULL, NULL, NULL, 'Gouty arthritis knee', NULL, 'Medicines, review in 2 weeks', '2026-12-05 06:55:30.275797+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (21, 14, 14, 3, 'consult', '{"bp": "130/84", "pulse": 80}', 'Secondary infertility 2 years', 'Examined', 'Secondary infertility, tubal check advised?', NULL, NULL, '2026-12-07 06:55:30.296428+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (22, 14, 14, 3, 'revisit', NULL, NULL, NULL, 'Secondary infertility, tubal check advised', NULL, 'Medicines, review in 2 weeks', '2026-12-07 06:55:30.335333+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (23, 15, 15, 2, 'consult', '{"bp": "130/84", "pulse": 80}', 'Pain and clicking in knee after sports', 'Examined', 'ACL tear?', NULL, NULL, '2026-12-10 06:55:30.354525+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (24, 15, 15, 2, 'revisit', NULL, NULL, NULL, 'ACL tear – planned for reconstruction later', NULL, 'Medicines, review in 2 weeks', '2026-12-10 06:55:30.379524+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (25, 16, 16, 2, 'consult', '{"bp": "130/84", "pulse": 80}', 'Hand numbness at night', 'Examined', 'Carpal tunnel syndrome?', NULL, NULL, '2026-12-14 06:55:30.412256+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (26, 16, 16, 2, 'revisit', NULL, NULL, NULL, 'Carpal tunnel syndrome', NULL, 'Medicines, review in 2 weeks', '2026-12-14 06:55:30.442169+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (33, 19, 18, 2, 'consult', NULL, 'Fall at home, unable to stand', NULL, 'Fracture neck of femur (left)', NULL, NULL, '2026-12-04 06:55:30.571568+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (34, 19, 18, 2, 'revisit', NULL, NULL, NULL, 'Fracture neck of femur (left)', NULL, 'Admit for Total Hip Replacement', '2026-12-04 06:55:30.600891+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (35, 20, 18, 2, 'op_note', NULL, NULL, 'Total Hip Replacement done under spinal anaesthesia. Uneventful.', NULL, NULL, 'IV antibiotics 48 h, DVT prophylaxis, physio from day 1', '2026-12-04 06:55:30.63216+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (36, 20, 18, 2, 'ip_daily', '{"bp": "128/78", "temp": 99, "pulse": 82}', NULL, 'POD1: comfortable, drain 90 ml, started physio', NULL, NULL, 'Continue antibiotics', '2026-12-04 06:55:30.634702+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (37, 20, 18, 6, 'nursing', '{"bp": "122/76", "spo2": 98, "pulse": 76}', NULL, 'Wound dry, mobilised with walker', NULL, NULL, NULL, '2026-12-04 06:55:30.636539+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (38, 20, 18, 2, 'discharge_summary', NULL, NULL, NULL, 'Fracture neck of femur (left)', NULL, 'Total Hip Replacement done. Walking with walker. Suture removal on day 14. Physio daily.', '2026-12-04 06:55:30.651552+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (39, 21, 19, 2, 'consult', NULL, 'Fall, hip pain, breathlessness', NULL, 'Fracture neck of femur with cardiac concerns', NULL, NULL, '2026-12-11 06:55:30.671963+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (40, 21, 19, 2, 'revisit', NULL, NULL, NULL, 'Fracture neck of femur with cardiac concerns', NULL, 'Admit, stabilise', '2026-12-11 06:55:30.69952+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (41, 22, 19, 2, 'discharge_summary', NULL, NULL, NULL, NULL, NULL, 'Stabilised, referred with records', '2026-12-11 06:55:30.723989+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (44, 24, 22, 3, 'consult', NULL, 'Infertility 4 yrs', NULL, 'primary infertility – evaluate', NULL, NULL, '2026-12-08 06:55:30.830917+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (45, 24, 22, 3, 'revisit', NULL, NULL, NULL, 'Primary infertility', NULL, 'antagonist protocol IVF', '2026-12-08 06:55:30.869043+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (48, 26, 26, 3, 'consult', NULL, 'Infertility 5 yrs', NULL, 'primary infertility – evaluate', NULL, NULL, '2026-12-15 06:55:30.973526+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (49, 26, 26, 3, 'revisit', NULL, NULL, NULL, 'Primary infertility', NULL, 'FET protocol IVF', '2026-12-15 06:55:31.011194+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (50, 27, 28, 2, 'consult', NULL, 'Severe left knee pain, deformity', NULL, 'Primary OA left knee', NULL, 'Total Knee Replacement', '2026-12-15 06:55:31.045413+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (51, 28, 28, 2, 'op_note', NULL, NULL, 'Cemented TKR, medial parapatellar approach. Tourniquet 70 min.', NULL, NULL, 'IV antibiotics, enoxaparin, physio D1', '2026-12-15 06:55:31.101127+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (52, 28, 28, 2, 'ip_daily', '{"bp": "134/82", "temp": 99.2, "pulse": 84}', NULL, 'POD1: pain 4/10, drain 120 ml', NULL, NULL, 'Remove drain tomorrow', '2026-12-15 06:55:31.103732+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (53, 28, 28, 6, 'nursing', '{"bp": "126/80", "spo2": 97, "pulse": 78}', NULL, 'Walked 10 m with walker', NULL, NULL, NULL, '2026-12-15 06:55:31.105452+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (54, 29, 29, 2, 'consult', NULL, 'Knee gave way playing cricket', NULL, 'ACL tear right knee', NULL, 'ACL Reconstruction', '2026-12-17 06:55:31.129554+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (56, 31, 30, 2, 'consult', NULL, 'Low back pain after lifting', NULL, 'Mechanical low back pain', NULL, NULL, '2026-12-18 08:29:31.296415+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (57, 32, 31, 2, 'consult', NULL, 'Finger injury', NULL, 'Finger sprain', NULL, NULL, '2026-12-18 08:41:31.317535+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (58, 33, 32, 2, 'consult', NULL, 'Knee pain, review', NULL, 'OA knee – medical management', NULL, NULL, '2026-12-18 08:53:31.335563+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (59, 34, 33, 3, 'consult', NULL, 'PCOS follow-up', NULL, 'PCOS on ovulation induction', NULL, NULL, '2026-12-18 09:05:31.347451+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (60, 35, 34, 2, 'consult', NULL, 'Swollen knee after fall', NULL, NULL, NULL, NULL, '2026-12-18 09:17:31.359089+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (62, 37, 36, 2, 'consult', NULL, 'Back pain with tingling', NULL, NULL, NULL, NULL, '2026-12-18 09:41:31.417438+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (63, 38, 37, 3, 'consult', NULL, 'Infertility work-up', NULL, NULL, NULL, NULL, '2026-12-18 09:53:31.439078+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (66, 42, 40, 6, 'nursing', '{"bp": "110/70", "spo2": 97, "pulse": 104}', NULL, 'Splint applied, IV line secured, analgesic given', NULL, NULL, NULL, '2026-12-18 10:29:31.5335+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (55, 30, 29, 6, 'nursing', '{"bp": "118/74", "pulse": 72}', NULL, 'NPO from midnight, consent signed', NULL, NULL, NULL, '2026-12-17 06:55:31.160984+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (61, 36, 35, 3, 'consult', NULL, 'Planning pregnancy, irregular cycles', NULL, NULL, NULL, NULL, '2026-12-18 09:29:31.385956+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (64, 39, 38, 2, 'consult', NULL, 'Hip pain on walking', NULL, NULL, NULL, NULL, '2026-12-18 10:05:31.473146+05:30');
INSERT INTO public.clinical_notes (id, encounter_id, patient_id, author_id, note_type, vitals, complaints, findings, diagnosis, icd10, plan, created_at) OVERRIDING SYSTEM VALUE VALUES (65, 40, 39, 2, 'consult', NULL, NULL, NULL, 'Distal radius fracture (right)', NULL, 'ORIF', '2026-12-18 10:17:31.497938+05:30');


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

INSERT INTO public.couples (id, female_patient_id, male_patient_id, married_years, infertility_type, notes, created_at) OVERRIDING SYSTEM VALUE VALUES (1, 20, 21, 6, 'primary', NULL, '2026-11-24 06:55:30.73959+05:30');
INSERT INTO public.couples (id, female_patient_id, male_patient_id, married_years, infertility_type, notes, created_at) OVERRIDING SYSTEM VALUE VALUES (2, 22, 23, 4, 'primary', NULL, '2026-12-08 06:55:30.821368+05:30');
INSERT INTO public.couples (id, female_patient_id, male_patient_id, married_years, infertility_type, notes, created_at) OVERRIDING SYSTEM VALUE VALUES (3, 24, 25, 8, 'secondary', NULL, '2026-11-28 06:55:30.889236+05:30');
INSERT INTO public.couples (id, female_patient_id, male_patient_id, married_years, infertility_type, notes, created_at) OVERRIDING SYSTEM VALUE VALUES (4, 26, 27, 5, 'primary', NULL, '2026-12-15 06:55:30.963232+05:30');
INSERT INTO public.couples (id, female_patient_id, male_patient_id, married_years, infertility_type, notes, created_at) OVERRIDING SYSTEM VALUE VALUES (5, 44, NULL, 2, 'primary', NULL, '2026-12-18 11:17:31.558374+05:30');


--
-- Data for Name: demo_meta; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.demo_meta (snapshot_date) OVERRIDING SYSTEM VALUE VALUES ('2026-12-18');


--
-- Data for Name: departments; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.departments (id, code, name, name_te, theme_color, consult_fee, revisit_free_days, is_active, id_prefix) OVERRIDING SYSTEM VALUE VALUES (1, 'ORTHO', 'Orthopaedics', 'ఎముకల వైద్యం', '#0EA5E9', 50000, 7, true, 'OR');
INSERT INTO public.departments (id, code, name, name_te, theme_color, consult_fee, revisit_free_days, is_active, id_prefix) OVERRIDING SYSTEM VALUE VALUES (2, 'IVF', 'IVF & Fertility', 'ఐవీఎఫ్ & సంతాన సాఫల్యం', '#EC4899', 70000, 7, true, 'IV');
INSERT INTO public.departments (id, code, name, name_te, theme_color, consult_fee, revisit_free_days, is_active, id_prefix) OVERRIDING SYSTEM VALUE VALUES (3, 'PAED', 'Paediatrics', 'పిల్లల వైద్యం', '#8B5CF6', 40000, 7, true, 'PD');


--
-- Data for Name: embryos; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.embryos (id, cycle_id, embryo_no, day, grade, status, frozen_on, tank, canister, straw) OVERRIDING SYSTEM VALUE VALUES (1, 1, 1, 5, '4AA', 'transferred', NULL, NULL, NULL, NULL);
INSERT INTO public.embryos (id, cycle_id, embryo_no, day, grade, status, frozen_on, tank, canister, straw) OVERRIDING SYSTEM VALUE VALUES (2, 1, 2, 5, '4AB', 'frozen', NULL, 'T1', 'C2', 'S21');
INSERT INTO public.embryos (id, cycle_id, embryo_no, day, grade, status, frozen_on, tank, canister, straw) OVERRIDING SYSTEM VALUE VALUES (3, 1, 3, 5, '3BB', 'frozen', NULL, 'T1', 'C2', 'S22');
INSERT INTO public.embryos (id, cycle_id, embryo_no, day, grade, status, frozen_on, tank, canister, straw) OVERRIDING SYSTEM VALUE VALUES (4, 1, 4, 3, '8c G2', 'discarded', NULL, NULL, NULL, NULL);
INSERT INTO public.embryos (id, cycle_id, embryo_no, day, grade, status, frozen_on, tank, canister, straw) OVERRIDING SYSTEM VALUE VALUES (5, 3, 1, 5, '4AA', 'transferred', NULL, NULL, NULL, NULL);
INSERT INTO public.embryos (id, cycle_id, embryo_no, day, grade, status, frozen_on, tank, canister, straw) OVERRIDING SYSTEM VALUE VALUES (6, 3, 2, 5, '4AB', 'frozen', NULL, 'T1', 'C2', 'S25');
INSERT INTO public.embryos (id, cycle_id, embryo_no, day, grade, status, frozen_on, tank, canister, straw) OVERRIDING SYSTEM VALUE VALUES (7, 3, 3, 5, '3BB', 'frozen', NULL, 'T1', 'C2', 'S26');
INSERT INTO public.embryos (id, cycle_id, embryo_no, day, grade, status, frozen_on, tank, canister, straw) OVERRIDING SYSTEM VALUE VALUES (8, 3, 4, 3, '8c G2', 'discarded', NULL, NULL, NULL, NULL);


--
-- Data for Name: encounter_events_202611; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (1, 1, 'registered', 4, NULL, '2026-11-22 06:55:29.715858+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (2, 1, 'waiting', 4, NULL, '2026-11-22 06:55:29.715858+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (3, 1, 'in_consult', 2, NULL, '2026-11-22 06:55:29.732431+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (4, 1, 'closed', 2, NULL, '2026-11-22 06:55:29.737596+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (5, 2, 'registered', 4, NULL, '2026-11-24 06:55:29.745048+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (6, 2, 'waiting', 4, NULL, '2026-11-24 06:55:29.745048+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (7, 2, 'in_consult', 2, NULL, '2026-11-24 06:55:29.751743+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (8, 2, 'closed', 2, NULL, '2026-11-24 06:55:29.755646+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (9, 3, 'registered', 4, NULL, '2026-11-27 06:55:29.761599+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (10, 3, 'waiting', 4, NULL, '2026-11-27 06:55:29.761599+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (11, 3, 'in_consult', 2, NULL, '2026-11-27 06:55:29.767007+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (12, 3, 'closed', 2, NULL, '2026-11-27 06:55:29.770726+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (25, 7, 'registered', 4, NULL, '2026-11-21 06:55:29.828384+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (26, 7, 'waiting', 4, NULL, '2026-11-21 06:55:29.828384+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (27, 7, 'in_consult', 2, NULL, '2026-11-21 06:55:29.833939+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (28, 7, 'investigations', 2, '3 test(s) ordered', '2026-11-21 06:55:29.83677+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (29, 7, 'revisit_waiting', 11, 'All reports ready', '2026-11-21 06:55:29.869685+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (30, 7, 'in_revisit', 2, NULL, '2026-11-21 06:55:29.875246+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (31, 7, 'pharmacy', 2, NULL, '2026-11-21 06:55:29.879304+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (32, 7, 'closed', 12, 'Medicines collected', '2026-11-21 06:55:29.887439+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (33, 8, 'registered', 4, NULL, '2026-11-23 06:55:29.901404+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (34, 8, 'waiting', 4, NULL, '2026-11-23 06:55:29.901404+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (35, 8, 'in_consult', 2, NULL, '2026-11-23 06:55:29.90847+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (36, 8, 'investigations', 2, '2 test(s) ordered', '2026-11-23 06:55:29.91282+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (37, 8, 'revisit_waiting', 11, 'All reports ready', '2026-11-23 06:55:29.939306+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (38, 8, 'in_revisit', 2, NULL, '2026-11-23 06:55:29.946503+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (39, 8, 'pharmacy', 2, NULL, '2026-11-23 06:55:29.950055+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (40, 8, 'closed', 12, 'Medicines collected', '2026-11-23 06:55:29.956679+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (41, 9, 'registered', 4, NULL, '2026-11-26 06:55:29.968139+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (42, 9, 'waiting', 4, NULL, '2026-11-26 06:55:29.968139+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (43, 9, 'in_consult', 2, NULL, '2026-11-26 06:55:29.979124+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (44, 9, 'investigations', 2, '5 test(s) ordered', '2026-11-26 06:55:29.982414+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (45, 9, 'revisit_waiting', 9, 'All reports ready', '2026-11-26 06:55:30.036405+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (46, 9, 'in_revisit', 2, NULL, '2026-11-26 06:55:30.040559+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (47, 9, 'pharmacy', 2, NULL, '2026-11-26 06:55:30.044766+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (48, 9, 'closed', 12, 'Medicines collected', '2026-11-26 06:55:30.051614+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (49, 10, 'registered', 4, NULL, '2026-11-28 06:55:30.068645+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (50, 10, 'waiting', 4, NULL, '2026-11-28 06:55:30.068645+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (51, 10, 'in_consult', 2, NULL, '2026-11-28 06:55:30.074235+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (52, 10, 'investigations', 2, '3 test(s) ordered', '2026-11-28 06:55:30.077072+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (53, 10, 'revisit_waiting', 11, 'All reports ready', '2026-11-28 06:55:30.100062+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (54, 10, 'in_revisit', 2, NULL, '2026-11-28 06:55:30.103903+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (55, 10, 'pharmacy', 2, NULL, '2026-11-28 06:55:30.110775+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (56, 10, 'closed', 12, 'Medicines collected', '2026-11-28 06:55:30.116958+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (113, 18, 'procedure_planned', 2, 'Total Knee Replacement (unilateral)', '2026-11-29 06:55:30.518035+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (114, 18, 'pre_op', 6, 'Total Knee Replacement (unilateral): pre_op', '2026-11-29 06:55:30.521985+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (115, 18, 'in_procedure', 2, 'Total Knee Replacement (unilateral): in_progress', '2026-11-29 06:55:30.524761+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (116, 18, 'post_op', 2, 'Total Knee Replacement (unilateral): done', '2026-11-29 06:55:30.527111+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (111, 18, 'admitted', 2, 'Admitted from OPD', '2026-11-25 06:55:30.492173+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (117, 18, 'discharge_initiated', 2, NULL, '2026-11-29 06:55:30.550898+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (118, 18, 'discharged', 2, NULL, '2026-11-29 06:55:30.550898+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (105, 17, 'registered', 4, NULL, '2026-11-29 06:55:30.457954+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (106, 17, 'waiting', 4, NULL, '2026-11-29 06:55:30.457954+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (107, 17, 'in_consult', 2, NULL, '2026-11-29 06:55:30.462493+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (108, 17, 'investigations', 2, '2 test(s) ordered', '2026-11-29 06:55:30.465184+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (109, 17, 'revisit_waiting', 11, 'All reports ready', '2026-11-29 06:55:30.481764+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (110, 17, 'in_revisit', 2, NULL, '2026-11-29 06:55:30.488487+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (112, 17, 'closed', 2, 'Admitted', '2026-11-29 06:55:30.492173+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (125, 20, 'admitted', 2, 'Admitted from OPD', '2026-11-29 06:55:30.600891+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (145, 23, 'in_consult', 3, NULL, '2026-11-24 06:55:30.752254+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (143, 23, 'registered', 4, NULL, '2026-11-24 06:55:30.745119+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (144, 23, 'waiting', 4, NULL, '2026-11-24 06:55:30.745119+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (146, 23, 'investigations', 3, '4 test(s) ordered', '2026-11-24 06:55:30.756672+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (147, 23, 'revisit_waiting', 11, 'All reports ready', '2026-11-24 06:55:30.78884+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (148, 23, 'in_revisit', 3, NULL, '2026-11-24 06:55:30.792136+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (149, 23, 'pharmacy', 3, NULL, '2026-11-24 06:55:30.796597+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (150, 23, 'closed', 12, 'Medicines collected', '2026-11-24 06:55:30.801785+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (159, 25, 'registered', 4, NULL, '2026-11-28 06:55:30.892394+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (160, 25, 'waiting', 4, NULL, '2026-11-28 06:55:30.892394+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (161, 25, 'in_consult', 3, NULL, '2026-11-28 06:55:30.896643+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (164, 25, 'in_revisit', 3, NULL, '2026-11-28 06:55:30.934424+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (165, 25, 'pharmacy', 3, NULL, '2026-11-28 06:55:30.938672+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (162, 25, 'investigations', 3, '4 test(s) ordered', '2026-11-28 06:55:30.899158+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (163, 25, 'revisit_waiting', 11, 'All reports ready', '2026-11-28 06:55:30.929529+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (166, 25, 'closed', 12, 'Medicines collected', '2026-11-28 06:55:30.943524+05:30');


--
-- Data for Name: encounter_events_202612; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (13, 4, 'registered', 4, NULL, '2026-12-03 06:55:29.779508+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (14, 4, 'waiting', 4, NULL, '2026-12-03 06:55:29.779508+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (15, 4, 'in_consult', 2, NULL, '2026-12-03 06:55:29.785402+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (16, 4, 'closed', 2, NULL, '2026-12-03 06:55:29.788671+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (17, 5, 'registered', 4, NULL, '2026-12-06 06:55:29.794334+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (18, 5, 'waiting', 4, NULL, '2026-12-06 06:55:29.794334+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (19, 5, 'in_consult', 3, NULL, '2026-12-06 06:55:29.800965+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (20, 5, 'closed', 3, NULL, '2026-12-06 06:55:29.803667+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (21, 6, 'registered', 4, NULL, '2026-12-09 06:55:29.809748+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (22, 6, 'waiting', 4, NULL, '2026-12-09 06:55:29.809748+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (23, 6, 'in_consult', 2, NULL, '2026-12-09 06:55:29.817593+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (24, 6, 'closed', 2, NULL, '2026-12-09 06:55:29.821132+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (57, 11, 'registered', 4, NULL, '2026-12-01 06:55:30.13587+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (58, 11, 'waiting', 4, NULL, '2026-12-01 06:55:30.13587+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (59, 11, 'in_consult', 2, NULL, '2026-12-01 06:55:30.140434+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (60, 11, 'investigations', 2, '2 test(s) ordered', '2026-12-01 06:55:30.143399+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (61, 11, 'revisit_waiting', 11, 'All reports ready', '2026-12-01 06:55:30.160085+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (62, 11, 'in_revisit', 2, NULL, '2026-12-01 06:55:30.163741+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (63, 11, 'pharmacy', 2, NULL, '2026-12-01 06:55:30.166868+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (64, 11, 'closed', 12, 'Medicines collected', '2026-12-01 06:55:30.172457+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (65, 12, 'registered', 4, NULL, '2026-12-02 06:55:30.183857+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (66, 12, 'waiting', 4, NULL, '2026-12-02 06:55:30.183857+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (67, 12, 'in_consult', 3, NULL, '2026-12-02 06:55:30.188874+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (68, 12, 'investigations', 3, '4 test(s) ordered', '2026-12-02 06:55:30.191943+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (69, 12, 'revisit_waiting', 11, 'All reports ready', '2026-12-02 06:55:30.221239+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (70, 12, 'in_revisit', 3, NULL, '2026-12-02 06:55:30.224843+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (71, 12, 'pharmacy', 3, NULL, '2026-12-02 06:55:30.227756+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (72, 12, 'closed', 12, 'Medicines collected', '2026-12-02 06:55:30.232173+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (73, 13, 'registered', 4, NULL, '2026-12-05 06:55:30.240607+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (74, 13, 'waiting', 4, NULL, '2026-12-05 06:55:30.240607+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (75, 13, 'in_consult', 2, NULL, '2026-12-05 06:55:30.245009+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (76, 13, 'investigations', 2, '3 test(s) ordered', '2026-12-05 06:55:30.248945+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (77, 13, 'revisit_waiting', 11, 'All reports ready', '2026-12-05 06:55:30.268704+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (78, 13, 'in_revisit', 2, NULL, '2026-12-05 06:55:30.272243+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (79, 13, 'pharmacy', 2, NULL, '2026-12-05 06:55:30.275797+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (80, 13, 'closed', 12, 'Medicines collected', '2026-12-05 06:55:30.280516+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (81, 14, 'registered', 4, NULL, '2026-12-07 06:55:30.289595+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (82, 14, 'waiting', 4, NULL, '2026-12-07 06:55:30.289595+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (83, 14, 'in_consult', 3, NULL, '2026-12-07 06:55:30.293819+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (84, 14, 'investigations', 3, '4 test(s) ordered', '2026-12-07 06:55:30.296428+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (85, 14, 'revisit_waiting', 11, 'All reports ready', '2026-12-07 06:55:30.330051+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (86, 14, 'in_revisit', 3, NULL, '2026-12-07 06:55:30.332898+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (87, 14, 'pharmacy', 3, NULL, '2026-12-07 06:55:30.335333+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (88, 14, 'closed', 12, 'Medicines collected', '2026-12-07 06:55:30.340044+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (89, 15, 'registered', 4, NULL, '2026-12-10 06:55:30.347994+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (90, 15, 'waiting', 4, NULL, '2026-12-10 06:55:30.347994+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (91, 15, 'in_consult', 2, NULL, '2026-12-10 06:55:30.352147+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (92, 15, 'investigations', 2, '1 test(s) ordered', '2026-12-10 06:55:30.354525+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (93, 15, 'revisit_waiting', 11, 'All reports ready', '2026-12-10 06:55:30.367022+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (94, 15, 'in_revisit', 2, NULL, '2026-12-10 06:55:30.370163+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (95, 15, 'pharmacy', 2, NULL, '2026-12-10 06:55:30.379524+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (96, 15, 'closed', 12, 'Medicines collected', '2026-12-10 06:55:30.393362+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (97, 16, 'registered', 4, NULL, '2026-12-14 06:55:30.402802+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (98, 16, 'waiting', 4, NULL, '2026-12-14 06:55:30.402802+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (99, 16, 'in_consult', 2, NULL, '2026-12-14 06:55:30.408913+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (100, 16, 'investigations', 2, '2 test(s) ordered', '2026-12-14 06:55:30.412256+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (101, 16, 'revisit_waiting', 9, 'All reports ready', '2026-12-14 06:55:30.431594+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (102, 16, 'in_revisit', 2, NULL, '2026-12-14 06:55:30.439045+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (103, 16, 'pharmacy', 2, NULL, '2026-12-14 06:55:30.442169+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (104, 16, 'closed', 12, 'Medicines collected', '2026-12-14 06:55:30.447175+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (119, 19, 'registered', 4, NULL, '2026-12-04 06:55:30.562567+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (120, 19, 'waiting', 4, NULL, '2026-12-04 06:55:30.562567+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (122, 19, 'investigations', 2, '2 test(s) ordered', '2026-12-04 06:55:30.571568+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (123, 19, 'revisit_waiting', 11, 'All reports ready', '2026-12-04 06:55:30.591744+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (126, 19, 'closed', 2, 'Admitted', '2026-12-04 06:55:30.600891+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (139, 22, 'admitted', 2, 'Admitted from OPD', '2026-12-10 06:55:30.69952+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (136, 21, 'investigations', 2, '2 test(s) ordered', '2026-12-11 06:55:30.671963+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (137, 21, 'revisit_waiting', 11, 'All reports ready', '2026-12-11 06:55:30.689118+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (140, 21, 'closed', 2, 'Admitted', '2026-12-11 06:55:30.69952+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (153, 24, 'in_consult', 3, NULL, '2026-12-08 06:55:30.82835+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (156, 24, 'in_revisit', 3, NULL, '2026-12-08 06:55:30.86403+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (167, 26, 'registered', 4, NULL, '2026-12-15 06:55:30.965885+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (168, 26, 'waiting', 4, NULL, '2026-12-15 06:55:30.965885+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (169, 26, 'in_consult', 3, NULL, '2026-12-15 06:55:30.970653+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (171, 26, 'revisit_waiting', 11, 'All reports ready', '2026-12-15 06:55:31.002501+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (173, 26, 'pharmacy', 3, NULL, '2026-12-15 06:55:31.011194+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (175, 27, 'registered', 4, NULL, '2026-12-15 06:55:31.034632+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (176, 27, 'waiting', 4, NULL, '2026-12-15 06:55:31.034632+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (189, 30, 'procedure_planned', 2, 'ACL Reconstruction (arthroscopic)', '2026-12-17 06:55:31.157353+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (186, 29, 'in_consult', 2, NULL, '2026-12-17 06:55:31.12654+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (190, 31, 'registered', 4, NULL, '2026-12-18 08:29:31.288633+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (191, 31, 'waiting', 4, NULL, '2026-12-18 08:29:31.288633+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (192, 31, 'in_consult', 2, NULL, '2026-12-18 08:29:31.293785+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (194, 31, 'closed', 12, 'Medicines collected', '2026-12-18 08:29:31.3029+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (195, 32, 'registered', 4, NULL, '2026-12-18 08:41:31.311202+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (196, 32, 'waiting', 4, NULL, '2026-12-18 08:41:31.311202+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (197, 32, 'in_consult', 2, NULL, '2026-12-18 08:41:31.315074+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (199, 32, 'closed', 12, 'Medicines collected', '2026-12-18 08:41:31.322175+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (200, 33, 'registered', 4, NULL, '2026-12-18 08:53:31.328896+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (201, 33, 'waiting', 4, NULL, '2026-12-18 08:53:31.328896+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (202, 33, 'in_consult', 2, NULL, '2026-12-18 08:53:31.332681+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (206, 34, 'in_consult', 3, NULL, '2026-12-18 09:05:31.345175+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (210, 35, 'in_consult', 2, NULL, '2026-12-18 09:17:31.356558+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (216, 36, 'investigations', 3, '3 test(s) ordered', '2026-12-18 09:29:31.385956+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (217, 36, 'revisit_waiting', 11, 'All reports ready', '2026-12-18 09:29:31.404136+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (218, 37, 'registered', 4, NULL, '2026-12-18 09:41:31.408858+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (219, 37, 'waiting', 4, NULL, '2026-12-18 09:41:31.408858+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (220, 37, 'in_consult', 2, NULL, '2026-12-18 09:41:31.415088+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (222, 38, 'registered', 4, NULL, '2026-12-18 09:53:31.433092+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (223, 38, 'waiting', 4, NULL, '2026-12-18 09:53:31.433092+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (224, 38, 'in_consult', 3, NULL, '2026-12-18 09:53:31.436864+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (229, 39, 'investigations', 2, '3 test(s) ordered', '2026-12-18 10:05:31.473146+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (233, 41, 'admitted', 2, 'Admitted from OPD', '2026-12-18 10:17:31.497938+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (230, 40, 'registered', 4, NULL, '2026-12-18 10:17:31.481526+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (231, 40, 'waiting', 4, NULL, '2026-12-18 10:17:31.481526+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (234, 40, 'closed', 2, 'Admitted', '2026-12-18 10:17:31.497938+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (237, 43, 'registered', 4, NULL, '2026-12-18 10:41:31.537305+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (238, 43, 'waiting', 4, NULL, '2026-12-18 10:41:31.537305+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (239, 44, 'registered', 4, NULL, '2026-12-18 10:53:31.54719+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (240, 44, 'waiting', 4, NULL, '2026-12-18 10:53:31.54719+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (243, 46, 'registered', 4, NULL, '2026-12-18 11:17:31.560695+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (244, 46, 'waiting', 4, NULL, '2026-12-18 11:17:31.560695+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (249, 49, 'registered', 4, NULL, '2026-12-18 11:53:31.581555+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (250, 50, 'registered', 4, NULL, '2026-12-18 12:05:31.587201+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (251, 50, 'waiting', 4, NULL, '2026-12-18 12:05:31.587201+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (255, 51, 'in_consult', 3, NULL, '2026-12-18 12:17:31.602077+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (127, 20, 'procedure_planned', 2, 'Total Hip Replacement', '2026-12-04 06:55:30.625121+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (128, 20, 'pre_op', 6, 'Total Hip Replacement: pre_op', '2026-12-04 06:55:30.627802+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (129, 20, 'in_procedure', 2, 'Total Hip Replacement: in_progress', '2026-12-04 06:55:30.629926+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (130, 20, 'post_op', 2, 'Total Hip Replacement: done', '2026-12-04 06:55:30.63216+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (131, 20, 'discharge_initiated', 2, NULL, '2026-12-04 06:55:30.651552+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (132, 20, 'discharged', 2, NULL, '2026-12-04 06:55:30.651552+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (121, 19, 'in_consult', 2, NULL, '2026-12-04 06:55:30.568559+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (124, 19, 'in_revisit', 2, NULL, '2026-12-04 06:55:30.597334+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (141, 22, 'discharge_initiated', 2, NULL, '2026-12-11 06:55:30.723989+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (142, 22, 'referred', 2, 'NIMS Hyderabad – cardiology clearance & surgery', '2026-12-11 06:55:30.723989+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (133, 21, 'registered', 4, NULL, '2026-12-11 06:55:30.660974+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (134, 21, 'waiting', 4, NULL, '2026-12-11 06:55:30.660974+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (135, 21, 'in_consult', 2, NULL, '2026-12-11 06:55:30.667224+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (138, 21, 'in_revisit', 2, NULL, '2026-12-11 06:55:30.694462+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (151, 24, 'registered', 4, NULL, '2026-12-08 06:55:30.823799+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (152, 24, 'waiting', 4, NULL, '2026-12-08 06:55:30.823799+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (154, 24, 'investigations', 3, '4 test(s) ordered', '2026-12-08 06:55:30.830917+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (155, 24, 'revisit_waiting', 11, 'All reports ready', '2026-12-08 06:55:30.860145+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (157, 24, 'pharmacy', 3, NULL, '2026-12-08 06:55:30.869043+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (158, 24, 'closed', 12, 'Medicines collected', '2026-12-08 06:55:30.873969+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (170, 26, 'investigations', 3, '4 test(s) ordered', '2026-12-15 06:55:30.973526+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (172, 26, 'in_revisit', 3, NULL, '2026-12-15 06:55:31.007869+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (174, 26, 'closed', 12, 'Medicines collected', '2026-12-15 06:55:31.016048+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (178, 28, 'admitted', 2, 'Admitted from OPD', '2026-12-15 06:55:31.045413+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (180, 28, 'procedure_planned', 2, 'Total Knee Replacement (unilateral)', '2026-12-15 06:55:31.089317+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (181, 28, 'pre_op', 6, 'Total Knee Replacement (unilateral): pre_op', '2026-12-15 06:55:31.092697+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (182, 28, 'in_procedure', 2, 'Total Knee Replacement (unilateral): in_progress', '2026-12-15 06:55:31.096897+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (183, 28, 'post_op', 2, 'Total Knee Replacement (unilateral): done', '2026-12-15 06:55:31.101127+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (177, 27, 'in_consult', 2, NULL, '2026-12-15 06:55:31.041614+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (179, 27, 'closed', 2, 'Admitted', '2026-12-15 06:55:31.045413+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (187, 30, 'admitted', 2, 'Admitted from OPD', '2026-12-17 06:55:31.129554+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (184, 29, 'registered', 4, NULL, '2026-12-17 06:55:31.11932+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (185, 29, 'waiting', 4, NULL, '2026-12-17 06:55:31.11932+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (188, 29, 'closed', 2, 'Admitted', '2026-12-17 06:55:31.129554+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (193, 31, 'pharmacy', 2, NULL, '2026-12-18 08:29:31.296415+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (198, 32, 'pharmacy', 2, NULL, '2026-12-18 08:41:31.317535+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (203, 33, 'pharmacy', 2, NULL, '2026-12-18 08:53:31.335563+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (204, 34, 'registered', 4, NULL, '2026-12-18 09:05:31.340843+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (205, 34, 'waiting', 4, NULL, '2026-12-18 09:05:31.340843+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (207, 34, 'pharmacy', 3, NULL, '2026-12-18 09:05:31.347451+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (208, 35, 'registered', 4, NULL, '2026-12-18 09:17:31.352487+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (209, 35, 'waiting', 4, NULL, '2026-12-18 09:17:31.352487+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (211, 35, 'investigations', 2, '2 test(s) ordered', '2026-12-18 09:17:31.359089+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (212, 35, 'revisit_waiting', 11, 'All reports ready', '2026-12-18 09:17:31.374937+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (213, 36, 'registered', 4, NULL, '2026-12-18 09:29:31.380008+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (214, 36, 'waiting', 4, NULL, '2026-12-18 09:29:31.380008+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (215, 36, 'in_consult', 3, NULL, '2026-12-18 09:29:31.383671+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (221, 37, 'investigations', 2, '2 test(s) ordered', '2026-12-18 09:41:31.417438+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (225, 38, 'investigations', 3, '4 test(s) ordered', '2026-12-18 09:53:31.439078+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (226, 39, 'registered', 4, NULL, '2026-12-18 10:05:31.465366+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (227, 39, 'waiting', 4, NULL, '2026-12-18 10:05:31.465366+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (228, 39, 'in_consult', 2, NULL, '2026-12-18 10:05:31.46978+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (235, 41, 'procedure_planned', 2, 'Fracture Fixation – ORIF', '2026-12-18 10:17:31.506325+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (232, 40, 'in_consult', 2, NULL, '2026-12-18 10:17:31.49264+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (236, 42, 'admitted', 4, 'Emergency admission', '2026-12-18 10:29:31.525512+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (241, 45, 'registered', 4, NULL, '2026-12-18 11:05:31.55392+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (242, 45, 'waiting', 4, NULL, '2026-12-18 11:05:31.55392+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (245, 47, 'registered', 4, NULL, '2026-12-18 11:29:31.568057+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (246, 47, 'waiting', 4, NULL, '2026-12-18 11:29:31.568057+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (247, 48, 'registered', 4, NULL, '2026-12-18 11:41:31.575177+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (248, 48, 'waiting', 4, NULL, '2026-12-18 11:41:31.575177+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (252, 50, 'in_consult', 2, NULL, '2026-12-18 12:05:31.591974+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (253, 51, 'registered', 4, NULL, '2026-12-18 12:17:31.597026+05:30');
INSERT INTO public.encounter_events (id, encounter_id, stage, by_staff, note, at) OVERRIDING SYSTEM VALUE VALUES (254, 51, 'waiting', 4, NULL, '2026-12-18 12:17:31.597026+05:30');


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

INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (1, 1, NULL, 1, 2, 'OP', 'closed', 'home', NULL, '2026-11-22', 1, '2026-11-22 06:55:29.724+05:30', false, 'Neck pain for 3 weeks', NULL, '2026-11-22 06:55:29.715858+05:30', '2026-11-22 06:55:29.737596+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (2, 2, NULL, 1, 2, 'OP', 'closed', 'home', NULL, '2026-11-24', 2, '2026-11-24 06:55:29.747+05:30', false, 'Heel pain on waking', NULL, '2026-11-24 06:55:29.745048+05:30', '2026-11-24 06:55:29.755646+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (3, 3, NULL, 1, 2, 'OP', 'closed', 'home', NULL, '2026-11-27', 3, '2026-11-27 06:55:29.763+05:30', false, 'Ankle twisted while playing', NULL, '2026-11-27 06:55:29.761599+05:30', '2026-11-27 06:55:29.770726+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (4, 4, NULL, 1, 2, 'OP', 'closed', 'home', NULL, '2026-12-03', 4, '2026-12-03 06:55:29.782+05:30', false, 'Shoulder pain lifting arm', NULL, '2026-12-03 06:55:29.779508+05:30', '2026-12-03 06:55:29.788671+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (5, 5, NULL, 2, 3, 'OP', 'closed', 'home', NULL, '2026-12-06', 1, '2026-12-06 06:55:29.798+05:30', false, 'Irregular periods, planning pregnancy', NULL, '2026-12-06 06:55:29.794334+05:30', '2026-12-06 06:55:29.803667+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (6, 6, NULL, 1, 2, 'OP', 'closed', 'home', NULL, '2026-12-09', 5, '2026-12-09 06:55:29.814+05:30', false, 'Tennis elbow pain', NULL, '2026-12-09 06:55:29.809748+05:30', '2026-12-09 06:55:29.821132+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (7, 7, NULL, 1, 2, 'OP', 'closed', 'home', NULL, '2026-11-21', 6, '2026-11-21 06:55:29.87+05:30', false, 'Both knees pain on climbing stairs', NULL, '2026-11-21 06:55:29.828384+05:30', '2026-11-21 06:55:29.887439+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (8, 8, NULL, 1, 2, 'OP', 'closed', 'home', NULL, '2026-11-23', 7, '2026-11-23 06:55:29.94+05:30', false, 'Low back pain radiating to left leg', NULL, '2026-11-23 06:55:29.901404+05:30', '2026-11-23 06:55:29.956679+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (9, 9, NULL, 1, 2, 'OP', 'closed', 'home', NULL, '2026-11-26', 8, '2026-11-26 06:55:30.037+05:30', false, 'Joint pains, morning stiffness', NULL, '2026-11-26 06:55:29.968139+05:30', '2026-11-26 06:55:30.051614+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (10, 10, NULL, 1, 2, 'OP', 'closed', 'home', NULL, '2026-11-28', 9, '2026-11-28 06:55:30.1+05:30', false, 'Back pain, height loss', NULL, '2026-11-28 06:55:30.068645+05:30', '2026-11-28 06:55:30.116958+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (11, 11, NULL, 1, 2, 'OP', 'closed', 'home', NULL, '2026-12-01', 10, '2026-12-01 06:55:30.16+05:30', false, 'Shoulder pain at night', NULL, '2026-12-01 06:55:30.13587+05:30', '2026-12-01 06:55:30.172457+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (12, 12, NULL, 2, 3, 'OP', 'closed', 'home', NULL, '2026-12-02', 2, '2026-12-02 06:55:30.221+05:30', false, 'Unable to conceive 3 years', NULL, '2026-12-02 06:55:30.183857+05:30', '2026-12-02 06:55:30.232173+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (13, 13, NULL, 1, 2, 'OP', 'closed', 'home', NULL, '2026-12-05', 11, '2026-12-05 06:55:30.269+05:30', false, 'Knee swelling', NULL, '2026-12-05 06:55:30.240607+05:30', '2026-12-05 06:55:30.280516+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (14, 14, NULL, 2, 3, 'OP', 'closed', 'home', NULL, '2026-12-07', 3, '2026-12-07 06:55:30.33+05:30', false, 'Secondary infertility 2 years', NULL, '2026-12-07 06:55:30.289595+05:30', '2026-12-07 06:55:30.340044+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (15, 15, NULL, 1, 2, 'OP', 'closed', 'home', NULL, '2026-12-10', 12, '2026-12-10 06:55:30.367+05:30', false, 'Pain and clicking in knee after sports', NULL, '2026-12-10 06:55:30.347994+05:30', '2026-12-10 06:55:30.393362+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (16, 16, NULL, 1, 2, 'OP', 'closed', 'home', NULL, '2026-12-14', 13, '2026-12-14 06:55:30.435+05:30', false, 'Hand numbness at night', NULL, '2026-12-14 06:55:30.402802+05:30', '2026-12-14 06:55:30.447175+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (18, 17, NULL, 1, 2, 'IP', 'discharged', 'home', 17, '2026-11-29', NULL, NULL, false, 'Right knee pain 2 years, unable to walk 200 m', NULL, '2026-11-29 06:55:30.492173+05:30', '2026-11-29 06:55:30.550898+05:30', 2);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (17, 17, NULL, 1, 2, 'OP', 'closed', 'admitted', NULL, '2026-11-29', 14, '2026-11-29 06:55:30.482+05:30', false, 'Right knee pain 2 years, unable to walk 200 m', NULL, '2026-11-29 06:55:30.457954+05:30', '2026-11-29 06:55:30.492173+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (20, 18, NULL, 1, 2, 'IP', 'discharged', 'home', 19, '2026-12-04', NULL, NULL, false, 'Fall at home, unable to stand', NULL, '2026-12-04 06:55:30.600891+05:30', '2026-12-04 06:55:30.651552+05:30', 2);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (19, 18, NULL, 1, 2, 'OP', 'closed', 'admitted', NULL, '2026-12-04', 15, '2026-12-04 06:55:30.592+05:30', false, 'Fall at home, unable to stand', NULL, '2026-12-04 06:55:30.562567+05:30', '2026-12-04 06:55:30.600891+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (22, 19, NULL, 1, 2, 'IP', 'referred', 'referred', 21, '2026-12-11', NULL, NULL, false, 'Fall, hip pain, breathlessness', 'NIMS Hyderabad – cardiology clearance & surgery', '2026-12-11 06:55:30.69952+05:30', '2026-12-11 06:55:30.723989+05:30', 2);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (21, 19, NULL, 1, 2, 'OP', 'closed', 'admitted', NULL, '2026-12-11', 16, '2026-12-11 06:55:30.689+05:30', false, 'Fall, hip pain, breathlessness', NULL, '2026-12-11 06:55:30.660974+05:30', '2026-12-11 06:55:30.69952+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (23, 20, 1, 2, 3, 'OP', 'closed', 'home', NULL, '2026-11-24', 4, '2026-11-24 06:55:30.789+05:30', false, 'Trying to conceive 6 years', NULL, '2026-11-24 06:55:30.745119+05:30', '2026-11-24 06:55:30.801785+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (24, 22, 2, 2, 3, 'OP', 'closed', 'home', NULL, '2026-12-08', 5, '2026-12-08 06:55:30.86+05:30', false, 'Trying to conceive 4 years', NULL, '2026-12-08 06:55:30.823799+05:30', '2026-12-08 06:55:30.873969+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (25, 24, 3, 2, 3, 'OP', 'closed', 'home', NULL, '2026-11-28', 6, '2026-11-28 06:55:30.931+05:30', false, 'Trying to conceive 8 years', NULL, '2026-11-28 06:55:30.892394+05:30', '2026-11-28 06:55:30.943524+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (26, 26, 4, 2, 3, 'OP', 'closed', 'home', NULL, '2026-12-15', 7, '2026-12-15 06:55:31.004+05:30', false, 'Trying to conceive 5 years', NULL, '2026-12-15 06:55:30.965885+05:30', '2026-12-15 06:55:31.016048+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (28, 28, NULL, 1, 2, 'IP', 'post_op', NULL, 27, '2026-12-15', NULL, NULL, false, 'Severe left knee pain, deformity', NULL, '2026-12-15 06:55:31.045413+05:30', NULL, 2);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (27, 28, NULL, 1, 2, 'OP', 'closed', 'admitted', NULL, '2026-12-15', 17, '2026-12-15 06:55:31.036+05:30', false, 'Severe left knee pain, deformity', NULL, '2026-12-15 06:55:31.034632+05:30', '2026-12-15 06:55:31.045413+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (30, 29, NULL, 1, 2, 'IP', 'procedure_planned', NULL, 29, '2026-12-17', NULL, NULL, false, 'Knee gave way playing cricket', NULL, '2026-12-17 06:55:31.129554+05:30', NULL, 2);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (29, 29, NULL, 1, 2, 'OP', 'closed', 'admitted', NULL, '2026-12-17', 18, '2026-12-17 06:55:31.12+05:30', false, 'Knee gave way playing cricket', NULL, '2026-12-17 06:55:31.11932+05:30', '2026-12-17 06:55:31.129554+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (31, 30, NULL, 1, 2, 'OP', 'closed', 'home', NULL, '2026-12-18', 1, '2026-12-18 08:29:31.29+05:30', false, 'Low back pain after lifting', NULL, '2026-12-18 08:29:31.288633+05:30', '2026-12-18 08:29:31.3029+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (32, 31, NULL, 1, 2, 'OP', 'closed', 'home', NULL, '2026-12-18', 2, '2026-12-18 08:41:31.312+05:30', false, 'Finger injury', NULL, '2026-12-18 08:41:31.311202+05:30', '2026-12-18 08:41:31.322175+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (33, 32, NULL, 1, 2, 'OP', 'pharmacy', NULL, NULL, '2026-12-18', 3, '2026-12-18 08:53:31.33+05:30', false, 'Knee pain, review', NULL, '2026-12-18 08:53:31.328896+05:30', NULL, 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (34, 33, NULL, 2, 3, 'OP', 'pharmacy', NULL, NULL, '2026-12-18', 1, '2026-12-18 09:05:31.342+05:30', false, 'PCOS follow-up', NULL, '2026-12-18 09:05:31.340843+05:30', NULL, 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (37, 36, NULL, 1, 2, 'OP', 'investigations', NULL, NULL, '2026-12-18', 5, '2026-12-18 09:41:31.412+05:30', false, 'Back pain with tingling', NULL, '2026-12-18 09:41:31.408858+05:30', NULL, 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (38, 37, NULL, 2, 3, 'OP', 'investigations', NULL, NULL, '2026-12-18', 3, '2026-12-18 09:53:31.434+05:30', false, 'Infertility work-up', NULL, '2026-12-18 09:53:31.433092+05:30', NULL, 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (39, 38, NULL, 1, 2, 'OP', 'investigations', NULL, NULL, '2026-12-18', 6, '2026-12-18 10:05:31.467+05:30', false, 'Hip pain on walking', NULL, '2026-12-18 10:05:31.465366+05:30', NULL, 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (41, 39, NULL, 1, 2, 'IP', 'procedure_planned', NULL, 40, '2026-12-18', NULL, NULL, false, 'Wrist fracture after fall', NULL, '2026-12-18 10:17:31.497938+05:30', NULL, 2);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (40, 39, NULL, 1, 2, 'OP', 'closed', 'admitted', NULL, '2026-12-18', 7, '2026-12-18 10:17:31.485+05:30', false, 'Wrist fracture after fall', NULL, '2026-12-18 10:17:31.481526+05:30', '2026-12-18 10:17:31.497938+05:30', 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (42, 40, NULL, 1, 2, 'IP', 'admitted', NULL, NULL, '2026-12-18', NULL, NULL, true, 'Road accident – suspected tibia fracture', NULL, '2026-12-18 10:29:31.525512+05:30', NULL, 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (49, 47, NULL, 1, 2, 'OP', 'registered', NULL, NULL, '2026-12-18', 11, NULL, false, 'Ankle pain', NULL, '2026-12-18 11:53:31.581555+05:30', NULL, 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (35, 34, NULL, 1, 2, 'OP', 'revisit_waiting', NULL, NULL, '2026-12-18', 4, '2026-12-18 10:32:31.352487+05:30', false, 'Swollen knee after fall', NULL, '2026-12-18 09:17:31.352487+05:30', NULL, 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (36, 35, NULL, 2, 3, 'OP', 'revisit_waiting', NULL, NULL, '2026-12-18', 2, '2026-12-18 10:44:31.380008+05:30', false, 'Planning pregnancy, irregular cycles', NULL, '2026-12-18 09:29:31.380008+05:30', NULL, 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (50, 48, NULL, 1, 2, 'OP', 'in_consult', NULL, NULL, '2026-12-18', 12, '2026-12-18 12:09:31.587201+05:30', false, 'Hip and knee pain, difficulty walking', NULL, '2026-12-18 12:05:31.587201+05:30', NULL, 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (43, 41, NULL, 1, 2, 'OP', 'waiting', NULL, NULL, '2026-12-18', 8, '2026-12-18 10:45:31.537305+05:30', false, 'Knee pain both sides', NULL, '2026-12-18 10:41:31.537305+05:30', NULL, 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (44, 42, NULL, 1, 2, 'OP', 'waiting', NULL, NULL, '2026-12-18', 9, '2026-12-18 10:57:31.54719+05:30', false, 'Shoulder stiffness', NULL, '2026-12-18 10:53:31.54719+05:30', NULL, 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (45, 43, NULL, 1, 2, 'OP', 'waiting', NULL, NULL, '2026-12-18', 10, '2026-12-18 11:09:31.55392+05:30', false, 'Back pain at work', NULL, '2026-12-18 11:05:31.55392+05:30', NULL, 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (51, 49, NULL, 2, 3, 'OP', 'in_consult', NULL, NULL, '2026-12-18', 7, '2026-12-18 12:21:31.597026+05:30', false, 'Recurrent pregnancy loss', NULL, '2026-12-18 12:17:31.597026+05:30', NULL, 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (46, 44, 5, 2, 3, 'OP', 'waiting', NULL, NULL, '2026-12-18', 4, '2026-12-18 11:21:31.560695+05:30', false, 'Trying to conceive 2 years', NULL, '2026-12-18 11:17:31.560695+05:30', NULL, 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (47, 45, NULL, 2, 3, 'OP', 'waiting', NULL, NULL, '2026-12-18', 5, '2026-12-18 11:33:31.568057+05:30', false, 'Heavy periods', NULL, '2026-12-18 11:29:31.568057+05:30', NULL, 4);
INSERT INTO public.encounters (id, patient_id, couple_id, dept_id, doctor_id, kind, stage, outcome, parent_id, visit_date, token_no, queued_at, is_emergency, chief_complaint, referred_to, opened_at, closed_at, created_by) OVERRIDING SYSTEM VALUE VALUES (48, 46, NULL, 2, 3, 'OP', 'waiting', NULL, NULL, '2026-12-18', 6, '2026-12-18 11:45:31.575177+05:30', false, 'Follow-up after IUI', NULL, '2026-12-18 11:41:31.575177+05:30', NULL, 4);


--
-- Data for Name: id_counters; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.id_counters (prefix, last_no) OVERRIDING SYSTEM VALUE VALUES ('IV', 18);
INSERT INTO public.id_counters (prefix, last_no) OVERRIDING SYSTEM VALUE VALUES ('OR', 32);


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

INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (1, 7, 7, 1, 'lab', 'primary', 'reported', false, NULL, 2, '2026-11-21 06:55:29.83677+05:30', 'Within normal limits', '{"Hb": "12.8 g/dL", "WBC": "7,400 /µL", "Platelets": "2.6 L/µL"}', NULL, 9, '2026-11-21 06:55:29.861022+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (4, 8, 8, 1, 'lab', 'primary', 'reported', false, NULL, 2, '2026-11-23 06:55:29.91282+05:30', 'Within normal limits', '{"Hb": "12.8 g/dL", "WBC": "7,400 /µL", "Platelets": "2.6 L/µL"}', NULL, 9, '2026-11-23 06:55:29.935438+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (5, 8, 8, 40, 'mri', 'primary', 'reported', false, NULL, 2, '2026-11-23 06:55:29.91282+05:30', 'L4-L5 posterocentral disc protrusion indenting the thecal sac', NULL, NULL, 11, '2026-11-23 06:55:29.939306+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (6, 9, 9, 1, 'lab', 'primary', 'reported', false, NULL, 2, '2026-11-26 06:55:29.982414+05:30', 'Within normal limits', '{"Hb": "12.8 g/dL", "WBC": "7,400 /µL", "Platelets": "2.6 L/µL"}', NULL, 9, '2026-11-26 06:55:30.000877+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (7, 9, 9, 2, 'lab', 'primary', 'reported', false, NULL, 2, '2026-11-26 06:55:29.982414+05:30', 'Mildly raised', '{"ESR": "28 mm/hr"}', NULL, 9, '2026-11-26 06:55:30.006852+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (8, 9, 9, 3, 'lab', 'primary', 'reported', false, NULL, 2, '2026-11-26 06:55:29.982414+05:30', 'Raised', '{"CRP": "9.2 mg/L"}', NULL, 9, '2026-11-26 06:55:30.011654+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (12, 10, 10, 9, 'lab', 'primary', 'reported', false, NULL, 2, '2026-11-28 06:55:30.077072+05:30', 'Deficient', '{"25-OH Vit D": "14.6 ng/mL"}', NULL, 9, '2026-11-28 06:55:30.092059+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (13, 10, 10, 1, 'lab', 'primary', 'reported', false, NULL, 2, '2026-11-28 06:55:30.077072+05:30', 'Within normal limits', '{"Hb": "12.8 g/dL", "WBC": "7,400 /µL", "Platelets": "2.6 L/µL"}', NULL, 9, '2026-11-28 06:55:30.097338+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (11, 10, 10, 31, 'xray', 'primary', 'reported', false, NULL, 2, '2026-11-28 06:55:30.077072+05:30', 'Lumbar spondylosis, L4-L5 disc space narrowing', NULL, NULL, 11, '2026-11-28 06:55:30.100062+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (15, 11, 11, 4, 'lab', 'primary', 'reported', false, NULL, 2, '2026-12-01 06:55:30.143399+05:30', 'Reported', '{"RBS": "132 mg/dL"}', NULL, 9, '2026-12-01 06:55:30.157415+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (14, 11, 11, 34, 'xray', 'primary', 'reported', false, NULL, 2, '2026-12-01 06:55:30.143399+05:30', 'No fracture, mild AC joint arthrosis', NULL, NULL, 11, '2026-12-01 06:55:30.160085+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (16, 12, 12, 17, 'lab', 'primary', 'reported', false, NULL, 3, '2026-12-02 06:55:30.191943+05:30', 'Adequate ovarian reserve', '{"AMH": "1.9 ng/mL"}', NULL, 9, '2026-12-02 06:55:30.2085+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (17, 12, 12, 16, 'lab', 'primary', 'reported', false, NULL, 3, '2026-12-02 06:55:30.191943+05:30', 'Euthyroid', '{"TSH": "2.4 mIU/L"}', NULL, 9, '2026-12-02 06:55:30.212881+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (18, 12, 12, 20, 'lab', 'primary', 'reported', false, NULL, 3, '2026-12-02 06:55:30.191943+05:30', 'Normal', '{"Prolactin": "14 ng/mL"}', NULL, 9, '2026-12-02 06:55:30.218893+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (19, 12, 12, 26, 'usg', 'primary', 'reported', false, NULL, 3, '2026-12-02 06:55:30.191943+05:30', 'Uterus normal, AFC R 7 / L 6, endometrium 7 mm', NULL, NULL, 11, '2026-12-02 06:55:30.221239+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (20, 13, 13, 1, 'lab', 'primary', 'reported', false, NULL, 2, '2026-12-05 06:55:30.248945+05:30', 'Within normal limits', '{"Hb": "12.8 g/dL", "WBC": "7,400 /µL", "Platelets": "2.6 L/µL"}', NULL, 9, '2026-12-05 06:55:30.262095+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (22, 13, 13, 11, 'lab', 'primary', 'reported', false, NULL, 2, '2026-12-05 06:55:30.248945+05:30', 'Normal', '{"Uric acid": "6.1 mg/dL"}', NULL, 9, '2026-12-05 06:55:30.266034+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (21, 13, 13, 30, 'xray', 'primary', 'reported', false, NULL, 2, '2026-12-05 06:55:30.248945+05:30', 'Reduced medial joint space, marginal osteophytes — Kellgren-Lawrence grade III', NULL, NULL, 11, '2026-12-05 06:55:30.268704+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (23, 14, 14, 17, 'lab', 'primary', 'reported', false, NULL, 3, '2026-12-07 06:55:30.296428+05:30', 'Adequate ovarian reserve', '{"AMH": "1.9 ng/mL"}', NULL, 9, '2026-12-07 06:55:30.314169+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (24, 14, 14, 18, 'lab', 'primary', 'reported', false, NULL, 3, '2026-12-07 06:55:30.296428+05:30', 'Reported', '{"FSH": "6.8 mIU/mL"}', NULL, 9, '2026-12-07 06:55:30.320745+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (25, 14, 14, 19, 'lab', 'primary', 'reported', false, NULL, 3, '2026-12-07 06:55:30.296428+05:30', 'Reported', '{"LH": "5.1 mIU/mL"}', NULL, 9, '2026-12-07 06:55:30.324463+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (26, 14, 14, 26, 'usg', 'primary', 'reported', false, NULL, 3, '2026-12-07 06:55:30.296428+05:30', 'Uterus normal, AFC R 7 / L 6, endometrium 7 mm', NULL, NULL, 11, '2026-12-07 06:55:30.330051+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (27, 15, 15, 39, 'mri', 'primary', 'reported', false, NULL, 2, '2026-12-10 06:55:30.354525+05:30', 'Complete ACL tear with medial meniscus posterior horn tear', NULL, NULL, 11, '2026-12-10 06:55:30.367022+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (28, 16, 16, 1, 'lab', 'primary', 'reported', false, NULL, 2, '2026-12-14 06:55:30.412256+05:30', 'Within normal limits', '{"Hb": "12.8 g/dL", "WBC": "7,400 /µL", "Platelets": "2.6 L/µL"}', NULL, 9, '2026-12-14 06:55:30.427417+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (29, 16, 16, 4, 'lab', 'primary', 'reported', false, NULL, 2, '2026-12-14 06:55:30.412256+05:30', 'Reported', '{"RBS": "132 mg/dL"}', NULL, 9, '2026-12-14 06:55:30.431594+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (32, 18, 17, 15, 'lab', 'pre_op', 'reported', false, NULL, 2, '2026-11-29 06:55:30.492173+05:30', 'HIV, HBsAg, HCV non-reactive', NULL, NULL, 9, '2026-11-29 06:55:30.506933+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (33, 18, 17, 13, 'lab', 'pre_op', 'reported', false, NULL, 2, '2026-11-29 06:55:30.492173+05:30', 'Normal', '{"INR": "1.02"}', NULL, 9, '2026-11-29 06:55:30.510872+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (34, 18, 17, 43, 'ecg', 'pre_op', 'reported', false, NULL, 2, '2026-11-29 06:55:30.492173+05:30', 'Normal sinus rhythm, no ST-T changes', NULL, NULL, 11, '2026-11-29 06:55:30.51367+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (30, 17, 17, 1, 'lab', 'primary', 'reported', false, NULL, 2, '2026-11-29 06:55:30.465184+05:30', 'Within normal limits', '{"Hb": "12.8 g/dL", "WBC": "7,400 /µL", "Platelets": "2.6 L/µL"}', NULL, 9, '2026-11-29 06:55:30.47937+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (37, 20, 18, 15, 'lab', 'pre_op', 'reported', false, NULL, 2, '2026-12-04 06:55:30.600891+05:30', 'HIV, HBsAg, HCV non-reactive', NULL, NULL, 9, '2026-12-04 06:55:30.613566+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (38, 20, 18, 13, 'lab', 'pre_op', 'reported', false, NULL, 2, '2026-12-04 06:55:30.600891+05:30', 'Normal', '{"INR": "1.02"}', NULL, 9, '2026-12-04 06:55:30.617706+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (39, 20, 18, 43, 'ecg', 'pre_op', 'reported', false, NULL, 2, '2026-12-04 06:55:30.600891+05:30', 'Normal sinus rhythm, no ST-T changes', NULL, NULL, 11, '2026-12-04 06:55:30.62094+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (36, 19, 18, 1, 'lab', 'primary', 'reported', false, NULL, 2, '2026-12-04 06:55:30.571568+05:30', 'Within normal limits', '{"Hb": "12.8 g/dL", "WBC": "7,400 /µL", "Platelets": "2.6 L/µL"}', NULL, 9, '2026-12-04 06:55:30.588696+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (35, 19, 18, 33, 'xray', 'primary', 'reported', false, NULL, 2, '2026-12-04 06:55:30.571568+05:30', 'Undisplaced fracture neck of femur (left)', NULL, NULL, 11, '2026-12-04 06:55:30.591744+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (42, 22, 19, 15, 'lab', 'pre_op', 'reported', false, NULL, 2, '2026-12-11 06:55:30.69952+05:30', 'HIV, HBsAg, HCV non-reactive', NULL, NULL, 9, '2026-12-11 06:55:30.715718+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (43, 22, 19, 13, 'lab', 'pre_op', 'reported', false, NULL, 2, '2026-12-11 06:55:30.69952+05:30', 'Normal', '{"INR": "1.02"}', NULL, 9, '2026-12-11 06:55:30.71996+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (40, 21, 19, 33, 'xray', 'primary', 'reported', false, NULL, 2, '2026-12-11 06:55:30.671963+05:30', 'Undisplaced fracture neck of femur (left)', NULL, NULL, 11, '2026-12-11 06:55:30.686706+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (41, 21, 19, 43, 'ecg', 'primary', 'reported', false, NULL, 2, '2026-12-11 06:55:30.671963+05:30', 'Normal sinus rhythm, no ST-T changes', NULL, NULL, 11, '2026-12-11 06:55:30.689118+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (44, 23, 20, 17, 'lab', 'primary', 'reported', false, NULL, 3, '2026-11-24 06:55:30.756672+05:30', 'Adequate ovarian reserve', '{"AMH": "1.9 ng/mL"}', NULL, 9, '2026-11-24 06:55:30.777498+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (45, 23, 20, 16, 'lab', 'primary', 'reported', false, NULL, 3, '2026-11-24 06:55:30.756672+05:30', 'Euthyroid', '{"TSH": "2.4 mIU/L"}', NULL, 9, '2026-11-24 06:55:30.782266+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (47, 23, 20, 23, 'lab', 'primary', 'reported', false, NULL, 3, '2026-11-24 06:55:30.756672+05:30', 'Normozoospermia', '{"Count": "38 M/mL", "Motility": "46 %", "Morphology": "5 %"}', NULL, 9, '2026-11-24 06:55:30.786529+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (46, 23, 20, 26, 'usg', 'primary', 'reported', false, NULL, 3, '2026-11-24 06:55:30.756672+05:30', 'Uterus normal, AFC R 7 / L 6, endometrium 7 mm', NULL, NULL, 11, '2026-11-24 06:55:30.78884+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (79, 39, 38, 33, 'xray', 'primary', 'ordered', false, NULL, 2, '2026-12-18 10:05:31.473146+05:30', NULL, NULL, NULL, NULL, NULL);
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (80, 39, 38, 1, 'lab', 'primary', 'ordered', false, NULL, 2, '2026-12-18 10:05:31.473146+05:30', NULL, NULL, NULL, NULL, NULL);
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (81, 39, 38, 2, 'lab', 'primary', 'ordered', false, NULL, 2, '2026-12-18 10:05:31.473146+05:30', NULL, NULL, NULL, NULL, NULL);
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (3, 7, 7, 9, 'lab', 'primary', 'reported', false, NULL, 2, '2026-11-21 06:55:29.83677+05:30', 'Deficient', '{"25-OH Vit D": "14.6 ng/mL"}', NULL, 9, '2026-11-21 06:55:29.866321+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (2, 7, 7, 30, 'xray', 'primary', 'reported', false, NULL, 2, '2026-11-21 06:55:29.83677+05:30', 'Reduced medial joint space, marginal osteophytes — Kellgren-Lawrence grade III', NULL, NULL, 11, '2026-11-21 06:55:29.869685+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (9, 9, 9, 12, 'lab', 'primary', 'reported', false, NULL, 2, '2026-11-26 06:55:29.982414+05:30', 'Negative', '{"RA factor": "8 IU/mL"}', NULL, 9, '2026-11-26 06:55:30.019956+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (10, 9, 9, 11, 'lab', 'primary', 'reported', false, NULL, 2, '2026-11-26 06:55:29.982414+05:30', 'Normal', '{"Uric acid": "6.1 mg/dL"}', NULL, 9, '2026-11-26 06:55:30.036405+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (31, 17, 17, 30, 'xray', 'primary', 'reported', false, NULL, 2, '2026-11-29 06:55:30.465184+05:30', 'Reduced medial joint space, marginal osteophytes — Kellgren-Lawrence grade III', NULL, NULL, 11, '2026-11-29 06:55:30.481764+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (48, 24, 22, 17, 'lab', 'primary', 'reported', false, NULL, 3, '2026-12-08 06:55:30.830917+05:30', 'Adequate ovarian reserve', '{"AMH": "1.9 ng/mL"}', NULL, 9, '2026-12-08 06:55:30.848331+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (49, 24, 22, 16, 'lab', 'primary', 'reported', false, NULL, 3, '2026-12-08 06:55:30.830917+05:30', 'Euthyroid', '{"TSH": "2.4 mIU/L"}', NULL, 9, '2026-12-08 06:55:30.85235+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (51, 24, 22, 23, 'lab', 'primary', 'reported', false, NULL, 3, '2026-12-08 06:55:30.830917+05:30', 'Normozoospermia', '{"Count": "38 M/mL", "Motility": "46 %", "Morphology": "5 %"}', NULL, 9, '2026-12-08 06:55:30.857288+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (50, 24, 22, 26, 'usg', 'primary', 'reported', false, NULL, 3, '2026-12-08 06:55:30.830917+05:30', 'Uterus normal, AFC R 7 / L 6, endometrium 7 mm', NULL, NULL, 11, '2026-12-08 06:55:30.860145+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (52, 25, 24, 17, 'lab', 'primary', 'reported', false, NULL, 3, '2026-11-28 06:55:30.899158+05:30', 'Adequate ovarian reserve', '{"AMH": "1.9 ng/mL"}', NULL, 9, '2026-11-28 06:55:30.917101+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (53, 25, 24, 16, 'lab', 'primary', 'reported', false, NULL, 3, '2026-11-28 06:55:30.899158+05:30', 'Euthyroid', '{"TSH": "2.4 mIU/L"}', NULL, 9, '2026-11-28 06:55:30.921694+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (55, 25, 24, 23, 'lab', 'primary', 'reported', false, NULL, 3, '2026-11-28 06:55:30.899158+05:30', 'Normozoospermia', '{"Count": "38 M/mL", "Motility": "46 %", "Morphology": "5 %"}', NULL, 9, '2026-11-28 06:55:30.927171+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (54, 25, 24, 26, 'usg', 'primary', 'reported', false, NULL, 3, '2026-11-28 06:55:30.899158+05:30', 'Uterus normal, AFC R 7 / L 6, endometrium 7 mm', NULL, NULL, 11, '2026-11-28 06:55:30.929529+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (56, 26, 26, 17, 'lab', 'primary', 'reported', false, NULL, 3, '2026-12-15 06:55:30.973526+05:30', 'Adequate ovarian reserve', '{"AMH": "1.9 ng/mL"}', NULL, 9, '2026-12-15 06:55:30.991456+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (57, 26, 26, 16, 'lab', 'primary', 'reported', false, NULL, 3, '2026-12-15 06:55:30.973526+05:30', 'Euthyroid', '{"TSH": "2.4 mIU/L"}', NULL, 9, '2026-12-15 06:55:30.995448+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (59, 26, 26, 23, 'lab', 'primary', 'reported', false, NULL, 3, '2026-12-15 06:55:30.973526+05:30', 'Normozoospermia', '{"Count": "38 M/mL", "Motility": "46 %", "Morphology": "5 %"}', NULL, 9, '2026-12-15 06:55:30.999702+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (58, 26, 26, 26, 'usg', 'primary', 'reported', false, NULL, 3, '2026-12-15 06:55:30.973526+05:30', 'Uterus normal, AFC R 7 / L 6, endometrium 7 mm', NULL, NULL, 11, '2026-12-15 06:55:31.002501+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (60, 28, 28, 1, 'lab', 'pre_op', 'reported', false, NULL, 2, '2026-12-15 06:55:31.045413+05:30', 'Within normal limits', '{"Hb": "12.8 g/dL", "WBC": "7,400 /µL", "Platelets": "2.6 L/µL"}', NULL, 9, '2026-12-15 06:55:31.07007+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (61, 28, 28, 15, 'lab', 'pre_op', 'reported', false, NULL, 2, '2026-12-15 06:55:31.045413+05:30', 'HIV, HBsAg, HCV non-reactive', NULL, NULL, 9, '2026-12-15 06:55:31.073828+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (62, 28, 28, 13, 'lab', 'pre_op', 'reported', false, NULL, 2, '2026-12-15 06:55:31.045413+05:30', 'Normal', '{"INR": "1.02"}', NULL, 9, '2026-12-15 06:55:31.082745+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (63, 28, 28, 43, 'ecg', 'pre_op', 'reported', false, NULL, 2, '2026-12-15 06:55:31.045413+05:30', 'Normal sinus rhythm, no ST-T changes', NULL, NULL, 11, '2026-12-15 06:55:31.085712+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (64, 30, 29, 1, 'lab', 'pre_op', 'reported', false, NULL, 2, '2026-12-17 06:55:31.129554+05:30', 'Within normal limits', '{"Hb": "12.8 g/dL", "WBC": "7,400 /µL", "Platelets": "2.6 L/µL"}', NULL, 9, '2026-12-17 06:55:31.143079+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (65, 30, 29, 15, 'lab', 'pre_op', 'reported', false, NULL, 2, '2026-12-17 06:55:31.129554+05:30', 'HIV, HBsAg, HCV non-reactive', NULL, NULL, 9, '2026-12-17 06:55:31.146974+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (66, 30, 29, 13, 'lab', 'pre_op', 'reported', false, NULL, 2, '2026-12-17 06:55:31.129554+05:30', 'Normal', '{"INR": "1.02"}', NULL, 9, '2026-12-17 06:55:31.150935+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (67, 30, 29, 43, 'ecg', 'pre_op', 'reported', false, NULL, 2, '2026-12-17 06:55:31.129554+05:30', 'Normal sinus rhythm, no ST-T changes', NULL, NULL, 11, '2026-12-17 06:55:31.153368+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (68, 35, 34, 1, 'lab', 'primary', 'reported', false, NULL, 2, '2026-12-18 09:17:31.359089+05:30', 'Within normal limits', '{"Hb": "12.8 g/dL", "WBC": "7,400 /µL", "Platelets": "2.6 L/µL"}', NULL, 9, '2026-12-18 09:17:31.372864+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (69, 35, 34, 30, 'xray', 'primary', 'reported', false, NULL, 2, '2026-12-18 09:17:31.359089+05:30', 'Reduced medial joint space, marginal osteophytes — Kellgren-Lawrence grade III', NULL, NULL, 11, '2026-12-18 09:17:31.374937+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (70, 36, 35, 16, 'lab', 'primary', 'reported', false, NULL, 3, '2026-12-18 09:29:31.385956+05:30', 'Euthyroid', '{"TSH": "2.4 mIU/L"}', NULL, 9, '2026-12-18 09:29:31.398406+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (71, 36, 35, 20, 'lab', 'primary', 'reported', false, NULL, 3, '2026-12-18 09:29:31.385956+05:30', 'Normal', '{"Prolactin": "14 ng/mL"}', NULL, 9, '2026-12-18 09:29:31.401788+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (72, 36, 35, 26, 'usg', 'primary', 'reported', false, NULL, 3, '2026-12-18 09:29:31.385956+05:30', 'Uterus normal, AFC R 7 / L 6, endometrium 7 mm', NULL, NULL, 11, '2026-12-18 09:29:31.404136+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (74, 37, 36, 40, 'mri', 'primary', 'billed', false, NULL, 2, '2026-12-18 09:41:31.417438+05:30', NULL, NULL, NULL, NULL, NULL);
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (73, 37, 36, 1, 'lab', 'primary', 'reported', false, NULL, 2, '2026-12-18 09:41:31.417438+05:30', 'Within normal limits', '{"Hb": "12.8 g/dL", "WBC": "7,400 /µL", "Platelets": "2.6 L/µL"}', NULL, 9, '2026-12-18 09:41:31.429229+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (76, 38, 37, 18, 'lab', 'primary', 'billed', false, NULL, 3, '2026-12-18 09:53:31.439078+05:30', NULL, NULL, NULL, NULL, NULL);
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (77, 38, 37, 19, 'lab', 'primary', 'billed', false, NULL, 3, '2026-12-18 09:53:31.439078+05:30', NULL, NULL, NULL, NULL, NULL);
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (78, 38, 37, 27, 'usg', 'primary', 'billed', false, NULL, 3, '2026-12-18 09:53:31.439078+05:30', NULL, NULL, NULL, NULL, NULL);
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (75, 38, 37, 17, 'lab', 'primary', 'sample_collected', false, NULL, 3, '2026-12-18 09:53:31.439078+05:30', NULL, NULL, NULL, NULL, NULL);
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (82, 41, 39, 1, 'lab', 'pre_op', 'reported', false, NULL, 2, '2026-12-18 10:17:31.497938+05:30', 'Within normal limits', '{"Hb": "12.8 g/dL", "WBC": "7,400 /µL", "Platelets": "2.6 L/µL"}', NULL, 9, '2026-12-18 10:17:31.514526+05:30');
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (85, 42, 40, 30, 'xray', 'pre_op', 'billed', false, NULL, 2, '2026-12-18 10:29:31.530498+05:30', NULL, NULL, NULL, NULL, NULL);
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (86, 42, 40, 1, 'lab', 'pre_op', 'billed', false, NULL, 2, '2026-12-18 10:29:31.530498+05:30', NULL, NULL, NULL, NULL, NULL);
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (84, 41, 39, 13, 'lab', 'pre_op', 'billed', false, NULL, 2, '2026-12-18 10:17:31.497938+05:30', NULL, NULL, NULL, NULL, NULL);
INSERT INTO public.investigation_orders (id, encounter_id, patient_id, item_id, category, phase, status, is_urgent, clinical_note, ordered_by, ordered_at, result_text, result_values, report_key, reported_by, reported_at) OVERRIDING SYSTEM VALUE VALUES (83, 41, 39, 15, 'lab', 'pre_op', 'reported', false, NULL, 2, '2026-12-18 10:17:31.497938+05:30', 'HIV, HBsAg, HCV non-reactive', NULL, NULL, 9, '2026-12-18 10:17:31.518041+05:30');


--
-- Data for Name: ivf_cycle_events; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.ivf_cycle_events (id, cycle_id, event_type, event_date, data, by_staff, created_at) OVERRIDING SYSTEM VALUE VALUES (1, 1, 'baseline_scan', '2026-11-24', '{"AFC": "13", "endometrium_mm": "5"}', 3, '2026-11-24 06:55:30.81041+05:30');
INSERT INTO public.ivf_cycle_events (id, cycle_id, event_type, event_date, data, by_staff, created_at) OVERRIDING SYSTEM VALUE VALUES (2, 1, 'stim_scan', '2026-11-24', '{"E2": "1850", "left": "18, 15, 13", "right": "19, 17, 16, 14"}', 3, '2026-11-24 06:55:30.812055+05:30');
INSERT INTO public.ivf_cycle_events (id, cycle_id, event_type, event_date, data, by_staff, created_at) OVERRIDING SYSTEM VALUE VALUES (3, 1, 'opu', '2026-11-24', '{"MII": "9", "eggs": "11"}', 3, '2026-11-24 06:55:30.813618+05:30');
INSERT INTO public.ivf_cycle_events (id, cycle_id, event_type, event_date, data, by_staff, created_at) OVERRIDING SYSTEM VALUE VALUES (4, 1, 'transfer', '2026-11-24', '{"embryos": "1 × D5 4AA", "endometrium_mm": "9.4"}', 3, '2026-11-24 06:55:30.818241+05:30');
INSERT INTO public.ivf_cycle_events (id, cycle_id, event_type, event_date, data, by_staff, created_at) OVERRIDING SYSTEM VALUE VALUES (5, 2, 'baseline_scan', '2026-12-08', '{"AFC": "13", "endometrium_mm": "5"}', 3, '2026-12-08 06:55:30.881156+05:30');
INSERT INTO public.ivf_cycle_events (id, cycle_id, event_type, event_date, data, by_staff, created_at) OVERRIDING SYSTEM VALUE VALUES (6, 2, 'stim_scan', '2026-12-08', '{"E2": "420", "left": "11, 10", "right": "12, 11, 10"}', 3, '2026-12-08 06:55:30.882667+05:30');
INSERT INTO public.ivf_cycle_events (id, cycle_id, event_type, event_date, data, by_staff, created_at) OVERRIDING SYSTEM VALUE VALUES (7, 3, 'baseline_scan', '2026-11-28', '{"AFC": "13", "endometrium_mm": "5"}', 3, '2026-11-28 06:55:30.951984+05:30');
INSERT INTO public.ivf_cycle_events (id, cycle_id, event_type, event_date, data, by_staff, created_at) OVERRIDING SYSTEM VALUE VALUES (8, 3, 'stim_scan', '2026-11-28', '{"E2": "1850", "left": "18, 15, 13", "right": "19, 17, 16, 14"}', 3, '2026-11-28 06:55:30.954018+05:30');
INSERT INTO public.ivf_cycle_events (id, cycle_id, event_type, event_date, data, by_staff, created_at) OVERRIDING SYSTEM VALUE VALUES (9, 3, 'opu', '2026-11-28', '{"MII": "9", "eggs": "11"}', 3, '2026-11-28 06:55:30.9557+05:30');
INSERT INTO public.ivf_cycle_events (id, cycle_id, event_type, event_date, data, by_staff, created_at) OVERRIDING SYSTEM VALUE VALUES (10, 3, 'transfer', '2026-11-28', '{"embryos": "1 × D5 4AA", "endometrium_mm": "9.4"}', 3, '2026-11-28 06:55:30.960045+05:30');
INSERT INTO public.ivf_cycle_events (id, cycle_id, event_type, event_date, data, by_staff, created_at) OVERRIDING SYSTEM VALUE VALUES (11, 4, 'baseline_scan', '2026-12-15', '{"AFC": "13", "endometrium_mm": "5"}', 3, '2026-12-15 06:55:31.026638+05:30');
INSERT INTO public.ivf_cycle_events (id, cycle_id, event_type, event_date, data, by_staff, created_at) OVERRIDING SYSTEM VALUE VALUES (12, 4, 'stim_scan', '2026-12-15', '{"E2": "420", "left": "11, 10", "right": "12, 11, 10"}', 3, '2026-12-15 06:55:31.029929+05:30');


--
-- Data for Name: ivf_cycles; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.ivf_cycles (id, couple_id, cycle_no, protocol, status, lmp, start_date, doctor_id, outcome, notes, created_at) OVERRIDING SYSTEM VALUE VALUES (1, 1, 1, 'antagonist', 'completed', '2026-11-20', '2026-11-22', 3, 'positive', NULL, '2026-11-24 06:55:30.808182+05:30');
INSERT INTO public.ivf_cycles (id, couple_id, cycle_no, protocol, status, lmp, start_date, doctor_id, outcome, notes, created_at) OVERRIDING SYSTEM VALUE VALUES (2, 2, 1, 'antagonist', 'stimulation', '2026-12-04', '2026-12-06', 3, NULL, NULL, '2026-12-08 06:55:30.878725+05:30');
INSERT INTO public.ivf_cycles (id, couple_id, cycle_no, protocol, status, lmp, start_date, doctor_id, outcome, notes, created_at) OVERRIDING SYSTEM VALUE VALUES (3, 3, 1, 'long agonist', 'beta_hcg', '2026-11-24', '2026-11-26', 3, NULL, NULL, '2026-11-28 06:55:30.94866+05:30');
INSERT INTO public.ivf_cycles (id, couple_id, cycle_no, protocol, status, lmp, start_date, doctor_id, outcome, notes, created_at) OVERRIDING SYSTEM VALUE VALUES (4, 4, 1, 'FET', 'planned', '2026-12-11', '2026-12-13', 3, NULL, NULL, '2026-12-15 06:55:31.024738+05:30');


--
-- Data for Name: medicine_batches; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (3, 3, 'B1003', '2028-01-22', 500, '2026-12-18 06:55:27.339454+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (6, 6, 'B1006', '2028-01-22', 500, '2026-12-18 06:55:27.341458+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (7, 7, 'B1007', '2028-01-22', 500, '2026-12-18 06:55:27.341829+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (8, 8, 'B1008', '2028-01-22', 500, '2026-12-18 06:55:27.342134+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (10, 10, 'B1010', '2028-01-22', 500, '2026-12-18 06:55:27.342811+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (11, 11, 'B1011', '2028-01-22', 500, '2026-12-18 06:55:27.343124+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (12, 12, 'B1012', '2028-01-22', 500, '2026-12-18 06:55:27.34349+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (14, 14, 'B1014', '2028-01-22', 500, '2026-12-18 06:55:27.344113+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (16, 16, 'B1016', '2028-01-22', 500, '2026-12-18 06:55:27.344771+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (18, 18, 'B1018', '2028-01-22', 500, '2026-12-18 06:55:27.34536+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (19, 19, 'B1019', '2028-01-22', 500, '2026-12-18 06:55:27.34566+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (20, 20, 'B1020', '2028-01-22', 500, '2026-12-18 06:55:27.345952+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (21, 21, 'B1021', '2028-01-22', 500, '2026-12-18 06:55:27.346247+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (22, 22, 'B1022', '2028-01-22', 500, '2026-12-18 06:55:27.346664+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (23, 23, 'B1023', '2028-01-22', 500, '2026-12-18 06:55:27.346979+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (24, 24, 'B1024', '2028-01-22', 500, '2026-12-18 06:55:27.347304+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (25, 25, 'B1025', '2028-01-22', 500, '2026-12-18 06:55:27.34766+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (26, 26, 'B1026', '2028-01-22', 500, '2026-12-18 06:55:27.347941+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (27, 27, 'B1027', '2028-01-22', 500, '2026-12-18 06:55:27.348288+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (17, 17, 'B1017', '2028-01-22', 490, '2026-12-18 06:55:27.345053+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (5, 5, 'B1005', '2028-01-22', 260, '2026-12-18 06:55:27.340764+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (9, 9, 'B1009', '2028-01-22', 488, '2026-12-18 06:55:27.342503+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (15, 15, 'B1015', '2028-01-22', 320, '2026-12-18 06:55:27.344471+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (13, 13, 'B1013', '2028-01-22', 485, '2026-12-18 06:55:27.343818+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (1, 1, 'B1001', '2028-01-22', 485, '2026-12-18 06:55:27.337771+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (2, 2, 'B1002', '2028-01-22', 400, '2026-12-18 06:55:27.338821+05:30');
INSERT INTO public.medicine_batches (id, medicine_id, batch_no, expiry, qty, received_at) OVERRIDING SYSTEM VALUE VALUES (4, 4, 'B1004', '2028-01-22', 450, '2026-12-18 06:55:27.340121+05:30');


--
-- Data for Name: medicines; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (3, 'Etoricoxib', 'Etoricoxib', 'tab', '90 mg', 1400, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (6, 'Cholecalciferol', 'Vitamin D3', 'cap', '60000 IU', 3500, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (7, 'Amoxicillin + Clavulanate', 'Co-amoxiclav', 'tab', '625 mg', 2200, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (8, 'Cefuroxime', 'Cefuroxime', 'tab', '500 mg', 3000, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (10, 'Tramadol', 'Tramadol', 'cap', '50 mg', 900, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (11, 'Diclofenac Gel', 'Diclofenac', 'oint', '30 g', 9500, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (12, 'Thiocolchicoside', 'Thiocolchicoside', 'cap', '4 mg', 1200, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (14, 'Ondansetron', 'Ondansetron', 'inj', '4 mg', 1800, 12, 500, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (16, 'Progesterone (micronised)', 'Progesterone', 'cap', '200 mg', 3800, 12, 500, 20, true);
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
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (17, 'Letrozole', 'Letrozole', 'tab', '2.5 mg', 1500, 12, 490, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (5, 'Calcium + Vit D3', 'Calcium carbonate', 'tab', '500 mg/250 IU', 700, 12, 260, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (9, 'Ceftriaxone', 'Ceftriaxone', 'inj', '1 g', 6500, 12, 488, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (15, 'Folic Acid', 'Folic acid', 'tab', '5 mg', 200, 12, 320, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (13, 'Enoxaparin', 'Enoxaparin', 'inj', '40 mg', 42000, 12, 485, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (1, 'Paracetamol', 'Paracetamol', 'tab', '650 mg', 200, 12, 485, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (2, 'Aceclofenac + Paracetamol', 'Aceclofenac', 'tab', '100/325 mg', 600, 12, 400, 20, true);
INSERT INTO public.medicines (id, name, generic_name, form, strength, unit_price, gst_rate, stock, reorder_level, is_active) OVERRIDING SYSTEM VALUE VALUES (4, 'Pantoprazole', 'Pantoprazole', 'tab', '40 mg', 800, 12, 450, 20, true);


--
-- Data for Name: notification_log_202611; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: notification_log_202612; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (1, 'whatsapp', '919849010001', 'token_issued', '{"lang": "te", "params": ["Padmavathi Gudla", "1", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.727523+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (2, 'whatsapp', '919849010001', 'your_turn', '{"lang": "te", "params": ["Padmavathi Gudla", "1", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.734624+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (3, 'whatsapp', '919849010002', 'token_issued', '{"lang": "te", "params": ["Narasimha Murthy", "2", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.748658+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (4, 'whatsapp', '919849010002', 'your_turn', '{"lang": "te", "params": ["Narasimha Murthy", "2", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.753531+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (5, 'whatsapp', '919849010003', 'token_issued', '{"lang": "en", "params": ["Manikanta Yadav", "3", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.765029+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (6, 'whatsapp', '919849010003', 'your_turn', '{"lang": "en", "params": ["Manikanta Yadav", "3", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.768375+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (7, 'whatsapp', '919849010004', 'token_issued', '{"lang": "en", "params": ["Sujatha Mandava", "4", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.783609+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (8, 'whatsapp', '919849010004', 'your_turn', '{"lang": "en", "params": ["Sujatha Mandava", "4", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.786824+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (9, 'whatsapp', '919849010005', 'token_issued', '{"lang": "te", "params": ["Divya Sree Tummala", "1", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:29.799034+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (10, 'whatsapp', '919849010005', 'your_turn', '{"lang": "te", "params": ["Divya Sree Tummala", "1", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:29.802035+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (11, 'whatsapp', '919849010006', 'token_issued', '{"lang": "en", "params": ["Bhavani Shankar", "5", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.815755+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (12, 'whatsapp', '919849010006', 'your_turn', '{"lang": "en", "params": ["Bhavani Shankar", "5", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.819839+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (13, 'whatsapp', '919849010007', 'token_issued', '{"lang": "en", "params": ["Lakshmi Devi Koppula", "6", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.831911+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (14, 'whatsapp', '919849010007', 'your_turn', '{"lang": "en", "params": ["Lakshmi Devi Koppula", "6", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.835006+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (15, 'whatsapp', '919849010007', 'reports_ready', '{"lang": "en", "params": ["Lakshmi Devi Koppula", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.872694+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (16, 'whatsapp', '919849010007', 'your_turn', '{"lang": "en", "params": ["Lakshmi Devi Koppula", "6", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.876927+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (17, 'whatsapp', '919849010008', 'token_issued', '{"lang": "te", "params": ["Venkata Ramana Chari", "7", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.906046+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (18, 'whatsapp', '919849010008', 'your_turn', '{"lang": "te", "params": ["Venkata Ramana Chari", "7", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.909996+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (19, 'whatsapp', '919849010008', 'reports_ready', '{"lang": "te", "params": ["Venkata Ramana Chari", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.944328+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (20, 'whatsapp', '919849010008', 'your_turn', '{"lang": "te", "params": ["Venkata Ramana Chari", "7", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.947912+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (21, 'whatsapp', '919849010009', 'token_issued', '{"lang": "te", "params": ["Satyanarayana Gupta", "8", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.976925+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (22, 'whatsapp', '919849010009', 'your_turn', '{"lang": "te", "params": ["Satyanarayana Gupta", "8", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:29.980583+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (23, 'whatsapp', '919849010009', 'reports_ready', '{"lang": "te", "params": ["Satyanarayana Gupta", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.038277+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (24, 'whatsapp', '919849010009', 'your_turn', '{"lang": "te", "params": ["Satyanarayana Gupta", "8", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.041711+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (25, 'whatsapp', '919849010010', 'token_issued', '{"lang": "te", "params": ["Rajeswari Kolli", "9", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.072259+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (26, 'whatsapp', '919849010010', 'your_turn', '{"lang": "te", "params": ["Rajeswari Kolli", "9", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.075313+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (27, 'whatsapp', '919849010010', 'reports_ready', '{"lang": "te", "params": ["Rajeswari Kolli", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.101812+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (28, 'whatsapp', '919849010010', 'your_turn', '{"lang": "te", "params": ["Rajeswari Kolli", "9", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.105648+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (29, 'whatsapp', '919849010011', 'token_issued', '{"lang": "en", "params": ["Prasad Babu Kakani", "10", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.138484+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (30, 'whatsapp', '919849010011', 'your_turn', '{"lang": "en", "params": ["Prasad Babu Kakani", "10", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.141497+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (31, 'whatsapp', '919849010011', 'reports_ready', '{"lang": "en", "params": ["Prasad Babu Kakani", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.161771+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (32, 'whatsapp', '919849010011', 'your_turn', '{"lang": "en", "params": ["Prasad Babu Kakani", "10", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.164901+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (33, 'whatsapp', '919849010012', 'token_issued', '{"lang": "te", "params": ["Swapna Jasti", "2", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.186787+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (34, 'whatsapp', '919849010012', 'your_turn', '{"lang": "te", "params": ["Swapna Jasti", "2", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.190008+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (35, 'whatsapp', '919849010012', 'reports_ready', '{"lang": "te", "params": ["Swapna Jasti", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.222904+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (36, 'whatsapp', '919849010012', 'your_turn', '{"lang": "te", "params": ["Swapna Jasti", "2", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.22605+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (37, 'whatsapp', '919849010013', 'token_issued', '{"lang": "te", "params": ["Nagamani Peddireddy", "11", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.243356+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (38, 'whatsapp', '919849010013', 'your_turn', '{"lang": "te", "params": ["Nagamani Peddireddy", "11", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.246015+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (39, 'whatsapp', '919849010013', 'reports_ready', '{"lang": "te", "params": ["Nagamani Peddireddy", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.270567+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (40, 'whatsapp', '919849010013', 'your_turn', '{"lang": "te", "params": ["Nagamani Peddireddy", "11", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.273297+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (41, 'whatsapp', '919849010014', 'token_issued', '{"lang": "en", "params": ["Jyothi Lakkaraju", "3", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.292266+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (42, 'whatsapp', '919849010014', 'your_turn', '{"lang": "en", "params": ["Jyothi Lakkaraju", "3", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.294869+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (43, 'whatsapp', '919849010014', 'reports_ready', '{"lang": "en", "params": ["Jyothi Lakkaraju", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.331507+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (44, 'whatsapp', '919849010014', 'your_turn', '{"lang": "en", "params": ["Jyothi Lakkaraju", "3", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.333813+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (45, 'whatsapp', '919849010015', 'token_issued', '{"lang": "en", "params": ["Krishna Mohan Ravuri", "12", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.350581+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (46, 'whatsapp', '919849010015', 'your_turn', '{"lang": "en", "params": ["Krishna Mohan Ravuri", "12", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.35302+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (47, 'whatsapp', '919849010015', 'reports_ready', '{"lang": "en", "params": ["Krishna Mohan Ravuri", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.368479+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (50, 'whatsapp', '919849010016', 'your_turn', '{"lang": "te", "params": ["Vijaya Lakshmi Ponnam", "13", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.410396+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (51, 'whatsapp', '919849010016', 'reports_ready', '{"lang": "te", "params": ["Vijaya Lakshmi Ponnam", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.436223+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (53, 'whatsapp', '919849010017', 'token_issued', '{"lang": "te", "params": ["Ramaiah Naidu", "14", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.46057+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (55, 'whatsapp', '919849010017', 'reports_ready', '{"lang": "te", "params": ["Ramaiah Naidu", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.483506+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (58, 'whatsapp', '919849010018', 'token_issued', '{"lang": "te", "params": ["Chandrasekhar Reddy", "15", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.566641+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (60, 'whatsapp', '919849010018', 'reports_ready', '{"lang": "te", "params": ["Chandrasekhar Reddy", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.593506+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (65, 'whatsapp', '919849010019', 'reports_ready', '{"lang": "te", "params": ["Anjaneyulu Bathula", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.690776+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (69, 'whatsapp', '919849010020', 'your_turn', '{"lang": "en", "params": ["Kavitha Reddy", "4", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.754336+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (73, 'whatsapp', '919849010021', 'your_turn', '{"lang": "te", "params": ["Sravani Kandula", "5", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.829328+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (75, 'whatsapp', '919849010021', 'your_turn', '{"lang": "te", "params": ["Sravani Kandula", "5", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.865106+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (76, 'whatsapp', '919849010022', 'token_issued', '{"lang": "te", "params": ["Anusha Bommareddy", "6", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.894977+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (77, 'whatsapp', '919849010022', 'your_turn', '{"lang": "te", "params": ["Anusha Bommareddy", "6", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.897553+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (79, 'whatsapp', '919849010022', 'your_turn', '{"lang": "te", "params": ["Anusha Bommareddy", "6", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.935625+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (80, 'whatsapp', '919849010023', 'token_issued', '{"lang": "te", "params": ["Harika Pinnamaneni", "7", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.968868+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (81, 'whatsapp', '919849010023', 'your_turn', '{"lang": "te", "params": ["Harika Pinnamaneni", "7", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.971758+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (82, 'whatsapp', '919849010023', 'reports_ready', '{"lang": "te", "params": ["Harika Pinnamaneni", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:31.005448+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (84, 'whatsapp', '919849010024', 'token_issued', '{"lang": "en", "params": ["Gopala Krishna Kotha", "17", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.037501+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (87, 'whatsapp', '919849010025', 'your_turn', '{"lang": "te", "params": ["Kiran Kumar Yarlagadda", "18", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.127966+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (88, 'whatsapp', '919849010026', 'token_issued', '{"lang": "te", "params": ["Suresh Babu Kanna", "1", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.291555+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (89, 'whatsapp', '919849010026', 'your_turn', '{"lang": "te", "params": ["Suresh Babu Kanna", "1", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.294762+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (90, 'whatsapp', '919849010027', 'token_issued', '{"lang": "te", "params": ["Pavan Kalyan Gorantla", "2", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.313516+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (91, 'whatsapp', '919849010027', 'your_turn', '{"lang": "te", "params": ["Pavan Kalyan Gorantla", "2", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.316058+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (92, 'whatsapp', '919849010028', 'token_issued', '{"lang": "te", "params": ["Rama Devi Sunkara", "3", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.330948+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (93, 'whatsapp', '919849010028', 'your_turn', '{"lang": "te", "params": ["Rama Devi Sunkara", "3", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.333722+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (95, 'whatsapp', '919849010029', 'your_turn', '{"lang": "en", "params": ["Haritha Nallapaneni", "1", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:31.345944+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (97, 'whatsapp', '919849010030', 'your_turn', '{"lang": "te", "params": ["Ajay Kumar Vallabhaneni", "4", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.357608+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (101, 'whatsapp', '919849010031', 'reports_ready', '{"lang": "te", "params": ["Keerthi Mareddy", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:31.405477+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (102, 'whatsapp', '919849010032', 'token_issued', '{"lang": "te", "params": ["Madhavi Latha Uppalapati", "5", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.413545+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (103, 'whatsapp', '919849010032', 'your_turn', '{"lang": "te", "params": ["Madhavi Latha Uppalapati", "5", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.415996+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (104, 'whatsapp', '919849010033', 'token_issued', '{"lang": "te", "params": ["Sowmya Ganta", "3", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:31.435346+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (105, 'whatsapp', '919849010033', 'your_turn', '{"lang": "te", "params": ["Sowmya Ganta", "3", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:31.437678+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (108, 'whatsapp', '919849010035', 'token_issued', '{"lang": "te", "params": ["Hemalatha Velaga", "7", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.48627+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (110, 'whatsapp', '919849010036', 'token_issued', '{"lang": "te", "params": ["Tulasi Ram Pendyala", "8", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.541949+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (111, 'whatsapp', '919849010037', 'token_issued', '{"lang": "te", "params": ["Lalitha Kumari Bandi", "9", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.549989+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (113, 'whatsapp', '919849010039', 'token_issued', '{"lang": "te", "params": ["Revathi Komma", "4", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:31.564168+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (116, 'whatsapp', '919849010042', 'token_issued', '{"lang": "en", "params": ["Naveen Chowdary", "11", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.58343+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (117, 'whatsapp', '919849010043', 'token_issued', '{"lang": "te", "params": ["Annapurna Vadlamudi", "12", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.589602+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (120, 'whatsapp', '919849010044', 'your_turn', '{"lang": "en", "params": ["Shiva Parvathi Dasari", "7", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:31.603095+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (122, 'whatsapp', '919701100002', 'appointment', '{"lang": "te", "params": ["#2", "2026-12-18", "IVF & Fertility"]}', 'simulated', NULL, '2026-12-18 06:55:31.721821+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (124, 'whatsapp', '919701100004', 'appointment', '{"lang": "te", "params": ["#4", "2026-12-19", "IVF & Fertility"]}', 'simulated', NULL, '2026-12-18 06:55:31.725739+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (126, 'whatsapp', '919849010045', 'appointment', '{"lang": "te", "params": ["#6", "2026-12-19", "Orthopaedics"]}', 'simulated', NULL, '2026-12-18 06:55:31.730802+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (48, 'whatsapp', '919849010015', 'your_turn', '{"lang": "en", "params": ["Krishna Mohan Ravuri", "12", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.372745+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (49, 'whatsapp', '919849010016', 'token_issued', '{"lang": "te", "params": ["Vijaya Lakshmi Ponnam", "13", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.407113+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (52, 'whatsapp', '919849010016', 'your_turn', '{"lang": "te", "params": ["Vijaya Lakshmi Ponnam", "13", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.440379+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (54, 'whatsapp', '919849010017', 'your_turn', '{"lang": "te", "params": ["Ramaiah Naidu", "14", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.463509+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (56, 'whatsapp', '919849010017', 'your_turn', '{"lang": "te", "params": ["Ramaiah Naidu", "14", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.490173+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (57, 'whatsapp', '919849010017', 'discharged', '{"lang": "te", "params": ["Ramaiah Naidu"]}', 'simulated', NULL, '2026-12-18 06:55:30.555426+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (59, 'whatsapp', '919849010018', 'your_turn', '{"lang": "te", "params": ["Chandrasekhar Reddy", "15", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.569668+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (61, 'whatsapp', '919849010018', 'your_turn', '{"lang": "te", "params": ["Chandrasekhar Reddy", "15", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.598667+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (62, 'whatsapp', '919849010018', 'discharged', '{"lang": "te", "params": ["Chandrasekhar Reddy"]}', 'simulated', NULL, '2026-12-18 06:55:30.655521+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (63, 'whatsapp', '919849010019', 'token_issued', '{"lang": "te", "params": ["Anjaneyulu Bathula", "16", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.665518+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (64, 'whatsapp', '919849010019', 'your_turn', '{"lang": "te", "params": ["Anjaneyulu Bathula", "16", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.668294+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (66, 'whatsapp', '919849010019', 'your_turn', '{"lang": "te", "params": ["Anjaneyulu Bathula", "16", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:30.695773+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (67, 'whatsapp', '919849010019', 'discharged', '{"lang": "te", "params": ["Anjaneyulu Bathula"]}', 'simulated', NULL, '2026-12-18 06:55:30.729166+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (68, 'whatsapp', '919849010020', 'token_issued', '{"lang": "en", "params": ["Kavitha Reddy", "4", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.750131+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (70, 'whatsapp', '919849010020', 'reports_ready', '{"lang": "en", "params": ["Kavitha Reddy", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.790329+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (71, 'whatsapp', '919849010020', 'your_turn', '{"lang": "en", "params": ["Kavitha Reddy", "4", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.794947+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (72, 'whatsapp', '919849010021', 'token_issued', '{"lang": "te", "params": ["Sravani Kandula", "5", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.826602+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (74, 'whatsapp', '919849010021', 'reports_ready', '{"lang": "te", "params": ["Sravani Kandula", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.861673+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (78, 'whatsapp', '919849010022', 'reports_ready', '{"lang": "te", "params": ["Anusha Bommareddy", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:30.932781+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (83, 'whatsapp', '919849010023', 'your_turn', '{"lang": "te", "params": ["Harika Pinnamaneni", "7", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:31.009117+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (85, 'whatsapp', '919849010024', 'your_turn', '{"lang": "en", "params": ["Gopala Krishna Kotha", "17", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.044131+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (86, 'whatsapp', '919849010025', 'token_issued', '{"lang": "te", "params": ["Kiran Kumar Yarlagadda", "18", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.121767+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (94, 'whatsapp', '919849010029', 'token_issued', '{"lang": "en", "params": ["Haritha Nallapaneni", "1", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:31.343405+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (96, 'whatsapp', '919849010030', 'token_issued', '{"lang": "te", "params": ["Ajay Kumar Vallabhaneni", "4", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.354873+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (98, 'whatsapp', '919849010030', 'reports_ready', '{"lang": "te", "params": ["Ajay Kumar Vallabhaneni", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.376645+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (99, 'whatsapp', '919849010031', 'token_issued', '{"lang": "te", "params": ["Keerthi Mareddy", "2", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:31.382129+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (100, 'whatsapp', '919849010031', 'your_turn', '{"lang": "te", "params": ["Keerthi Mareddy", "2", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:31.384553+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (106, 'whatsapp', '919849010034', 'token_issued', '{"lang": "en", "params": ["Siva Nageswara Rao", "6", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.468079+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (107, 'whatsapp', '919849010034', 'your_turn', '{"lang": "en", "params": ["Siva Nageswara Rao", "6", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.470702+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (109, 'whatsapp', '919849010035', 'your_turn', '{"lang": "te", "params": ["Hemalatha Velaga", "7", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.496037+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (112, 'whatsapp', '919849010038', 'token_issued', '{"lang": "en", "params": ["Durga Prasad Mutyala", "10", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.556486+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (114, 'whatsapp', '919849010040', 'token_issued', '{"lang": "te", "params": ["Saritha Achanta", "5", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:31.570531+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (115, 'whatsapp', '919849010041', 'token_issued', '{"lang": "te", "params": ["Usha Rani Gutta", "6", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:31.577772+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (118, 'whatsapp', '919849010043', 'your_turn', '{"lang": "te", "params": ["Annapurna Vadlamudi", "12", "Dr. Shivashankar Rao"]}', 'simulated', NULL, '2026-12-18 06:55:31.593379+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (119, 'whatsapp', '919849010044', 'token_issued', '{"lang": "en", "params": ["Shiva Parvathi Dasari", "7", "Dr. Lakshmi Priya"]}', 'simulated', NULL, '2026-12-18 06:55:31.599595+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (121, 'whatsapp', '919701100001', 'appointment', '{"lang": "te", "params": ["#1", "2026-12-18", "Orthopaedics"]}', 'simulated', NULL, '2026-12-18 06:55:31.719371+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (123, 'whatsapp', '919701100003', 'appointment', '{"lang": "te", "params": ["#3", "2026-12-19", "Orthopaedics"]}', 'simulated', NULL, '2026-12-18 06:55:31.723826+05:30');
INSERT INTO public.notification_log (id, channel, to_phone, template, payload, status, provider_id, at) OVERRIDING SYSTEM VALUE VALUES (125, 'whatsapp', '919701100005', 'appointment', '{"lang": "te", "params": ["#5", "2026-12-20", "Orthopaedics"]}', 'simulated', NULL, '2026-12-18 06:55:31.728959+05:30');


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

INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (21, 'IV0000008', 'Rajesh Reddy', 'M', '1991-01-01', '9849010020', NULL, NULL, 'Vijayawada, Andhra Pradesh', 'Vijayawada', NULL, NULL, 'en', NULL, true, 4, '2026-12-18 06:55:30.73959+05:30', 2);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (23, 'IV0000009', 'Venu Kandula', 'M', '1994-01-01', '9849010021', NULL, NULL, 'Guntur, Andhra Pradesh', 'Guntur', NULL, NULL, 'te', NULL, true, 4, '2026-12-18 06:55:30.821368+05:30', 2);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (25, 'IV0000010', 'Ravi Bommareddy', 'M', '1988-01-01', '9849010022', NULL, NULL, 'Mangalagiri, Andhra Pradesh', 'Mangalagiri', NULL, NULL, 'te', NULL, true, 4, '2026-12-18 06:55:30.889236+05:30', 2);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (27, 'IV0000011', 'Srikanth Pinnamaneni', 'M', '1989-01-01', '9849010023', NULL, NULL, 'Machilipatnam, Andhra Pradesh', 'Machilipatnam', NULL, NULL, 'te', NULL, true, 4, '2026-12-18 06:55:30.963232+05:30', 2);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (1, 'OR0000002', 'Padmavathi Gudla', 'F', '1974-01-01', '9849010001', NULL, NULL, 'Guntur, Andhra Pradesh', 'Guntur', NULL, NULL, 'te', NULL, true, 4, '2026-11-22 06:55:29.701924+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (2, 'OR0000004', 'Narasimha Murthy', 'M', '1971-01-01', '9849010002', NULL, NULL, 'Ongole, Andhra Pradesh', 'Ongole', 'O+', NULL, 'te', NULL, true, 4, '2026-11-24 06:55:29.742709+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (3, 'OR0000006', 'Manikanta Yadav', 'M', '2002-01-01', '9849010003', NULL, NULL, 'Guntur, Andhra Pradesh', 'Guntur', 'O+', NULL, 'en', NULL, true, 4, '2026-11-27 06:55:29.759149+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (4, 'OR0000010', 'Sujatha Mandava', 'F', '1977-01-01', '9849010004', NULL, NULL, 'Vijayawada, Andhra Pradesh', 'Vijayawada', 'B+', NULL, 'en', NULL, true, 4, '2026-12-03 06:55:29.77725+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (5, 'IV0000004', 'Divya Sree Tummala', 'F', '1999-01-01', '9849010005', NULL, NULL, 'Vijayawada, Andhra Pradesh', 'Vijayawada', 'O+', NULL, 'te', NULL, true, 4, '2026-12-06 06:55:29.792116+05:30', 2);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (6, 'OR0000013', 'Bhavani Shankar', 'M', '1982-01-01', '9849010006', NULL, NULL, 'Guntur, Andhra Pradesh', 'Guntur', 'B+', NULL, 'en', NULL, true, 4, '2026-12-09 06:55:29.807368+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (7, 'OR0000001', 'Lakshmi Devi Koppula', 'F', '1968-01-01', '9849010007', NULL, NULL, 'Vijayawada, Andhra Pradesh', 'Vijayawada', 'AB+', NULL, 'en', NULL, true, 4, '2026-11-21 06:55:29.825568+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (8, 'OR0000003', 'Venkata Ramana Chari', 'M', '1957-01-01', '9849010008', NULL, NULL, 'Eluru, Andhra Pradesh', 'Eluru', 'A+', NULL, 'te', NULL, true, 4, '2026-11-23 06:55:29.898947+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (9, 'OR0000005', 'Satyanarayana Gupta', 'M', '1965-01-01', '9849010009', NULL, NULL, 'Narasaraopet, Andhra Pradesh', 'Narasaraopet', 'A+', NULL, 'te', NULL, true, 4, '2026-11-26 06:55:29.965161+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (10, 'OR0000007', 'Rajeswari Kolli', 'F', '1960-01-01', '9849010010', NULL, NULL, 'Bapatla, Andhra Pradesh', 'Bapatla', 'B+', NULL, 'te', NULL, true, 4, '2026-11-28 06:55:30.066262+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (11, 'OR0000009', 'Prasad Babu Kakani', 'M', '1975-01-01', '9849010011', NULL, NULL, 'Guntur, Andhra Pradesh', 'Guntur', 'O+', NULL, 'en', NULL, true, 4, '2026-12-01 06:55:30.13293+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (12, 'IV0000003', 'Swapna Jasti', 'F', '1990-01-01', '9849010012', NULL, NULL, 'Guntur, Andhra Pradesh', 'Guntur', 'B+', NULL, 'te', NULL, true, 4, '2026-12-02 06:55:30.179731+05:30', 2);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (13, 'OR0000012', 'Nagamani Peddireddy', 'F', '1966-01-01', '9849010013', NULL, NULL, 'Chilakaluripet, Andhra Pradesh', 'Chilakaluripet', 'O+', NULL, 'te', NULL, true, 4, '2026-12-05 06:55:30.238808+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (14, 'IV0000005', 'Jyothi Lakkaraju', 'F', '1994-01-01', '9849010014', NULL, NULL, 'Eluru, Andhra Pradesh', 'Eluru', 'AB+', NULL, 'en', NULL, true, 4, '2026-12-07 06:55:30.286309+05:30', 2);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (15, 'OR0000014', 'Krishna Mohan Ravuri', 'M', '1969-01-01', '9849010015', NULL, NULL, 'Gudivada, Andhra Pradesh', 'Gudivada', 'A+', NULL, 'en', NULL, true, 4, '2026-12-10 06:55:30.345982+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (16, 'OR0000016', 'Vijaya Lakshmi Ponnam', 'F', '1971-01-01', '9849010016', NULL, NULL, 'Tenali, Andhra Pradesh', 'Tenali', 'A+', NULL, 'te', NULL, true, 4, '2026-12-14 06:55:30.400811+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (17, 'OR0000008', 'Ramaiah Naidu', 'M', '1962-01-01', '9849010017', NULL, NULL, 'Guntur, Andhra Pradesh', 'Guntur', 'A+', NULL, 'te', NULL, true, 4, '2026-11-29 06:55:30.455789+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (18, 'OR0000011', 'Chandrasekhar Reddy', 'M', '1953-01-01', '9849010018', NULL, NULL, 'Guntur, Andhra Pradesh', 'Guntur', 'AB+', NULL, 'te', NULL, true, 4, '2026-12-04 06:55:30.560084+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (19, 'OR0000015', 'Anjaneyulu Bathula', 'M', '1955-01-01', '9849010019', NULL, NULL, 'Guntur, Andhra Pradesh', 'Guntur', NULL, NULL, 'te', NULL, true, 4, '2026-12-11 06:55:30.658951+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (20, 'IV0000001', 'Kavitha Reddy', 'F', '1995-01-01', '9849010020', NULL, NULL, 'Vijayawada, Andhra Pradesh', 'Vijayawada', 'B+', NULL, 'en', NULL, true, 4, '2026-11-24 06:55:30.73959+05:30', 2);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (22, 'IV0000006', 'Sravani Kandula', 'F', '1997-01-01', '9849010021', NULL, NULL, 'Guntur, Andhra Pradesh', 'Guntur', 'AB+', NULL, 'te', NULL, true, 4, '2026-12-08 06:55:30.821368+05:30', 2);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (24, 'IV0000002', 'Anusha Bommareddy', 'F', '1992-01-01', '9849010022', NULL, NULL, 'Mangalagiri, Andhra Pradesh', 'Mangalagiri', NULL, NULL, 'te', NULL, true, 4, '2026-11-28 06:55:30.889236+05:30', 2);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (26, 'IV0000007', 'Harika Pinnamaneni', 'F', '1993-01-01', '9849010023', NULL, NULL, 'Machilipatnam, Andhra Pradesh', 'Machilipatnam', 'O+', NULL, 'te', NULL, true, 4, '2026-12-15 06:55:30.963232+05:30', 2);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (28, 'OR0000017', 'Gopala Krishna Kotha', 'M', '1958-01-01', '9849010024', NULL, NULL, 'Repalle, Andhra Pradesh', 'Repalle', 'B+', NULL, 'en', NULL, true, 4, '2026-12-15 06:55:31.032577+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (29, 'OR0000018', 'Kiran Kumar Yarlagadda', 'M', '1993-01-01', '9849010025', NULL, NULL, 'Vijayawada, Andhra Pradesh', 'Vijayawada', 'B+', NULL, 'te', NULL, true, 4, '2026-12-17 06:55:31.117423+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (41, 'OR0000028', 'Tulasi Ram Pendyala', 'M', '1963-01-01', '9849010036', NULL, NULL, 'Vinukonda, Andhra Pradesh', 'Vinukonda', 'B+', NULL, 'te', NULL, true, 4, '2026-12-18 10:41:31.534869+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (50, 'OR0000019', 'Lokesh Varma', 'M', '2005-01-01', '9849010045', NULL, NULL, 'Guntur, Andhra Pradesh', 'Guntur', 'O+', 'Sulpha drugs', 'te', NULL, true, 4, '2026-12-18 06:55:31.604859+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (30, 'OR0000020', 'Suresh Babu Kanna', 'M', '1987-01-01', '9849010026', NULL, NULL, 'Vijayawada, Andhra Pradesh', 'Vijayawada', 'O+', NULL, 'te', NULL, true, 4, '2026-12-18 08:29:31.28597+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (31, 'OR0000021', 'Pavan Kalyan Gorantla', 'M', '2004-01-01', '9849010027', NULL, NULL, 'Guntur, Andhra Pradesh', 'Guntur', 'O+', NULL, 'te', NULL, true, 4, '2026-12-18 08:41:31.309123+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (32, 'OR0000022', 'Rama Devi Sunkara', 'F', '1964-01-01', '9849010028', NULL, NULL, 'Ongole, Andhra Pradesh', 'Ongole', NULL, 'NSAIDs', 'te', NULL, true, 4, '2026-12-18 08:53:31.327104+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (33, 'IV0000012', 'Haritha Nallapaneni', 'F', '1998-01-01', '9849010029', NULL, NULL, 'Vijayawada, Andhra Pradesh', 'Vijayawada', NULL, NULL, 'en', NULL, true, 4, '2026-12-18 09:05:31.338656+05:30', 2);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (34, 'OR0000023', 'Ajay Kumar Vallabhaneni', 'M', '1991-01-01', '9849010030', NULL, NULL, 'Vijayawada, Andhra Pradesh', 'Vijayawada', 'B+', NULL, 'te', NULL, true, 4, '2026-12-18 09:17:31.350559+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (35, 'IV0000013', 'Keerthi Mareddy', 'F', '1991-01-01', '9849010031', NULL, NULL, 'Guntur, Andhra Pradesh', 'Guntur', NULL, NULL, 'te', NULL, true, 4, '2026-12-18 09:29:31.378278+05:30', 2);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (36, 'OR0000024', 'Madhavi Latha Uppalapati', 'F', '1981-01-01', '9849010032', NULL, NULL, 'Guntur, Andhra Pradesh', 'Guntur', 'A+', NULL, 'te', NULL, true, 4, '2026-12-18 09:41:31.407047+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (37, 'IV0000014', 'Sowmya Ganta', 'F', '1997-01-01', '9849010033', NULL, NULL, 'Vijayawada, Andhra Pradesh', 'Vijayawada', NULL, NULL, 'te', NULL, true, 4, '2026-12-18 09:53:31.431248+05:30', 2);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (38, 'OR0000025', 'Siva Nageswara Rao', 'M', '1974-01-01', '9849010034', NULL, NULL, 'Narasaraopet, Andhra Pradesh', 'Narasaraopet', 'B+', NULL, 'en', NULL, true, 4, '2026-12-18 10:05:31.462414+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (39, 'OR0000026', 'Hemalatha Velaga', 'F', '1972-01-01', '9849010035', NULL, NULL, 'Vijayawada, Andhra Pradesh', 'Vijayawada', 'O+', NULL, 'te', NULL, true, 4, '2026-12-18 10:17:31.479084+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (40, 'OR0000027', 'Bala Murali Krishna', 'M', '1984-01-01', '9849077001', NULL, NULL, NULL, 'Eluru', NULL, NULL, 'te', NULL, true, 4, '2026-12-18 10:29:31.525512+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (42, 'OR0000029', 'Lalitha Kumari Bandi', 'F', '1967-01-01', '9849010037', NULL, NULL, 'Tenali, Andhra Pradesh', 'Tenali', 'O+', NULL, 'te', NULL, true, 4, '2026-12-18 10:53:31.544285+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (43, 'OR0000030', 'Durga Prasad Mutyala', 'M', '1989-01-01', '9849010038', NULL, NULL, 'Tenali, Andhra Pradesh', 'Tenali', 'A+', NULL, 'en', NULL, true, 4, '2026-12-18 11:05:31.551931+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (44, 'IV0000015', 'Revathi Komma', 'F', '1996-01-01', '9849010039', NULL, NULL, 'Guntur, Andhra Pradesh', 'Guntur', 'O+', NULL, 'te', NULL, true, 4, '2026-12-18 11:17:31.558374+05:30', 2);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (45, 'IV0000016', 'Saritha Achanta', 'F', '1976-01-01', '9849010040', NULL, NULL, 'Vijayawada, Andhra Pradesh', 'Vijayawada', 'B+', NULL, 'te', NULL, true, 4, '2026-12-18 11:29:31.566044+05:30', 2);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (46, 'IV0000017', 'Usha Rani Gutta', 'F', '1980-01-01', '9849010041', NULL, NULL, 'Mangalagiri, Andhra Pradesh', 'Mangalagiri', 'B+', NULL, 'te', NULL, true, 4, '2026-12-18 11:41:31.573015+05:30', 2);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (47, 'OR0000031', 'Naveen Chowdary', 'M', '2000-01-01', '9849010042', NULL, NULL, 'Guntur, Andhra Pradesh', 'Guntur', 'AB+', NULL, 'en', NULL, true, 4, '2026-12-18 11:53:31.579739+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (48, 'OR0000032', 'Annapurna Vadlamudi', 'F', '1959-01-01', '9849010043', NULL, NULL, 'Vijayawada, Andhra Pradesh', 'Vijayawada', 'B+', NULL, 'te', NULL, true, 4, '2026-12-18 12:05:31.585467+05:30', 1);
INSERT INTO public.patients (id, uhid, full_name, gender, dob, phone, alt_phone, email, address, city, blood_group, allergies, preferred_lang, abha_id, portal_enabled, created_by, created_at, reg_dept_id) OVERRIDING SYSTEM VALUE VALUES (49, 'IV0000018', 'Shiva Parvathi Dasari', 'F', '1978-01-01', '9849010044', NULL, NULL, 'Guntur, Andhra Pradesh', 'Guntur', 'O+', NULL, 'en', NULL, true, 4, '2026-12-18 12:17:31.595147+05:30', 2);


--
-- Data for Name: payments; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (1, 1, 'payment', 'cash', 50000, NULL, 4, '2026-11-22 06:55:29.715858+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (2, 2, 'payment', 'card', 50000, NULL, 4, '2026-11-24 06:55:29.745048+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (3, 3, 'payment', 'upi', 50000, NULL, 4, '2026-11-27 06:55:29.761599+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (4, 4, 'payment', 'upi', 50000, NULL, 4, '2026-12-03 06:55:29.779508+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (5, 5, 'payment', 'upi', 70000, NULL, 4, '2026-12-06 06:55:29.794334+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (6, 6, 'payment', 'upi', 50000, NULL, 4, '2026-12-09 06:55:29.809748+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (7, 7, 'payment', 'upi', 50000, NULL, 4, '2026-11-21 06:55:29.828384+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (8, 8, 'payment', 'card', 195000, NULL, 4, '2026-11-21 06:55:29.848723+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (9, 9, 'payment', 'card', 31000, NULL, 12, '2026-11-21 06:55:29.887439+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (10, 10, 'payment', 'upi', 50000, NULL, 4, '2026-11-23 06:55:29.901404+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (11, 11, 'payment', 'cash', 730000, NULL, 4, '2026-11-23 06:55:29.924946+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (12, 12, 'payment', 'upi', 31000, NULL, 12, '2026-11-23 06:55:29.956679+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (13, 13, 'payment', 'upi', 50000, NULL, 4, '2026-11-26 06:55:29.968139+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (14, 14, 'payment', 'upi', 155000, NULL, 4, '2026-11-26 06:55:29.989969+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (15, 15, 'payment', 'card', 31000, NULL, 12, '2026-11-26 06:55:30.051614+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (16, 16, 'payment', 'upi', 50000, NULL, 4, '2026-11-28 06:55:30.068645+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (17, 17, 'payment', 'upi', 205000, NULL, 4, '2026-11-28 06:55:30.083302+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (18, 18, 'payment', 'cash', 31000, NULL, 12, '2026-11-28 06:55:30.116958+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (19, 19, 'payment', 'upi', 50000, NULL, 4, '2026-12-01 06:55:30.13587+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (20, 20, 'payment', 'upi', 55000, NULL, 4, '2026-12-01 06:55:30.148857+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (21, 21, 'payment', 'card', 31000, NULL, 12, '2026-12-01 06:55:30.172457+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (22, 22, 'payment', 'upi', 70000, NULL, 4, '2026-12-02 06:55:30.183857+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (23, 23, 'payment', 'upi', 375000, NULL, 4, '2026-12-02 06:55:30.198649+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (24, 24, 'payment', 'upi', 13500, NULL, 12, '2026-12-02 06:55:30.232173+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (25, 25, 'payment', 'cash', 50000, NULL, 4, '2026-12-05 06:55:30.240607+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (26, 26, 'payment', 'card', 100000, NULL, 4, '2026-12-05 06:55:30.254487+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (27, 27, 'payment', 'upi', 31000, NULL, 12, '2026-12-05 06:55:30.280516+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (28, 28, 'payment', 'upi', 70000, NULL, 4, '2026-12-07 06:55:30.289595+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (29, 29, 'payment', 'upi', 400000, NULL, 4, '2026-12-07 06:55:30.306449+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (30, 30, 'payment', 'upi', 13500, NULL, 12, '2026-12-07 06:55:30.340044+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (31, 31, 'payment', 'upi', 50000, NULL, 4, '2026-12-10 06:55:30.347994+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (32, 32, 'payment', 'upi', 650000, NULL, 4, '2026-12-10 06:55:30.362022+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (33, 33, 'payment', 'upi', 31000, NULL, 12, '2026-12-10 06:55:30.393362+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (34, 34, 'payment', 'card', 50000, NULL, 4, '2026-12-14 06:55:30.402802+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (35, 35, 'payment', 'cash', 40000, NULL, 4, '2026-12-14 06:55:30.419618+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (36, 36, 'payment', 'card', 31000, NULL, 12, '2026-12-14 06:55:30.447175+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (37, 37, 'payment', 'cash', 50000, NULL, 4, '2026-11-29 06:55:30.457954+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (38, 38, 'payment', 'card', 75000, NULL, 4, '2026-11-29 06:55:30.470962+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (39, 39, 'advance', 'upi', 5000000, NULL, 4, '2026-11-29 06:55:30.499774+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (40, 39, 'payment', 'upi', 14514000, NULL, 4, '2026-11-29 06:55:30.556015+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (41, 40, 'payment', 'upi', 50000, NULL, 4, '2026-12-04 06:55:30.562567+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (42, 41, 'payment', 'upi', 80000, NULL, 4, '2026-12-04 06:55:30.578639+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (43, 42, 'advance', 'upi', 5000000, NULL, 4, '2026-12-04 06:55:30.606978+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (44, 42, 'payment', 'upi', 17134000, NULL, 4, '2026-12-04 06:55:30.655897+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (45, 43, 'payment', 'card', 50000, NULL, 4, '2026-12-11 06:55:30.660974+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (46, 44, 'payment', 'card', 80000, NULL, 4, '2026-12-11 06:55:30.680337+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (47, 45, 'advance', 'upi', 1000000, NULL, 4, '2026-12-11 06:55:30.708442+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (48, 45, 'refund', 'cash', 625000, NULL, 4, '2026-12-11 06:55:30.732095+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (49, 46, 'payment', 'cash', 70000, NULL, 4, '2026-11-24 06:55:30.745119+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (50, 47, 'payment', 'cash', 385000, NULL, 4, '2026-11-24 06:55:30.766071+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (51, 48, 'payment', 'cash', 6000, NULL, 12, '2026-11-24 06:55:30.801785+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (52, 49, 'payment', 'upi', 70000, NULL, 4, '2026-12-08 06:55:30.823799+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (53, 50, 'payment', 'upi', 385000, NULL, 4, '2026-12-08 06:55:30.837758+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (54, 51, 'payment', 'upi', 6000, NULL, 12, '2026-12-08 06:55:30.873969+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (55, 52, 'payment', 'upi', 70000, NULL, 4, '2026-11-28 06:55:30.892394+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (56, 53, 'payment', 'card', 385000, NULL, 4, '2026-11-28 06:55:30.907894+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (57, 54, 'payment', 'cash', 6000, NULL, 12, '2026-11-28 06:55:30.943524+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (58, 55, 'payment', 'upi', 70000, NULL, 4, '2026-12-15 06:55:30.965885+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (59, 56, 'payment', 'card', 385000, NULL, 4, '2026-12-15 06:55:30.982799+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (60, 57, 'payment', 'cash', 6000, NULL, 12, '2026-12-15 06:55:31.016048+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (61, 58, 'payment', 'upi', 50000, NULL, 4, '2026-12-15 06:55:31.034632+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (62, 59, 'advance', 'card', 6000000, NULL, 4, '2026-12-15 06:55:31.063571+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (63, 60, 'payment', 'cash', 50000, NULL, 4, '2026-12-17 06:55:31.11932+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (64, 61, 'advance', 'card', 6000000, NULL, 4, '2026-12-17 06:55:31.13632+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (65, 62, 'payment', 'upi', 50000, NULL, 4, '2026-12-18 08:29:31.288633+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (66, 63, 'payment', 'upi', 10000, NULL, 12, '2026-12-18 08:29:31.3029+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (67, 64, 'payment', 'card', 50000, NULL, 4, '2026-12-18 08:41:31.311202+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (68, 65, 'payment', 'cash', 10000, NULL, 12, '2026-12-18 08:41:31.322175+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (69, 66, 'payment', 'card', 50000, NULL, 4, '2026-12-18 08:53:31.328896+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (70, 67, 'payment', 'upi', 70000, NULL, 4, '2026-12-18 09:05:31.340843+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (71, 68, 'payment', 'upi', 50000, NULL, 4, '2026-12-18 09:17:31.352487+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (72, 69, 'payment', 'cash', 75000, NULL, 4, '2026-12-18 09:17:31.364503+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (73, 70, 'payment', 'upi', 70000, NULL, 4, '2026-12-18 09:29:31.380008+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (74, 71, 'payment', 'upi', 195000, NULL, 4, '2026-12-18 09:29:31.39098+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (75, 72, 'payment', 'upi', 50000, NULL, 4, '2026-12-18 09:41:31.408858+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (76, 73, 'payment', 'cash', 730000, NULL, 4, '2026-12-18 09:41:31.422085+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (77, 74, 'payment', 'upi', 70000, NULL, 4, '2026-12-18 09:53:31.433092+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (78, 75, 'payment', 'card', 360000, NULL, 4, '2026-12-18 09:53:31.444455+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (79, 76, 'payment', 'cash', 50000, NULL, 4, '2026-12-18 10:05:31.465366+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (80, 78, 'payment', 'card', 50000, NULL, 4, '2026-12-18 10:17:31.481526+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (81, 79, 'advance', 'upi', 2000000, NULL, 4, '2026-12-18 10:17:31.503301+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (82, 80, 'advance', 'cash', 1000000, NULL, 4, '2026-12-18 10:29:31.525512+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (83, 81, 'payment', 'cash', 50000, NULL, 4, '2026-12-18 10:41:31.537305+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (84, 82, 'payment', 'upi', 50000, NULL, 4, '2026-12-18 10:53:31.54719+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (85, 83, 'payment', 'cash', 50000, NULL, 4, '2026-12-18 11:05:31.55392+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (86, 84, 'payment', 'upi', 70000, NULL, 4, '2026-12-18 11:17:31.560695+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (87, 85, 'payment', 'upi', 70000, NULL, 4, '2026-12-18 11:29:31.568057+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (88, 86, 'payment', 'card', 70000, NULL, 4, '2026-12-18 11:41:31.575177+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (89, 88, 'payment', 'upi', 50000, NULL, 4, '2026-12-18 12:05:31.587201+05:30');
INSERT INTO public.payments (id, bill_id, kind, mode, amount, ref_no, received_by, at) OVERRIDING SYSTEM VALUE VALUES (90, 89, 'payment', 'cash', 70000, NULL, 4, '2026-12-18 12:17:31.597026+05:30');


--
-- Data for Name: prescription_items; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (1, 1, 2, 'Aceclofenac', '1 tab', '1-0-1', 5, NULL, 'After food', 10, 0);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (2, 1, 4, 'Pantoprazole', '1 tab', '1-0-0', 5, NULL, 'Before food', 5, 0);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (3, 2, 2, 'Aceclofenac', '1 tab', '1-0-1', 5, NULL, 'After food', 10, 0);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (4, 2, 4, 'Pantoprazole', '1 tab', '1-0-0', 5, NULL, 'Before food', 5, 0);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (5, 3, 2, 'Aceclofenac', '1 tab', '1-0-1', 5, NULL, 'After food', 10, 0);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (6, 3, 4, 'Pantoprazole', '1 tab', '1-0-0', 5, NULL, 'Before food', 5, 0);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (7, 4, 2, 'Aceclofenac', '1 tab', '1-0-1', 5, NULL, 'After food', 10, 0);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (8, 4, 4, 'Pantoprazole', '1 tab', '1-0-0', 5, NULL, 'Before food', 5, 0);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (9, 5, 15, 'Folic Acid', '1 tab', '1-0-0', 30, NULL, 'After food', 30, 0);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (10, 6, 2, 'Aceclofenac', '1 tab', '1-0-1', 5, NULL, 'After food', 10, 0);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (11, 6, 4, 'Pantoprazole', '1 tab', '1-0-0', 5, NULL, 'Before food', 5, 0);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (12, 7, 2, 'Aceclofenac', '1 tab', '1-0-1', 5, NULL, 'After food', 10, 10);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (13, 7, 4, 'Pantoprazole', '1 tab', '1-0-0', 5, NULL, 'Before food', 5, 5);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (14, 7, 5, 'Calcium', '1 tab', '0-1-0', 30, NULL, 'After food', 30, 30);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (15, 8, 2, 'Aceclofenac', '1 tab', '1-0-1', 5, NULL, 'After food', 10, 10);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (16, 8, 4, 'Pantoprazole', '1 tab', '1-0-0', 5, NULL, 'Before food', 5, 5);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (17, 8, 5, 'Calcium', '1 tab', '0-1-0', 30, NULL, 'After food', 30, 30);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (18, 9, 2, 'Aceclofenac', '1 tab', '1-0-1', 5, NULL, 'After food', 10, 10);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (19, 9, 4, 'Pantoprazole', '1 tab', '1-0-0', 5, NULL, 'Before food', 5, 5);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (20, 9, 5, 'Calcium', '1 tab', '0-1-0', 30, NULL, 'After food', 30, 30);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (21, 10, 2, 'Aceclofenac', '1 tab', '1-0-1', 5, NULL, 'After food', 10, 10);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (22, 10, 4, 'Pantoprazole', '1 tab', '1-0-0', 5, NULL, 'Before food', 5, 5);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (23, 10, 5, 'Calcium', '1 tab', '0-1-0', 30, NULL, 'After food', 30, 30);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (24, 11, 2, 'Aceclofenac', '1 tab', '1-0-1', 5, NULL, 'After food', 10, 10);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (25, 11, 4, 'Pantoprazole', '1 tab', '1-0-0', 5, NULL, 'Before food', 5, 5);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (26, 11, 5, 'Calcium', '1 tab', '0-1-0', 30, NULL, 'After food', 30, 30);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (27, 12, 15, 'Folic Acid', '1 tab', '1-0-0', 30, NULL, 'After food', 30, 30);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (28, 12, 17, 'Letrozole', '1 tab', '1-0-0', 5, NULL, 'After food', 5, 5);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (29, 13, 2, 'Aceclofenac', '1 tab', '1-0-1', 5, NULL, 'After food', 10, 10);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (30, 13, 4, 'Pantoprazole', '1 tab', '1-0-0', 5, NULL, 'Before food', 5, 5);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (31, 13, 5, 'Calcium', '1 tab', '0-1-0', 30, NULL, 'After food', 30, 30);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (32, 14, 15, 'Folic Acid', '1 tab', '1-0-0', 30, NULL, 'After food', 30, 30);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (33, 14, 17, 'Letrozole', '1 tab', '1-0-0', 5, NULL, 'After food', 5, 5);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (34, 15, 2, 'Aceclofenac', '1 tab', '1-0-1', 5, NULL, 'After food', 10, 10);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (35, 15, 4, 'Pantoprazole', '1 tab', '1-0-0', 5, NULL, 'Before food', 5, 5);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (36, 15, 5, 'Calcium', '1 tab', '0-1-0', 30, NULL, 'After food', 30, 30);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (37, 16, 2, 'Aceclofenac', '1 tab', '1-0-1', 5, NULL, 'After food', 10, 10);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (38, 16, 4, 'Pantoprazole', '1 tab', '1-0-0', 5, NULL, 'Before food', 5, 5);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (39, 16, 5, 'Calcium', '1 tab', '0-1-0', 30, NULL, 'After food', 30, 30);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (40, 17, 13, 'Enoxaparin', '40 mg', '0-0-1', 5, NULL, 'Subcutaneous', 5, 5);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (41, 17, 9, 'Ceftriaxone', '1 g', '1-0-1', 3, NULL, 'Subcutaneous', 6, 6);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (42, 18, 13, 'Enoxaparin', '40 mg', '0-0-1', 5, NULL, 'Subcutaneous', 5, 5);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (43, 18, 9, 'Ceftriaxone', '1 g', '1-0-1', 3, NULL, 'Subcutaneous', 6, 6);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (44, 19, 15, 'Folic Acid', '1 tab', '1-0-0', 30, NULL, 'After food', 30, 30);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (45, 20, 15, 'Folic Acid', '1 tab', '1-0-0', 30, NULL, 'After food', 30, 30);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (46, 21, 15, 'Folic Acid', '1 tab', '1-0-0', 30, NULL, 'After food', 30, 30);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (47, 22, 15, 'Folic Acid', '1 tab', '1-0-0', 30, NULL, 'After food', 30, 30);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (48, 23, 13, 'Enoxaparin', '40 mg', '0-0-1', 5, NULL, 'Subcutaneous', 5, 5);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (49, 23, 1, 'Paracetamol', '1 tab', '1-1-1', 5, NULL, 'After food', 15, 15);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (50, 24, 10, 'Tramadol', '1 cap', 'SOS', 3, NULL, 'After food', 6, 0);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (51, 25, 2, 'Aceclofenac', '1 tab', '1-0-1', 5, NULL, 'After food', 10, 10);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (52, 25, 4, 'Pantoprazole', '1 tab', '1-0-0', 5, NULL, 'Before food', 5, 5);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (53, 26, 2, 'Aceclofenac', '1 tab', '1-0-1', 5, NULL, 'After food', 10, 10);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (54, 26, 4, 'Pantoprazole', '1 tab', '1-0-0', 5, NULL, 'Before food', 5, 5);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (55, 27, 2, 'Aceclofenac', '1 tab', '1-0-1', 5, NULL, 'After food', 10, 0);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (56, 27, 4, 'Pantoprazole', '1 tab', '1-0-0', 5, NULL, 'Before food', 5, 0);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (57, 27, 5, 'Calcium', '1 tab', '0-1-0', 30, NULL, 'After food', 30, 0);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (58, 28, 15, 'Folic Acid', '1 tab', '1-0-0', 30, NULL, 'After food', 30, 0);
INSERT INTO public.prescription_items (id, prescription_id, medicine_id, drug_text, dose, frequency, duration_days, route, instructions, qty, dispensed_qty) OVERRIDING SYSTEM VALUE VALUES (59, 28, 17, 'Letrozole', '1 tab', '1-0-0', 5, NULL, 'After food', 5, 0);


--
-- Data for Name: prescriptions; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (1, 1, 1, 2, 'Hot fomentation, stretching', NULL, false, '2026-11-22 06:55:29.737596+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (2, 2, 2, 2, 'Hot fomentation, stretching', NULL, false, '2026-11-24 06:55:29.755646+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (3, 3, 3, 2, 'Hot fomentation, stretching', NULL, false, '2026-11-27 06:55:29.770726+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (4, 4, 4, 2, 'Hot fomentation, stretching', NULL, false, '2026-12-03 06:55:29.788671+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (5, 5, 5, 3, 'Walk 30 min daily', NULL, false, '2026-12-06 06:55:29.803667+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (6, 6, 6, 2, 'Hot fomentation, stretching', NULL, false, '2026-12-09 06:55:29.821132+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (7, 7, 7, 2, 'Review with reports', '2026-12-05', true, '2026-11-21 06:55:29.879304+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (8, 8, 8, 2, 'Review with reports', '2026-12-07', true, '2026-11-23 06:55:29.950055+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (9, 9, 9, 2, 'Review with reports', '2026-12-10', true, '2026-11-26 06:55:30.044766+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (10, 10, 10, 2, 'Review with reports', '2026-12-12', true, '2026-11-28 06:55:30.110775+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (11, 11, 11, 2, 'Review with reports', '2026-12-15', true, '2026-12-01 06:55:30.166868+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (12, 12, 12, 3, 'Review with reports', '2026-12-16', true, '2026-12-02 06:55:30.227756+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (13, 13, 13, 2, 'Review with reports', '2026-12-19', true, '2026-12-05 06:55:30.275797+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (14, 14, 14, 3, 'Review with reports', '2026-12-21', true, '2026-12-07 06:55:30.335333+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (15, 15, 15, 2, 'Review with reports', '2026-12-24', true, '2026-12-10 06:55:30.379524+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (16, 16, 16, 2, 'Review with reports', '2026-12-28', true, '2026-12-14 06:55:30.442169+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (17, 18, 17, 2, NULL, NULL, true, '2026-11-29 06:55:30.534152+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (18, 20, 18, 2, NULL, NULL, true, '2026-12-04 06:55:30.638181+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (19, 23, 20, 3, NULL, NULL, true, '2026-11-24 06:55:30.796597+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (20, 24, 22, 3, NULL, NULL, true, '2026-12-08 06:55:30.869043+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (21, 25, 24, 3, NULL, NULL, true, '2026-11-28 06:55:30.938672+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (22, 26, 26, 3, NULL, NULL, true, '2026-12-15 06:55:31.011194+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (24, 28, 28, 2, NULL, NULL, false, '2026-12-15 06:55:31.1152+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (23, 28, 28, 2, NULL, NULL, true, '2026-12-15 06:55:31.106822+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (25, 31, 30, 2, 'Rest 3 days', NULL, true, '2026-12-18 08:29:31.296415+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (26, 32, 31, 2, 'Rest 3 days', NULL, true, '2026-12-18 08:41:31.317535+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (27, 33, 32, 2, 'Review in 1 month', '2027-01-17', false, '2026-12-18 08:53:31.335563+05:30');
INSERT INTO public.prescriptions (id, encounter_id, patient_id, prescribed_by, advice, follow_up_on, dispensed, created_at) OVERRIDING SYSTEM VALUE VALUES (28, 34, 33, 3, 'Review in 1 month', '2027-01-17', false, '2026-12-18 09:05:31.347451+05:30');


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

INSERT INTO public.procedures (id, encounter_id, catalog_id, name, status, scheduled_at, started_at, ended_at, surgeon_id, anaesthetist, anaesthesia, op_notes, post_op_orders, created_by, created_at) OVERRIDING SYSTEM VALUE VALUES (1, 18, 1, 'Total Knee Replacement (unilateral)', 'done', '2026-11-29 06:55:30.516+05:30', '2026-11-29 06:55:30.525+05:30', '2026-11-29 06:55:30.527+05:30', 2, 'Dr. M. Rao', 'Spinal', 'Total Knee Replacement done under spinal anaesthesia. Uneventful.', 'IV antibiotics 48 h, DVT prophylaxis, physio from day 1', 2, '2026-11-29 06:55:30.518035+05:30');
INSERT INTO public.procedures (id, encounter_id, catalog_id, name, status, scheduled_at, started_at, ended_at, surgeon_id, anaesthetist, anaesthesia, op_notes, post_op_orders, created_by, created_at) OVERRIDING SYSTEM VALUE VALUES (2, 20, 2, 'Total Hip Replacement', 'done', '2026-12-04 06:55:30.624+05:30', '2026-12-04 06:55:30.63+05:30', '2026-12-04 06:55:30.632+05:30', 2, 'Dr. M. Rao', 'Spinal', 'Total Hip Replacement done under spinal anaesthesia. Uneventful.', 'IV antibiotics 48 h, DVT prophylaxis, physio from day 1', 2, '2026-12-04 06:55:30.625121+05:30');
INSERT INTO public.procedures (id, encounter_id, catalog_id, name, status, scheduled_at, started_at, ended_at, surgeon_id, anaesthetist, anaesthesia, op_notes, post_op_orders, created_by, created_at) OVERRIDING SYSTEM VALUE VALUES (3, 28, 1, 'Total Knee Replacement (unilateral)', 'done', '2026-12-15 08:55:31.088+05:30', '2026-12-15 06:55:31.099+05:30', '2026-12-15 06:55:31.101+05:30', 2, NULL, 'Spinal', 'Cemented TKR, medial parapatellar approach. Tourniquet 70 min.', 'IV antibiotics, enoxaparin, physio D1', 2, '2026-12-15 06:55:31.089317+05:30');
INSERT INTO public.procedures (id, encounter_id, catalog_id, name, status, scheduled_at, started_at, ended_at, surgeon_id, anaesthetist, anaesthesia, op_notes, post_op_orders, created_by, created_at) OVERRIDING SYSTEM VALUE VALUES (4, 30, 3, 'ACL Reconstruction (arthroscopic)', 'planned', '2026-12-18 08:55:31.156+05:30', NULL, NULL, 2, NULL, 'Spinal', NULL, NULL, 2, '2026-12-17 06:55:31.157353+05:30');
INSERT INTO public.procedures (id, encounter_id, catalog_id, name, status, scheduled_at, started_at, ended_at, surgeon_id, anaesthetist, anaesthesia, op_notes, post_op_orders, created_by, created_at) OVERRIDING SYSTEM VALUE VALUES (5, 41, 4, 'Fracture Fixation – ORIF', 'planned', '2026-12-19 10:17:31.505+05:30', NULL, NULL, 2, NULL, 'Regional block', NULL, NULL, 2, '2026-12-18 10:17:31.506325+05:30');


--
-- Data for Name: reminder_deliveries; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: reminders; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.reminders (id, title, message, created_by, target_dept_id, target_role, target_staff_id, target_patient_id, recurrence, times_of_day, weekdays, interval_days, cycle_on_days, cycle_off_days, start_date, end_date, max_occurrences, fired_count, tz, sound, vibrate, whatsapp, priority, is_paused, paused_until, next_fire_at, created_at) OVERRIDING SYSTEM VALUE VALUES (1, 'LN2 tank top-up', 'Check and top up liquid nitrogen in tanks T1 and T2', 3, 2, NULL, NULL, NULL, 'every_n_days', '{10:00:00}', 127, 2, NULL, NULL, '2026-12-18', NULL, NULL, 0, 'Asia/Kolkata', 'alarm', true, true, 2, false, NULL, '2026-12-18 10:00:00+05:30', '2026-12-18 06:55:31.732619+05:30');
INSERT INTO public.reminders (id, title, message, created_by, target_dept_id, target_role, target_staff_id, target_patient_id, recurrence, times_of_day, weekdays, interval_days, cycle_on_days, cycle_off_days, start_date, end_date, max_occurrences, fired_count, tz, sound, vibrate, whatsapp, priority, is_paused, paused_until, next_fire_at, created_at) OVERRIDING SYSTEM VALUE VALUES (2, 'Embryo culture check', 'Day-3 / Day-5 embryo assessment', 3, 2, 'lab_tech', NULL, NULL, 'cycle', '{09:30:00,16:30:00}', 127, 1, 2, 1, '2026-12-18', NULL, NULL, 0, 'Asia/Kolkata', 'bell', true, false, 1, false, NULL, '2026-12-18 09:30:00+05:30', '2026-12-18 06:55:31.735494+05:30');
INSERT INTO public.reminders (id, title, message, created_by, target_dept_id, target_role, target_staff_id, target_patient_id, recurrence, times_of_day, weekdays, interval_days, cycle_on_days, cycle_off_days, start_date, end_date, max_occurrences, fired_count, tz, sound, vibrate, whatsapp, priority, is_paused, paused_until, next_fire_at, created_at) OVERRIDING SYSTEM VALUE VALUES (3, 'Ortho ward round', 'Post-op patients first', 2, 1, NULL, NULL, NULL, 'daily', '{08:00:00,18:00:00}', 127, 1, NULL, NULL, '2026-12-18', NULL, NULL, 0, 'Asia/Kolkata', 'chime', true, false, 1, false, NULL, '2026-12-18 08:00:00+05:30', '2026-12-18 06:55:31.737898+05:30');
INSERT INTO public.reminders (id, title, message, created_by, target_dept_id, target_role, target_staff_id, target_patient_id, recurrence, times_of_day, weekdays, interval_days, cycle_on_days, cycle_off_days, start_date, end_date, max_occurrences, fired_count, tz, sound, vibrate, whatsapp, priority, is_paused, paused_until, next_fire_at, created_at) OVERRIDING SYSTEM VALUE VALUES (4, 'Cash counter closing', 'Tally cash, UPI and card', 1, NULL, 'receptionist', NULL, NULL, 'weekly', '{20:30:00}', 63, 1, NULL, NULL, '2026-12-18', NULL, NULL, 0, 'Asia/Kolkata', 'chime', true, false, 1, false, NULL, '2026-12-18 20:30:00+05:30', '2026-12-18 06:55:31.739942+05:30');
INSERT INTO public.reminders (id, title, message, created_by, target_dept_id, target_role, target_staff_id, target_patient_id, recurrence, times_of_day, weekdays, interval_days, cycle_on_days, cycle_off_days, start_date, end_date, max_occurrences, fired_count, tz, sound, vibrate, whatsapp, priority, is_paused, paused_until, next_fire_at, created_at) OVERRIDING SYSTEM VALUE VALUES (5, 'Call Ramaiah Naidu for suture removal', 'Day-14 review after knee replacement', 4, NULL, NULL, NULL, NULL, 'once', '{11:00:00}', 127, 1, NULL, NULL, '2026-12-19', NULL, NULL, 0, 'Asia/Kolkata', 'alarm', true, false, 2, false, NULL, '2026-12-19 11:00:00+05:30', '2026-12-18 06:55:31.742041+05:30');


--
-- Data for Name: staff; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (1, 'admin', NULL, 'Hospital Admin', '9000000001', 'admin@shivashankara.in', '$2b$10$58JmUI3/D/naYftko1shQeqDPgrfWrI.w0LEeeu4SRG/i4c9WNCOS', NULL, NULL, 'Administrator', NULL, NULL, true, '2026-12-18 06:55:27.321286+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (2, 'doctor', 1, 'Dr. Shivashankar Rao', '9000000010', 'ortho1@shivashankara.in', '$2b$10$58JmUI3/D/naYftko1shQeqDPgrfWrI.w0LEeeu4SRG/i4c9WNCOS', 'KMC-45120', 'MS (Ortho), FIJR', 'Chief Orthopaedic Surgeon', NULL, NULL, true, '2026-12-18 06:55:27.322084+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (3, 'doctor', 2, 'Dr. Lakshmi Priya', '9000000020', 'ivf1@shivashankara.in', '$2b$10$58JmUI3/D/naYftko1shQeqDPgrfWrI.w0LEeeu4SRG/i4c9WNCOS', 'APMC-66210', 'MS (OBG), FRM', 'Chief Fertility Specialist', NULL, NULL, true, '2026-12-18 06:55:27.322732+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (4, 'receptionist', NULL, 'Anitha (Front Desk)', '9000000040', 'reception@shivashankara.in', '$2b$10$58JmUI3/D/naYftko1shQeqDPgrfWrI.w0LEeeu4SRG/i4c9WNCOS', NULL, NULL, 'Front Office', NULL, NULL, true, '2026-12-18 06:55:27.323044+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (5, 'receptionist', NULL, 'Suresh (Front Desk)', '9000000041', 'reception2@shivashankara.in', '$2b$10$58JmUI3/D/naYftko1shQeqDPgrfWrI.w0LEeeu4SRG/i4c9WNCOS', NULL, NULL, 'Front Office', NULL, NULL, true, '2026-12-18 06:55:27.323508+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (6, 'nurse', 1, 'Sr. Mary (Ortho Ward)', '9000000050', 'nurse.ortho@shivashankara.in', '$2b$10$58JmUI3/D/naYftko1shQeqDPgrfWrI.w0LEeeu4SRG/i4c9WNCOS', NULL, 'BSc Nursing', 'Ward In-charge', NULL, NULL, true, '2026-12-18 06:55:27.323935+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (7, 'nurse', 2, 'Sr. Padma (IVF)', '9000000051', 'nurse.ivf@shivashankara.in', '$2b$10$58JmUI3/D/naYftko1shQeqDPgrfWrI.w0LEeeu4SRG/i4c9WNCOS', NULL, 'GNM', 'IVF Coordinator', NULL, NULL, true, '2026-12-18 06:55:27.324291+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (8, 'nurse', 3, 'Sr. Kavya (Paeds)', '9000000052', 'nurse.paed@shivashankara.in', '$2b$10$58JmUI3/D/naYftko1shQeqDPgrfWrI.w0LEeeu4SRG/i4c9WNCOS', NULL, 'BSc Nursing', 'Staff Nurse', NULL, NULL, true, '2026-12-18 06:55:27.324547+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (9, 'lab_tech', NULL, 'Ramesh (Lab)', '9000000060', 'lab@shivashankara.in', '$2b$10$58JmUI3/D/naYftko1shQeqDPgrfWrI.w0LEeeu4SRG/i4c9WNCOS', NULL, 'DMLT', 'Lab Technician', NULL, NULL, true, '2026-12-18 06:55:27.324819+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (10, 'lab_tech', 2, 'Divya (Embryology)', '9000000061', 'embryo@shivashankara.in', '$2b$10$58JmUI3/D/naYftko1shQeqDPgrfWrI.w0LEeeu4SRG/i4c9WNCOS', NULL, 'MSc Clinical Embryology', 'Embryologist', NULL, NULL, true, '2026-12-18 06:55:27.325018+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (11, 'radiology_tech', NULL, 'Venkat (Radiology)', '9000000070', 'radiology@shivashankara.in', '$2b$10$58JmUI3/D/naYftko1shQeqDPgrfWrI.w0LEeeu4SRG/i4c9WNCOS', NULL, 'BSc MIT', 'Radiographer', NULL, NULL, true, '2026-12-18 06:55:27.325388+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (12, 'pharmacist', NULL, 'Prasad (Pharmacy)', '9000000080', 'pharmacy@shivashankara.in', '$2b$10$58JmUI3/D/naYftko1shQeqDPgrfWrI.w0LEeeu4SRG/i4c9WNCOS', NULL, 'B.Pharm', 'Pharmacist', NULL, NULL, true, '2026-12-18 06:55:27.325639+05:30');
INSERT INTO public.staff (id, role, dept_id, full_name, phone, email, password_hash, reg_no, qualification, designation, consult_fee, photo_key, is_active, created_at) OVERRIDING SYSTEM VALUE VALUES (13, 'billing', NULL, 'Neelima (Accounts)', '9000000090', 'billing@shivashankara.in', '$2b$10$58JmUI3/D/naYftko1shQeqDPgrfWrI.w0LEeeu4SRG/i4c9WNCOS', NULL, 'B.Com', 'Billing Executive', NULL, NULL, true, '2026-12-18 06:55:27.325822+05:30');


--
-- Data for Name: token_counters; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.token_counters (doctor_id, day, last_token) OVERRIDING SYSTEM VALUE VALUES (2, '2026-12-18', 12);
INSERT INTO public.token_counters (doctor_id, day, last_token) OVERRIDING SYSTEM VALUE VALUES (3, '2026-12-18', 7);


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

SELECT pg_catalog.setval('public.appointments_id_seq', 6, true);


--
-- Name: audit_log_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.audit_log_id_seq', 202, true);


--
-- Name: bed_movements_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.bed_movements_id_seq', 7, true);


--
-- Name: beds_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.beds_id_seq', 100, true);


--
-- Name: bill_items_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.bill_items_id_seq', 180, true);


--
-- Name: bill_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.bill_seq', 89, true);


--
-- Name: bills_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.bills_id_seq', 89, true);


--
-- Name: clinical_notes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.clinical_notes_id_seq', 66, true);


--
-- Name: couples_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.couples_id_seq', 5, true);


--
-- Name: departments_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.departments_id_seq', 3, true);


--
-- Name: embryos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.embryos_id_seq', 8, true);


--
-- Name: encounter_events_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.encounter_events_id_seq', 255, true);


--
-- Name: encounters_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.encounters_id_seq', 51, true);


--
-- Name: investigation_catalog_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.investigation_catalog_id_seq', 43, true);


--
-- Name: investigation_orders_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.investigation_orders_id_seq', 86, true);


--
-- Name: ivf_cycle_events_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.ivf_cycle_events_id_seq', 12, true);


--
-- Name: ivf_cycles_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.ivf_cycles_id_seq', 4, true);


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

SELECT pg_catalog.setval('public.notification_log_id_seq', 126, true);


--
-- Name: patients_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.patients_id_seq', 50, true);


--
-- Name: payments_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.payments_id_seq', 90, true);


--
-- Name: prescription_items_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.prescription_items_id_seq', 59, true);


--
-- Name: prescriptions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.prescriptions_id_seq', 28, true);


--
-- Name: procedure_catalog_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.procedure_catalog_id_seq', 15, true);


--
-- Name: procedures_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.procedures_id_seq', 5, true);


--
-- Name: reminder_deliveries_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.reminder_deliveries_id_seq', 1, false);


--
-- Name: reminders_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.reminders_id_seq', 5, true);


--
-- Name: staff_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.staff_id_seq', 13, true);


--
-- Name: uhid_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.uhid_seq', 50, true);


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
-- Name: id_counters id_counters_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.id_counters
    ADD CONSTRAINT id_counters_pkey PRIMARY KEY (prefix);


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
-- Name: patients patients_reg_dept_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.patients
    ADD CONSTRAINT patients_reg_dept_id_fkey FOREIGN KEY (reg_dept_id) REFERENCES public.departments(id);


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
-- Name: id_counters; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.id_counters ENABLE ROW LEVEL SECURITY;

--
-- PostgreSQL database dump complete
--


SET search_path = public;
SELECT demo_shift_to_today();

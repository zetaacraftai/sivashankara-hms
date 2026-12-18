-- =====================================================================
--  Shivashankara HMS — REMOVE every HMS table, view, type and function
--  ⚠️  Deletes ALL hospital data in this database. Use only to start over.
--  Safe on Supabase / Neon: touches only the HMS objects, nothing else.
--  After this, run shivashankara_hms_empty.sql (or _sample.sql) once.
-- =====================================================================
DROP VIEW IF EXISTS public.v_live_queue, public.v_bed_board CASCADE;

DROP TABLE IF EXISTS
  public.reminder_deliveries, public.reminders, public.payments, public.bill_items, public.bills,
  public.embryos, public.ivf_cycle_events, public.ivf_cycles, public.procedures, public.procedure_catalog,
  public.bed_movements, public.admissions, public.beds, public.wards,
  public.prescription_items, public.prescriptions, public.medicine_batches, public.medicines,
  public.investigation_orders, public.investigation_catalog, public.clinical_notes, public.encounter_events,
  public.token_counters, public.encounters, public.appointments, public.couples, public.patients,
  public.staff, public.departments, public.notification_log, public.audit_log, public.otp_codes, public.demo_meta
  CASCADE;

DROP SEQUENCE IF EXISTS public.uhid_seq, public.bill_seq CASCADE;

DROP FUNCTION IF EXISTS public.trg_bill_totals() CASCADE;
DROP FUNCTION IF EXISTS public.ensure_month_partitions(integer, integer) CASCADE;
DROP FUNCTION IF EXISTS public.detach_month(text, date) CASCADE;
DROP FUNCTION IF EXISTS public.shift_all_dates(integer) CASCADE;
DROP FUNCTION IF EXISTS public.demo_shift_to_today() CASCADE;

DROP TYPE IF EXISTS
  public.staff_role, public.gender_t, public.encounter_kind, public.encounter_stage, public.encounter_outcome,
  public.admission_source, public.inv_category, public.inv_phase, public.inv_status, public.note_type,
  public.procedure_status, public.bed_status, public.bill_kind, public.bill_status, public.bill_item_kind,
  public.pay_mode, public.pay_kind, public.ivf_cycle_status, public.ivf_outcome, public.embryo_status,
  public.recurrence_t, public.delivery_status, public.appt_status
  CASCADE;

SELECT 'HMS objects removed — now run shivashankara_hms_empty.sql' AS done;

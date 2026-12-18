-- Demo helpers: keep sample data "current" whenever it is loaded.
-- demo_shift_to_today() moves every date/time in the database forward by the number of days
-- since the snapshot was taken, so today's queue, admissions and reminders look live.

CREATE TABLE IF NOT EXISTS demo_meta (snapshot_date date NOT NULL);

CREATE OR REPLACE FUNCTION shift_all_dates(days int) RETURNS void LANGUAGE plpgsql AS $$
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

CREATE OR REPLACE FUNCTION demo_shift_to_today() RETURNS int LANGUAGE plpgsql AS $$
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

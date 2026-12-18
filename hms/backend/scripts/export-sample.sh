#!/usr/bin/env bash
# Exports the current database (schema + data) to ../../database/ as a portable SQL file and CSVs.
# Works with PostgreSQL 14–17 and pgAdmin. Usage: DB=ssh_hms PGHOST=localhost PGUSER=postgres scripts/export-sample.sh
set -euo pipefail
DB=${DB:-ssh_hms}
OUT=$(cd "$(dirname "$0")/../../.." && pwd)/database
mkdir -p "$OUT/csv"
TMP=$(mktemp)
pg_dump --inserts --column-inserts --no-owner --no-privileges "$DB" > "$TMP"
{
cat <<'HDR'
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
HDR
python3 - "$TMP" <<'PY'
import re, sys
s = open(sys.argv[1]).read()
s = re.sub(r'^\\.*\n', '', s, flags=re.M)                                   # psql-only meta lines
s = re.sub(r"^SELECT pg_catalog\.set_config\('search_path', '', false\);\n", '', s, flags=re.M)
s = re.sub(r'^.*SET COMPRESSION lz4;\n', '', s, flags=re.M)                  # optional, not in every build
s = re.sub(r'^INSERT INTO public\.(encounter_events|clinical_notes|notification_log|audit_log)_\d{6} ', r'INSERT INTO public.\1 ', s, flags=re.M)
s = re.sub(r'^(INSERT INTO public\.\w+ \([^)]*\)) VALUES ', r'\1 OVERRIDING SYSTEM VALUE VALUES ', s, flags=re.M)
sys.stdout.write(s)
PY
echo "SET search_path = public;"
echo "SELECT demo_shift_to_today();"
} > "$OUT/shivashankara_hms_sample.sql"
rm -f "$TMP" "$OUT"/csv/*.csv
for t in $(psql -d "$DB" -Atc "select c.relname from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relkind in ('r','p') and not c.relispartition and c.relname not in ('otp_codes','demo_meta') order by 1"); do
  if [ "$t" = staff ]; then q="select id,role,dept_id,full_name,phone,email,'Shiva@123' as demo_password,reg_no,qualification,designation,consult_fee,is_active,created_at from staff order by id"; else q="select * from $t order by 1"; fi
  psql -d "$DB" -qc "\copy ($q) to '$OUT/csv/$t.csv' csv header"
done
echo "Exported to $OUT"

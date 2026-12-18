# Backups

## What runs automatically
Every night at 02:30 IST, GitHub copies all hospital tables from Supabase, **encrypts** the copy with your
`BACKUP_PASSWORD`, and keeps it for 30 days under **Actions → Daily database backup → (a run) → Artifacts**.
It costs nothing. Without `BACKUP_PASSWORD` the files cannot be opened — store that password somewhere safe
(not only in GitHub).

Set it up once: GitHub repo → **Settings → Secrets and variables → Actions → Secrets** →
**New repository secret**:
* `DATABASE_URL` — the same Supabase *Session pooler* line you gave Render
* `BACKUP_PASSWORD` — a long password you choose

Test it: **Actions → Daily database backup → Run workflow**. A green ✓ and an artifact named `hms-backup-…` means it works.

## Restoring (only if data was lost)
You need: the downloaded artifact (a `.zip` containing `hms-YYYY-MM-DD.dump.gpg`), your `BACKUP_PASSWORD`,
and a computer with Docker Desktop. In a terminal, in the folder with the file:

```bash
unzip hms-backup-*.zip
gpg --decrypt -o hms.dump hms-*.dump.gpg          # asks for BACKUP_PASSWORD
# Restore into the Supabase database (replaces the HMS tables with the backup):
docker run --rm -v "$PWD":/b postgres:17 pg_restore --clean --if-exists --no-owner \
  --dbname="<Supabase Session pooler line>" /b/hms.dump
```
Then run `database/supabase_secure.sql` again in the Supabase SQL editor.
If you are unsure, ask for help before restoring — `--clean` overwrites the current data.

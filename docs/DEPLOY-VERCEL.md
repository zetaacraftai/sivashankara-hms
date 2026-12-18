# Vercel (screens) + Render (backend and database)

Vercel can only host the **screens** (the HMS app and the website). The **backend** has to stay switched on all
the time — live queue updates, the TV screen, reminders and alarms all depend on it — so it runs on Render
together with the **PostgreSQL database**.

```
 Vercel: HMS app (hms/frontend)  ──┐
 Vercel: website (website/)       ──┼──►  Render: backend (hms/backend)  ──►  Render: PostgreSQL
 Patients' phones (/portal)       ──┘
```

## 1. Backend + database on Render (creates the tables for you)
1. Sign in at render.com with GitHub.
2. **New → Blueprint** → choose your repository → Render reads `render.yaml` → **Apply**.
3. When asked for `CORS_ORIGINS`, enter your Vercel addresses separated by commas, e.g.
   `https://shivashankara-hms.vercel.app,https://shivashankara-site.vercel.app` (or leave empty while testing).
4. Wait for the deploy to finish. On its first start the backend creates every table and loads the
   sample hospital (`DB_INIT=sample`; use `fresh` for an empty hospital).
5. Copy the backend's address from the top of its Render page, e.g. `https://shivashankara-hms-api.onrender.com`.
   Check `https://…onrender.com/api/health` shows `{"ok":true…}`.

## 2. HMS app on Vercel
In your Vercel project → **Settings**:
* **General → Root Directory**: `hms/frontend` (Framework: Vite)
* **Environment Variables**: `VITE_API_URL` = the Render address from step 1.5 (no slash at the end)
* **Deployments → Redeploy** (the address is built into the app, so a redeploy is needed after any change)

## 3. Website on Vercel (second project)
**Add New → Project** → same repository → Root Directory `website` → Framework **Other** → Deploy.
Before that, open `website/index.html` on GitHub, search `SSH_CONFIG` and set:
* `HMS_API_URL: 'https://…onrender.com'`
* `PATIENT_PORTAL_URL: 'https://<your-hms-app>.vercel.app/portal'`
* phone numbers, address, OPD hours

## Using Supabase instead of Render's database
1. Supabase → **SQL Editor**. Run these files from `database/`, one at a time:
   1. `reset.sql` — only if an earlier attempt left tables behind (error "type … already exists")
   2. `shivashankara_hms_empty.sql` — tables + master data (or `shivashankara_hms_sample.sql` for 50 test patients)
   3. `supabase_secure.sql` — **required on Supabase**: stops its public Data API from exposing patient tables
   4. `verify.sql` — check: 3 departments, 100 beds, staff list
2. Supabase → **Connect** → copy the **Session pooler** connection string (works from Render; the "direct" one may not)
   and put your database password into it.
3. Render → **New → Web Service** → your repo:
   * Root Directory `hms/backend` · Build `npm ci` · Start `node src/server.js` · Region Singapore
   * Environment: `DATABASE_URL` = the Session pooler string · `DB_SSL` = `1` · `NODE_ENV` = `production`
     · `JWT_SECRET` = long random text · `CORS_ORIGINS` = your Vercel address(es)
4. Open `https://<render-address>/api/health` → `{"ok":true}`. Then set `VITE_API_URL` on Vercel and redeploy.

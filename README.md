# Shivashankara Hospital — Website + Hospital Management System

```
Shivashankara-HMS-Demo.html   Whole HMS + sample hospital in ONE file. Double-click to try it, no install.
website/index.html             Public website, one self-contained file (styles, fonts, scripts inside)
database/                      shivashankara_hms_sample.sql (schema + sample data), csv/ (every table)
hms/backend/                   HMS API: Node 20 + Express + PostgreSQL + live updates + WhatsApp + reminders
hms/frontend/                  HMS app (React). dist/ is already built — no build step needed to run
docs/                          TABLES.md (every table and column), DATABASE.md (design), WHATSAPP_TEMPLATES.md
```

> User manual (who does what): [docs/USER-MANUAL.md](docs/USER-MANUAL.md) · Implementation guide: [docs/IMPLEMENTATION.md](docs/IMPLEMENTATION.md)

## Three ways to check it

### 1. No install — open the demo file
Double-click **Shivashankara-HMS-Demo.html** (Chrome or Edge). It runs the real HMS and a real
PostgreSQL database inside the browser, loaded with the sample hospital. Pick any account on the login page.
Your changes are kept in that browser; **Reset demo data** on the login page starts over.

### 2. Docker — the full system with the sample data
```bash
docker compose up -d --build
```
| Open | Address |
|---|---|
| HMS (staff) | http://localhost:4000 |
| Website | http://localhost:4000/site |
| Patient portal | http://localhost:4000/portal |
| Waiting-room TV | http://localhost:4000/display |
| Database (pgAdmin / DBeaver) | host `localhost`, port `5432`, database `ssh_hms`, user `postgres`, password `postgres` |

### 3. Node + PostgreSQL on your machine
```bash
createdb ssh_hms                      # or create "ssh_hms" in pgAdmin
cd hms/backend
cp .env.example .env                  # set DATABASE_URL to your database
npm install
npm run db:sample                     # loads schema + sample hospital (no psql needed)
npm start                             # → http://localhost:4000 (HMS)  ·  /site (website)  ·  /portal  ·  /display
```
Prefer pgAdmin? Open `database/shivashankara_hms_sample.sql` in the Query Tool of an empty `ssh_hms`
database and run it, then `npm start`. For a real hospital start with `npm run db:fresh` (master data only).

> The CSS problem: opening `hms/frontend/index.html` directly shows bare text because that file is only the
> source template. Use one of the three ways above. The website is now a single file, so it always has its styles.

## Logins (password for all: `Shiva@123`)

| Role | Name | Mobile (login) |
|---|---|---|
| Reception | Anitha (Front Desk) | 9000000040 |
| Doctor — Orthopaedics | Dr. Shivashankar Rao | 9000000010 |
| Doctor — IVF & Fertility | Dr. Lakshmi Priya | 9000000020 |
| Nurse — Ortho ward | Sr. Mary | 9000000050 |
| Nurse — IVF | Sr. Padma | 9000000051 |
| Nurse — Paediatrics | Sr. Kavya | 9000000052 |
| Laboratory | Ramesh | 9000000060 |
| Embryology | Divya | 9000000061 |
| Radiology | Venkat | 9000000070 |
| Pharmacy | Prasad | 9000000080 |
| Billing | Neelima | 9000000090 |
| Admin | Hospital Admin | 9000000001 |

The login page lists these accounts as one-click buttons whenever the sample data is loaded.
**Patient portal**: mobile `9849010017` (Ramaiah Naidu, knee replacement history) or `9849010043`
(in today's queue). The one-time code is shown on screen in demo mode.

## The sample hospital
2 doctors · 50 patients · 4 IVF couples · a month of history · a busy "today".
Dates move forward automatically, so "today" is always the day you open it.

| Where to look | Who is there |
|---|---|
| Reception → Overview | ₹ to collect, today's website bookings, patients who need the desk |
| Waiting (6) | Tulasi Ram, Lalitha Kumari, Durga Prasad (Ortho) · Revathi Komma, Saritha, Usha Rani (IVF) |
| Fee not paid | Naveen Chowdary — collect at reception, then he joins the queue |
| With the doctor | Annapurna Vadlamudi (Ortho) · Shiva Parvathi Dasari (IVF) |
| At tests | Madhavi Latha (MRI pending), Sowmya Ganta (IVF hormones), Siva Nageswara Rao (bill unpaid) |
| Back for revisit (reports ready) | Ajay Kumar, Keerthi Mareddy |
| At pharmacy | Rama Devi Sunkara, Haritha Nallapaneni |
| In-patients | Gopala Krishna Kotha (post-op knee replacement) · Kiran Kumar (ACL surgery planned) · Hemalatha Velaga (wrist fracture, surgery tomorrow) · Bala Murali Krishna (emergency) |
| History examples | Ramaiah Naidu (knee replacement, discharged) · Anjaneyulu Bathula (referred to NIMS) · Kavitha Reddy (IVF, positive) |
| Reminders | LN2 top-up every 2 days, embryo checks 2-on-1-off, ward rounds, cash closing; in the demo file a front-desk alarm rings 1 minute after it first opens |

**Try the flow:** sign in as the Ortho doctor → *Done — home* for Annapurna → *Call next patient* →
order an X-ray → sign in as Reception and collect the bill → sign in as Radiology and enter the result →
the patient is automatically back in the doctor's queue as a revisit.

## Database
* `database/shivashankara_hms_sample.sql` — complete database (PostgreSQL 14–17, pgAdmin compatible)
* `database/csv/` — every table as a CSV file, to open in Excel
* `docs/TABLES.md` — every table, column, type and link
* In the HMS: **Admin → Data tables** shows every table with its live rows

Regenerating the sample: empty DB → `node db/migrate.js && psql -f db/demo_tools.sql && node db/seed.js --sample`,
start the API, `npm run sample:generate`, then `scripts/export-sample.sh`.

## Rebuilding
```bash
cd hms/frontend && npm install
npm run build                                          # HMS app → dist/ (served by the API)
npx vite build -c vite.demo.config.js                  # demo, multi-file → dist-demo/
SINGLE=1 npx vite build -c vite.demo.config.js && node demo/slim-single.mjs   # demo, one file
cd ../../website && python3 build.py                   # website → index.html (edit src/ first)
```
Checks: `cd hms/backend && npm test` (reminder schedules) and `node scripts/smoke.mjs` against a
`db:fresh` database (full OPD → tests → revisit → admission → theatre → discharge flow, ER, IVF, portal).

## Putting it online
Follow **docs/DEPLOY.md** — a step-by-step guide for a rented server with your own domain and HTTPS
(`docker-compose.prod.yml` + `deploy/`).

## Before going live
1. Set `JWT_SECRET`, a real database password, and `CORS_ORIGINS`.
2. Fill `website/src/config.js` (phones, WhatsApp, address, OPD hours, map), then `python3 website/build.py`.
3. WhatsApp: create the templates in `docs/WHATSAPP_TEMPLATES.md`, set `WHATSAPP_TOKEN` + `WHATSAPP_PHONE_ID`.
4. Load `npm run db:fresh` (not the sample), replace demo staff, fees and prices from the Admin screen.
5. Replace the logo (`website/assets/favicon.svg`, `hms/frontend/public/favicon.svg`), put HTTPS in front, schedule a nightly `pg_dump -Fc`.

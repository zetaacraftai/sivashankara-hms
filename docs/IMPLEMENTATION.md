# Shivashankara HMS — Implementation guide

Updated 18 Dec 2026

## Overview

Shivashankara HMS runs the whole hospital from one Node.js server on Render and one PostgreSQL database on Supabase. The same server serves the staff app, the patient portal, the waiting-room TV and the public website, so one address covers everything.

| Part | Address | Who uses it | Built with |
| --- | --- | --- | --- |
| Staff app (HMS) | `/` | Reception, doctors, nurses, lab, radiology, pharmacy, billing, admin | React 18 + Vite, Socket.io client |
| Patient portal | `/portal` | Patients (Telugu by default) | Same React app, OTP login |
| Waiting-room TV | `/display` | Screen in each waiting area | Same React app, no login |
| Public website | `/site` | Public: doctors, booking, live tokens | Static HTML in `website/` |
| API | `/api/...` | All of the above | Node 20, Express 5, `pg`, JWT, Socket.io |
| Database | Supabase (London) | API only | PostgreSQL 17, row-level security on |

The code lives in GitHub at `zetaacraftai/sivashankara-hms`. Every push to `main` rebuilds and redeploys the Render service `shivashankara-hms` (Frankfurt) automatically.

| Folder | Holds |
| --- | --- |
| `hms/backend/src` | API: `server.js`, `core.js`, `realtime.js`, `upgrade.js`, `routes/`, `services/` |
| `hms/backend/db` | `schema.sql`, `seed.js`, `migrate.js`, demo date tools |
| `hms/frontend/src` | Staff app, portal and TV: `pages/`, `components/`, `styles.css` |
| `hms/frontend/demo` | In-browser demo that runs the real API on PGlite |
| `database/` | Ready-to-run SQL: sample, empty, reset, Supabase lock-down, verify |
| `docs/` | Deployment, database, backups, WhatsApp templates, this guide |
| `.github/workflows` | Keep-awake ping and nightly encrypted backup |

## Roles, logins and access

Every staff member signs in with their mobile number and password. The sample hospital uses the password `Shiva@123` for all staff, so change every password before real patients are entered.

| Role | Sample login | Sees on Overview | Main screens |
| --- | --- | --- | --- |
| Admin | 9000000001 | Everything, storage warning | All screens, Admin & reports, data tables |
| Reception | 9000000040 | Payments, appointments, desk work | Front desk, Today’s OPD, Appointments, Billing, Bed board |
| Doctor, Ortho | 9000000010 | Own patients by token | My queue, Today’s OPD, In-patients, OT, Patient history |
| Doctor, IVF | 9000000020 | Own patients by token | Same as Ortho, plus IVF & embryology |
| Nurse (Ortho / IVF / Paeds) | 9000000050 / 51 / 52 | Ward patients of their department | In-patients, Bed board, OT, Today’s OPD |
| Laboratory | 9000000060 | Tests to do | Lab & imaging worklist |
| Embryology | 9000000061 | — | IVF & embryology |
| Radiology | 9000000070 | Scans to do | Lab & imaging worklist |
| Pharmacy | 9000000080 | Prescriptions to dispense | Pharmacy |
| Billing | 9000000090 | Bills to collect | Billing |
| Patient | Their own mobile, code on screen | Token, reports, medicines, bills | `/portal` |

### Doctor isolation

A doctor sees only the patients under their own care; the server enforces this, so it holds even if someone types an address by hand. The rule lives in `hms/backend/src/services/scope.js`.

- A visit or admission is the doctor’s when its doctor is them, or when it has no doctor yet and belongs to their department (an unassigned emergency, for example).
- A patient is the doctor’s when any of the patient’s visits is theirs, or the patient has no visits yet and was registered for their department.
- Everything else answers `403 This patient is under another doctor`.

| Data | What a doctor gets |
| --- | --- |
| My queue, Overview list | Own queue only, whatever is asked for |
| Today’s OPD, In-patients | Own visits and admissions only |
| Patient search, Patient history, a visit’s details | Own patients only, others refused |
| Lab worklist, recent reports, OT schedule | Own patients (and procedures they operate) |
| Bed board | Every bed’s status; other doctors’ patients show as “Occupied” with no name |
| Doctors’ queues panel on Overview | Hidden |
| Prescription print | Own prescriptions and own patients’ only |

Reception, nursing, lab, radiology, pharmacy, billing and admin work across all doctors and are not limited by this rule.

## Patient flow

Every OPD patient moves through the stages below, and only one patient can be with a doctor at a time; the server refuses a second call until the current visit is finished or requeued.

```
OPD:  Reception --fee--> Waiting --called--> WITH DOCTOR --Rx--> Pharmacy --paid--> Out
                                              |   ^   \--no medicines-------------> Out
                                              v   |
                                            Tests --reports ready--> Revisit (token R)
                                              |
                                            admit
IP:   Emergency --> Admitted --> Procedure reg. --> Pre-op tests --> Procedure --> Post-op --> Discharge (out) / Refer out
```

Tests send the patient out and back: when the last report is entered, the patient rejoins the same doctor’s queue as a revisit (token marked R). Emergency patients skip OPD and are admitted straight away; in-patients also get daily IP notes and nursing notes until discharge or referral.

| Stage | Moved on by | Screens that show the patient |
| --- | --- | --- |
| Reception | Front desk issues the token; the visit waits here until the fee is paid or marked “collect later” | Front desk, Today’s OPD, Billing |
| Waiting | Doctor calls (or reception presses **Send in** when the room is free) | Doctor’s queue, Today’s OPD, TV, patient portal |
| With doctor | Doctor finishes: tests, pharmacy, home or admit | Doctor, reception call card, Today’s OPD |
| Tests | Reception collects the test bill; lab or radiology enters results | Lab worklist (from the moment of ordering), Billing |
| Revisit | All reports in, or reception presses **Back with reports** | Doctor’s queue with “Reports ready” |
| Pharmacy | Pharmacist dispenses and takes payment, which closes the visit | Pharmacy, Today’s OPD |
| Admitted to discharge | Doctor plans procedure, nursing allocates the bed, doctor discharges or refers | In-patients, Bed board, OT schedule, Billing |

## Patient IDs and registration

Each patient gets a department ID at registration: `OR0000001` for Orthopaedics, `IV0000001` for IVF & Fertility and `PD0000001` for Paediatrics. The number runs separately per department and never repeats; the ID stays with the patient for life, even when they later visit another department.

| Rule | Where it is enforced |
| --- | --- |
| Department, full name and a 10-digit mobile are required (red \* on the form) | Form check in `FrontDesk.jsx`, server check in `routes/patients.js` |
| Gender is required and defaults to Female | Form |
| Age must be 0–120; a date of birth can be given instead | Form |
| An IVF couple is registered under IVF; the partner gets the next IV number and inherits mobile, language, town and address | `routes/patients.js` |
| Emergency patients get an ID from the department chosen for the admission | `routes/opd.js` (`/emergency`) |
| The search box finds a patient by ID, mobile or the start of the name (2+ characters) | `GET /api/patients?q=` |

The next number for each prefix is kept in the `id_counters` table and taken with one atomic `INSERT … ON CONFLICT DO UPDATE`, so two desks registering at the same moment never get the same ID. The prefix for each department is stored in `departments.id_prefix`; a new department added later gets the first two letters of its code unless an admin sets another.

Older databases that still hold `SSH26-000001` style IDs are converted automatically at start-up: each patient takes the prefix of the department of their first visit (IVF for couples, Ortho otherwise), numbered oldest first.

When the Register button is pressed with something missing, the form now lists the missing fields in red instead of leaving a silent grey button. This was the cause of the report that registration was not working.

### Existing or new patient at the front desk

The front desk opens with two choices. **Existing patient** puts the cursor in the search box (patient ID such as `OR0000023`, mobile or name) and today’s tokens are listed underneath. **New patient** opens the registration form.

- As soon as a department is chosen, the form footer shows the exact ID the patient will get, for example **Patient ID will be OR0000033** (`GET /api/patients/next-id?dept_id=`). Nothing is reserved until Register is pressed, so two desks may see the same preview; the saved ID is always unique.
- After registering, a dialog shows **Registered — patient ID OR0000033** (and the partner’s ID for an IVF couple), and the selected patient card shows the ID in a dark badge.
- Only reception and nursing can register patients. Doctors have no registration button and the server refuses a doctor’s registration request; on the IVF screen, **Link couple** is hidden for doctors.

## Live updates, call alarm and notifications

Every screen stays current without a reload: any successful change on the server tells every open staff screen to refresh within about a second, and each screen also refreshes itself every 20 seconds in case the connection drops.

| Event (Socket.io) | Sent to | Shown as |
| --- | --- | --- |
| `flow:changed` | Every staff screen, after any successful change (250 ms debounce) | Lists reload (`useLive` in `components/ui.jsx`) |
| `counts:update` | Every staff screen | Live census bar at the top |
| `patient:called` | Reception and the department’s nurses | Ringing call card |
| `patient:call-closed` | Every staff screen | Call card disappears everywhere |
| `portal:called` | The patient’s phone (portal) | Full-screen “It’s your turn” alarm |
| `queue:update` | The doctor | Chime when a new patient joins |
| `pharmacy:changed`, `worklist:changed` | Pharmacy, lab and radiology | Chime and reload |
| `display:call` | Waiting-room TV | Token flashes full screen |
| `reminder:fire` | Chosen staff or department | Reminder alarm with snooze |

### Call-inside alarm

1. The doctor presses **Call next patient** (or **Call** on a row). The server refuses if another patient is still with that doctor.
2. Reception and the department’s nurses get a card with the token, name, ID and doctor. It rings every 4 seconds, vibrates on phones and raises a system notification when the tab is in the background.
3. The patient’s portal shows a full-screen alarm in Telugu or English, ringing for up to 2 minutes until they tap OK; WhatsApp “your turn” is sent when WhatsApp is connected.
4. Whoever sends the patient in presses **Sent inside**. The card closes on every screen and the doctor gets a note that the patient is on the way.
5. If the patient does not come, the doctor presses **Ring again** (rings once more, no second WhatsApp) or **Not present — requeue**, which also closes the alarm.

Browsers only play sound after the person has clicked somewhere on the page once, so each desk should click anywhere after signing in. **Silence** stops the ringing on that one screen without closing the call for others.

### Arrivals

When a patient reaches a list (doctor’s queue, pharmacy, lab worklist, today’s OPD, bills, appointments, a role’s Overview list), the row is tinted green with a **New** tag for 90 seconds. The first load of a screen is not marked, so only real arrivals stand out.

## Prescriptions

A prescription saved by the doctor reaches the pharmacy list at once and is kept with the visit in the patient’s history. It can be printed from four places, each print carrying the full patient details.

| Step | Who | What happens |
| --- | --- | --- |
| Write | Doctor | Prescription pad on the consultation screen: medicine search from stock, dose, frequency chips, days, timing, quantity (worked out from frequency × days), advice and review date. **Repeat last** copies the previous prescription. |
| Save | Doctor | **Save prescription** stores it (`POST /api/encounters/:id/prescriptions`) without ending the visit and opens the print preview. |
| Pharmacy list | Pharmacist | “Ready to dispense” when the patient is at the pharmacy or admitted; “Coming later” while still with the doctor or at tests. |
| Finish | Doctor | Any unsaved medicines are saved with the visit. A visit with an undispensed prescription goes to Pharmacy before Home, even if **Done — home** is pressed. |
| Dispense | Pharmacist | Stock taken oldest-expiry first; OPD pays at the counter, which closes the visit; IP charges go to the running bill. |
| History | Anyone allowed to see the patient | Each visit shows its prescriptions and tests; a Prescriptions tab lists them all with dispensed status. |

### Printing

Print buttons sit on the doctor’s screen, Today’s OPD (**Rx**), the reception Overview, Pharmacy, In-patients → Medicines and Patient history. The printed page holds:

- Hospital name and departments, doctor’s name, qualification, designation and registration number
- Patient name, patient ID, age and sex, mobile, date and time, token or ward and bed, department, town, allergies (in red)
- Vitals, complaints, findings and diagnosis from the latest note of that visit
- Medicines as a numbered table, then tests ordered, advice and review date, and a signature line

The hospital address and phone are printed when `VITE_HOSPITAL_ADDRESS` and `VITE_HOSPITAL_PHONE` are set in Render before a build. Printing uses the browser’s own print dialog, so “Save as PDF” also works.

## Admissions: stage button, procedure alerts and room booking

An admitted patient’s screen has one **finish this stage** button, every procedure step notifies the doctor, and reception can hold a bed for a patient before admission.

| Stage now | Button | Who | Server call |
| --- | --- | --- | --- |
| Admitted | Admission work-up finished → register procedure | Doctor | Opens Procedures |
| Procedure planned | Finish procedure registration → start pre-op | Doctor, nurse | `PATCH /api/procedures/:id {status:'pre_op'}` |
| Pre-op | Pre-op completed | Nurse, doctor | `PATCH /api/procedures/:id {pre_op_done:true}` sets `pre_op_done_at`, `pre_op_done_by` |
| Pre-op completed | Pre-op done → start procedure | Doctor | `{status:'in_progress'}` |
| In theatre | Procedure finished → post-op | Doctor | `{status:'done'}` |
| Post-op | Post-op care finished → start discharge | Doctor | Opens Bill & discharge |

Each step sends `procedure:alert` to the patient’s doctor and the surgeon (`doctor:<id>` rooms). Registration, pre-op start, theatre start and finish appear as notices that close after 12 seconds. **Pre-op completed** carries `alarm: 15` and rings the doctor’s screen for 15 seconds with the patient, ward, bed and procedure. The component is `components/DoctorAlerts.jsx`; it also shows the older `alert` events (report ready, emergency admission, patient on the way in), which were sent before but never displayed.

### Room booking

- `POST /api/beds/:id/book {patient_id, from_date, note}` (reception, admin) holds a free bed: status `blocked` plus `reserved_patient_id`, `reserved_from`, `reserved_note`, `reserved_by`, `reserved_at` on `beds`.
- One booking per patient; a booked or non-free bed cannot be booked; an admitted patient cannot be booked.
- On admission, `admit()` in `services/flow.js` uses the patient’s booked bed when no bed is chosen, and clears the booking. Assigning that bed by hand is also allowed.
- `POST /api/beds/:id/unbook` frees it. Doctors see a booked bed as “Booked” with no name.

### Department colours

Doctors and nurses get a sidebar in their department’s colour (Ortho `#0B6A9C`, IVF `#B23C76`, Paediatrics `#6A43C9`, set by the `theme-*` and `rail-tinted` classes in `Layout.jsx`); other roles keep navy.

## Screens, tables and filters

Every list and table has a filter bar: type any words and only rows containing all of them stay, matching any column (name, patient ID, mobile, doctor, medicine, test, bill number, date). A count shows how many rows are shown out of the total.

| Screen | Filter bar | Extra filters | Arrival highlight |
| --- | --- | --- | --- |
| Front desk | Patient search box (database) | Department tabs for OPD | Today’s tokens |
| Today’s OPD | Yes | Department tabs, status tabs (Waiting, With doctor, At tests, Pharmacy, Done) | Yes |
| My queue (doctor) | Yes, when more than 5 waiting | — | Yes |
| In-patients | Name, ID or bed search | Department tabs | Yes |
| Pharmacy | Yes | Ready now / Coming later / Stock alerts tabs | Yes |
| Lab & imaging worklist | Yes | Lab, all imaging, USG, X-ray, CT, MRI tabs | Yes |
| Billing | Yes | Bill type (OPD, in-patient, pharmacy); due / open IP / today | Yes |
| Appointments | Yes | Date, status | Yes |
| Bed board | Yes | Bed status (free, occupied, cleaning, blocked) | — |
| OT schedule | Yes | — | — |
| Reminders | Yes | — | — |
| Patient history | Yes, across visits, prescriptions, reports, procedures and bills | Tabs | — |
| Admin → Staff | Yes | Role | — |
| Admin → Audit | Yes | — | — |
| Admin → Data tables | Yes, searched in the database across every column | Table list, 50 rows a page | — |
| Overview, own list per role | Yes, when more than 5 rows | — | Yes |

The filter logic is `rowMatches` and the bar is `FilterBar`, both in `hms/frontend/src/components/ui.jsx`; the arrival highlight is `useArrivals` in the same file. The admin data browser filters on the server (`GET /api/admin/tables/:name?q=`) because those tables are paged.

### Doctor’s consultation screen

- Patient card: token, name, ID, sex and age, mobile, blood group, allergy, reason for visit and the journey rail.
- **Write prescription**, **Ring again** and **Not present — requeue** on the card.
- Tabs: Consultation, Prescriptions (with Print and Repeat), Visit history.
- The finish bar highlights the next step: **Send for tests** when tests are ticked, **Send to pharmacy** when medicines are written or saved, otherwise **Done — home**. “Call the next patient when I finish” calls the next token automatically.

### Choosing tests and adding a missing test

- Tests are picked as tick-boxes: tick as many as needed, or **Select all** for the tests shown (for example every test under Lab). The count and total price show underneath.
- When a test is not in the list, type its name and press **Add “…” as a new test** (or **Test not in the list? Add it**). Enter the type (Lab, Ultrasound, X-ray, CT, MRI, ECG, Other) and the price in rupees (0 if free). It is saved to the hospital’s test list, ticked for this patient and billed at that price. A name that already exists is reused instead of duplicated.
- Doctors, lab, radiology and reception can add tests (`POST /api/catalog/investigations`); admin can rename, reprice or switch off any test in Admin.

### Lab multi-select

- Each worklist row has a tick-box; the header box ticks every test that can be worked on (tests awaiting payment cannot be ticked).
- **select all for patient** ticks all of one patient’s tests, such as a full blood panel.
- With tests ticked, a dark bar offers **Mark samples collected** (or **Start scans** for imaging), **Enter results together** and **Clear**.
- **Enter results together** opens one form with a section per test (values and remarks). Only filled sections are saved; the rest stay on the worklist. When the last test of a visit is reported, the patient goes back to the doctor as a revisit, as before.
- **Add a test to the list** on the worklist adds a new test type for doctors to order.

### What a doctor does not see

Doctors get no department tabs on Today’s OPD or In-patients, no hospital figures strip, no Departments-today cards and no Doctors’ queues panel on Overview: only their own patients and their own work.

### Other look-and-feel rules

- Required fields carry a red \*; missing ones turn red with a message under them.
- Text wraps instead of being cut off; long lists scroll inside their panel.
- Confirmations (cancel visit, discharge, refer, delete reminder) and notices use the app’s own dialog, never the browser’s pop-up.
- Dropdowns, choice buttons and tabs are the app’s own controls, styled the same on every screen.

## Departments, follow-ups and the TV

New departments, WhatsApp follow-ups and the TV layout need no SQL: start-up upgrades add `appointments.reminded_at` and `appointments.booked_by`.

| Feature | Where | Behaviour |
| --- | --- | --- |
| Add department | `POST /api/admin/departments` (admin) | Code (2–12 letters, unique), 2-letter `id_prefix` (unique), colour, fee, revisit days, Telugu name. Colour, Telugu name, fee, revisit days and Shown can be edited later; the prefix cannot. |
| Department colours | `loadDeptColors()` in `api.js` | Reads `/api/public/departments` and writes a `.d-x-<code>` CSS class per added department from `theme_color`; the built-in three keep their tokens. Doctors and nurses of an added department get a sidebar in its colour (`theme-custom`). |
| Follow-up booking | `POST /api/follow-ups` (reception, doctor, nurse); a prescription with `follow_up_on` | `services/followup.js` creates a confirmed appointment (`source` `follow_up` or `desk`) with the patient’s usual doctor, or moves the open one with the same doctor; sends WhatsApp `follow_up` at once. Past dates are refused. |
| Reminder | Scheduler, every 10 minutes | Once a day after 9 am IST, appointments for tomorrow with no `reminded_at` get WhatsApp `follow_up_reminder`; `reminded_at` is then set. |
| TV | `pages/Display.jsx` | Per doctor: Now (top), Next (large, centred in a framed box), then the following tokens. |
| Layout | `styles.css` v9 | Sidebar and top bar float 12 px from the edges with 22 px and 16 px corners; full-width again under 900 px. |

The two new WhatsApp templates and their Telugu wording are in `docs/WHATSAPP_TEMPLATES.md`; they must be approved in Meta Business Manager before real messages go out.

## Overview dates and finance

Every Overview filters by date, and admin and billing get a finance panel; both come from one endpoint so the tiles, bars and lists always agree.

| Endpoint | Returns | Who |
| --- | --- | --- |
| `GET /api/dashboard/summary?from&to` | Activity counts (OPD visits, patients seen, new registrations, admissions, discharges, average stay, emergencies, tests ordered and reported, prescriptions written and dispensed, procedures), per department, per day | Every role; a doctor’s counts cover only their own patients and own department row |
| same, `finance` block | Collected (payments + advances − refunds), billed, discounts, refunds, advances, dues on the period’s bills, all open dues, by payment mode, bill type, department and billed service, per day | Admin and billing only |
| `GET /api/dashboard/visits?from&to` | Up to 500 visits and admissions in the range with patient, doctor, stage and billed amount (amount hidden from doctors) | Every role; doctors see their own |

Dates are India time (`Asia/Kolkata`), inclusive, at most one year, and the start may not be after the end. Payments are counted on the day they were received; bills, items and discounts on the day they were raised. The frontend pieces are in `components/Period.jsx` (`DateRange`, `PeriodSummary`, `PeriodVisits`); the chosen range lives in the address as `?from=&to=`. Live panels (“Right now”) show only when the range reaches today.

Long lists scroll inside their panel (`.panel.table-wrap`, `.table-wrap.scroll-y`) with sticky column headings; modal bodies and the left-hand lists scroll on their own; print removes these limits.

## Database, start-up upgrades and backups

The database is PostgreSQL built around one `encounters` table (a visit or an admission) that every note, test, prescription, bill and procedure hangs from. Money is stored in paise, busy history tables are split by month, and bill totals are kept by a trigger.

| File in `database/` | Use |
| --- | --- |
| `reset.sql` | Removes every HMS table, view, type and function (run first on a database that already has them) |
| `shivashankara_hms_sample.sql` | Demo hospital: 2 doctors, 13 other staff, 50 patients (IDs OR/IV), a month of history; dates move to today on load |
| `shivashankara_hms_empty.sql` | Real use: 3 departments, 16 staff (5 doctors), price lists, 27 medicines, 100 beds, no patients |
| `supabase_secure.sql` | Turns on row-level security and removes the public Supabase API’s access to every table |
| `verify.sql` | Counts rows per table to confirm a load worked |

### Start-up upgrades

`hms/backend/src/upgrade.js` brings an existing database up to the current code each time the server starts, and again before the first registration if the start-up attempt failed. Every step is safe to repeat:

1. Create `id_counters` (with row-level security on) if missing.
2. Add `departments.id_prefix` and `patients.reg_dept_id` if missing; fill the prefixes OR, IV, PD.
3. Convert any old `SSH26-…` patient IDs to department IDs, oldest first.
4. Set each counter to the highest number already in use.

This means a code update never needs SQL to be run by hand; the SQL files are only for a fresh start.

### Storage and backups

- Supabase free plan: 500 MB. About 6 KB is used per visit, so roughly 75,000 visits fit (about 5 months at 500 a day, 2 years at 100 a day). Admin → Storage shows the meter; admins see a warning from 75%.
- GitHub Actions runs a backup every night at 02:30 IST: `pg_dump`, encrypted with AES-256 using the `BACKUP_PASSWORD` secret, kept 30 days as a workflow artifact, and optionally emailed through Gmail. Restore steps are in `docs/BACKUPS.md`.
- The sample data keeps itself current: once a day the server moves all demo dates forward so “today” always has patients. Real data is never moved.

## Deployment and operations

A push to the `main` branch on GitHub redeploys the live system in about 10 minutes with no other step. The service is defined in `render.yaml` at the top of the repository.

| Setting | Value |
| --- | --- |
| Render service | `shivashankara-hms`, Node, free plan, Frankfurt |
| Live address | https://shivashankara-hms.onrender.com |
| Build | `npm --prefix hms/frontend ci --include=dev && npm --prefix hms/frontend run build && npm --prefix hms/backend ci` |
| Start | `cd hms/backend && node src/server.js` |
| Liveness check | `/api/ping` (answers while the server runs) |
| Database check | `/api/health` (explains problems in plain words, never shows the password) |
| Environment | `DATABASE_URL` (Supabase Session pooler, port 5432), `DB_SSL=1`, `NODE_ENV=production`, `JWT_SECRET` (generated) |
| Optional environment | `VITE_HOSPITAL_ADDRESS`, `VITE_HOSPITAL_PHONE`, `WHATSAPP_TOKEN`, `DB_LIMIT_MB` |

### Checking a deploy

1. Render → `shivashankara-hms` → **Events**: the newest deploy names the GitHub commit and shows *Deploy live* when finished.
2. Open `/api/health`: `"ok":true` means the database is reachable.
3. Reload the app with Cmd+Shift+R (Mac) or Ctrl+Shift+R (Windows) so the browser drops its saved copy.

If `/api/health` shows a problem, the message says what to fix: wrong password, wrong user, project paused, tables missing, or Supabase’s temporary block after repeated wrong passwords (the server waits 5 minutes between retries so the block can lift).

### Free-plan limits and going live

| Item | Free (testing) | For go-live |
| --- | --- | --- |
| Render | Sleeps after 15 minutes idle; the keep-awake GitHub Action pings it every 10 minutes when `HMS_URL` is set | Starter, $7 a month, always on |
| Supabase | 500 MB, pauses after a week without use | Pro, $25 a month, when storage nears 500 MB |
| Data | Sample hospital | `reset.sql` → `shivashankara_hms_empty.sql` → `supabase_secure.sql` |
| Accounts | Shared demo password | New password per person (Admin → Staff), repository made private |
| Messages | WhatsApp simulated, login codes on screen | WhatsApp Cloud API token and approved templates (`docs/WHATSAPP_TEMPLATES.md`) |

## Testing checklist

Open three windows side by side: reception (normal window), Ortho doctor (private window) and pharmacy (another browser or phone). Click once inside each window so sound is allowed.

- [ ] Reception: **New patient**, press Register with nothing filled — the department, name and mobile turn red.
- [ ] Register an Ortho patient — the ID starts with OR; register a Paediatrics patient — PD0000001 or the next PD number.
- [ ] Issue a token with the fee paid — the patient appears in Today’s tokens and in the doctor’s list with a green **New** tag.
- [ ] Doctor: **Call next patient** — reception’s call card rings; press **Sent inside** — it closes on every screen.
- [ ] Doctor: try **Call** on another row while one patient is inside — refused with the token still in the room.
- [ ] Doctor: tick a test — **Send for tests** is highlighted; untick, add a medicine — **Send to pharmacy** is highlighted.
- [ ] Doctor: **Save prescription** — the print preview opens; pharmacy sees the patient under “Coming later” at once.
- [ ] Doctor: **Send for tests** — the lab worklist shows the test as “Awaiting payment”; reception collects the fee — the test becomes active.
- [ ] Lab: enter the result — the patient returns to the doctor’s queue marked R with “Reports ready”.
- [ ] Doctor: finish the revisit to pharmacy — pharmacy moves the patient to “Ready to dispense”; dispense and take payment — the visit closes.
- [ ] Reception: Today’s OPD → **Rx** prints the prescription with the patient’s details.
- [ ] Sign in as the IVF doctor — none of the Ortho patients appear in queue, OPD, in-patients, search or history; beds of Ortho patients show “Occupied”.
- [ ] Type in any filter bar — the count changes and only matching rows stay.
- [ ] Patient portal (`/portal`, mobile 9849010031): when that patient is called, the phone shows the full-screen alarm.
- [ ] Reception: **New patient**, choose Orthopaedics — the footer shows the exact next ID; register — the dialog and the patient card show that ID.
- [ ] Reception: **Existing patient**, type an ID such as OR0000023 — the patient is found and selected.
- [ ] Doctor: no registration button anywhere; no department tabs on Today’s OPD or In-patients.
- [ ] Doctor: search a test that does not exist, add it with a price — it is ticked and appears in the lab after ordering.
- [ ] Lab: tick three tests (or **select all for patient**) — **Mark samples collected**, then **Enter results together**.

The same flow is checked automatically before every release: `node scripts/smoke.mjs <server address>` (19 steps on a fresh database), `node --test test/*.test.js` (reminder repeat rules) and the in-browser demo back-end test.

## Issues found and fixed

Sixteen problems were found while building these changes; all are fixed and covered by the checklist above. Commits are in `zetaacraftai/sivashankara-hms` on `main`.

Overview round, commit `ba0775c`: the Overview had no date filter and no money figures, the admin Reports tab was fixed to the last 30 days, and long tables stretched the page. All four are fixed as described in “Overview dates and finance”; doctors’ period figures and department rows are limited to their own department.

Departments round, commit `6b0ae85`: lists built from a derived array (“Needs the desk”) marked every row “New” on first load because the empty array counted as loaded; now `null` is passed until the data arrives. Lab, pharmacy and billing no longer see hospital-wide live panels, and tile rows no longer leave a single tile on a second line.

Latest round, commit `df84620`:

| Issue | Fix |
| --- | --- |
| Doctor alerts (report ready, emergency admission, patient on the way in) were sent by the server but no screen displayed them | `DoctorAlerts` shows them; procedure steps added; pre-op completed rings for 15 seconds |
| Admissions had no single “finish this stage” action | Stage bar with one button per stage on the in-patient screen |
| Pre-op could not be marked complete separately from starting the operation | `pre_op_done_at` on procedures and a **Pre-op completed** button for nurses and doctors |
| No way to hold a bed before admission | Room booking on the bed board, used automatically at admission |
| “Rx” and “ER” were unclear to staff | Labels spelled out as Prescription and Emergency |
| Ortho doctors had the plain navy sidebar | Department-coloured sidebar for every doctor and nurse |

Earlier rounds:

| Date | Commit | Issue | Fix |
| --- | --- | --- | --- |
| 18 Dec 2026 | `e9025ca` | The patient ID was not shown while registering or afterwards | Exact next ID in the form footer; confirmation dialog and dark ID badge after registering |
| 18 Dec 2026 | `e9025ca` | The front desk offered only “New patient”; finding an existing patient was not obvious | **Existing patient** and **New patient** choices at the top of the desk |
| 18 Dec 2026 | `e9025ca` | Doctors could register patients (server allowed it) and saw IVF’s Link couple | Registration limited to reception and nursing; Link couple hidden for doctors |
| 18 Dec 2026 | `e9025ca` | Doctors still saw other departments’ tabs, figures and cards | Hidden for doctors on Today’s OPD, In-patients and Overview |
| 18 Dec 2026 | `e9025ca` | The lab could act on one test at a time only | Tick-boxes, select all, select all for patient, bulk start, results for several tests in one form |
| 18 Dec 2026 | `e9025ca` | A test missing from the list could not be ordered | Add a new test with type and price from the doctor’s picker or the lab worklist |
| 18 Dec 2026 | `8adf1f7` | A doctor could call a second patient in through the row’s **Call** button while one was still inside; only “Call next” checked | Both calls now refuse while the room is busy, naming the token inside |
| 18 Dec 2026 | `8adf1f7` | Doctors could open any patient’s history, visit or prescription, and the bed board and Overview showed other doctors’ patients | Server-side doctor isolation (`services/scope.js`); bed names hidden; Doctors’ queues panel hidden for doctors |
| 18 Dec 2026 | `8adf1f7` | Nobody was told when the doctor called a token except the TV | Call-inside alarm for reception and nurses, full-screen alarm on the patient’s phone, **Ring again** |
| 18 Dec 2026 | `8adf1f7` | Lists had no way to narrow them down | Filter bar on every list and table; server-side filter for admin data tables |
| 18 Dec 2026 | `d45783b` | Register patient looked broken: the button went grey without saying the department was now required | Red \* on required fields, messages under missing ones, button always active |
| 18 Dec 2026 | `d45783b` | Screens only refreshed on a few events, so some pages showed old stages | Every successful change notifies all screens, plus a 20-second refresh |
| 18 Dec 2026 | `d45783b` | Names and IDs were cut off with “…” | Text wraps; long lists scroll inside their panel |
| 18 Dec 2026 | `46d9f8d` | A prescription reached the pharmacy only after the doctor’s final choice, and never if the doctor pressed **Done — home** | Saved prescriptions appear at once; a visit with an undispensed prescription goes to Pharmacy before Home |
| 18 Dec 2026 | `46d9f8d` | The lab saw a test only after it was paid | Ordered tests show at once as “Awaiting payment” |
| 18 Dec 2026 | `46d9f8d` | Seeding a fresh database failed (“inconsistent types deduced for parameter $1”) after adding department prefixes | Prefix worked out in JavaScript before the insert |

Earlier deployment fixes, before 18 December: Render health check moved to `/api/ping` so a database problem no longer fails the deploy; plain-words database errors on `/api/health`; a 5-minute pause after failed database logins so Supabase’s block can lift; Supabase tables locked from the public API; Vercel dropped because it cannot run the live server.

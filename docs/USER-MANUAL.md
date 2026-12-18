# Shivashankara HMS — User manual

Updated 18 Dec 2026

This manual shows each person at Shivashankara Hospital what they do in the system and what they can see. It follows the demo hospital, so every step can be tried with the sample logins.

## Getting started

Open **https://shivashankara-hms.onrender.com** in Chrome or Edge on any computer, tablet or phone, and sign in with your mobile number and password. Nothing needs installing.

1. Type your 10-digit mobile number and password, then press **Sign in**.
2. Click once anywhere on the page. Browsers only allow sound after a click, and the alarms need sound.
3. When the browser asks to show notifications, choose **Allow**. Calls and alarms then reach you even if the tab is in the background.
4. Your **Overview** opens with your own list of patients. The menu on the left shows only the screens your role uses.
5. To finish, press **Sign out** at the bottom left.

The bar at the top counts, live, today’s OPD visits, patients waiting, patients with doctors, at tests, admitted, free beds and emergencies. Click any number, on the top bar or on the Overview, to open the list behind it, for example the waiting patients or the free beds. Switching a tab clears that screen’s search box, and signing out clears everything.

For a doctor or nurse, the left menu takes their department’s colour: sky blue for Orthopaedics, pink for IVF & Fertility and lilac for Paediatrics. Other staff see navy.

### Choosing dates on the Overview

Every Overview has a date bar at the top: **Today**, **Yesterday**, **Last 7 days**, **Last 30 days**, **This month**, **Last month**, or any **From** and **To** dates. The bar stays at the top while you scroll.

- The summary figures follow the chosen dates. Each role sees its own: doctors see their own OPD visits, patients, admissions, procedures, tests and prescriptions; the lab sees tests ordered and reported; the pharmacy sees prescriptions written and dispensed; reception and nurses see the hospital’s activity.
- **Visits and admissions** lists every visit in the period, newest first, with an OPD / Admissions switch and a filter box. Click a name to open the patient’s history.
- When the dates reach today, **Right now** shows the live lists (your patients, payments to collect, queues). For a past period only the totals and the visits list are shown.
- The chosen dates stay in the page address, so the same view can be bookmarked or reopened.

### Finance (admin and billing)

The admin’s and the billing clerk’s Overview opens with a **Finance** panel for the chosen dates:

| Figure | Meaning |
| --- | --- |
| Collected | All payments and advances received, minus refunds |
| Billed in period | Total of bills raised in the period, after discounts, and how many |
| Discounts, Refunds, Advances taken | Each total for the period |
| Still due on these bills | What is unpaid on the bills raised in the period |
| All dues now | Everything unpaid today, on any bill |

Under the figures, bars show the money collected by payment mode (cash, UPI, card…), by bill type (OPD, in-patient, pharmacy) and by department, and what was billed by service (consultations, tests, procedures, packages, beds, medicines). For more than one day, a column chart shows the amount collected each day; point at a column to read its date and amount. Doctors and other staff never see money figures.

**Admin & reports → Reports** has the same date bar for the day-by-day table.

Long lists and tables scroll inside their own box with the column headings kept in view, so the rest of the page stays in place.

### Demo logins

All demo staff use the password **Shiva@123**. Change every password before real patients are entered.

| Person | Role | Mobile |
| --- | --- | --- |
| Administrator | Admin | 9000000001 |
| Anitha | Reception | 9000000040 |
| Dr. Shivashankar Rao | Doctor, Orthopaedics | 9000000010 |
| Dr. Lakshmi Priya | Doctor, IVF & Fertility | 9000000020 |
| Sr. Mary | Nurse, Ortho ward | 9000000050 |
| IVF nurse | Nurse, IVF ward | 9000000051 |
| Paeds nurse | Nurse, Paediatrics | 9000000052 |
| Ramesh | Laboratory | 9000000060 |
| Embryologist | Embryology | 9000000061 |
| Radiology technician | Radiology | 9000000070 |
| Pharmacist | Pharmacy | 9000000080 |
| Billing clerk | Billing | 9000000090 |

Patients sign in at **https://shivashankara-hms.onrender.com/portal** with their own mobile number. For example, Keerthi Mareddy uses 9849010031. Until WhatsApp is connected, the one-time code appears on the screen.

## Who can do what

Each role sees only the screens it needs, and doctors see only their own patients. The admin can open every screen.

| Screen or action | Reception | Doctor | Nurse | Lab / Radiology | Pharmacy | Billing | Admin |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Register a patient, issue tokens | ✓ | — | ✓ (register) | — | — | — | ✓ |
| Emergency admission | ✓ | — | ✓ | — | — | — | ✓ |
| Today’s OPD list | ✓ all | Own patients | ✓ all | — | — | — | ✓ |
| Send the next patient in, call alarm | ✓ | Calls in | ✓ (alarm) | — | — | — | ✓ |
| Consultation, prescription, tests, admit | — | Own patients | — | — | — | — | ✓ |
| Print a prescription | ✓ | Own | ✓ | — | ✓ | — | ✓ |
| In-patients, IP notes | View | Own patients | ✓ all | — | — | — | ✓ |
| Procedure steps, pre-op completed | — | Own | ✓ | — | — | — | ✓ |
| Discharge or refer | — | Own | — | — | — | — | ✓ |
| Bed board | ✓ | Own patients named | ✓ | — | — | — | ✓ |
| Book a room / bed | ✓ | — | — | — | — | — | ✓ |
| Lab and imaging worklist, results | — | — | — | ✓ | — | — | ✓ |
| Add a new test to the list | ✓ | ✓ | — | ✓ | — | — | ✓ |
| Dispense medicines | — | — | — | — | ✓ | — | ✓ |
| Bills and payments | ✓ | — | — | — | Medicine bills | ✓ | ✓ |
| Patient history | ✓ | Own patients | ✓ | ✓ | ✓ | ✓ | ✓ |
| IVF & embryology | ✓ | IVF doctor | IVF nurse | Embryology | — | — | ✓ |
| Reminders and alarms | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| Staff, prices, data tables, storage | — | — | — | — | — | — | ✓ |

“Own patients” means patients whose visit or admission is with that doctor, or new to the doctor’s department with no doctor yet. The Ortho doctor cannot open an IVF patient, and the IVF doctor cannot open an Ortho patient. On the bed board, a doctor sees other doctors’ beds only as “Occupied”.

## How a patient moves from one stage to the next

A patient’s stage changes only when someone presses a button for the step they finished; every screen updates within a second. Nobody sets a stage by hand.

### OPD visit

| From | To | Who presses what |
| --- | --- | --- |
| — | Fee pending | Reception issues a token with **Collect later** |
| Fee pending | Waiting | Reception collects the consultation fee |
| — | Waiting | Reception issues a token with the fee paid |
| Waiting | With doctor | Doctor: **Call next patient** or **Call**; or reception: **Send in** |
| With doctor | Waiting | Doctor: **Not present — requeue** |
| With doctor | At tests | Doctor: **Send for tests** |
| At tests | Revisit waiting | Lab or radiology enters the last result; or reception: **Back with reports** |
| Revisit waiting | Revisit with doctor | Doctor calls the patient back in |
| With doctor / revisit | Pharmacy | Doctor: **Send to pharmacy** (or **Done — out** while a prescription is waiting) |
| With doctor / revisit | Out (done) | Doctor: **Done — out** with no prescription waiting |
| Pharmacy | Out (done) | Pharmacist: **Dispense** and take payment |
| With doctor / revisit | Admitted | Doctor: **Admit** |
| Any open stage | Cancelled | Reception: cancel the visit |

### Admission

| From | To | Who presses what |
| --- | --- | --- |
| — | Admitted | Doctor: **Admit** from a consultation; reception: **Emergency** or a direct admission |
| Admitted | Procedure planned | Doctor registers a procedure |
| Procedure planned | Pre-op | Doctor or nurse: **Finish procedure registration → start pre-op** |
| Pre-op | Pre-op completed | Nurse or doctor: **Pre-op completed** (doctor’s screen rings 15 seconds) |
| Pre-op completed | In theatre | Doctor: **Pre-op done → start procedure** |
| In theatre | Post-op | Doctor: **Procedure finished → post-op** |
| Post-op or admitted | Discharging | Doctor: **Post-op care finished → start discharge** |
| Discharging | Discharged or Referred | Doctor: **Discharge** (out to home) or **Refer to higher centre** |

On an admitted patient’s screen, the coloured bar under the journey always shows the current stage and the one button that finishes it.

## Reception

Reception registers patients, issues tokens, sends patients in to the doctor, collects payments and books rooms. Everything starts on **Front desk**.

### Register a new patient

1. Front desk → **New patient**.
2. Choose the department: Orthopaedics, IVF & Fertility or Paediatrics. The bottom of the form shows the ID the patient will get, for example **OR0000033**.
3. Fill the fields marked with a red **\***: full name, gender and a 10-digit mobile. Add age or date of birth, town, blood group and allergies if known.
4. For an IVF couple, tick **Register as IVF couple**; the partner can be added now or later.
5. Press **Register patient**. A message shows the patient ID; write it on the file.

### Issue a token for an existing patient

1. Front desk → **Existing patient**, then type the patient ID, mobile or name.
2. Pick the patient, then the department and doctor (with one doctor, it is chosen for you).
3. Choose how the fee was paid: Cash, UPI, Card or **Collect later**.
4. Press **Issue token**. Print the slip if needed. The patient appears in the doctor’s queue at once.

### Send the patient in

When the doctor calls a token, a ringing card appears on the reception screen with the token, name and doctor. Send the patient in, then press **Sent inside**; the card closes on every screen. **Silence** stops the ringing on one screen only.

On **Today’s OPD** you can also press **Send in** for a waiting patient when that doctor’s room is free.

### Today’s OPD

Every visit of the day in token order, with tabs per department and per status (Waiting, With doctor, At tests, Pharmacy, Done) and a filter box. Click a row to see where the patient is. From here you can collect test fees, mark a patient **Back with reports**, cancel a visit, and **Print prescription**.

### Emergency

Front desk → **Emergency** admits straight to a bed. If the name is unknown, register as unknown and correct it later. The doctor on duty is alerted.

### Book a room or bed

1. Open **Bed board**. Free beds are green and say **Free · book**.
2. Click a free bed, search the patient by ID, mobile or name, and add the admission date and a note, such as “TKR surgery, private room”.
3. Press **Book bed**. The bed turns amber with the patient’s name and date.
4. When that patient is admitted, the booked bed is used automatically.
5. To cancel a booking, click the amber bed and confirm.

### Book the next visit (follow-up)

1. Open the patient: on **Front desk** pick the patient, or on **Today’s OPD** click the visit’s row.
2. Under **Next visit**, press **1 week**, **2 weeks** or **1 month**, or choose a date.
3. Press **Book & WhatsApp**. The visit is booked with the patient’s usual doctor and the patient gets a WhatsApp message with the date at once.
4. The day before the visit, after 9 am, the patient gets a WhatsApp reminder automatically.

Booked visits appear under **Appointments** marked “Next visit (desk)” or “Doctor follow-up”, and “Reminder sent” once the reminder has gone. Booking again for the same patient and doctor moves the date instead of adding a second visit.

### Payments

**Billing** lists bills due, open in-patient bills and today’s bills, with filters by type. Open a bill to take a payment or an advance and print a receipt.

## Doctor

The doctor sees one patient at a time, from their own queue only. Most of the work happens on **My queue**.

### See the next patient

1. **My queue** lists your patients by token. A green **New** tag marks someone who just arrived; **R** and “Reports ready” mark a patient back from tests.
2. Press **Call next patient**. The token flashes on the waiting-room TV, reception’s screen rings and the patient’s phone shows “It’s your turn”. You cannot call another patient until this one is finished.
3. If the patient does not come, press **Ring again** or **Not present — requeue**.

### Consultation

1. The patient card shows ID, age, sex, mobile, blood group, allergies and the reason for the visit. Tabs show earlier **Prescriptions** and **Visit history**.
2. Enter vitals, complaints, findings, diagnosis and plan.
3. Tick the tests needed under **Investigations**. Tick several, or **Select all**. If a test is missing, type its name and press **Add “…” as a new test**, giving its type and price.
4. Write the prescription in the highlighted **Prescription** box: medicine, dose, how often, days, when to take it. **Repeat last** copies the previous prescription.
5. Press **Save prescription**. It goes straight to the pharmacy list and opens the print preview.

### Finish the visit

The bar at the bottom lights up the obvious next step:

| Button | When | What happens |
| --- | --- | --- |
| **Send for tests** | Tests are ticked | Patient goes to billing and lab; comes back to you as a revisit when reports are in |
| **Send to pharmacy** | Medicines written or saved | Patient goes to the pharmacy, then home |
| **Done — out** | Nothing else needed | Visit closes (if a prescription is waiting, the patient goes to the pharmacy first) |
| **Admit** | Patient needs a bed | Choose ward and bed; the admission starts |

Tick **Call the next patient when I finish** to call the next token automatically.

**Follow-up**: setting a **Review on** date in the prescription, or using **Next visit** under the prescription, books the patient’s next visit and WhatsApps them the date, with a reminder the day before.

### In-patients and procedures

1. **In-patients** lists only your admitted patients. Open one to see notes, procedures, tests, medicines and the bill.
2. A coloured bar under the patient’s journey shows **Now** (the current stage) and one button to finish it:
   - Admitted → **Admission work-up finished → register procedure**
   - Procedure registered → **Finish procedure registration → start pre-op**
   - Pre-op → **Pre-op completed** (usually pressed by the nurse)
   - Pre-op completed → **Pre-op done → start procedure**
   - In theatre → **Procedure finished → post-op**
   - Post-op → **Post-op care finished → start discharge**
3. You are told at each procedure step: procedure registered, pre-op started and procedure finished appear as short notices. **Pre-op completed** rings your screen for 15 seconds with the patient, bed and procedure; press **Open** to go to the patient.
4. Discharge or refer from **Bill & discharge**; bed charges are added and the bed is released for cleaning.

## Nurse

Nurses look after admitted patients of their department, run pre-op, keep the beds ready and help send OPD patients in.

- **Overview** lists the in-patients on your ward with their bed and stage.
- **In-patients**: open a patient to write a nursing note or a daily progress note with vitals, and see medicines and tests.
- **Pre-op**: when the doctor starts pre-op, the procedure shows “Pre-op under way”. When tests, consent, fasting and site marking are done, press **Pre-op completed**. The doctor’s screen rings for 15 seconds and the stage bar moves to “ready for theatre”.
- **Bed board**: click a bed marked Cleaning to mark it ready. Click an occupied bed to open that patient.
- **Call alarm**: when a doctor of your department calls a token, your screen rings like reception’s. Press **Sent inside** once the patient goes in.
- **OT schedule** lists planned, pre-op and running procedures, with a filter box.

## Laboratory and radiology

The lab and radiology work from one list, **Lab & imaging**, and see each test the moment the doctor orders it.

1. Choose the tab: **Lab**, **All imaging**, **USG**, **X-ray**, **CT** or **MRI**. The filter box finds a patient, ID, test or doctor.
2. OPD tests show **Awaiting payment** until reception collects the fee; in-patient tests can start at once. Urgent and in-patient tests are listed first.
3. For one test: press **Sample collected** (or **Start scan**), then **Enter result**. Type values and remarks, or attach a report file.
4. For several tests at once:
   - tick the boxes, or press **select all for patient** to tick a whole panel;
   - press **Mark samples collected** (or **Start scans**);
   - press **Enter results together**, fill each test’s section and save. Empty sections stay on the list.
5. When a visit’s last report is entered, the patient goes back to the doctor’s queue as a revisit, and the doctor is told.
6. If a test the hospital does is missing from the list, press **Add a test to the list** and give its name, type and price.

The embryologist works in **IVF & embryology**: cycles, egg collection, fertilisation and embryo records for each couple.

## Pharmacy and billing

### Pharmacy

Every prescription a doctor saves appears in **Pharmacy** at once, with a chime and a green **New** tag.

- **Ready to dispense**: patients at the pharmacy counter now, and admitted patients.
- **Coming later**: patients still with the doctor or at tests. Their medicines can be got ready in advance.
- **Stock alerts**: medicines below their reorder level, and batches expiring within 60 days.

To dispense, press **Dispense**, check the quantities (stock is taken from the batch that expires first) and take payment. For an OPD patient this closes the visit. For an admitted patient the medicines go on the running bill. **Print** prints the prescription with the patient’s details.

### Billing

**Billing** shows bills that are due, open in-patient bills and today’s bills, with a filter box and a bill-type filter (OPD, in-patient, pharmacy).

- Open a bill to see its items, take a payment (cash, UPI, card, insurance or bank) or an advance, and print the receipt.
- OPD consultation and test fees are collected at reception; once a test fee is paid, the test starts in the lab.
- An in-patient bill stays open through the stay. Procedures, tests, medicines and bed days are added as they happen, and the bill is finalised at discharge.

## Admin

The administrator can open every screen and is the only role that manages staff, prices and data. **Admin & reports** holds the admin tabs.

| Tab | What the admin does there |
| --- | --- |
| Reports | Day and month figures: OPD visits, admissions, collections by department |
| Data tables | Read-only view of every database table, 50 rows a page, with a search across all columns |
| Staff | Add staff, set role and department, change details and passwords, switch an account off. Filter by name or role. |
| Departments | Consultation fee and free-revisit period for each department |
| Storage | How much of the 500 MB database is used; a warning appears from 75% |
| Audit log | Who did what and when: history views, registrations, bookings, sent-inside, new tests |

Admin can also book and cancel rooms on the **Bed board**, and set **Reminders** for a whole department with sound and vibration.

### Add a department

1. **Admin & reports → Departments → Add department**.
2. Pick a common department (General Medicine, General Surgery, Obstetrics & Gynaecology, ENT, Dermatology, Cardiology, Neurology, Physiotherapy, Dental, Ophthalmology) or type your own.
3. Check the name, Telugu name, short code, the 2-letter **patient-ID prefix** (for example EN for ENT gives EN0000001), colour, fee and free-revisit days, then press **Add department**.
4. Under **Staff**, add the department’s doctors and nurses with that department.

The new department appears at once on the front desk, in department tabs, on the TV and in reports, in its own colour. Untick **Shown** to hide a department from the desks without losing its history. The prefix cannot be changed once patients are registered.

Before going live, the admin should change every staff password, check consultation fees and test prices (doctors, lab and reception can add a missing test with its price), and enter the hospital’s address and phone so they print on prescriptions.

## Patient portal and waiting-room TV

### Patient portal

Patients open **https://shivashankara-hms.onrender.com/portal** on their own phone. The portal is in Telugu, with a button to switch to English.

1. Enter the mobile number given at registration and press continue; enter the one-time code (sent by WhatsApp once connected, shown on screen in the demo).
2. **Home** shows today’s token, how many patients are ahead and the doctor.
3. When the doctor calls the patient, the whole screen turns to **It’s your turn — please go inside**, rings and vibrates until the patient taps **OK, going in**.
4. The patient can also see their reports, medicines and bills, and book an appointment.

### Waiting-room TV

Open **https://shivashankara-hms.onrender.com/display** on the TV’s browser and press F11 for full screen; no sign-in is needed. Each doctor has a column: the token now inside at the top, the \*\*Next\*\* token large in the middle of the screen, and the tokens after it below, by token number only. A called token flashes full screen with a chime. One TV can show all departments; a department’s own TV uses /display?depts=ORTHO, /display?depts=IVF or /display?depts=PAED.

## Demo script

This walk-through shows the whole system in about 15 minutes. Use three windows side by side: reception (normal window), doctor (private window) and a third for pharmacy, lab and nurse (another browser or a phone). Click once inside each window so sounds play.

### An OPD visit, desk to home

1. **Reception** (9000000040): Front desk → **New patient** → Orthopaedics. Point out the ID shown before saving, then register.
2. Choose Dr. Shivashankar Rao, Cash, **Issue token**. The patient appears on the doctor’s screen with a green **New** tag.
3. **Doctor** (9000000010): **Call next patient**. Reception’s screen rings; press **Sent inside** there.
4. Doctor: enter BP and a complaint, tick **a blood test such as Complete Blood Count and an X-ray**, write two medicines, **Save prescription**. Show the print preview.
5. **Pharmacy** (9000000080): the patient is already under **Coming later**.
6. **Doctor: Send for tests, which is highlighted because tests are ticked.**
7. **Lab** (9000000060): the tests show **Awaiting payment**. Reception collects the test fee on Today’s OPD; the tests become active.
8. Lab: tick both tests, **Mark samples collected**, **Enter results together**, save. The patient returns to the doctor’s queue as **R — Reports ready**.
9. Doctor: call the patient back in, review the reports, **Send to pharmacy**.
10. Pharmacy: **Dispense**, take payment. The visit closes; Today’s OPD shows **Done**.
11. Sign in as the IVF doctor (9000000020) and show that none of this Ortho patient’s details can be seen.

### An admission with a procedure

1. Reception: **Bed board** → click a free Ortho ward bed → book it for the patient for today.
2. Doctor: in a consultation, press **Admit**. The booked bed is used automatically.
3. Doctor: In-patients → the patient → **Admission work-up finished → register procedure**; choose a procedure.
4. Doctor: **Finish procedure registration → start pre-op**. A short notice confirms it.
5. **Nurse** (9000000050): open the patient → **Pre-op completed**. The doctor’s screen rings for 15 seconds.
6. Doctor: **Pre-op done → start procedure**, then **Procedure finished → post-op**, add op notes.
7. Doctor: **Post-op care finished → start discharge** → discharge. The bed turns to Cleaning; the nurse marks it ready.

### Extras worth showing

- The patient portal on a phone (9849010031): token, reports and the full-screen “your turn” alarm.
- The waiting-room TV at /display.
- Filters on any list, and the admin’s Data tables and Storage meter.

## Words used on screen

| Word | Meaning |
| --- | --- |
| Rx | Prescription (the medicines the doctor writes). The screens now say “Prescription”. |
| ER | Emergency Room. Emergency beds are numbered ER-01 to ER-05; the patient tag now says “Emergency”. |
| OPD | Out-patient department: a visit without staying overnight |
| IP | In-patient: an admitted patient with a bed |
| Patient ID | The patient’s permanent number: OR (Orthopaedics), IV (IVF & Fertility) or PD (Paediatrics) followed by 7 digits, e.g. OR0000033 |
| Token | The patient’s queue number for today with one doctor |
| R / Revisit | The patient is back from tests with reports, waiting to see the doctor again |
| Pre-op | Checks before an operation: tests, consent, fasting, site marking |
| Pre-op completed | The checks are done and the patient is ready for theatre |
| Post-op | Care after the operation, until discharge |
| OT | Operation theatre |
| Sent inside | Reception or nurse confirms the called patient went into the doctor’s room |
| Booked bed | A free bed held for a patient who will be admitted; shown amber on the bed board |
| Collect later | The fee will be taken later; the visit waits at reception until it is |
| New (green tag) | The patient reached this screen in the last 90 seconds |

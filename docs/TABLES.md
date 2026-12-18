# Database tables

PostgreSQL. Money columns are **integer paise** (₹500 = 50000). Times are `timestamptz` (stored UTC, shown in IST).
Row counts are from the sample data (`database/shivashankara_hms_sample.sql`, CSV copies in `database/csv/`).

In the HMS, **Admin → Data tables** shows every table with its live rows.

| Table | Rows | What it holds |
|---|---|---|
| [`admissions`](#admissions) | 7 | Admission details for an IP encounter (bed, attendant, discharge) |
| [`appointments`](#appointments) | 6 | Bookings from the website and patient portal |
| [`audit_log`](#audit_log) | 203 | Who did what, when (partitioned) |
| [`bed_movements`](#bed_movements) | 7 | Bed history per admission — used for bed-day charges |
| [`beds`](#beds) | 100 | 100 beds and their status |
| [`bill_items`](#bill_items) | 180 | Lines on a bill |
| [`bills`](#bills) | 89 | Bills: OP (per step), PHARMACY, IP (one running bill) |
| [`clinical_notes`](#clinical_notes) | 66 | Consult, revisit, IP daily, nursing, op and discharge notes (partitioned by month) |
| [`couples`](#couples) | 5 | IVF couple (either partner may be missing) |
| [`departments`](#departments) | 3 | Ortho, IVF, Paediatrics — fee, Telugu name, colour |
| [`embryos`](#embryos) | 8 | Embryos with grade and cryo location |
| [`encounter_events`](#encounter_events) | 255 | Timeline of every stage change (partitioned by month) |
| [`encounters`](#encounters) | 51 | THE SPINE — one row per OPD visit or admission; stage = where the patient is in the flow |
| [`investigation_catalog`](#investigation_catalog) | 43 | Price list of lab / USG / X-ray / CT / MRI tests |
| [`investigation_orders`](#investigation_orders) | 86 | Tests ordered for a visit, with results |
| [`ivf_cycle_events`](#ivf_cycle_events) | 12 | Scans, trigger, egg pick-up, transfer, beta hCG… |
| [`ivf_cycles`](#ivf_cycles) | 4 | IVF treatment cycles per couple |
| [`medicine_batches`](#medicine_batches) | 27 | Stock batches with expiry (first-expiry-first-out) |
| [`medicines`](#medicines) | 27 | Pharmacy item master with running stock |
| [`notification_log`](#notification_log) | 126 | Every WhatsApp message sent (partitioned) |
| [`otp_codes`](#otp_codes) | 0 | Patient-portal login codes (short-lived) |
| [`patients`](#patients) | 50 | Patient master — one row per person, UHID printed on the card |
| [`payments`](#payments) | 90 | Payments, advances and refunds |
| [`prescription_items`](#prescription_items) | 59 | Medicines on a prescription |
| [`prescriptions`](#prescriptions) | 28 | Prescription header per visit |
| [`procedure_catalog`](#procedure_catalog) | 15 | Surgery / procedure packages and prices |
| [`procedures`](#procedures) | 5 | Procedures registered for an admission (pre-op → theatre → done) |
| [`reminder_deliveries`](#reminder_deliveries) | 0 | Each time a reminder rang for a person (snooze, done) |
| [`reminders`](#reminders) | 5 | Reminders / alarms and their schedule |
| [`staff`](#staff) | 13 | Every login: admin, doctors, reception, nurses, lab, radiology, pharmacy, billing |
| [`token_counters`](#token_counters) | 2 | Next token number per doctor per day |
| [`wards`](#wards) | 7 | Wards with daily bed rate |

## admissions

Admission details for an IP encounter (bed, attendant, discharge)

| Column | Type | Null | Key |
|---|---|---|---|
| encounter_id | bigint |  | PK → encounters |
| source | enum |  |  |
| bed_id | smallint | yes | → beds |
| admitted_at | timestamptz |  |  |
| provisional_dx | varchar | yes |  |
| attendant_name | varchar | yes |  |
| attendant_phone | varchar | yes |  |
| expected_discharge | date | yes |  |
| discharged_at | timestamptz | yes |  |
| discharge_type | enum | yes |  |
| referred_to | varchar | yes |  |
| discharge_summary | text | yes |  |

## appointments

Bookings from the website and patient portal

| Column | Type | Null | Key |
|---|---|---|---|
| id | bigint |  | PK |
| patient_id | bigint | yes | → patients |
| name | varchar |  |  |
| phone | varchar |  |  |
| dept_id | smallint |  | → departments |
| doctor_id | integer | yes | → staff |
| appt_date | date |  |  |
| slot | varchar | yes |  |
| reason | varchar | yes |  |
| status | enum |  |  |
| source | varchar |  |  |
| encounter_id | bigint | yes |  |
| created_at | timestamptz |  |  |

## audit_log

Who did what, when (partitioned)

| Column | Type | Null | Key |
|---|---|---|---|
| id | bigint |  | PK |
| staff_id | integer | yes |  |
| action | varchar |  |  |
| entity | varchar |  |  |
| entity_id | bigint | yes |  |
| detail | jsonb | yes |  |
| at | timestamptz |  | PK |

## bed_movements

Bed history per admission — used for bed-day charges

| Column | Type | Null | Key |
|---|---|---|---|
| id | bigint |  | PK |
| encounter_id | bigint |  | → encounters |
| bed_id | smallint |  | → beds |
| from_at | timestamptz |  |  |
| to_at | timestamptz | yes |  |

## beds

100 beds and their status

| Column | Type | Null | Key |
|---|---|---|---|
| id | smallint |  | PK |
| ward_id | smallint |  | → wards |
| bed_no | varchar |  |  |
| status | enum |  |  |
| current_encounter_id | bigint | yes |  |

## bill_items

Lines on a bill

| Column | Type | Null | Key |
|---|---|---|---|
| id | bigint |  | PK |
| bill_id | bigint |  | → bills |
| kind | enum |  |  |
| ref_id | bigint | yes |  |
| description | varchar |  |  |
| qty | smallint |  |  |
| unit_price | integer |  |  |
| amount | integer |  |  |
| created_at | timestamptz |  |  |

## bills

Bills: OP (per step), PHARMACY, IP (one running bill)

| Column | Type | Null | Key |
|---|---|---|---|
| id | bigint |  | PK |
| bill_no | varchar |  |  |
| patient_id | bigint |  | → patients |
| encounter_id | bigint | yes | → encounters |
| kind | enum |  |  |
| status | enum |  |  |
| gross | integer |  |  |
| discount | integer |  |  |
| net | integer |  |  |
| paid | integer |  |  |
| created_by | integer | yes | → staff |
| created_at | timestamptz |  |  |
| finalized_at | timestamptz | yes |  |

## clinical_notes

Consult, revisit, IP daily, nursing, op and discharge notes (partitioned by month)

| Column | Type | Null | Key |
|---|---|---|---|
| id | bigint |  | PK |
| encounter_id | bigint |  |  |
| patient_id | bigint |  |  |
| author_id | integer |  |  |
| note_type | enum |  |  |
| vitals | jsonb | yes |  |
| complaints | text | yes |  |
| findings | text | yes |  |
| diagnosis | text | yes |  |
| icd10 | ARRAY | yes |  |
| plan | text | yes |  |
| created_at | timestamptz |  | PK |

## couples

IVF couple (either partner may be missing)

| Column | Type | Null | Key |
|---|---|---|---|
| id | integer |  | PK |
| female_patient_id | bigint | yes | → patients |
| male_patient_id | bigint | yes | → patients |
| married_years | smallint | yes |  |
| infertility_type | varchar | yes |  |
| notes | varchar | yes |  |
| created_at | timestamptz |  |  |

## departments

Ortho, IVF, Paediatrics — fee, Telugu name, colour

| Column | Type | Null | Key |
|---|---|---|---|
| id | smallint |  | PK |
| code | varchar |  |  |
| name | varchar |  |  |
| name_te | varchar | yes |  |
| theme_color | character |  |  |
| consult_fee | integer |  |  |
| revisit_free_days | smallint |  |  |
| is_active | boolean |  |  |

## embryos

Embryos with grade and cryo location

| Column | Type | Null | Key |
|---|---|---|---|
| id | integer |  | PK |
| cycle_id | integer |  | → ivf_cycles |
| embryo_no | smallint |  |  |
| day | smallint | yes |  |
| grade | varchar | yes |  |
| status | enum |  |  |
| frozen_on | date | yes |  |
| tank | varchar | yes |  |
| canister | varchar | yes |  |
| straw | varchar | yes |  |

## encounter_events

Timeline of every stage change (partitioned by month)

| Column | Type | Null | Key |
|---|---|---|---|
| id | bigint |  | PK |
| encounter_id | bigint |  |  |
| stage | enum |  |  |
| by_staff | integer | yes |  |
| note | varchar | yes |  |
| at | timestamptz |  | PK |

## encounters

THE SPINE — one row per OPD visit or admission; stage = where the patient is in the flow

| Column | Type | Null | Key |
|---|---|---|---|
| id | bigint |  | PK |
| patient_id | bigint |  | → patients |
| couple_id | integer | yes | → couples |
| dept_id | smallint |  | → departments |
| doctor_id | integer | yes | → staff |
| kind | enum |  |  |
| stage | enum |  |  |
| outcome | enum | yes |  |
| parent_id | bigint | yes | → encounters |
| visit_date | date |  |  |
| token_no | smallint | yes |  |
| queued_at | timestamptz | yes |  |
| is_emergency | boolean |  |  |
| chief_complaint | varchar | yes |  |
| referred_to | varchar | yes |  |
| opened_at | timestamptz |  |  |
| closed_at | timestamptz | yes |  |
| created_by | integer | yes | → staff |

## investigation_catalog

Price list of lab / USG / X-ray / CT / MRI tests

| Column | Type | Null | Key |
|---|---|---|---|
| id | integer |  | PK |
| category | enum |  |  |
| code | varchar |  |  |
| name | varchar |  |  |
| price | integer |  |  |
| tat_hours | smallint |  |  |
| ref_range | varchar | yes |  |
| is_active | boolean |  |  |

## investigation_orders

Tests ordered for a visit, with results

| Column | Type | Null | Key |
|---|---|---|---|
| id | bigint |  | PK |
| encounter_id | bigint |  | → encounters |
| patient_id | bigint |  | → patients |
| item_id | integer |  | → investigation_catalog |
| category | enum |  |  |
| phase | enum |  |  |
| status | enum |  |  |
| is_urgent | boolean |  |  |
| clinical_note | varchar | yes |  |
| ordered_by | integer |  | → staff |
| ordered_at | timestamptz |  |  |
| result_text | text | yes |  |
| result_values | jsonb | yes |  |
| report_key | varchar | yes |  |
| reported_by | integer | yes | → staff |
| reported_at | timestamptz | yes |  |

## ivf_cycle_events

Scans, trigger, egg pick-up, transfer, beta hCG…

| Column | Type | Null | Key |
|---|---|---|---|
| id | bigint |  | PK |
| cycle_id | integer |  | → ivf_cycles |
| event_type | varchar |  |  |
| event_date | date |  |  |
| data | jsonb | yes |  |
| by_staff | integer | yes | → staff |
| created_at | timestamptz |  |  |

## ivf_cycles

IVF treatment cycles per couple

| Column | Type | Null | Key |
|---|---|---|---|
| id | integer |  | PK |
| couple_id | integer |  | → couples |
| cycle_no | smallint |  |  |
| protocol | varchar | yes |  |
| status | enum |  |  |
| lmp | date | yes |  |
| start_date | date | yes |  |
| doctor_id | integer | yes | → staff |
| outcome | enum | yes |  |
| notes | varchar | yes |  |
| created_at | timestamptz |  |  |

## medicine_batches

Stock batches with expiry (first-expiry-first-out)

| Column | Type | Null | Key |
|---|---|---|---|
| id | integer |  | PK |
| medicine_id | integer |  | → medicines |
| batch_no | varchar |  |  |
| expiry | date |  |  |
| qty | integer |  |  |
| received_at | timestamptz |  |  |

## medicines

Pharmacy item master with running stock

| Column | Type | Null | Key |
|---|---|---|---|
| id | integer |  | PK |
| name | varchar |  |  |
| generic_name | varchar | yes |  |
| form | varchar | yes |  |
| strength | varchar | yes |  |
| unit_price | integer |  |  |
| gst_rate | smallint |  |  |
| stock | integer |  |  |
| reorder_level | integer |  |  |
| is_active | boolean |  |  |

## notification_log

Every WhatsApp message sent (partitioned)

| Column | Type | Null | Key |
|---|---|---|---|
| id | bigint |  | PK |
| channel | varchar |  |  |
| to_phone | varchar |  |  |
| template | varchar |  |  |
| payload | jsonb | yes |  |
| status | varchar |  |  |
| provider_id | varchar | yes |  |
| at | timestamptz |  | PK |

## otp_codes

Patient-portal login codes (short-lived)

| Column | Type | Null | Key |
|---|---|---|---|
| phone | varchar |  | PK |
| code_hash | varchar |  |  |
| expires_at | timestamptz |  |  |
| attempts | smallint |  |  |

## patients

Patient master — one row per person, UHID printed on the card

| Column | Type | Null | Key |
|---|---|---|---|
| id | bigint |  | PK |
| uhid | varchar |  |  |
| full_name | varchar |  |  |
| gender | enum |  |  |
| dob | date | yes |  |
| phone | varchar |  |  |
| alt_phone | varchar | yes |  |
| email | varchar | yes |  |
| address | varchar | yes |  |
| city | varchar | yes |  |
| blood_group | varchar | yes |  |
| allergies | varchar | yes |  |
| preferred_lang | character |  |  |
| abha_id | varchar | yes |  |
| portal_enabled | boolean |  |  |
| created_by | integer | yes | → staff |
| created_at | timestamptz |  |  |

## payments

Payments, advances and refunds

| Column | Type | Null | Key |
|---|---|---|---|
| id | bigint |  | PK |
| bill_id | bigint |  | → bills |
| kind | enum |  |  |
| mode | enum |  |  |
| amount | integer |  |  |
| ref_no | varchar | yes |  |
| received_by | integer | yes | → staff |
| at | timestamptz |  |  |

## prescription_items

Medicines on a prescription

| Column | Type | Null | Key |
|---|---|---|---|
| id | bigint |  | PK |
| prescription_id | bigint |  | → prescriptions |
| medicine_id | integer | yes | → medicines |
| drug_text | varchar |  |  |
| dose | varchar | yes |  |
| frequency | varchar | yes |  |
| duration_days | smallint | yes |  |
| route | varchar | yes |  |
| instructions | varchar | yes |  |
| qty | smallint |  |  |
| dispensed_qty | smallint |  |  |

## prescriptions

Prescription header per visit

| Column | Type | Null | Key |
|---|---|---|---|
| id | bigint |  | PK |
| encounter_id | bigint |  | → encounters |
| patient_id | bigint |  | → patients |
| prescribed_by | integer |  | → staff |
| advice | varchar | yes |  |
| follow_up_on | date | yes |  |
| dispensed | boolean |  |  |
| created_at | timestamptz |  |  |

## procedure_catalog

Surgery / procedure packages and prices

| Column | Type | Null | Key |
|---|---|---|---|
| id | integer |  | PK |
| dept_id | smallint |  | → departments |
| name | varchar |  |  |
| package_price | integer |  |  |
| package_days | smallint | yes |  |
| includes | varchar | yes |  |
| is_active | boolean |  |  |

## procedures

Procedures registered for an admission (pre-op → theatre → done)

| Column | Type | Null | Key |
|---|---|---|---|
| id | bigint |  | PK |
| encounter_id | bigint |  | → encounters |
| catalog_id | integer | yes | → procedure_catalog |
| name | varchar |  |  |
| status | enum |  |  |
| scheduled_at | timestamptz | yes |  |
| started_at | timestamptz | yes |  |
| ended_at | timestamptz | yes |  |
| surgeon_id | integer | yes | → staff |
| anaesthetist | varchar | yes |  |
| anaesthesia | varchar | yes |  |
| op_notes | text | yes |  |
| post_op_orders | text | yes |  |
| created_by | integer | yes | → staff |
| created_at | timestamptz |  |  |

## reminder_deliveries

Each time a reminder rang for a person (snooze, done)

| Column | Type | Null | Key |
|---|---|---|---|
| id | bigint |  | PK |
| reminder_id | integer |  | → reminders |
| staff_id | integer | yes | → staff |
| fire_at | timestamptz |  |  |
| status | enum |  |  |
| snooze_until | timestamptz | yes |  |
| snooze_count | smallint |  |  |
| acted_at | timestamptz | yes |  |

## reminders

Reminders / alarms and their schedule

| Column | Type | Null | Key |
|---|---|---|---|
| id | integer |  | PK |
| title | varchar |  |  |
| message | varchar | yes |  |
| created_by | integer |  | → staff |
| target_dept_id | smallint | yes | → departments |
| target_role | enum | yes |  |
| target_staff_id | integer | yes | → staff |
| target_patient_id | bigint | yes | → patients |
| recurrence | enum |  |  |
| times_of_day | ARRAY |  |  |
| weekdays | smallint |  |  |
| interval_days | smallint |  |  |
| cycle_on_days | smallint | yes |  |
| cycle_off_days | smallint | yes |  |
| start_date | date |  |  |
| end_date | date | yes |  |
| max_occurrences | integer | yes |  |
| fired_count | integer |  |  |
| tz | varchar |  |  |
| sound | varchar |  |  |
| vibrate | boolean |  |  |
| whatsapp | boolean |  |  |
| priority | smallint |  |  |
| is_paused | boolean |  |  |
| paused_until | date | yes |  |
| next_fire_at | timestamptz | yes |  |
| created_at | timestamptz |  |  |

## staff

Every login: admin, doctors, reception, nurses, lab, radiology, pharmacy, billing

| Column | Type | Null | Key |
|---|---|---|---|
| id | integer |  | PK |
| role | enum |  |  |
| dept_id | smallint | yes | → departments |
| full_name | varchar |  |  |
| phone | varchar |  |  |
| email | varchar | yes |  |
| password_hash | varchar |  |  |
| reg_no | varchar | yes |  |
| qualification | varchar | yes |  |
| designation | varchar | yes |  |
| consult_fee | integer | yes |  |
| photo_key | varchar | yes |  |
| is_active | boolean |  |  |
| created_at | timestamptz |  |  |

## token_counters

Next token number per doctor per day

| Column | Type | Null | Key |
|---|---|---|---|
| doctor_id | integer |  | PK → staff |
| day | date |  | PK |
| last_token | smallint |  |  |

## wards

Wards with daily bed rate

| Column | Type | Null | Key |
|---|---|---|---|
| id | smallint |  | PK |
| name | varchar |  |  |
| ward_type | varchar |  |  |
| dept_id | smallint | yes | → departments |
| daily_rate | integer |  |  |

# Database design

PostgreSQL 14+ (tested on 16). Full DDL: `hms/backend/db/schema.sql`.

## The idea in one picture

```
                      departments ─┬─ staff (all logins: doctor, reception, nurse, lab, radiology, pharmacy, billing, admin)
                                   │
 patients (UHID) ─┬─ couples (IVF; either partner optional) ── ivf_cycles ─┬─ ivf_cycle_events
                  │                                                        └─ embryos (cryo: tank/canister/straw)
                  │
                  └─ encounters  ◄── the spine: one row per OPD visit or admission
                       │  kind OP|IP · stage (the doctor's flow) · token · parent_id (OP → IP)
                       ├─ encounter_events        (timeline, partitioned monthly)
                       ├─ clinical_notes          (consult / revisit / IP daily / op note / discharge — partitioned)
                       ├─ investigation_orders    (Lab · USG · X-ray · CT · MRI; phase primary | pre_op)
                       ├─ prescriptions ── prescription_items ── medicines ── medicine_batches (FEFO)
                       ├─ admissions (1:1 for IP) ── beds ── wards;  bed_movements (transfers, bed-day billing)
                       ├─ procedures ── procedure_catalog (packages)
                       └─ bills ── bill_items, payments     (totals kept by trigger)
 reminders ── reminder_deliveries      appointments      notification_log · audit_log (partitioned)
```

## How the handwritten flow maps to data

| Doctor's note | `encounters.stage` | What else happens |
|---|---|---|
| Reception / Billing (OPD) | `registered` → `waiting` | token issued, consult bill; paid → joins queue |
| Emergency | — | skips OPD: IP encounter + admission created directly |
| Consultant visit | `in_consult` | clinical note |
| INV — Lab, USG, X-ray, CT/MRI | `investigations` | orders + one OP bill; lab sees them only after payment |
| Revisit | `revisit_waiting` → `in_revisit` | **automatic** when the last report is entered; WhatsApp sent |
| Pharmacy → out | `pharmacy` → `closed` (home) | dispense, pay, visit closes |
| Admission (IP) | OP `closed` (outcome admitted) + new IP encounter `admitted` | bed, open IP bill, advance |
| Procedure reg. | `procedure_planned` | package on IP bill |
| INV (sec) | `pre_op` | orders with `phase = pre_op`, billed to IP |
| Procedure | `in_procedure` | |
| Post-op Mx, IP notes | `post_op` | op note, daily notes, nursing notes |
| Discharge → home / refer to higher | `discharged` / `referred` | bed-days posted, bill finalised, bed → cleaning |

Illegal jumps are refused by one transition table (`hms/backend/src/services/flow.js`).

## Why it stays small and fast as it grows

* **Money in integer paise** (4 bytes, exact). ENUMs for every status (4 bytes, no typos).
* **No duplication**: everything points at `encounter_id`; `patient_id` is copied only into the three
  tables that history screens read most (notes, orders, prescriptions) so "history by UHID" is one index hop each.
* **Partial indexes** for the hot screens — the live queue index only contains rows that are waiting *today*,
  the lab worklist index only contains un-reported orders, the due-bills index only unpaid bills. They stay tiny forever.
* **BRIN indexes** on time columns of big append-only tables (a few KB instead of MB).
* **Monthly partitions** for `encounter_events`, `clinical_notes`, `audit_log`, `notification_log`
  (`ensure_month_partitions()` runs automatically). Old months: `SELECT detach_month('audit_log','2025-01-01')`,
  then `pg_dump -Fc -t audit_log_202501` (compressed) to cold storage and `DROP TABLE`.
* **lz4 TOAST compression** on long text/JSON (notes, results, op notes, discharge summaries).
* **Files outside the DB**: report PDFs/images go to `FILE_STORAGE_DIR` (mount S3/MinIO); DB stores the key.
* **Bill totals by trigger**: `bills.gross/net/paid` can never drift from items and payments.

### Sizing for the brief (500 OPD/day, 100 beds, +50 % headroom)

Roughly 750 visits × (1 visit + ~4 events + ~1.5 notes + ~2 orders + 1 Rx + ~2 bills) ≈ 9 000 small rows/day
→ about **1–1.5 GB per year including indexes**. A single 4 vCPU / 8 GB Postgres server handles this
comfortably for years; with partition archiving the live database stays near one year of data.

### Scaling to a bigger hospital later
1. Add departments/doctors/wards from Admin — no code change.
2. Run 2+ API instances behind a load balancer; the reminder scheduler is already safe for this
   (`FOR UPDATE SKIP LOCKED`). Add the Socket.io Redis adapter so live updates cross instances.
3. Add a read replica for reports.
4. Multi-branch: add `branch_id` to `departments`, `wards`, `staff` and `encounters` (a non-breaking migration).

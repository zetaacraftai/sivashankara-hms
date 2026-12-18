-- Run after loading either SQL file. Every line should return a number, not an error.
SELECT 'departments' AS t, count(*) FROM departments      -- 3
UNION ALL SELECT 'staff logins', count(*) FROM staff      -- 13 (sample) or 16 (empty)
UNION ALL SELECT 'beds', count(*) FROM beds               -- 100
UNION ALL SELECT 'tests price list', count(*) FROM investigation_catalog
UNION ALL SELECT 'medicines', count(*) FROM medicines
UNION ALL SELECT 'patients', count(*) FROM patients;      -- 50 (sample) or 0 (empty)

-- Who can log in (password for all: Shiva@123)
SELECT role, full_name, phone FROM staff ORDER BY role, full_name;

-- Live queue view used by doctors and the TV (sample data shows today's patients)
SELECT token_no, full_name, stage FROM v_live_queue ORDER BY doctor_id, queued_at;

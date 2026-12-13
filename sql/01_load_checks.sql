/* 01_load_checks.sql
   Purpose : Confirm HospitalDB matches the source CSVs before any analysis.
   Expected values were computed from the raw CSVs with pandas. */
USE HospitalDB;
GO

-- Check 1: Row counts. Did every row arrive?
SELECT t.table_name, t.rows_loaded, t.rows_expected,
       CASE WHEN t.rows_loaded = t.rows_expected THEN 'PASS' ELSE 'FAIL' END AS status
FROM (
    SELECT 'encounters' AS table_name, COUNT(*) AS rows_loaded, 27891 AS rows_expected FROM raw.encounters
    UNION ALL SELECT 'procedures',    COUNT(*), 47701 FROM raw.procedures
    UNION ALL SELECT 'patients',      COUNT(*), 974   FROM raw.patients
    UNION ALL SELECT 'payers',        COUNT(*), 10    FROM raw.payers
    UNION ALL SELECT 'organizations', COUNT(*), 1     FROM raw.organizations
) AS t;

-- Check 2: Date range. Do the timestamps match the CSV (UTC, 'Z' suffix)?
SELECT MIN(TRY_CONVERT(datetimeoffset(0), [START], 127)) AS first_start,
       MAX(TRY_CONVERT(datetimeoffset(0), [START], 127)) AS last_start,
       CASE WHEN MIN(TRY_CONVERT(datetimeoffset(0), [START], 127)) = TRY_CONVERT(datetimeoffset(0), '2011-01-02T09:26:36Z', 127)
             AND MAX(TRY_CONVERT(datetimeoffset(0), [START], 127)) = TRY_CONVERT(datetimeoffset(0), '2022-02-05T20:27:36Z', 127)
            THEN 'PASS' ELSE 'FAIL' END AS status
FROM raw.encounters;

-- Check 3: Money checksums. Did every amount arrive with its decimals intact?
SELECT t.measure, t.actual_total, t.expected_total,
       CASE WHEN t.actual_total = t.expected_total THEN 'PASS' ELSE 'FAIL' END AS status
FROM (
    SELECT 'encounters.TOTAL_CLAIM_COST' AS measure,
           SUM(TRY_CONVERT(decimal(16,2), TOTAL_CLAIM_COST)) AS actual_total,
           CAST(101514375.52 AS decimal(16,2)) AS expected_total FROM raw.encounters
    UNION ALL
    SELECT 'encounters.PAYER_COVERAGE',
           SUM(TRY_CONVERT(decimal(16,2), PAYER_COVERAGE)), CAST(31097506.99 AS decimal(16,2)) FROM raw.encounters
    UNION ALL
    SELECT 'procedures.BASE_COST',
           SUM(TRY_CONVERT(decimal(16,2), BASE_COST)), CAST(105517711 AS decimal(16,2)) FROM raw.procedures
) AS t;

-- Check 4: Spot check one record against the CSV.
-- Chosen because it has decimals and non-zero coverage.
SELECT Id, [START], [STOP], ENCOUNTERCLASS, TOTAL_CLAIM_COST, PAYER_COVERAGE
FROM raw.encounters
WHERE Id = '9cb9a9c1-d6b8-9804-8e24-19f54ab2f885'; 

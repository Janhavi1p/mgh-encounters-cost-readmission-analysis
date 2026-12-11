/* =====================================================================
   Hospital Patient Records | 01 - Data audit & profiling (read-only)
   ---------------------------------------------------------------------
   Runs against the [raw] tables loaded by script 00. Changes nothing.
   Run the whole file in ONE SSMS session: the #temp tables built in
   section 0 are reused by every later section.

   Sections
     0. Typed working copies (#enc, #proc, #pat)
     1. Type-conversion failures
     2. Grain / primary-key uniqueness
     3. Referential integrity (orphan foreign keys)
     4. Null profile
     5. Date coverage & encounter duration
     6. Domain values (categories)
     7. Cost & coverage sanity rules
     8. Code -> description consistency
     9. Time-zone impact (UTC vs Boston local)
   ===================================================================== */
USE HospitalDB;
SET NOCOUNT ON;

/* ---------------------------------------------------------------------
   0. Typed working copies
   TRY_CONVERT returns NULL instead of erroring when a value can't be
   converted. That lets us COUNT failures (section 1) instead of having
   the whole query crash on the first bad row.
   Style 127 = ISO-8601 with 'Z' (UTC), e.g. 2011-01-02T09:26:36Z
   --------------------------------------------------------------------- */
DROP TABLE IF EXISTS #enc, #proc, #pat;

SELECT  e.*,
        TRY_CONVERT(datetimeoffset(0), e.[START], 127)        AS start_utc,
        TRY_CONVERT(datetimeoffset(0), e.[STOP],  127)        AS stop_utc,
        TRY_CONVERT(decimal(12,2), e.BASE_ENCOUNTER_COST)     AS base_cost,
        TRY_CONVERT(decimal(12,2), e.TOTAL_CLAIM_COST)        AS total_cost,
        TRY_CONVERT(decimal(12,2), e.PAYER_COVERAGE)          AS coverage
INTO    #enc
FROM    raw.encounters AS e;

SELECT  p.*,
        TRY_CONVERT(datetimeoffset(0), p.[START], 127)        AS start_utc,
        TRY_CONVERT(datetimeoffset(0), p.[STOP],  127)        AS stop_utc,
        TRY_CONVERT(decimal(12,2), p.BASE_COST)               AS base_cost_num
INTO    #proc
FROM    raw.procedures AS p;

SELECT  pt.*,
        TRY_CONVERT(date, pt.BIRTHDATE, 23)                   AS birth_date,
        TRY_CONVERT(date, pt.DEATHDATE, 23)                   AS death_date
INTO    #pat
FROM    raw.patients AS pt;

/* ---------------------------------------------------------------------
   1. Type-conversion failures
   Rule: source value present but converted value NULL = bad format.
   Expect 0 in every column.
   --------------------------------------------------------------------- */
SELECT 'encounters.START'              AS col, SUM(CASE WHEN [START] IS NOT NULL AND start_utc  IS NULL THEN 1 ELSE 0 END) AS failed FROM #enc
UNION ALL SELECT 'encounters.STOP',           SUM(CASE WHEN [STOP]  IS NOT NULL AND stop_utc   IS NULL THEN 1 ELSE 0 END) FROM #enc
UNION ALL SELECT 'encounters.BASE_ENCOUNTER_COST', SUM(CASE WHEN BASE_ENCOUNTER_COST IS NOT NULL AND base_cost  IS NULL THEN 1 ELSE 0 END) FROM #enc
UNION ALL SELECT 'encounters.TOTAL_CLAIM_COST',    SUM(CASE WHEN TOTAL_CLAIM_COST    IS NOT NULL AND total_cost IS NULL THEN 1 ELSE 0 END) FROM #enc
UNION ALL SELECT 'encounters.PAYER_COVERAGE',      SUM(CASE WHEN PAYER_COVERAGE      IS NOT NULL AND coverage   IS NULL THEN 1 ELSE 0 END) FROM #enc
UNION ALL SELECT 'procedures.START',          SUM(CASE WHEN [START] IS NOT NULL AND start_utc  IS NULL THEN 1 ELSE 0 END) FROM #proc
UNION ALL SELECT 'procedures.STOP',           SUM(CASE WHEN [STOP]  IS NOT NULL AND stop_utc   IS NULL THEN 1 ELSE 0 END) FROM #proc
UNION ALL SELECT 'procedures.BASE_COST',      SUM(CASE WHEN BASE_COST IS NOT NULL AND base_cost_num IS NULL THEN 1 ELSE 0 END) FROM #proc
UNION ALL SELECT 'patients.BIRTHDATE',        SUM(CASE WHEN BIRTHDATE IS NOT NULL AND birth_date IS NULL THEN 1 ELSE 0 END) FROM #pat
UNION ALL SELECT 'patients.DEATHDATE',        SUM(CASE WHEN DEATHDATE IS NOT NULL AND death_date IS NULL THEN 1 ELSE 0 END) FROM #pat;

/* ---------------------------------------------------------------------
   2. Grain / primary-key uniqueness
   total_rows = distinct_keys  ->  the column really is one-row-per-key.
   procedures has no Id column, so we test a candidate natural key.
   --------------------------------------------------------------------- */
SELECT 'encounters (Id)' AS table_key, COUNT(*) AS total_rows, COUNT(DISTINCT Id) AS distinct_keys FROM #enc
UNION ALL SELECT 'patients (Id)',      COUNT(*), COUNT(DISTINCT Id) FROM #pat
UNION ALL SELECT 'payers (Id)',        COUNT(*), COUNT(DISTINCT Id) FROM raw.payers
UNION ALL SELECT 'procedures (START+PATIENT+ENCOUNTER+CODE)',
                 (SELECT COUNT(*) FROM #proc),
                 (SELECT COUNT(*) FROM (SELECT DISTINCT [START], PATIENT, ENCOUNTER, CODE FROM #proc) AS d);

-- Full-row duplicates in procedures (identical in every column). Expect 0.
SELECT COUNT(*) AS duplicate_procedure_rows
FROM (
    SELECT [START],[STOP],PATIENT,ENCOUNTER,CODE,DESCRIPTION,BASE_COST,REASONCODE,REASONDESCRIPTION
    FROM #proc
    GROUP BY [START],[STOP],PATIENT,ENCOUNTER,CODE,DESCRIPTION,BASE_COST,REASONCODE,REASONDESCRIPTION
    HAVING COUNT(*) > 1
) AS d;

/* ---------------------------------------------------------------------
   3. Referential integrity: foreign keys with no matching parent row.
   LEFT JOIN + "parent IS NULL" is the anti-join pattern. Expect 0.
   The last check confirms a procedure's PATIENT matches the PATIENT
   on its encounter (two paths to the same patient must agree).
   --------------------------------------------------------------------- */
SELECT 'encounters.PATIENT -> patients'      AS fk_check, COUNT(*) AS orphan_rows
FROM #enc e LEFT JOIN #pat p ON p.Id = e.PATIENT WHERE p.Id IS NULL
UNION ALL
SELECT 'encounters.PAYER -> payers', COUNT(*)
FROM #enc e LEFT JOIN raw.payers py ON py.Id = e.PAYER WHERE py.Id IS NULL
UNION ALL
SELECT 'encounters.ORGANIZATION -> organizations', COUNT(*)
FROM #enc e LEFT JOIN raw.organizations o ON o.Id = e.ORGANIZATION WHERE o.Id IS NULL
UNION ALL
SELECT 'procedures.ENCOUNTER -> encounters', COUNT(*)
FROM #proc pr LEFT JOIN #enc e ON e.Id = pr.ENCOUNTER WHERE e.Id IS NULL
UNION ALL
SELECT 'procedures.PATIENT = encounter.PATIENT', COUNT(*)
FROM #proc pr JOIN #enc e ON e.Id = pr.ENCOUNTER WHERE pr.PATIENT <> e.PATIENT;

/* ---------------------------------------------------------------------
   4. Null profile (only columns where nulls carry meaning)
   COUNT(*) - COUNT(col) = number of NULLs in col.
   --------------------------------------------------------------------- */
SELECT 'encounters.REASONCODE' AS col, COUNT(*) - COUNT(REASONCODE) AS nulls, COUNT(*) AS total_rows FROM #enc
UNION ALL SELECT 'encounters.PAYER',      COUNT(*) - COUNT(PAYER),      COUNT(*) FROM #enc
UNION ALL SELECT 'procedures.REASONCODE', COUNT(*) - COUNT(REASONCODE), COUNT(*) FROM #proc
UNION ALL SELECT 'patients.DEATHDATE',    COUNT(*) - COUNT(DEATHDATE),  COUNT(*) FROM #pat
UNION ALL SELECT 'patients.MARITAL',      COUNT(*) - COUNT(MARITAL),    COUNT(*) FROM #pat
UNION ALL SELECT 'patients.ZIP',          COUNT(*) - COUNT(ZIP),        COUNT(*) FROM #pat;

/* ---------------------------------------------------------------------
   5. Date coverage & encounter duration
   - Is the first/last year complete? (affects year-over-year charts)
   - DATEDIFF in SECONDS, not MINUTES/HOURS: DATEDIFF counts boundary
     crossings, so DATEDIFF(HOUR, '09:59', '10:01') = 1. Seconds are exact.
   --------------------------------------------------------------------- */
SELECT MIN(start_utc) AS first_start, MAX(start_utc) AS last_start,
       MIN(stop_utc)  AS first_stop,  MAX(stop_utc)  AS last_stop
FROM #enc;

SELECT YEAR(start_utc) AS yr, COUNT(*) AS encounters,
       MIN(start_utc) AS first_in_year, MAX(start_utc) AS last_in_year
FROM #enc
GROUP BY YEAR(start_utc)
ORDER BY yr;

-- Duration buckets: note the explicit "exactly 24h" bucket
SELECT duration_bucket, ENCOUNTERCLASS, COUNT(*) AS encounters
FROM (
    SELECT ENCOUNTERCLASS,
           CASE WHEN DATEDIFF(SECOND, start_utc, stop_utc) <  0      THEN 'a) negative (STOP before START)'
                WHEN DATEDIFF(SECOND, start_utc, stop_utc) <  86400  THEN 'b) under 24h'
                WHEN DATEDIFF(SECOND, start_utc, stop_utc) =  86400  THEN 'c) exactly 24h'
                ELSE                                                      'd) over 24h'
           END AS duration_bucket
    FROM #enc
) AS t
GROUP BY duration_bucket, ENCOUNTERCLASS
ORDER BY duration_bucket, encounters DESC;

-- Longest encounters: are they believable?
SELECT TOP (10) Id, PATIENT, ENCOUNTERCLASS, DESCRIPTION, start_utc, stop_utc,
       DATEDIFF(SECOND, start_utc, stop_utc) / 86400.0 AS duration_days
FROM #enc
ORDER BY DATEDIFF(SECOND, start_utc, stop_utc) DESC;

/* ---------------------------------------------------------------------
   6. Domain values: what categories actually exist (spelling matters
      for filters, e.g. 'urgentcare' vs 'urgent care')
   --------------------------------------------------------------------- */
SELECT ENCOUNTERCLASS, COUNT(*) AS encounters
FROM #enc GROUP BY ENCOUNTERCLASS ORDER BY encounters DESC;

SELECT py.NAME AS payer, COUNT(*) AS encounters
FROM #enc e JOIN raw.payers py ON py.Id = e.PAYER
GROUP BY py.NAME ORDER BY encounters DESC;

SELECT GENDER, COUNT(*) AS n FROM #pat GROUP BY GENDER;
SELECT MARITAL, COUNT(*) AS n FROM #pat GROUP BY MARITAL;

/* ---------------------------------------------------------------------
   7. Cost & coverage sanity rules
   Each rule describes something that "should not happen" (or should
   be explained) in a billing dataset.
   --------------------------------------------------------------------- */
SELECT 'coverage > total claim'        AS rule_name, COUNT(*) AS rows_flagged FROM #enc WHERE coverage   > total_cost
UNION ALL SELECT 'negative cost or coverage',   COUNT(*) FROM #enc WHERE base_cost < 0 OR total_cost < 0 OR coverage < 0
UNION ALL SELECT 'total claim = 0',             COUNT(*) FROM #enc WHERE total_cost = 0
UNION ALL SELECT 'total claim < base cost',     COUNT(*) FROM #enc WHERE total_cost < base_cost
UNION ALL SELECT 'payer coverage = 0',          COUNT(*) FROM #enc WHERE coverage = 0
UNION ALL SELECT 'procedure base cost <= 0',    COUNT(*) FROM #proc WHERE base_cost_num <= 0;

-- Zero coverage split by payer: is it only the uninsured?
SELECT py.NAME AS payer,
       SUM(CASE WHEN e.coverage = 0 THEN 1 ELSE 0 END) AS zero_coverage_encounters,
       COUNT(*)                                         AS all_encounters
FROM #enc e JOIN raw.payers py ON py.Id = e.PAYER
GROUP BY py.NAME
ORDER BY zero_coverage_encounters DESC;

-- Cost distributions (min / median / max) - medians via PERCENTILE_CONT
SELECT DISTINCT
       PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY total_cost) OVER () AS median_total_claim,
       PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY coverage)   OVER () AS median_coverage
FROM #enc;
SELECT MIN(total_cost) AS min_total, AVG(total_cost) AS avg_total, MAX(total_cost) AS max_total,
       MIN(base_cost)  AS min_base,  MAX(base_cost)  AS max_base
FROM #enc;

/* ---------------------------------------------------------------------
   8. Code -> description consistency
   If one CODE has several DESCRIPTION spellings, grouping by
   DESCRIPTION would split one procedure into several rows and distort
   any "top 10" ranking. Group by CODE instead.
   --------------------------------------------------------------------- */
SELECT CODE, COUNT(*) AS n_descriptions,
       STRING_AGG(DESCRIPTION, '  |  ') AS descriptions
FROM (SELECT DISTINCT CODE, DESCRIPTION FROM #proc) AS d
GROUP BY CODE
HAVING COUNT(*) > 1;

SELECT COUNT(DISTINCT CODE) AS distinct_codes,
       (SELECT COUNT(*) FROM (SELECT DISTINCT CODE, DESCRIPTION FROM #proc) x) AS distinct_code_description_pairs
FROM #proc;

/* ---------------------------------------------------------------------
   9. Time-zone impact
   Timestamps are UTC; the hospital is in Boston. How many encounters
   change YEAR or QUARTER if we report in local time?
   AT TIME ZONE handles daylight saving automatically.
   --------------------------------------------------------------------- */
SELECT SUM(CASE WHEN YEAR(start_utc) <> YEAR(start_utc AT TIME ZONE 'Eastern Standard Time') THEN 1 ELSE 0 END) AS year_changes,
       SUM(CASE WHEN DATEPART(QUARTER, start_utc) <> DATEPART(QUARTER, start_utc AT TIME ZONE 'Eastern Standard Time') THEN 1 ELSE 0 END) AS quarter_changes
FROM #enc;

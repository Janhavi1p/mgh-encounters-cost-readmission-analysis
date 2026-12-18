USE HospitalDB;
GO
/* Q1a. How many encounters each year?
   Grain: one row in clean.encounters = one encounter.
   Year taken from START, in UTC. (Decision: assign by START.) */
SELECT  YEAR(start_utc) AS encounter_year,
        COUNT(*)        AS total_encounters
FROM    clean.encounters
GROUP BY YEAR(start_utc)
ORDER BY encounter_year;

/* Q1b Percentages by Class */

WITH class_counts AS (
SELECT YEAR (start_utc) AS encounter_year,
       ENCOUNTERCLASS AS encounter_class,
       COUNT(*) AS encounters
From clean.encounters 
GROUP BY YEAR (start_utc), ENCOUNTERCLASS
)
SELECT encounter_year,
       encounter_class,
       encounters,
       SUM (encounters) over (PARTITION BY encounter_year) AS total_year,
       CAST(100.0 * encounters
            / SUM (encounters) OVER (PARTITION BY encounter_year) AS decimal(5,1)) AS pct_of_year
FROM class_counts
ORDER BY pct_of_year  DESC;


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

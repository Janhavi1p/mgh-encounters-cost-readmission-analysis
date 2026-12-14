USE HospitalDB;
GO
IF SCHEMA_ID('clean') IS NULL EXEC('CREATE SCHEMA clean');
GO
CREATE OR ALTER VIEW clean.encounters AS 
SELECT Id,
       PATIENT,
       ORGANIZATION,
       PAYER,
       ENCOUNTERCLASS,
       CODE,
       DESCRIPTION,
       REASONCODE,
       REASONDESCRIPTION,
       TRY_CONVERT(datetimeoffset(0), [START], 127) AS start_utc,
       TRY_CONVERT(datetimeoffset(0), [START], 127) AS stop_utc,
       TRY_CONVERT(decimal(12,2), BASE_ENCOUNTER_COST) AS base_cost,
       TRY_CONVERT(decimal(12,2), TOTAL_CLAIM_COST) AS total_cost,
       DATEDIFF(SECOND,
                 TRY_CONVERT(datetimeoffset(0), [START], 127),
                 TRY_CONVERT(datetimeoffset(0), [STOP],  127)) / 3600.0 AS duration_hours
FROM raw.encounters;
GO  

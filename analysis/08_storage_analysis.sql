/*
================================================================================
  08 — Storage Cost Analysis
================================================================================
  PURPOSE:  Analyze storage consumption including active data, time-travel,
            failsafe, and staging. Identify tables eligible for transient
            conversion or archival.

  KEY VIEWS: SNOWFLAKE.ACCOUNT_USAGE.STORAGE_USAGE
             SNOWFLAKE.ACCOUNT_USAGE.TABLE_STORAGE_METRICS
             SNOWFLAKE.ACCOUNT_USAGE.STAGE_STORAGE_USAGE_HISTORY
             SNOWFLAKE.ACCOUNT_USAGE.DATABASE_STORAGE_USAGE_HISTORY

  INSIGHT:  Total storage is modest (~0.17 TB active, 0.14 TB failsafe).
            Storage is not a primary cost driver for this account, but
            failsafe bytes nearly equal active bytes — transient tables
            for staging/temp data would eliminate failsafe overhead.
================================================================================
*/

-- 8A: Account-level storage trend (last 30 days)
SELECT
    USAGE_DATE,
    ROUND(STORAGE_BYTES / POWER(1024, 4), 4)              AS STORAGE_TB,
    ROUND(STAGE_BYTES / POWER(1024, 4), 4)                AS STAGE_TB,
    ROUND(FAILSAFE_BYTES / POWER(1024, 4), 4)             AS FAILSAFE_TB,
    ROUND((STORAGE_BYTES + STAGE_BYTES + FAILSAFE_BYTES)
          / POWER(1024, 4), 4)                             AS TOTAL_TB
FROM SNOWFLAKE.ACCOUNT_USAGE.STORAGE_USAGE
WHERE USAGE_DATE >= DATEADD('DAY', -30, CURRENT_DATE())
ORDER BY USAGE_DATE DESC;

-- 8B: Top 30 tables by total storage (active + time-travel + failsafe)
SELECT
    TABLE_CATALOG                                          AS DATABASE_NAME,
    TABLE_SCHEMA,
    TABLE_NAME,
    IS_TRANSIENT,
    ROUND(ACTIVE_BYTES / POWER(1024, 2), 2)               AS ACTIVE_MB,
    ROUND(TIME_TRAVEL_BYTES / POWER(1024, 2), 2)          AS TIME_TRAVEL_MB,
    ROUND(FAILSAFE_BYTES / POWER(1024, 2), 2)             AS FAILSAFE_MB,
    ROUND((ACTIVE_BYTES + TIME_TRAVEL_BYTES + FAILSAFE_BYTES)
          / POWER(1024, 2), 2)                             AS TOTAL_MB,
    -- Flag non-transient tables where failsafe > 50% of active
    CASE
        WHEN IS_TRANSIENT = 'NO'
             AND FAILSAFE_BYTES > ACTIVE_BYTES * 0.5
        THEN 'CANDIDATE: Convert to transient or reduce time-travel'
        ELSE 'OK'
    END                                                    AS RECOMMENDATION
FROM SNOWFLAKE.ACCOUNT_USAGE.TABLE_STORAGE_METRICS
WHERE ACTIVE_BYTES > 0
  AND DELETED IS NULL
ORDER BY TOTAL_MB DESC
LIMIT 30;

-- 8C: Database-level storage breakdown
SELECT
    DATABASE_NAME,
    USAGE_DATE,
    ROUND(AVERAGE_DATABASE_BYTES / POWER(1024, 3), 2)     AS AVG_DB_GB,
    ROUND(AVERAGE_FAILSAFE_BYTES / POWER(1024, 3), 2)     AS AVG_FAILSAFE_GB
FROM SNOWFLAKE.ACCOUNT_USAGE.DATABASE_STORAGE_USAGE_HISTORY
WHERE USAGE_DATE = (SELECT MAX(USAGE_DATE) FROM SNOWFLAKE.ACCOUNT_USAGE.DATABASE_STORAGE_USAGE_HISTORY)
  AND AVERAGE_DATABASE_BYTES > 0
ORDER BY AVG_DB_GB DESC
LIMIT 20;

-- 8D: Stage storage usage
SELECT
    USAGE_DATE,
    ROUND(AVERAGE_STAGE_BYTES / POWER(1024, 3), 2)        AS STAGE_GB
FROM SNOWFLAKE.ACCOUNT_USAGE.STAGE_STORAGE_USAGE_HISTORY
WHERE USAGE_DATE >= DATEADD('DAY', -30, CURRENT_DATE())
ORDER BY USAGE_DATE DESC
LIMIT 10;

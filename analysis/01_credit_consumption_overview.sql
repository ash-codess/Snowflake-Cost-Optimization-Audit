/*
================================================================================
  01 — Credit Consumption Overview
================================================================================
  PURPOSE:  Master breakdown of all credit consumption by service type,
            warehouse, and time period for the last 30 days.

  KEY VIEWS: SNOWFLAKE.ACCOUNT_USAGE.METERING_HISTORY
             SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY

  USAGE:    Run as ACCOUNTADMIN. Results show total spend by category.
================================================================================
*/

-- 1A: Total credits by service type (the big picture)
SELECT
    SERVICE_TYPE,
    ROUND(SUM(CREDITS_USED), 2)                          AS TOTAL_CREDITS,
    ROUND(SUM(CREDITS_USED) * 100.0
          / SUM(SUM(CREDITS_USED)) OVER (), 2)           AS PCT_OF_TOTAL
FROM SNOWFLAKE.ACCOUNT_USAGE.METERING_HISTORY
WHERE START_TIME >= DATEADD('DAY', -30, CURRENT_TIMESTAMP())
GROUP BY SERVICE_TYPE
ORDER BY TOTAL_CREDITS DESC;

-- 1B: Total warehouse credits by warehouse
SELECT
    WAREHOUSE_NAME,
    ROUND(SUM(CREDITS_USED), 2)                          AS TOTAL_CREDITS,
    ROUND(SUM(CREDITS_USED_COMPUTE), 2)                  AS COMPUTE_CREDITS,
    ROUND(SUM(CREDITS_USED_CLOUD_SERVICES), 2)           AS CLOUD_SERVICES_CREDITS,
    ROUND(SUM(CREDITS_USED_CLOUD_SERVICES) * 100.0
          / NULLIF(SUM(CREDITS_USED), 0), 1)             AS CLOUD_SERVICES_PCT,
    COUNT(DISTINCT DATE_TRUNC('DAY', START_TIME))         AS ACTIVE_DAYS
FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY
WHERE START_TIME >= DATEADD('DAY', -30, CURRENT_TIMESTAMP())
GROUP BY WAREHOUSE_NAME
ORDER BY TOTAL_CREDITS DESC;

-- 1C: Week-over-week trend to show acceleration
SELECT
    DATE_TRUNC('WEEK', START_TIME)::DATE                  AS WEEK_START,
    ROUND(SUM(CREDITS_USED), 2)                          AS WEEKLY_CREDITS
FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY
WHERE START_TIME >= DATEADD('DAY', -30, CURRENT_TIMESTAMP())
GROUP BY WEEK_START
ORDER BY WEEK_START;

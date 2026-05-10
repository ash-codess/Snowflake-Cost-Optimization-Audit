/*
================================================================================
  MONITORING — Daily Spend Monitor
================================================================================
  PURPOSE:  Run daily to track credit consumption and compare against budget.
            Designed to be scheduled as a Snowflake Task or run manually.

  SCHEDULE: Daily at 8:00 AM (recommended)
  
  OUTPUT:   Summary row with yesterday's spend, MTD spend, projected monthly
            total, and budget status.
================================================================================
*/

-- Daily spend summary with budget comparison
WITH daily_spend AS (
    SELECT
        DATE_TRUNC('DAY', START_TIME)::DATE                AS USAGE_DATE,
        ROUND(SUM(CREDITS_USED), 2)                        AS DAILY_CREDITS
    FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY
    WHERE START_TIME >= DATE_TRUNC('MONTH', CURRENT_DATE())
    GROUP BY USAGE_DATE
),
mtd AS (
    SELECT
        ROUND(SUM(DAILY_CREDITS), 2)                       AS MTD_CREDITS,
        COUNT(*)                                           AS DAYS_ELAPSED,
        MAX(DAILY_CREDITS)                                 AS PEAK_DAY_CREDITS,
        ROUND(AVG(DAILY_CREDITS), 2)                       AS AVG_DAILY_CREDITS
    FROM daily_spend
),
budget AS (
    SELECT
        5000                                               AS MONTHLY_BUDGET,
        200                                                AS DAILY_BUDGET
)
SELECT
    CURRENT_DATE()                                         AS REPORT_DATE,
    -- Yesterday's spend
    (SELECT DAILY_CREDITS FROM daily_spend
     WHERE USAGE_DATE = CURRENT_DATE() - 1)                AS YESTERDAY_CREDITS,
    -- MTD totals
    m.MTD_CREDITS,
    m.DAYS_ELAPSED,
    m.AVG_DAILY_CREDITS,
    m.PEAK_DAY_CREDITS,
    -- Budget comparison
    b.MONTHLY_BUDGET,
    ROUND(m.MTD_CREDITS / b.MONTHLY_BUDGET * 100, 1)      AS BUDGET_USED_PCT,
    -- Projection
    ROUND(m.AVG_DAILY_CREDITS * DAY(LAST_DAY(CURRENT_DATE())), 0)
                                                           AS PROJECTED_MONTHLY,
    -- Status
    CASE
        WHEN m.MTD_CREDITS > b.MONTHLY_BUDGET              THEN 'OVER BUDGET'
        WHEN m.MTD_CREDITS > b.MONTHLY_BUDGET * 0.9        THEN 'CRITICAL (>90%)'
        WHEN m.MTD_CREDITS > b.MONTHLY_BUDGET * 0.75       THEN 'WARNING (>75%)'
        WHEN m.AVG_DAILY_CREDITS > b.DAILY_BUDGET          THEN 'DAILY AVG EXCEEDS TARGET'
        ELSE 'ON TRACK'
    END                                                    AS BUDGET_STATUS
FROM mtd m
CROSS JOIN budget b;

-- Per-warehouse daily breakdown (yesterday)
SELECT
    WAREHOUSE_NAME,
    ROUND(SUM(CREDITS_USED), 2)                            AS CREDITS_USED,
    ROUND(SUM(CREDITS_USED_COMPUTE), 2)                    AS COMPUTE_CREDITS,
    ROUND(SUM(CREDITS_USED_CLOUD_SERVICES), 2)             AS CLOUD_CREDITS
FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY
WHERE DATE_TRUNC('DAY', START_TIME)::DATE = CURRENT_DATE() - 1
GROUP BY WAREHOUSE_NAME
ORDER BY CREDITS_USED DESC;

-- All service types (yesterday) — includes Cortex, AI, SPCS etc.
SELECT
    SERVICE_TYPE,
    ROUND(SUM(CREDITS_USED), 2)                            AS CREDITS_USED
FROM SNOWFLAKE.ACCOUNT_USAGE.METERING_HISTORY
WHERE DATE_TRUNC('DAY', START_TIME)::DATE = CURRENT_DATE() - 1
GROUP BY SERVICE_TYPE
ORDER BY CREDITS_USED DESC;

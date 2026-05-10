/*
================================================================================
  10 — Daily Spend Trend Analysis
================================================================================
  PURPOSE:  Visualize daily credit consumption trends to identify acceleration
            patterns, weekend/weekday differences, and forecast future spend
            at current trajectory.

  KEY VIEWS: SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY
             SNOWFLAKE.ACCOUNT_USAGE.METERING_HISTORY

  INSIGHT:  Daily warehouse credits grew from 45 (Apr 10) to 633 (May 8) —
            a 14x increase. The trend is accelerating, not linear. At the
            current trajectory, monthly warehouse spend alone would exceed
            15,000 credits if unchecked.
================================================================================
*/

-- 10A: Daily credit consumption (warehouse only) with 7-day moving average
SELECT
    USAGE_DATE,
    DAILY_CREDITS,
    ROUND(AVG(DAILY_CREDITS) OVER (
        ORDER BY USAGE_DATE
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ), 2)                                                  AS MOVING_AVG_7D,
    -- Day-over-day change
    ROUND(DAILY_CREDITS - LAG(DAILY_CREDITS) OVER (
        ORDER BY USAGE_DATE
    ), 2)                                                  AS DOD_CHANGE,
    -- Cumulative total
    ROUND(SUM(DAILY_CREDITS) OVER (
        ORDER BY USAGE_DATE
    ), 2)                                                  AS CUMULATIVE_CREDITS
FROM (
    SELECT
        DATE_TRUNC('DAY', START_TIME)::DATE                AS USAGE_DATE,
        ROUND(SUM(CREDITS_USED), 2)                        AS DAILY_CREDITS
    FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY
    WHERE START_TIME >= DATEADD('DAY', -30, CURRENT_TIMESTAMP())
    GROUP BY USAGE_DATE
)
ORDER BY USAGE_DATE;

-- 10B: Weekday vs weekend pattern
SELECT
    DAYNAME(USAGE_DATE)                                    AS DAY_OF_WEEK,
    DAYOFWEEK(USAGE_DATE)                                  AS DOW_NUM,
    ROUND(AVG(DAILY_CREDITS), 2)                           AS AVG_DAILY_CREDITS,
    ROUND(MIN(DAILY_CREDITS), 2)                           AS MIN_CREDITS,
    ROUND(MAX(DAILY_CREDITS), 2)                           AS MAX_CREDITS,
    COUNT(*)                                               AS NUM_DAYS
FROM (
    SELECT
        DATE_TRUNC('DAY', START_TIME)::DATE                AS USAGE_DATE,
        ROUND(SUM(CREDITS_USED), 2)                        AS DAILY_CREDITS
    FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY
    WHERE START_TIME >= DATEADD('DAY', -30, CURRENT_TIMESTAMP())
    GROUP BY USAGE_DATE
)
GROUP BY DAY_OF_WEEK, DOW_NUM
ORDER BY DOW_NUM;

-- 10C: Hourly consumption pattern (identify peak hours)
SELECT
    HOUR(START_TIME)                                       AS HOUR_OF_DAY,
    ROUND(AVG(CREDITS_USED), 4)                            AS AVG_HOURLY_CREDITS,
    ROUND(SUM(CREDITS_USED), 2)                            AS TOTAL_CREDITS
FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY
WHERE START_TIME >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
GROUP BY HOUR_OF_DAY
ORDER BY HOUR_OF_DAY;

-- 10D: All service types daily trend (comprehensive)
SELECT
    DATE_TRUNC('DAY', START_TIME)::DATE                    AS USAGE_DATE,
    SERVICE_TYPE,
    ROUND(SUM(CREDITS_USED), 2)                            AS DAILY_CREDITS
FROM SNOWFLAKE.ACCOUNT_USAGE.METERING_HISTORY
WHERE START_TIME >= DATEADD('DAY', -14, CURRENT_TIMESTAMP())
GROUP BY USAGE_DATE, SERVICE_TYPE
ORDER BY USAGE_DATE DESC, DAILY_CREDITS DESC;

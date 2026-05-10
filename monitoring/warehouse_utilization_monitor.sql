/*
================================================================================
  MONITORING — Warehouse Utilization Monitor
================================================================================
  PURPOSE:  Track warehouse efficiency metrics: active vs idle time,
            queue pressure, and credit-per-query efficiency.

  SCHEDULE: Weekly (recommended) or on-demand after workload changes
================================================================================
*/

-- Warehouse state distribution (last 7 days)
WITH state_hours AS (
    SELECT
        WAREHOUSE_NAME,
        EVENT_STATE,
        COUNT(*)                                           AS EVENT_COUNT,
        ROUND(SUM(
            TIMESTAMPDIFF('SECOND',
                EVENT_TIMESTAMP,
                NVL(EVENT_TIMESTAMP_NEXT, CURRENT_TIMESTAMP())
            )
        ) / 3600.0, 2)                                    AS HOURS_IN_STATE
    FROM (
        SELECT
            WAREHOUSE_NAME,
            EVENT_STATE,
            TIMESTAMP                                      AS EVENT_TIMESTAMP,
            LEAD(TIMESTAMP) OVER (
                PARTITION BY WAREHOUSE_NAME
                ORDER BY TIMESTAMP
            )                                              AS EVENT_TIMESTAMP_NEXT
        FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_EVENTS_HISTORY
        WHERE TIMESTAMP >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
    )
    GROUP BY WAREHOUSE_NAME, EVENT_STATE
),
utilization AS (
    SELECT
        s.WAREHOUSE_NAME,
        COALESCE(s.HOURS_IN_STATE, 0)                     AS ACTIVE_HOURS,
        COALESCE(c.HOURS_IN_STATE, 0)                     AS IDLE_HOURS,
        s.EVENT_COUNT                                      AS START_COUNT
    FROM state_hours s
    LEFT JOIN state_hours c
      ON s.WAREHOUSE_NAME = c.WAREHOUSE_NAME
      AND c.EVENT_STATE = 'COMPLETED'
    WHERE s.EVENT_STATE = 'STARTED'
)
SELECT
    u.WAREHOUSE_NAME,
    u.ACTIVE_HOURS,
    u.IDLE_HOURS,
    ROUND(u.ACTIVE_HOURS + u.IDLE_HOURS, 2)               AS TOTAL_HOURS,
    ROUND(u.ACTIVE_HOURS
          / NULLIF(u.ACTIVE_HOURS + u.IDLE_HOURS, 0) * 100, 1)
                                                           AS UTILIZATION_PCT,
    u.START_COUNT                                          AS RESUME_COUNT,
    CASE
        WHEN u.ACTIVE_HOURS / NULLIF(u.ACTIVE_HOURS + u.IDLE_HOURS, 0) < 0.1
        THEN 'VERY LOW — consider suspending'
        WHEN u.ACTIVE_HOURS / NULLIF(u.ACTIVE_HOURS + u.IDLE_HOURS, 0) < 0.3
        THEN 'LOW — review workload scheduling'
        WHEN u.ACTIVE_HOURS / NULLIF(u.ACTIVE_HOURS + u.IDLE_HOURS, 0) < 0.6
        THEN 'MODERATE'
        ELSE 'GOOD'
    END                                                    AS EFFICIENCY_RATING
FROM utilization u
ORDER BY UTILIZATION_PCT ASC;

-- Queue pressure check (if queuing detected, the warehouse may be undersized)
SELECT
    WAREHOUSE_NAME,
    ROUND(AVG(AVG_RUNNING), 2)                            AS AVG_CONCURRENT,
    ROUND(MAX(AVG_RUNNING), 2)                            AS PEAK_CONCURRENT,
    ROUND(AVG(AVG_QUEUED_LOAD), 2)                        AS AVG_QUEUE_DEPTH,
    ROUND(MAX(AVG_QUEUED_LOAD), 2)                        AS PEAK_QUEUE_DEPTH,
    CASE
        WHEN MAX(AVG_QUEUED_LOAD) > 5  THEN 'CONSIDER UPSIZING'
        WHEN MAX(AVG_QUEUED_LOAD) > 2  THEN 'MONITOR CLOSELY'
        WHEN AVG(AVG_RUNNING) < 1      THEN 'CONSIDER DOWNSIZING'
        ELSE 'APPROPRIATELY SIZED'
    END                                                    AS SIZING_RECOMMENDATION
FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_LOAD_HISTORY
WHERE START_TIME >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
GROUP BY WAREHOUSE_NAME
ORDER BY AVG_QUEUE_DEPTH DESC;

-- Credit efficiency: credits per 1000 queries
SELECT
    qh.WAREHOUSE_NAME,
    COUNT(*)                                               AS QUERY_COUNT,
    ROUND(wmh.TOTAL_CREDITS, 2)                           AS TOTAL_CREDITS,
    ROUND(wmh.TOTAL_CREDITS / NULLIF(COUNT(*), 0) * 1000, 4)
                                                           AS CREDITS_PER_1K_QUERIES
FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY qh
JOIN (
    SELECT
        WAREHOUSE_NAME,
        SUM(CREDITS_USED)                                  AS TOTAL_CREDITS
    FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY
    WHERE START_TIME >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
    GROUP BY WAREHOUSE_NAME
) wmh ON qh.WAREHOUSE_NAME = wmh.WAREHOUSE_NAME
WHERE qh.START_TIME >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
GROUP BY qh.WAREHOUSE_NAME, wmh.TOTAL_CREDITS
ORDER BY CREDITS_PER_1K_QUERIES DESC;

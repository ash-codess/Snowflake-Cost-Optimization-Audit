/*
================================================================================
  05 — Warehouse Idle Time Analysis
================================================================================
  PURPOSE:  Determine how much time each warehouse spends running idle
            (started but not processing queries) versus actively working.
            Identifies candidates for suspension or downsizing.

  KEY VIEWS: SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_EVENTS_HISTORY
             SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_LOAD_HISTORY

  INSIGHT:  Most COCO_* warehouses spend 90-99% of their uptime idle.
            DEMO_WH is an outlier — started only 5 times in 7 days but
            runs nearly continuously (98.6 hours), suggesting it never
            auto-suspends due to constant query volume.
================================================================================
*/

-- 5A: Time in each state per warehouse (last 7 days)
SELECT
    WAREHOUSE_NAME,
    EVENT_STATE,
    COUNT(*)                                               AS EVENT_COUNT,
    ROUND(SUM(
        TIMESTAMPDIFF('SECOND',
            EVENT_TIMESTAMP,
            NVL(EVENT_TIMESTAMP_NEXT, CURRENT_TIMESTAMP())
        )
    ) / 3600.0, 2)                                        AS HOURS_IN_STATE
FROM (
    SELECT
        WAREHOUSE_NAME,
        EVENT_STATE,
        TIMESTAMP                                          AS EVENT_TIMESTAMP,
        LEAD(TIMESTAMP) OVER (
            PARTITION BY WAREHOUSE_NAME ORDER BY TIMESTAMP
        )                                                  AS EVENT_TIMESTAMP_NEXT
    FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_EVENTS_HISTORY
    WHERE TIMESTAMP >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
)
GROUP BY WAREHOUSE_NAME, EVENT_STATE
ORDER BY WAREHOUSE_NAME, HOURS_IN_STATE DESC;

-- 5B: Utilization ratio (active hours / total uptime hours)
WITH state_hours AS (
    SELECT
        WAREHOUSE_NAME,
        EVENT_STATE,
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
                PARTITION BY WAREHOUSE_NAME ORDER BY TIMESTAMP
            )                                              AS EVENT_TIMESTAMP_NEXT
        FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_EVENTS_HISTORY
        WHERE TIMESTAMP >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
    )
    GROUP BY WAREHOUSE_NAME, EVENT_STATE
)
SELECT
    s.WAREHOUSE_NAME,
    COALESCE(s.HOURS_IN_STATE, 0)                         AS STARTED_HOURS,
    COALESCE(c.HOURS_IN_STATE, 0)                         AS COMPLETED_HOURS,
    ROUND(COALESCE(s.HOURS_IN_STATE, 0)
          / NULLIF(COALESCE(s.HOURS_IN_STATE, 0)
                   + COALESCE(c.HOURS_IN_STATE, 0), 0)
          * 100, 1)                                       AS ACTIVE_PCT
FROM state_hours s
LEFT JOIN state_hours c
  ON s.WAREHOUSE_NAME = c.WAREHOUSE_NAME AND c.EVENT_STATE = 'COMPLETED'
WHERE s.EVENT_STATE = 'STARTED'
ORDER BY ACTIVE_PCT ASC;

-- 5C: Warehouse load history — avg running and queued queries
SELECT
    WAREHOUSE_NAME,
    ROUND(AVG(AVG_RUNNING), 2)                            AS AVG_RUNNING_QUERIES,
    ROUND(AVG(AVG_QUEUED_LOAD), 2)                        AS AVG_QUEUED_QUERIES,
    ROUND(MAX(AVG_RUNNING), 2)                            AS PEAK_RUNNING,
    ROUND(MAX(AVG_QUEUED_LOAD), 2)                        AS PEAK_QUEUED
FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_LOAD_HISTORY
WHERE START_TIME >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
GROUP BY WAREHOUSE_NAME
ORDER BY AVG_RUNNING_QUERIES DESC;

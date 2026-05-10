/*
================================================================================
  02 — Warehouse Metering Breakdown
================================================================================
  PURPOSE:  Detailed per-warehouse credit consumption with daily granularity,
            size information, and compute-vs-cloud-services split.

  KEY VIEWS: SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY

  INSIGHT:  DEMO_WH consumes 60% of all warehouse credits despite being X-Small.
            Cloud services credits (3,692) exceed compute credits (685),
            indicating extreme query volume as the cost driver.
================================================================================
*/

-- 2A: Daily credits per warehouse (last 14 days)
SELECT
    DATE_TRUNC('DAY', START_TIME)::DATE                   AS USAGE_DATE,
    WAREHOUSE_NAME,
    ROUND(SUM(CREDITS_USED), 2)                          AS DAILY_CREDITS,
    ROUND(SUM(CREDITS_USED_COMPUTE), 2)                  AS COMPUTE_CREDITS,
    ROUND(SUM(CREDITS_USED_CLOUD_SERVICES), 2)           AS CLOUD_CREDITS
FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY
WHERE START_TIME >= DATEADD('DAY', -14, CURRENT_TIMESTAMP())
GROUP BY USAGE_DATE, WAREHOUSE_NAME
ORDER BY USAGE_DATE DESC, DAILY_CREDITS DESC;

-- 2B: Warehouse size vs credit consumption (efficiency check)
SELECT
    wmh.WAREHOUSE_NAME,
    w."size"                                              AS WAREHOUSE_SIZE,
    w."auto_suspend"                                      AS AUTO_SUSPEND_SEC,
    w."auto_resume"                                       AS AUTO_RESUME,
    ROUND(SUM(wmh.CREDITS_USED), 2)                      AS TOTAL_CREDITS_30D,
    ROUND(SUM(wmh.CREDITS_USED) / 30, 2)                 AS AVG_DAILY_CREDITS
FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY wmh
JOIN (SELECT "name", "size", "auto_suspend", "auto_resume" FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()))) w
  ON wmh.WAREHOUSE_NAME = w."name"
WHERE wmh.START_TIME >= DATEADD('DAY', -30, CURRENT_TIMESTAMP())
GROUP BY wmh.WAREHOUSE_NAME, w."size", w."auto_suspend", w."auto_resume"
ORDER BY TOTAL_CREDITS_30D DESC;

-- NOTE: Run `SHOW WAREHOUSES` first, then run query 2B immediately after
-- so RESULT_SCAN picks up the SHOW output. Alternatively, use this standalone:

-- 2C: Standalone warehouse config audit
SHOW WAREHOUSES;

SELECT
    "name"                                                AS WAREHOUSE_NAME,
    "size"                                                AS WAREHOUSE_SIZE,
    "type"                                                AS WAREHOUSE_TYPE,
    "min_cluster_count"                                   AS MIN_CLUSTERS,
    "max_cluster_count"                                   AS MAX_CLUSTERS,
    "auto_suspend"                                        AS AUTO_SUSPEND_SEC,
    "auto_resume"                                         AS AUTO_RESUME,
    "state"                                               AS CURRENT_STATE,
    "owner"                                               AS OWNER_ROLE
FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));

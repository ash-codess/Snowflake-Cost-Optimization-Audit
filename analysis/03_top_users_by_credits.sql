/*
================================================================================
  03 — Top Users by Credit Consumption
================================================================================
  PURPOSE:  Identify which users are driving the most cost, what types of
            queries they run, and which warehouses they use.

  KEY VIEWS: SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY

  INSIGHT:  SYSTEM user accounts for 21.5M+ queries on DEMO_WH this month,
            likely from Cortex Code sessions and Streamlit apps running
            background queries automatically.
================================================================================
*/

-- 3A: Top 30 users by query count and cloud services credits (current month)
SELECT
    USER_NAME,
    WAREHOUSE_NAME,
    COUNT(*)                                              AS QUERY_COUNT,
    ROUND(SUM(CREDITS_USED_CLOUD_SERVICES), 4)           AS CLOUD_CREDITS,
    ROUND(SUM(TOTAL_ELAPSED_TIME) / 1000 / 3600, 2)      AS TOTAL_HOURS,
    COUNT(DISTINCT DATE_TRUNC('DAY', START_TIME))         AS ACTIVE_DAYS,
    ROUND(COUNT(*) * 1.0
          / NULLIF(COUNT(DISTINCT DATE_TRUNC('DAY', START_TIME)), 0), 0)
                                                          AS AVG_QUERIES_PER_DAY
FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
WHERE START_TIME >= DATE_TRUNC('MONTH', CURRENT_DATE())
  AND WAREHOUSE_NAME IS NOT NULL
GROUP BY USER_NAME, WAREHOUSE_NAME
ORDER BY CLOUD_CREDITS DESC
LIMIT 30;

-- 3B: User activity breakdown by query type
SELECT
    USER_NAME,
    QUERY_TYPE,
    COUNT(*)                                              AS QUERY_COUNT,
    ROUND(SUM(TOTAL_ELAPSED_TIME) / 1000, 2)             AS TOTAL_ELAPSED_SEC,
    ROUND(AVG(TOTAL_ELAPSED_TIME) / 1000, 2)             AS AVG_ELAPSED_SEC
FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
WHERE START_TIME >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
  AND WAREHOUSE_NAME IS NOT NULL
GROUP BY USER_NAME, QUERY_TYPE
HAVING COUNT(*) > 100
ORDER BY TOTAL_ELAPSED_SEC DESC
LIMIT 30;

-- 3C: Users running the most Streamlit/Cortex workloads
SELECT
    USER_NAME,
    COUNT(*)                                              AS STREAMLIT_EXECUTIONS,
    SUM(CASE WHEN EXECUTION_STATUS = 'FAIL' THEN 1 ELSE 0 END)
                                                          AS FAILED_COUNT,
    ROUND(SUM(TOTAL_ELAPSED_TIME) / 1000 / 3600, 2)      AS TOTAL_HOURS,
    ROUND(AVG(TOTAL_ELAPSED_TIME) / 1000, 2)             AS AVG_ELAPSED_SEC
FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
WHERE START_TIME >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
  AND QUERY_TYPE = 'EXECUTE_STREAMLIT'
GROUP BY USER_NAME
ORDER BY TOTAL_HOURS DESC
LIMIT 20;

/*
================================================================================
  04 — Top 50 Most Expensive Queries
================================================================================
  PURPOSE:  Identify the costliest individual queries by elapsed time and
            bytes scanned, with optimization recommendations.

  KEY VIEWS: SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY

  INSIGHT:  Top 10 most expensive queries are ALL failed Streamlit executions
            that timeout at 30 minutes (~1801 seconds each), wasting warehouse
            credits on operations that produce no results.
================================================================================
*/

-- 4A: Top 50 queries by total elapsed time (last 7 days)
SELECT
    QUERY_ID,
    USER_NAME,
    WAREHOUSE_NAME,
    WAREHOUSE_SIZE,
    QUERY_TYPE,
    EXECUTION_STATUS,
    ROUND(TOTAL_ELAPSED_TIME / 1000, 2)                   AS ELAPSED_SEC,
    ROUND(COMPILATION_TIME / 1000, 2)                     AS COMPILE_SEC,
    ROUND(EXECUTION_TIME / 1000, 2)                       AS EXEC_SEC,
    ROUND(QUEUED_PROVISIONING_TIME / 1000, 2)             AS QUEUE_SEC,
    BYTES_SCANNED,
    ROUND(BYTES_SCANNED / POWER(1024, 3), 2)              AS GB_SCANNED,
    ROWS_PRODUCED,
    PARTITIONS_SCANNED,
    PARTITIONS_TOTAL,
    ROUND(PARTITIONS_SCANNED * 100.0
          / NULLIF(PARTITIONS_TOTAL, 0), 1)               AS PARTITION_SCAN_PCT,
    LEFT(QUERY_TEXT, 300)                                  AS QUERY_PREVIEW
FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
WHERE START_TIME >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
  AND WAREHOUSE_NAME IS NOT NULL
  AND TOTAL_ELAPSED_TIME > 0
ORDER BY TOTAL_ELAPSED_TIME DESC
LIMIT 50;

-- 4B: Top 50 queries by bytes scanned (data-intensive queries)
SELECT
    QUERY_ID,
    USER_NAME,
    WAREHOUSE_NAME,
    QUERY_TYPE,
    ROUND(BYTES_SCANNED / POWER(1024, 3), 2)              AS GB_SCANNED,
    PARTITIONS_SCANNED,
    PARTITIONS_TOTAL,
    ROUND(PARTITIONS_SCANNED * 100.0
          / NULLIF(PARTITIONS_TOTAL, 0), 1)               AS PARTITION_SCAN_PCT,
    ROUND(TOTAL_ELAPSED_TIME / 1000, 2)                   AS ELAPSED_SEC,
    LEFT(QUERY_TEXT, 300)                                  AS QUERY_PREVIEW
FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
WHERE START_TIME >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
  AND BYTES_SCANNED > 0
  AND EXECUTION_STATUS = 'SUCCESS'
ORDER BY BYTES_SCANNED DESC
LIMIT 50;

-- 4C: Failed queries wasting credits (top 20 by elapsed time)
SELECT
    QUERY_ID,
    USER_NAME,
    WAREHOUSE_NAME,
    QUERY_TYPE,
    ERROR_CODE,
    ERROR_MESSAGE,
    ROUND(TOTAL_ELAPSED_TIME / 1000, 2)                   AS ELAPSED_SEC,
    LEFT(QUERY_TEXT, 300)                                  AS QUERY_PREVIEW
FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
WHERE START_TIME >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
  AND EXECUTION_STATUS = 'FAIL'
  AND TOTAL_ELAPSED_TIME > 60000  -- failed queries > 1 minute
ORDER BY TOTAL_ELAPSED_TIME DESC
LIMIT 20;

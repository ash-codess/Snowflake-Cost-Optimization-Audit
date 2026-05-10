/*
================================================================================
  07 — Repeated Queries Not Using Result Cache
================================================================================
  PURPOSE:  Identify identical queries executed multiple times that could
            benefit from result caching. Repeated work = wasted credits.

  KEY VIEWS: SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY

  INSIGHT:  The Cognizant Leaderboard Streamlit app was executed 5,500 times
            in 7 days (avg 624 seconds each), consuming 3.4M seconds total.
            The Idea Jar app: 841 executions. These are massive waste.
================================================================================
*/

-- 7A: Most-repeated query patterns by total elapsed time
SELECT
    QUERY_PARAMETERIZED_HASH,
    COUNT(*)                                               AS EXECUTION_COUNT,
    COUNT(DISTINCT USER_NAME)                              AS DISTINCT_USERS,
    ROUND(SUM(TOTAL_ELAPSED_TIME) / 1000, 2)              AS TOTAL_ELAPSED_SEC,
    ROUND(AVG(TOTAL_ELAPSED_TIME) / 1000, 2)              AS AVG_ELAPSED_SEC,
    ROUND(SUM(BYTES_SCANNED) / POWER(1024, 3), 2)         AS TOTAL_GB_SCANNED,
    LEFT(MIN(QUERY_TEXT), 300)                             AS SAMPLE_QUERY
FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
WHERE START_TIME >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
  AND WAREHOUSE_NAME IS NOT NULL
  AND EXECUTION_STATUS = 'SUCCESS'
GROUP BY QUERY_PARAMETERIZED_HASH
HAVING COUNT(*) > 10
ORDER BY TOTAL_ELAPSED_SEC DESC
LIMIT 30;

-- 7B: Queries that bypassed result cache (re-executed identical SQL)
SELECT
    QUERY_PARAMETERIZED_HASH,
    COUNT(*)                                               AS TOTAL_EXECUTIONS,
    SUM(CASE WHEN BYTES_SCANNED = 0 THEN 1 ELSE 0 END)   AS CACHE_HITS,
    SUM(CASE WHEN BYTES_SCANNED > 0 THEN 1 ELSE 0 END)   AS CACHE_MISSES,
    ROUND(SUM(CASE WHEN BYTES_SCANNED = 0 THEN 1 ELSE 0 END) * 100.0
          / COUNT(*), 1)                                   AS CACHE_HIT_PCT,
    ROUND(SUM(TOTAL_ELAPSED_TIME) / 1000, 2)              AS TOTAL_ELAPSED_SEC,
    LEFT(MIN(QUERY_TEXT), 200)                             AS SAMPLE_QUERY
FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
WHERE START_TIME >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
  AND WAREHOUSE_NAME IS NOT NULL
  AND QUERY_TYPE = 'SELECT'
GROUP BY QUERY_PARAMETERIZED_HASH
HAVING COUNT(*) > 50 AND SUM(CASE WHEN BYTES_SCANNED > 0 THEN 1 ELSE 0 END) > 10
ORDER BY CACHE_MISSES DESC
LIMIT 20;

-- 7C: Streamlit app execution frequency (major cost driver)
SELECT
    LEFT(QUERY_TEXT, 150)                                  AS STREAMLIT_APP,
    COUNT(*)                                               AS EXECUTION_COUNT,
    COUNT(DISTINCT USER_NAME)                              AS UNIQUE_USERS,
    SUM(CASE WHEN EXECUTION_STATUS = 'FAIL' THEN 1 ELSE 0 END)
                                                           AS FAILED_COUNT,
    ROUND(SUM(TOTAL_ELAPSED_TIME) / 1000 / 3600, 2)       AS TOTAL_HOURS,
    ROUND(AVG(TOTAL_ELAPSED_TIME) / 1000, 2)              AS AVG_SEC_PER_EXEC
FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
WHERE START_TIME >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
  AND QUERY_TYPE = 'EXECUTE_STREAMLIT'
GROUP BY STREAMLIT_APP
ORDER BY TOTAL_HOURS DESC
LIMIT 15;

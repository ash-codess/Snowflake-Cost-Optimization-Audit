/*
================================================================================
  06 — Full Table Scan Detection
================================================================================
  PURPOSE:  Find queries scanning >90% of partitions on tables larger than 1GB.
            These are candidates for clustering keys, partition pruning via
            WHERE clauses, or materialized views.

  KEY VIEWS: SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY

  INSIGHT:  Multiple queries on DYNAMIC_TABLE_REFRESH_HISTORY scan 7,000-20,000
            partitions (91-100% scan rate) reading 5-14 GB per query.
            These are account_usage view queries that could benefit from
            tighter date filters or pre-aggregated summary tables.
================================================================================
*/

-- 6A: Full table scans on tables > 1GB (last 7 days)
SELECT
    QUERY_ID,
    USER_NAME,
    WAREHOUSE_NAME,
    PARTITIONS_SCANNED,
    PARTITIONS_TOTAL,
    ROUND(PARTITIONS_SCANNED * 100.0
          / NULLIF(PARTITIONS_TOTAL, 0), 1)               AS SCAN_PCT,
    ROUND(BYTES_SCANNED / POWER(1024, 3), 2)              AS GB_SCANNED,
    ROUND(TOTAL_ELAPSED_TIME / 1000, 2)                   AS ELAPSED_SEC,
    QUERY_TYPE,
    LEFT(QUERY_TEXT, 300)                                  AS QUERY_PREVIEW
FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
WHERE START_TIME >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
  AND PARTITIONS_TOTAL > 0
  AND PARTITIONS_SCANNED / NULLIF(PARTITIONS_TOTAL, 0) > 0.9
  AND BYTES_SCANNED > 1073741824  -- > 1 GB
  AND EXECUTION_STATUS = 'SUCCESS'
ORDER BY BYTES_SCANNED DESC
LIMIT 30;

-- 6B: Tables most frequently full-scanned (aggregated view)
SELECT
    LEFT(QUERY_TEXT, 100)                                  AS QUERY_PATTERN,
    COUNT(*)                                               AS EXECUTION_COUNT,
    ROUND(AVG(BYTES_SCANNED) / POWER(1024, 3), 2)         AS AVG_GB_SCANNED,
    ROUND(SUM(BYTES_SCANNED) / POWER(1024, 4), 2)         AS TOTAL_TB_SCANNED,
    ROUND(AVG(PARTITIONS_SCANNED * 100.0
              / NULLIF(PARTITIONS_TOTAL, 0)), 1)           AS AVG_SCAN_PCT
FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
WHERE START_TIME >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
  AND PARTITIONS_TOTAL > 100
  AND PARTITIONS_SCANNED / NULLIF(PARTITIONS_TOTAL, 0) > 0.9
  AND BYTES_SCANNED > 104857600  -- > 100 MB
  AND EXECUTION_STATUS = 'SUCCESS'
GROUP BY QUERY_PATTERN
HAVING COUNT(*) >= 3
ORDER BY TOTAL_TB_SCANNED DESC
LIMIT 20;

-- 6C: Query acceleration eligible queries (candidates for QAS)
SELECT
    qae.QUERY_ID,
    qh.USER_NAME,
    qh.WAREHOUSE_NAME,
    qae.ELIGIBLE_QUERY_ACCELERATION_TIME                   AS ELIGIBLE_ACCEL_TIME_SEC,
    qae.UPPER_LIMIT_SCALE_FACTOR,
    ROUND(qh.TOTAL_ELAPSED_TIME / 1000, 2)                AS ELAPSED_SEC,
    ROUND(qh.BYTES_SCANNED / POWER(1024, 3), 2)           AS GB_SCANNED,
    LEFT(qh.QUERY_TEXT, 200)                               AS QUERY_PREVIEW
FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_ACCELERATION_ELIGIBLE qae
JOIN SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY qh
  ON qae.QUERY_ID = qh.QUERY_ID
WHERE qae.START_TIME >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
ORDER BY qae.ELIGIBLE_QUERY_ACCELERATION_TIME DESC
LIMIT 20;

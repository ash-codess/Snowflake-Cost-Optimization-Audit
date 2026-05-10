/*
================================================================================
  REMEDIATION 04 — Downsize Over-Provisioned Warehouses
================================================================================
  PURPOSE:  Right-size warehouses based on actual workload requirements.
            Over-provisioned warehouses cost more per-second of uptime.

  ANALYSIS RESULTS:
  - All COCO_* warehouses are Small but have low queue times and low
    concurrent query counts — most could run on X-Small.
  - DEMO_WH and COCO_OPERATIONS_WH are already X-Small.
  - CORTEX_CODE_WH is Small with max 10 clusters — review if multi-cluster
    scaling is actually triggered.

  CAUTION:  Test downsizing during low-traffic periods. Monitor queue time
            after changes. Revert if queries start queuing.
================================================================================
*/

-- Step 1: Review current warehouse utilization to confirm downsizing is safe
-- Run this BEFORE making changes to establish a baseline

SELECT
    WAREHOUSE_NAME,
    ROUND(AVG(AVG_RUNNING), 2)                            AS AVG_RUNNING_QUERIES,
    ROUND(AVG(AVG_QUEUED_LOAD), 2)                        AS AVG_QUEUED_QUERIES,
    ROUND(MAX(AVG_RUNNING), 2)                            AS PEAK_RUNNING,
    ROUND(MAX(AVG_QUEUED_LOAD), 2)                        AS PEAK_QUEUED,
    CASE
        WHEN MAX(AVG_QUEUED_LOAD) < 1 AND AVG(AVG_RUNNING) < 2
        THEN 'SAFE TO DOWNSIZE'
        WHEN MAX(AVG_QUEUED_LOAD) < 2
        THEN 'REVIEW CAREFULLY'
        ELSE 'DO NOT DOWNSIZE'
    END                                                   AS RECOMMENDATION
FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_LOAD_HISTORY
WHERE START_TIME >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
GROUP BY WAREHOUSE_NAME
ORDER BY AVG_RUNNING_QUERIES DESC;

-- Step 2: Downsize COCO_* warehouses from Small to X-Small
-- (Reduces per-second credit rate from 2 credits/hr to 1 credit/hr)

ALTER WAREHOUSE COCO_1  SET WAREHOUSE_SIZE = 'X-SMALL';
ALTER WAREHOUSE COCO_2  SET WAREHOUSE_SIZE = 'X-SMALL';
ALTER WAREHOUSE COCO_3  SET WAREHOUSE_SIZE = 'X-SMALL';
ALTER WAREHOUSE COCO_4  SET WAREHOUSE_SIZE = 'X-SMALL';
ALTER WAREHOUSE COCO_5  SET WAREHOUSE_SIZE = 'X-SMALL';
ALTER WAREHOUSE COCO_6  SET WAREHOUSE_SIZE = 'X-SMALL';
ALTER WAREHOUSE COCO_7  SET WAREHOUSE_SIZE = 'X-SMALL';
ALTER WAREHOUSE COCO_8  SET WAREHOUSE_SIZE = 'X-SMALL';
ALTER WAREHOUSE COCO_9  SET WAREHOUSE_SIZE = 'X-SMALL';
ALTER WAREHOUSE COCO_10 SET WAREHOUSE_SIZE = 'X-SMALL';

-- Step 3: Review CORTEX_CODE_WH multi-cluster settings
-- Currently: Small, min=1, max=10 clusters
-- Reduce max clusters if scaling is rarely triggered

ALTER WAREHOUSE CORTEX_CODE_WH SET MAX_CLUSTER_COUNT = 3;

-- Step 4: Verify changes
SHOW WAREHOUSES;

SELECT
    "name"                                                AS WAREHOUSE_NAME,
    "size"                                                AS NEW_SIZE,
    "min_cluster_count"                                   AS MIN_CLUSTERS,
    "max_cluster_count"                                   AS MAX_CLUSTERS
FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()))
ORDER BY "name";

/*
  EXPECTED SAVINGS:
  - COCO_* warehouses: ~50% reduction in compute credits
    (Small = 2 credits/hr, X-Small = 1 credit/hr)
  - Current COCO_* compute: ~1,369 credits/month
  - Expected after downsize: ~685 credits/month
  - Savings: ~684 credits/month

  MONITORING:
  - Run analysis/05_warehouse_idle_analysis.sql after 48 hours
  - Check for increased queue times
  - If queries are queuing, revert specific warehouses:
    ALTER WAREHOUSE COCO_X SET WAREHOUSE_SIZE = 'SMALL';
*/

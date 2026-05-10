/*
================================================================================
  REMEDIATION 01 — Suspend Non-Essential Warehouses
================================================================================
  PURPOSE:  Immediately suspend warehouses that are running but not actively
            needed. This is the fastest way to stop credit bleed.

  SAFETY:   These commands are safe — warehouses will auto-resume when queries
            arrive (if auto_resume = true, which all warehouses here have).

  IMPACT:   Prevents idle-running warehouses from consuming credits.
================================================================================
*/

-- Step 1: Check current warehouse states before taking action
SHOW WAREHOUSES;

SELECT
    "name"                                                AS WAREHOUSE_NAME,
    "state"                                               AS CURRENT_STATE,
    "size"                                                AS SIZE,
    "auto_suspend"                                        AS AUTO_SUSPEND_SEC,
    "auto_resume"                                         AS AUTO_RESUME
FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()))
WHERE "state" = 'STARTED';

-- Step 2: Suspend all COCO_* warehouses (they are lab/dev warehouses)
-- These will auto-resume when needed since auto_resume = true
ALTER WAREHOUSE COCO_1 SUSPEND;
ALTER WAREHOUSE COCO_2 SUSPEND;
ALTER WAREHOUSE COCO_3 SUSPEND;
ALTER WAREHOUSE COCO_4 SUSPEND;
ALTER WAREHOUSE COCO_5 SUSPEND;
ALTER WAREHOUSE COCO_6 SUSPEND;
ALTER WAREHOUSE COCO_7 SUSPEND;
ALTER WAREHOUSE COCO_8 SUSPEND;
ALTER WAREHOUSE COCO_9 SUSPEND;
ALTER WAREHOUSE COCO_10 SUSPEND;

-- Step 3: Suspend SYSTEM$STREAMLIT_NOTEBOOK_WH if not actively needed
ALTER WAREHOUSE SYSTEM$STREAMLIT_NOTEBOOK_WH SUSPEND;

-- Step 4: Verify all suspensions took effect
SHOW WAREHOUSES;

SELECT
    "name"                                                AS WAREHOUSE_NAME,
    "state"                                               AS NEW_STATE
FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()))
ORDER BY "name";

/*
  NOTE: Do NOT suspend these warehouses as they serve active workloads:
  - DEMO_WH: Primary operational warehouse (but needs investigation — see report)
  - COCO_OPERATIONS_WH: Runs leaderboard and operational Streamlit apps
  - CORTEX_CODE_WH: Shared warehouse for Cortex Code sessions
  
  For DEMO_WH cost reduction, focus on reducing the query volume
  from SYSTEM user rather than suspending the warehouse.
*/

/*
================================================================================
  REMEDIATION 02 — Enforce Auto-Suspend at 60 Seconds
================================================================================
  PURPOSE:  Ensure all warehouses have auto-suspend set to 60 seconds (minimum
            recommended for most workloads). This prevents warehouses from
            running idle and consuming credits.

  STATUS:   AUDIT RESULT — all warehouses already have auto_suspend = 60.
            This script serves as an enforcement mechanism and audit trail.

  WHEN TO USE:
  - After creating new warehouses
  - As a periodic governance check
  - After any warehouse configuration changes
================================================================================
*/

-- Step 1: Audit current auto-suspend settings
SHOW WAREHOUSES;

SELECT
    "name"                                                AS WAREHOUSE_NAME,
    "size"                                                AS SIZE,
    "auto_suspend"                                        AS CURRENT_AUTO_SUSPEND,
    "auto_resume"                                         AS AUTO_RESUME,
    CASE
        WHEN "auto_suspend" > 60  THEN 'NEEDS REDUCTION'
        WHEN "auto_suspend" <= 0  THEN 'DISABLED — FIX IMMEDIATELY'
        ELSE 'OK'
    END                                                   AS STATUS
FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()))
ORDER BY "auto_suspend" DESC;

-- Step 2: Set auto-suspend to 60 seconds for all warehouses
-- (Safe to re-run even if already set — no-op if value matches)
ALTER WAREHOUSE COCO_1             SET AUTO_SUSPEND = 60;
ALTER WAREHOUSE COCO_2             SET AUTO_SUSPEND = 60;
ALTER WAREHOUSE COCO_3             SET AUTO_SUSPEND = 60;
ALTER WAREHOUSE COCO_4             SET AUTO_SUSPEND = 60;
ALTER WAREHOUSE COCO_5             SET AUTO_SUSPEND = 60;
ALTER WAREHOUSE COCO_6             SET AUTO_SUSPEND = 60;
ALTER WAREHOUSE COCO_7             SET AUTO_SUSPEND = 60;
ALTER WAREHOUSE COCO_8             SET AUTO_SUSPEND = 60;
ALTER WAREHOUSE COCO_9             SET AUTO_SUSPEND = 60;
ALTER WAREHOUSE COCO_10            SET AUTO_SUSPEND = 60;
ALTER WAREHOUSE COCO_OPERATIONS_WH SET AUTO_SUSPEND = 60;
ALTER WAREHOUSE CORTEX_CODE_WH     SET AUTO_SUSPEND = 60;
ALTER WAREHOUSE DEMO_WH            SET AUTO_SUSPEND = 60;

-- Step 3: Ensure auto-resume is enabled (so warehouses wake when queried)
ALTER WAREHOUSE COCO_1             SET AUTO_RESUME = TRUE;
ALTER WAREHOUSE COCO_2             SET AUTO_RESUME = TRUE;
ALTER WAREHOUSE COCO_3             SET AUTO_RESUME = TRUE;
ALTER WAREHOUSE COCO_4             SET AUTO_RESUME = TRUE;
ALTER WAREHOUSE COCO_5             SET AUTO_RESUME = TRUE;
ALTER WAREHOUSE COCO_6             SET AUTO_RESUME = TRUE;
ALTER WAREHOUSE COCO_7             SET AUTO_RESUME = TRUE;
ALTER WAREHOUSE COCO_8             SET AUTO_RESUME = TRUE;
ALTER WAREHOUSE COCO_9             SET AUTO_RESUME = TRUE;
ALTER WAREHOUSE COCO_10            SET AUTO_RESUME = TRUE;
ALTER WAREHOUSE COCO_OPERATIONS_WH SET AUTO_RESUME = TRUE;
ALTER WAREHOUSE CORTEX_CODE_WH     SET AUTO_RESUME = TRUE;
ALTER WAREHOUSE DEMO_WH            SET AUTO_RESUME = TRUE;

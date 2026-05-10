/*
================================================================================
  REMEDIATION 05 — Kill Long-Running Queries & Set Timeout Guardrails
================================================================================
  PURPOSE:  Stop queries that have been running for more than 30 minutes
            and configure statement timeouts to prevent future waste.

  CONTEXT:  Top 10 most expensive queries are ALL failed Streamlit apps
            that timeout at 1800 seconds (~30 min), consuming warehouse
            credits the entire time with no useful output.

  REQUIRES: ACCOUNTADMIN or SYSADMIN role
================================================================================
*/

-- Step 1: Find currently running long queries (> 15 minutes)
SELECT
    QUERY_ID,
    USER_NAME,
    WAREHOUSE_NAME,
    EXECUTION_STATUS,
    DATEDIFF('SECOND', START_TIME, CURRENT_TIMESTAMP())   AS RUNNING_SECONDS,
    LEFT(QUERY_TEXT, 200)                                  AS QUERY_PREVIEW
FROM TABLE(INFORMATION_SCHEMA.QUERY_HISTORY(
    RESULT_LIMIT => 100
))
WHERE EXECUTION_STATUS = 'RUNNING'
  AND DATEDIFF('SECOND', START_TIME, CURRENT_TIMESTAMP()) > 900  -- > 15 min
ORDER BY RUNNING_SECONDS DESC;

-- Step 2: Cancel long-running queries
-- Replace QUERY_ID values with actual IDs from Step 1
-- SELECT SYSTEM$CANCEL_QUERY('<query_id_here>');

-- Step 3: Set account-level statement timeout (30 minutes max)
-- This prevents any query from running longer than 30 minutes
ALTER ACCOUNT SET STATEMENT_TIMEOUT_IN_SECONDS = 1800;

-- Step 4: Set tighter timeouts for specific warehouses
-- COCO_OPERATIONS_WH: Streamlit apps should not run > 10 minutes
ALTER WAREHOUSE COCO_OPERATIONS_WH
    SET STATEMENT_TIMEOUT_IN_SECONDS = 600;

-- COCO_* lab warehouses: 15 minute max (generous for dev work)
ALTER WAREHOUSE COCO_1  SET STATEMENT_TIMEOUT_IN_SECONDS = 900;
ALTER WAREHOUSE COCO_2  SET STATEMENT_TIMEOUT_IN_SECONDS = 900;
ALTER WAREHOUSE COCO_3  SET STATEMENT_TIMEOUT_IN_SECONDS = 900;
ALTER WAREHOUSE COCO_4  SET STATEMENT_TIMEOUT_IN_SECONDS = 900;
ALTER WAREHOUSE COCO_5  SET STATEMENT_TIMEOUT_IN_SECONDS = 900;
ALTER WAREHOUSE COCO_6  SET STATEMENT_TIMEOUT_IN_SECONDS = 900;
ALTER WAREHOUSE COCO_7  SET STATEMENT_TIMEOUT_IN_SECONDS = 900;
ALTER WAREHOUSE COCO_8  SET STATEMENT_TIMEOUT_IN_SECONDS = 900;
ALTER WAREHOUSE COCO_9  SET STATEMENT_TIMEOUT_IN_SECONDS = 900;
ALTER WAREHOUSE COCO_10 SET STATEMENT_TIMEOUT_IN_SECONDS = 900;

-- DEMO_WH: 20 minute max
ALTER WAREHOUSE DEMO_WH SET STATEMENT_TIMEOUT_IN_SECONDS = 1200;

-- Step 5: Verify timeout settings
SHOW PARAMETERS LIKE 'STATEMENT_TIMEOUT_IN_SECONDS' IN ACCOUNT;

SHOW WAREHOUSES;

SELECT
    "name"                                                AS WAREHOUSE_NAME,
    "state"                                               AS STATE
FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));

/*
  ADDITIONAL RECOMMENDATION:
  
  The failing Streamlit apps should be investigated and fixed:
  
  1. COCO_OPERATIONS.LEADERBOARD.COGNIZANT_COCO_LEADERBOARD
     - 5,500 executions in 7 days, most timing out
     - Fix the app or disable it until fixed
  
  2. COCO_OPERATIONS.IDEA_JAR.COCO_IDEA_JAR
     - 841 executions, many timing out
     - Same recommendation
  
  3. Various user database Streamlit apps (PII_SCANNER, SYNGEN, etc.)
     - Individual user apps consuming significant resources
     - Consider session timeout limits for Streamlit
*/

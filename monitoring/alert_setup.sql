/*
================================================================================
  MONITORING — Alert Setup & Configuration
================================================================================
  PURPOSE:  Configure Snowflake alerts that fire when spend exceeds thresholds.
            Uses Snowflake's native ALERT objects and email notifications.

  PREREQUISITES:
  - Email notification integration must exist or be created
  - ACCOUNTADMIN role required

  NOTE:  Resource monitors (remediation/03_create_resource_monitors.sql)
         provide automatic email notifications. This script adds supplementary
         SQL-based alerts for more granular monitoring.
================================================================================
*/

-- ============================================================================
-- Step 1: Create a notification integration for email alerts
-- ============================================================================
-- Replace email addresses with your actual recipients

CREATE OR REPLACE NOTIFICATION INTEGRATION cost_alert_email
    TYPE = EMAIL
    ENABLED = TRUE
    ALLOWED_RECIPIENTS = (
        'admin@yourcompany.com'        -- Replace with actual email
    );

-- ============================================================================
-- Step 2: Create a database/schema for monitoring objects
-- ============================================================================

CREATE DATABASE IF NOT EXISTS MONITORING;
CREATE SCHEMA IF NOT EXISTS MONITORING.COST_ALERTS;

USE DATABASE MONITORING;
USE SCHEMA COST_ALERTS;

-- ============================================================================
-- Step 3: Alert — Daily spend exceeds budget threshold
-- ============================================================================

CREATE OR REPLACE ALERT daily_spend_alert
    WAREHOUSE = DEMO_WH
    SCHEDULE = 'USING CRON 0 8 * * * America/Los_Angeles'  -- 8 AM daily
    IF (EXISTS (
        SELECT 1
        FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY
        WHERE DATE_TRUNC('DAY', START_TIME)::DATE = CURRENT_DATE() - 1
        GROUP BY ALL
        HAVING SUM(CREDITS_USED) > 200  -- Daily budget threshold
    ))
    THEN
        CALL SYSTEM$SEND_EMAIL(
            'cost_alert_email',
            'admin@yourcompany.com',
            'Snowflake Alert: Daily Spend Exceeded Budget',
            'Yesterday''s warehouse credit consumption exceeded the 200 credit daily budget. Run monitoring/daily_spend_monitor.sql for details.'
        );

ALTER ALERT daily_spend_alert RESUME;

-- ============================================================================
-- Step 4: Alert — Warehouse running for extended period without queries
-- ============================================================================

CREATE OR REPLACE ALERT idle_warehouse_alert
    WAREHOUSE = DEMO_WH
    SCHEDULE = 'USING CRON 0 */4 * * * America/Los_Angeles'  -- Every 4 hours
    IF (EXISTS (
        SELECT 1
        FROM TABLE(INFORMATION_SCHEMA.WAREHOUSE_METERING_HISTORY(
            DATE_RANGE_START => DATEADD('HOUR', -4, CURRENT_TIMESTAMP())
        ))
        WHERE CREDITS_USED_COMPUTE > 2
        GROUP BY WAREHOUSE_NAME
        HAVING COUNT(*) >= 4  -- Running for all 4 hours
    ))
    THEN
        CALL SYSTEM$SEND_EMAIL(
            'cost_alert_email',
            'admin@yourcompany.com',
            'Snowflake Alert: Warehouse Running Idle',
            'A warehouse has been running continuously for 4+ hours. Check for stuck queries or idle sessions.'
        );

ALTER ALERT idle_warehouse_alert RESUME;

-- ============================================================================
-- Step 5: Alert — Spike in failed queries (indicates app issues)
-- ============================================================================

CREATE OR REPLACE ALERT failed_query_spike_alert
    WAREHOUSE = DEMO_WH
    SCHEDULE = 'USING CRON 0 */2 * * * America/Los_Angeles'  -- Every 2 hours
    IF (EXISTS (
        SELECT 1
        FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
        WHERE START_TIME >= DATEADD('HOUR', -2, CURRENT_TIMESTAMP())
          AND EXECUTION_STATUS = 'FAIL'
          AND TOTAL_ELAPSED_TIME > 300000  -- Failed queries > 5 min
        HAVING COUNT(*) > 10
    ))
    THEN
        CALL SYSTEM$SEND_EMAIL(
            'cost_alert_email',
            'admin@yourcompany.com',
            'Snowflake Alert: Spike in Long-Running Failed Queries',
            'More than 10 queries failed after running 5+ minutes in the last 2 hours. Likely a Streamlit app or stored procedure issue. Investigate immediately.'
        );

ALTER ALERT failed_query_spike_alert RESUME;

-- ============================================================================
-- Verify all alerts
-- ============================================================================
SHOW ALERTS IN SCHEMA MONITORING.COST_ALERTS;

/*
  CUSTOMIZATION NOTES:
  
  1. Replace 'admin@yourcompany.com' with actual recipient emails
  2. Adjust the daily budget threshold (200 credits) to match your budget
  3. Modify CRON schedules to match your timezone
  4. The WAREHOUSE used for alert evaluation consumes minimal credits
     (alert queries are lightweight)
  
  PREREQUISITES:
  - The email notification integration requires ACCOUNTADMIN to create
  - Recipients must be valid Snowflake users or verified email addresses
  - Test with: CALL SYSTEM$SEND_EMAIL('cost_alert_email', 'you@co.com', 'Test', 'Test');
*/

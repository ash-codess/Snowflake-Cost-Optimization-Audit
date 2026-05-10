/*
================================================================================
  REMEDIATION 03 — Create Resource Monitors
================================================================================
  PURPOSE:  Establish spend guardrails using Snowflake resource monitors.
            Currently NO resource monitors exist — this is the single most
            important governance gap to close.

  HOW IT WORKS:
  - Resource monitors track credit consumption
  - They can NOTIFY (email) at thresholds and SUSPEND warehouses at limits
  - Account-level monitors cover all warehouses
  - Per-warehouse monitors provide granular control

  REQUIRES: ACCOUNTADMIN role
================================================================================
*/

-- ============================================================================
-- ACCOUNT-LEVEL RESOURCE MONITOR
-- ============================================================================
-- Sets a monthly budget with progressive alerts

CREATE OR REPLACE RESOURCE MONITOR account_monthly_budget
    WITH CREDIT_QUOTA = 5000           -- Monthly credit budget
         FREQUENCY    = MONTHLY
         START_TIMESTAMP = IMMEDIATELY
    TRIGGERS
        ON 50 PERCENT DO NOTIFY        -- Early warning at 50%
        ON 75 PERCENT DO NOTIFY        -- Escalation at 75%
        ON 90 PERCENT DO NOTIFY        -- Critical at 90%
        ON 100 PERCENT DO SUSPEND      -- Hard stop at 100%
        ON 110 PERCENT DO SUSPEND_IMMEDIATE;  -- Emergency kill

-- Attach to the account
ALTER ACCOUNT SET RESOURCE_MONITOR = account_monthly_budget;

-- ============================================================================
-- DEMO_WH RESOURCE MONITOR (highest spender: ~4,377 credits/month)
-- ============================================================================
CREATE OR REPLACE RESOURCE MONITOR demo_wh_budget
    WITH CREDIT_QUOTA = 2000           -- Aggressive cap for cost control
         FREQUENCY    = MONTHLY
         START_TIMESTAMP = IMMEDIATELY
    TRIGGERS
        ON 50 PERCENT DO NOTIFY
        ON 75 PERCENT DO NOTIFY
        ON 90 PERCENT DO SUSPEND
        ON 100 PERCENT DO SUSPEND_IMMEDIATE;

ALTER WAREHOUSE DEMO_WH SET RESOURCE_MONITOR = demo_wh_budget;

-- ============================================================================
-- COCO_OPERATIONS_WH RESOURCE MONITOR (second highest: ~648 credits/month)
-- ============================================================================
CREATE OR REPLACE RESOURCE MONITOR coco_ops_budget
    WITH CREDIT_QUOTA = 500
         FREQUENCY    = MONTHLY
         START_TIMESTAMP = IMMEDIATELY
    TRIGGERS
        ON 50 PERCENT DO NOTIFY
        ON 80 PERCENT DO NOTIFY
        ON 95 PERCENT DO SUSPEND
        ON 100 PERCENT DO SUSPEND_IMMEDIATE;

ALTER WAREHOUSE COCO_OPERATIONS_WH SET RESOURCE_MONITOR = coco_ops_budget;

-- ============================================================================
-- COCO_* LAB WAREHOUSES — SHARED BUDGET
-- ============================================================================
-- Each COCO warehouse gets an individual monitor with a tight budget

CREATE OR REPLACE RESOURCE MONITOR coco_lab_budget_1
    WITH CREDIT_QUOTA = 200
         FREQUENCY    = MONTHLY
         START_TIMESTAMP = IMMEDIATELY
    TRIGGERS
        ON 75 PERCENT DO NOTIFY
        ON 100 PERCENT DO SUSPEND;

ALTER WAREHOUSE COCO_1  SET RESOURCE_MONITOR = coco_lab_budget_1;

CREATE OR REPLACE RESOURCE MONITOR coco_lab_budget_2
    WITH CREDIT_QUOTA = 200
         FREQUENCY    = MONTHLY
         START_TIMESTAMP = IMMEDIATELY
    TRIGGERS
        ON 75 PERCENT DO NOTIFY
        ON 100 PERCENT DO SUSPEND;

ALTER WAREHOUSE COCO_2  SET RESOURCE_MONITOR = coco_lab_budget_2;

CREATE OR REPLACE RESOURCE MONITOR coco_lab_budget_3
    WITH CREDIT_QUOTA = 200
         FREQUENCY    = MONTHLY
         START_TIMESTAMP = IMMEDIATELY
    TRIGGERS
        ON 75 PERCENT DO NOTIFY
        ON 100 PERCENT DO SUSPEND;

ALTER WAREHOUSE COCO_3  SET RESOURCE_MONITOR = coco_lab_budget_3;

CREATE OR REPLACE RESOURCE MONITOR coco_lab_budget_4
    WITH CREDIT_QUOTA = 200
         FREQUENCY    = MONTHLY
         START_TIMESTAMP = IMMEDIATELY
    TRIGGERS
        ON 75 PERCENT DO NOTIFY
        ON 100 PERCENT DO SUSPEND;

ALTER WAREHOUSE COCO_4  SET RESOURCE_MONITOR = coco_lab_budget_4;

CREATE OR REPLACE RESOURCE MONITOR coco_lab_budget_5
    WITH CREDIT_QUOTA = 200
         FREQUENCY    = MONTHLY
         START_TIMESTAMP = IMMEDIATELY
    TRIGGERS
        ON 75 PERCENT DO NOTIFY
        ON 100 PERCENT DO SUSPEND;

ALTER WAREHOUSE COCO_5  SET RESOURCE_MONITOR = coco_lab_budget_5;

CREATE OR REPLACE RESOURCE MONITOR coco_lab_budget_6
    WITH CREDIT_QUOTA = 200
         FREQUENCY    = MONTHLY
         START_TIMESTAMP = IMMEDIATELY
    TRIGGERS
        ON 75 PERCENT DO NOTIFY
        ON 100 PERCENT DO SUSPEND;

ALTER WAREHOUSE COCO_6  SET RESOURCE_MONITOR = coco_lab_budget_6;

CREATE OR REPLACE RESOURCE MONITOR coco_lab_budget_7
    WITH CREDIT_QUOTA = 200
         FREQUENCY    = MONTHLY
         START_TIMESTAMP = IMMEDIATELY
    TRIGGERS
        ON 75 PERCENT DO NOTIFY
        ON 100 PERCENT DO SUSPEND;

ALTER WAREHOUSE COCO_7  SET RESOURCE_MONITOR = coco_lab_budget_7;

CREATE OR REPLACE RESOURCE MONITOR coco_lab_budget_8
    WITH CREDIT_QUOTA = 200
         FREQUENCY    = MONTHLY
         START_TIMESTAMP = IMMEDIATELY
    TRIGGERS
        ON 75 PERCENT DO NOTIFY
        ON 100 PERCENT DO SUSPEND;

ALTER WAREHOUSE COCO_8  SET RESOURCE_MONITOR = coco_lab_budget_8;

CREATE OR REPLACE RESOURCE MONITOR coco_lab_budget_9
    WITH CREDIT_QUOTA = 200
         FREQUENCY    = MONTHLY
         START_TIMESTAMP = IMMEDIATELY
    TRIGGERS
        ON 75 PERCENT DO NOTIFY
        ON 100 PERCENT DO SUSPEND;

ALTER WAREHOUSE COCO_9  SET RESOURCE_MONITOR = coco_lab_budget_9;

CREATE OR REPLACE RESOURCE MONITOR coco_lab_budget_10
    WITH CREDIT_QUOTA = 200
         FREQUENCY    = MONTHLY
         START_TIMESTAMP = IMMEDIATELY
    TRIGGERS
        ON 75 PERCENT DO NOTIFY
        ON 100 PERCENT DO SUSPEND;

ALTER WAREHOUSE COCO_10 SET RESOURCE_MONITOR = coco_lab_budget_10;

-- ============================================================================
-- VERIFY ALL MONITORS
-- ============================================================================
SHOW RESOURCE MONITORS;

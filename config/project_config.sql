/*
================================================================================
  Snowflake Cost Optimization Audit — Project Configuration
================================================================================
  Account:  MW09187
  Region:   south-1.aws
  Audit Date Range: Last 30 days (configurable below)
  
  HOW TO USE:
  - Set these variables in a Snowflake worksheet session before running scripts
  - Or replace the values inline in each script
================================================================================
*/

-- Set the analysis lookback window (in days)
SET AUDIT_LOOKBACK_DAYS = 30;

-- Set the query analysis window (shorter for performance)
SET QUERY_LOOKBACK_DAYS = 7;

-- Set the daily credit budget threshold for alerts
SET DAILY_CREDIT_BUDGET = 200;

-- Set the monthly credit budget
SET MONTHLY_CREDIT_BUDGET = 5000;

-- Set warehouse auto-suspend target (seconds)
SET TARGET_AUTO_SUSPEND_SECONDS = 60;

-- Set max query execution time before flagging (seconds)
SET MAX_QUERY_RUNTIME_SECONDS = 1800;

-- Role context
USE ROLE ACCOUNTADMIN;

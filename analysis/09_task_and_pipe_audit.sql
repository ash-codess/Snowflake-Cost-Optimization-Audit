/*
================================================================================
  09 — Scheduled Tasks & Pipes Audit
================================================================================
  PURPOSE:  Identify all active tasks and pipes, their schedules, credit
            consumption, and whether they provide business value.

  KEY VIEWS: SNOWFLAKE.ACCOUNT_USAGE.TASK_HISTORY
             SNOWFLAKE.ACCOUNT_USAGE.SERVERLESS_TASK_HISTORY
             SNOWFLAKE.ACCOUNT_USAGE.PIPE_USAGE_HISTORY

  INSIGHT:  Most tasks are Snowflake system tasks (Trust Center, Threat Intel).
            User tasks: TASK_AGENT_SWEEP (5-min interval), TASK_REFRESH_KPIS
            (failing), TASK_PIPELINE_MONITOR. Serverless task spend is
            negligible at ~2 credits/month. Pipes consume <0.01 credits.
================================================================================
*/

-- 9A: Task execution summary (last 7 days) — grouped by task
SELECT
    NAME                                                   AS TASK_NAME,
    DATABASE_NAME,
    SCHEMA_NAME,
    COUNT(*)                                               AS TOTAL_RUNS,
    SUM(CASE WHEN STATE = 'SUCCEEDED' THEN 1 ELSE 0 END)  AS SUCCEEDED,
    SUM(CASE WHEN STATE = 'FAILED' THEN 1 ELSE 0 END)     AS FAILED,
    SUM(CASE WHEN STATE = 'SKIPPED' THEN 1 ELSE 0 END)    AS SKIPPED,
    MIN(SCHEDULED_TIME)                                    AS FIRST_RUN,
    MAX(SCHEDULED_TIME)                                    AS LAST_RUN
FROM SNOWFLAKE.ACCOUNT_USAGE.TASK_HISTORY
WHERE SCHEDULED_TIME >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
GROUP BY NAME, DATABASE_NAME, SCHEMA_NAME
ORDER BY TOTAL_RUNS DESC;

-- 9B: Serverless task credit consumption (last 30 days)
SELECT
    TASK_NAME,
    DATABASE_NAME,
    SCHEMA_NAME,
    ROUND(SUM(CREDITS_USED), 4)                            AS TOTAL_CREDITS,
    COUNT(*)                                               AS RUN_COUNT,
    ROUND(AVG(CREDITS_USED), 6)                            AS AVG_CREDITS_PER_RUN
FROM SNOWFLAKE.ACCOUNT_USAGE.SERVERLESS_TASK_HISTORY
WHERE START_TIME >= DATEADD('DAY', -30, CURRENT_TIMESTAMP())
GROUP BY TASK_NAME, DATABASE_NAME, SCHEMA_NAME
ORDER BY TOTAL_CREDITS DESC;

-- 9C: Pipe usage and credit consumption (last 30 days)
SELECT
    PIPE_NAME,
    ROUND(SUM(CREDITS_USED), 4)                            AS TOTAL_CREDITS,
    SUM(BYTES_INSERTED)                                    AS BYTES_LOADED,
    SUM(FILES_INSERTED)                                    AS FILES_LOADED,
    ROUND(SUM(BYTES_INSERTED) / POWER(1024, 2), 2)        AS MB_LOADED
FROM SNOWFLAKE.ACCOUNT_USAGE.PIPE_USAGE_HISTORY
WHERE START_TIME >= DATEADD('DAY', -30, CURRENT_TIMESTAMP())
GROUP BY PIPE_NAME
ORDER BY TOTAL_CREDITS DESC;

-- 9D: Failing tasks that need attention
SELECT
    NAME                                                   AS TASK_NAME,
    DATABASE_NAME,
    SCHEMA_NAME,
    STATE,
    ERROR_CODE,
    ERROR_MESSAGE,
    SCHEDULED_TIME,
    COMPLETED_TIME
FROM SNOWFLAKE.ACCOUNT_USAGE.TASK_HISTORY
WHERE SCHEDULED_TIME >= DATEADD('DAY', -7, CURRENT_TIMESTAMP())
  AND STATE = 'FAILED'
ORDER BY SCHEDULED_TIME DESC
LIMIT 20;

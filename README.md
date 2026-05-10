# Snowflake Cost Optimization Audit

A comprehensive toolkit for analyzing, optimizing, and monitoring Snowflake credit consumption. Built from a live audit of account **MW09187** where daily spend escalated **14x in 30 days**.

## The Problem

Daily warehouse credits grew from 45/day to 633/day in one month. No resource monitors existed. No alerting was configured. Total 30-day spend exceeded 115,000 credits across all service types.

## What This Project Does

- **Analyzes** credit consumption across warehouses, users, queries, storage, and services
- **Identifies** cost drivers: over-provisioned warehouses, runaway queries, idle resources
- **Remediates** with ready-to-run SQL scripts for immediate cost reduction
- **Monitors** ongoing spend with scheduled queries and alert configurations

## Project Structure

```
├── analysis/                         10 diagnostic SQL scripts
│   ├── 01_credit_consumption_overview.sql
│   ├── 02_warehouse_metering_breakdown.sql
│   ├── 03_top_users_by_credits.sql
│   ├── 04_top_expensive_queries.sql
│   ├── 05_warehouse_idle_analysis.sql
│   ├── 06_full_table_scan_detection.sql
│   ├── 07_repeated_queries_no_cache.sql
│   ├── 08_storage_analysis.sql
│   ├── 09_task_and_pipe_audit.sql
│   └── 10_daily_spend_trend.sql
│
├── remediation/                      5 actionable fix scripts
│   ├── 01_suspend_nonessential_warehouses.sql
│   ├── 02_set_auto_suspend_60s.sql
│   ├── 03_create_resource_monitors.sql
│   ├── 04_downsize_warehouses.sql
│   └── 05_kill_long_running_queries.sql
│
├── monitoring/                       4 ongoing monitoring scripts
│   ├── alert_setup.sql
│   ├── daily_spend_monitor.sql
│   ├── warehouse_utilization_monitor.sql
│   └── query_cost_monitor.sql
│
├── reports/
│   └── cost_optimization_report.md   Executive findings & recommendations
│
├── config/
│   └── project_config.sql            Configurable variables and thresholds
│
├── README.md
├── LICENSE
└── .gitignore
```

## Quick Start

### 1. Deploy Guardrails (do this first)

```sql
-- Create resource monitors with progressive alerts
-- Run: remediation/03_create_resource_monitors.sql

-- Set statement timeouts to prevent runaway queries
-- Run: remediation/05_kill_long_running_queries.sql
```

### 2. Reduce Costs

```sql
-- Suspend idle warehouses
-- Run: remediation/01_suspend_nonessential_warehouses.sql

-- Downsize over-provisioned warehouses
-- Run: remediation/04_downsize_warehouses.sql
```

### 3. Set Up Monitoring

```sql
-- Configure email alerts
-- Run: monitoring/alert_setup.sql

-- Schedule daily spend checks
-- Run: monitoring/daily_spend_monitor.sql
```

### 4. Deep Dive Analysis

Run any script in `analysis/` to investigate specific cost areas. Each script is self-contained with documentation headers explaining purpose, key views used, and interpretation guidance.

## Prerequisites

- **Role**: `ACCOUNTADMIN` (required for resource monitors and account-level settings)
- **Snowflake Views**: Scripts query `SNOWFLAKE.ACCOUNT_USAGE.*` views (up to 45-minute latency)
- **Email Alerts**: Requires a notification integration (see `monitoring/alert_setup.sql`)

## Key Findings from the Audit

| Finding | Impact |
|---|---|
| No resource monitors configured | No spend guardrails whatsoever |
| Cortex Code consumes 90.5% of total credits | 104,511 credits/month — requires org policy |
| DEMO_WH has 21.5M queries from SYSTEM user | 4,377 credits/month — automated query flood |
| Streamlit apps timing out at 30 min each | 5,500+ failed executions/week |
| 10 warehouses sized Small, utilized <10% | Downsizing to X-Small saves ~684 credits/month |
| All auto-suspend already at 60s | Already optimal — no savings here |
| Storage at 0.17 TB | Not a significant cost driver |

## Adapting for Your Account

1. Edit `config/project_config.sql` to set your budget thresholds
2. Replace email addresses in `monitoring/alert_setup.sql`
3. Adjust resource monitor credit quotas in `remediation/03_create_resource_monitors.sql`
4. Modify warehouse names throughout scripts to match your environment

## Snowflake Views Used

| View | Purpose |
|---|---|
| `WAREHOUSE_METERING_HISTORY` | Credit consumption per warehouse |
| `METERING_HISTORY` | All service type credits |
| `QUERY_HISTORY` | Individual query analysis |
| `WAREHOUSE_EVENTS_HISTORY` | Warehouse state transitions |
| `WAREHOUSE_LOAD_HISTORY` | Queue depth and concurrency |
| `TABLE_STORAGE_METRICS` | Per-table storage breakdown |
| `STORAGE_USAGE` | Account-level storage trends |
| `TASK_HISTORY` | Scheduled task monitoring |
| `PIPE_USAGE_HISTORY` | Snowpipe credit tracking |
| `QUERY_ACCELERATION_ELIGIBLE` | QAS candidates |

## License

MIT — See [LICENSE](LICENSE)

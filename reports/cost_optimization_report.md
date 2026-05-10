# Snowflake Cost Optimization Report

**Account:** MW09187 | **Region:** south-1.aws | **Audit Date:** May 10, 2026  
**Period Analyzed:** April 10 – May 10, 2026 (30 days)  
**Prepared for:** Account Administrators

---

## Executive Summary

This account is experiencing **exponential credit growth**. Daily warehouse spend increased from **45 credits/day** (April 10) to **633 credits/day** (May 8) — a **14x increase in 30 days**. Without intervention, projected monthly warehouse spend alone will exceed **15,000 credits**.

However, warehouse compute is only part of the picture. The dominant cost drivers are **Cortex Code** services consuming **104,511 credits** in 30 days — more than **14x** the warehouse costs.

### 30-Day Cost Summary

| Service Type | Credits | % of Total |
|---|---:|---:|
| Cortex Code (Snowsight) | 71,372.97 | 61.8% |
| Cortex Code (CLI) | 33,138.03 | 28.7% |
| Warehouse Metering | 7,328.71 | 6.3% |
| AI Services | 3,263.79 | 2.8% |
| Snowpark Container Services | 861.90 | 0.3% |
| Cortex Agents | 484.46 | <0.1% |
| All Others | ~240 | <0.1% |
| **Total** | **~115,690** | **100%** |

---

## Critical Finding: Cortex Code Dominance

**104,511 credits (90.5%)** of total spend comes from Cortex Code (Snowsight + CLI). This is a **platform usage problem**, not a warehouse optimization problem. Remediation requires:

1. **Review Cortex Code session policies** — limit concurrent sessions per user
2. **Audit who is using Cortex Code** and for what purposes
3. **Set organizational policies** for Cortex Code usage budgets
4. **Consider disabling Cortex Code access** for non-essential users

> These are organizational/governance actions, not SQL scripts.

---

## Warehouse Cost Analysis

### Top Warehouses by Credit Consumption (30 Days)

| Warehouse | Size | Total Credits | Compute | Cloud Services | Cloud Svc % |
|---|---|---:|---:|---:|---:|
| DEMO_WH | X-Small | 4,377.12 | 685.00 | 3,692.13 | 84.4% |
| COCO_OPERATIONS_WH | X-Small | 648.08 | 641.19 | 6.89 | 1.1% |
| COCO_1 | Small | 451.70 | 249.31 | 202.38 | 44.8% |
| COCO_6 | Small | 379.42 | 272.82 | 106.60 | 28.1% |
| COCO_9 | Small | 284.58 | 169.77 | 114.81 | 40.3% |
| COCO_2 | Small | 277.07 | 158.57 | 118.50 | 42.8% |
| COCO_3 | Small | 171.84 | 102.80 | 69.04 | 40.2% |
| COCO_5 | Small | 162.05 | 94.12 | 67.93 | 41.9% |
| COCO_8 | Small | 161.66 | 111.73 | 49.93 | 30.9% |
| COCO_7 | Small | 132.63 | 77.41 | 55.23 | 41.6% |
| COCO_10 | Small | 99.75 | 82.43 | 17.32 | 17.4% |
| COCO_4 | Small | 89.65 | 50.70 | 38.95 | 43.4% |
| CORTEX_CODE_WH | Small | 75.64 | 75.35 | 0.29 | 0.4% |

### Key Observations

1. **DEMO_WH anomaly**: 84% of its credits are cloud services, driven by the `SYSTEM` user executing **21.5 million queries** this month. This indicates automated/background processes (likely Cortex Code sessions) generating enormous query volume.

2. **COCO_* warehouses are over-provisioned**: All are `Small` size but utilization data shows they spend 90-99% of time idle. They should be downsized to `X-Small`.

3. **All warehouses already have 60-second auto-suspend** — this is already optimal.

4. **No resource monitors exist** — there are zero spend guardrails.

---

## Top 10 Most Expensive Queries

All top 10 queries are **failed Streamlit executions** that timeout after 30 minutes:

| Rank | App / Query | User | Warehouse | Elapsed (sec) |
|---|---|---|---|---:|
| 1 | Python Worksheet (time.sleep) | AKRITI_KUMARI3 | DEMO_WH | 1,802 |
| 2 | COGNIZANT_COCO_LEADERBOARD | A_JAHNAVI | COCO_OPS | 1,802 |
| 3 | COGNIZANT_COCO_LEADERBOARD | ANILKUMAR_VENNE | COCO_OPS | 1,801 |
| 4 | COGNIZANT_COCO_LEADERBOARD | IMBESHAT_QUADIR | COCO_OPS | 1,801 |
| 5 | COCO_IDEA_JAR | KURUVA_MANEESHA | COCO_OPS | 1,801 |
| 6 | COGNIZANT_COCO_LEADERBOARD | A_JAHNAVI | COCO_OPS | 1,801 |
| 7 | COCO_IDEA_JAR | KURUVA_MANEESHA | COCO_OPS | 1,801 |
| 8 | COCO_IDEA_JAR | KURUVA_MANEESHA | COCO_OPS | 1,801 |
| 9 | COCO_IDEA_JAR | DRAKSHARAM_SOWMYA | COCO_OPS | 1,801 |
| 10 | COGNIZANT_COCO_LEADERBOARD | SOWMYASREE | COCO_OPS | 1,801 |

The **COGNIZANT_COCO_LEADERBOARD** Streamlit app alone was executed **5,500 times** in 7 days.

---

## Repeated Query Waste

| Query Pattern | Executions (7d) | Total Elapsed (hours) | Users |
|---|---:|---:|---:|
| Leaderboard Streamlit | 5,500 | 954 | 355 |
| Idea Jar Streamlit | 841 | 137 | 155 |
| SHOW TERSE SCHEMAS | 13,659 | 12 | 265 |
| PII Scanner Streamlit | 58 | 9 | 1 |
| SYSTEM$GET_RECENT_NOTIFICATIONS | 339,927 | 8 | 1,603 |
| Cortex COMPLETE calls | 3,756 | 6 | 1 |

---

## Warehouse Idle Analysis (Last 7 Days)

| Warehouse | Active Hours | Idle Hours | Utilization % |
|---|---:|---:|---:|
| COCO_4 | 0.44 | 153.48 | 0.3% |
| SYSTEM$STREAMLIT_NOTEBOOK_WH | 0.52 | 157.70 | 0.3% |
| COCO_3 | 1.85 | 158.65 | 1.2% |
| CORTEX_CODE_WH | 1.58 | 153.37 | 1.0% |
| COCO_5 | 3.34 | 152.76 | 2.1% |
| COCO_10 | 4.05 | 152.85 | 2.6% |
| COCO_8 | 5.77 | 154.35 | 3.6% |
| COCO_7 | 6.39 | 157.49 | 3.9% |
| COCO_2 | 9.41 | 158.56 | 5.6% |
| COCO_9 | 9.39 | 158.08 | 5.6% |
| COCO_1 | 18.48 | 149.52 | 11.0% |
| COCO_6 | 24.05 | 128.75 | 15.7% |
| COCO_OPERATIONS_WH | 64.85 | 101.03 | 39.1% |
| DEMO_WH | 98.63 | — | ~99% |

---

## Storage Analysis

| Metric | Value |
|---|---|
| Active Storage | 0.17 TB |
| Stage Storage | 0.01 TB |
| Failsafe Storage | 0.14 TB |
| **Total** | **0.32 TB** |

Storage is **not a significant cost driver** for this account. Failsafe bytes (0.14 TB) are nearly equal to active bytes — converting appropriate tables to `TRANSIENT` would eliminate failsafe overhead, but the savings would be minimal.

---

## Scheduled Tasks & Pipes

| Category | Credits (30d) | Status |
|---|---:|---|
| Serverless Tasks | 2.08 | Negligible |
| Pipes | <0.01 | Negligible |
| System Tasks (Trust Center) | N/A | Normal operation |
| TASK_REFRESH_KPIS | N/A | **Failing — fix or disable** |
| TASK_AGENT_SWEEP | <0.01 | Runs every 5 min, low impact |

---

## Prioritized Recommendations

### Priority 1: Immediate (execute today)

| # | Action | Script | Estimated Impact |
|---|---|---|---|
| 1 | Create resource monitors (zero exist today) | `remediation/03_create_resource_monitors.sql` | Prevents future overruns |
| 2 | Set statement timeouts to prevent 30-min runaway queries | `remediation/05_kill_long_running_queries.sql` | ~300 credits/month |
| 3 | Suspend non-essential COCO_* warehouses | `remediation/01_suspend_nonessential_warehouses.sql` | Immediate credit stop |

### Priority 2: This week

| # | Action | Script | Estimated Impact |
|---|---|---|---|
| 4 | Downsize COCO_* warehouses from Small to X-Small | `remediation/04_downsize_warehouses.sql` | ~684 credits/month |
| 5 | Fix or disable failing Streamlit apps (Leaderboard, Idea Jar) | Manual investigation | ~500 credits/month |
| 6 | Deploy daily spend monitoring | `monitoring/daily_spend_monitor.sql` | Ongoing visibility |
| 7 | Configure email alerts | `monitoring/alert_setup.sql` | Proactive notification |

### Priority 3: Organizational

| # | Action | Owner | Estimated Impact |
|---|---|---|---|
| 8 | Audit Cortex Code usage across all users | Admin team | ~104,000 credits/month |
| 9 | Set per-user Cortex Code session limits | Admin team | Major reduction |
| 10 | Review DEMO_WH SYSTEM user query volume | Admin team | ~3,000 credits/month |
| 11 | Implement user-level resource monitors | Admin team | Granular control |

### Total Estimated Savings

| Category | Monthly Credits Saved |
|---|---:|
| Warehouse downsizing | ~684 |
| Statement timeouts | ~300 |
| Streamlit app fixes | ~500 |
| Cortex Code governance (estimated) | ~50,000+ |
| **Total (scripts only)** | **~1,484** |
| **Total (with governance)** | **~51,484+** |

---

## No Resource Monitors — Gap Analysis

This is the most critical governance gap. Resource monitors provide:
- Progressive email alerts at 50%, 75%, 90% thresholds
- Automatic warehouse suspension at 100%
- Emergency kill at 110%

**Script:** `remediation/03_create_resource_monitors.sql` creates monitors for the account level and every warehouse.

---

## Daily Spend Trend (April 10 – May 10)

```
Apr 10: ██░░░░░░░░░░░░░░░░░░░░░░░░░░░░  45
Apr 15: ████░░░░░░░░░░░░░░░░░░░░░░░░░░  126
Apr 20: █████░░░░░░░░░░░░░░░░░░░░░░░░░  157
Apr 25: ████░░░░░░░░░░░░░░░░░░░░░░░░░░  114
Apr 30: ██████████░░░░░░░░░░░░░░░░░░░░  310
May 03: ████████████░░░░░░░░░░░░░░░░░░  372
May 05: ██████████████░░░░░░░░░░░░░░░░  430
May 07: ████████████████░░░░░░░░░░░░░░  502
May 08: ████████████████████░░░░░░░░░░  633
May 09: ███████████████████░░░░░░░░░░░  608
May 10: ██████████░░░░░░░░░░░░░░░░░░░░  311 (partial day)
```

---

## How To Use This Project

1. Start with `remediation/03_create_resource_monitors.sql` — deploy spend guardrails
2. Run `remediation/05_kill_long_running_queries.sql` — set timeouts
3. Run `remediation/04_downsize_warehouses.sql` — right-size warehouses
4. Schedule `monitoring/daily_spend_monitor.sql` as a daily task
5. Set up `monitoring/alert_setup.sql` for email notifications
6. Use `analysis/` scripts for deep-dive investigations

---

*Report generated by Snowflake Cost Optimization Audit toolkit.*  
*All SQL scripts are in the project repository and can be run directly in Snowflake.*

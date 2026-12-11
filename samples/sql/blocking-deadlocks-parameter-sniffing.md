# SQL Server concurrency and plan troubleshooting

## Blocking

Find active blockers and waiters (requires server-state visibility):

```sql
SELECT r.session_id,r.blocking_session_id,r.status,r.wait_type,r.wait_time,r.wait_resource,
       DB_NAME(r.database_id) AS DatabaseName,t.text AS SqlText
FROM sys.dm_exec_requests r
OUTER APPLY sys.dm_exec_sql_text(r.sql_handle) t
WHERE r.session_id<>@@SPID AND (r.blocking_session_id<>0 OR r.wait_type IS NOT NULL)
ORDER BY r.wait_time DESC;
```

Check the head blocker, open transaction age, locks, and plan before taking action. Keep transactions short, access objects in a consistent order, index joins and filters, and avoid user interaction inside a transaction. Do not kill sessions without confirming the impact and owner.

## Deadlocks

Review the `system_health` Extended Events session's deadlock graph to identify the statements, resources, and lock order. Reduce transaction scope, acquire resources consistently, and support predicates with appropriate indexes. Applications should retry SQL Server error 1205 with a small bounded backoff when the operation is safe to retry. Do not remove integrity checks or use broad `NOLOCK` hints as a fix.

## Parameter-sensitive plans

Compare actual plans and row estimates for high- and low-selectivity parameter values. Check Query Store plan history and runtime statistics where enabled. Consider query-shape branching, a targeted `OPTION (RECOMPILE)`, or `OPTIMIZE FOR` only after measurement; each changes compile cost or plan reuse. Avoid forcing one plan without validating workload effects.

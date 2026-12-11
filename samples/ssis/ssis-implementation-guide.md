# SSIS employee import workflow

I use SSIS to move and validate data between enterprise systems. This guide outlines a CSV-to-SQL Server staging workflow; it is an implementation reference, not a package run. No DTSX package is included.

## Data flow

CSV Flat File Source → Data Conversion → Derived Column (trim and normalize) → Conditional Split (required fields / valid formats) → Lookup (department key) → staging destination. Route conversion failures and lookup misses to a reject table with source row, execution id, column, and error code. An Execute SQL Task can validate uniqueness and promote a batch transactionally.

## Implementation

1. Load `data/employees.csv` for valid records and `data/employees-invalid.csv` for duplicate, missing department, and invalid type examples.
2. Stage raw values as strings and retain source file and batch identifiers.
3. Convert EmployeeId, HireDate, and AnnualSalary using explicit formats; redirect conversion errors.
4. Trim text, normalize status, validate salary >= 0, and look up the department key.
5. Route invalid rows to `EmployeeLoadReject`; detect duplicates against target keys and within the batch.
6. Promote valid staging rows in a transaction. The SQL example stores batch counts, returns the original counts when an already successful batch is replayed, and allows a failed transaction batch to be retried after review.
7. Configure SSIS Catalog environments and SQL Agent schedules with least-privilege access and externalized connection settings.

## Operations

Test empty files, quoted delimiters, encoding, malformed dates, duplicate IDs, missing departments, database outages, and reruns. Review SSISDB execution messages, reject counts, source-to-target totals, and idempotency. The web page's ETL interaction is a browser simulation; it does not execute SSIS. This workflow has not been run in an SSIS environment.

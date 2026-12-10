# SSIS employee import implementation guide

This guide describes a real SSIS package build in Visual Studio with the SQL Server Integration Services Projects extension. No DTSX is included or claimed as tested.

## Flow

CSV Flat File Source → Data Conversion → Derived Column (trim and normalize) → Conditional Split (required fields / valid formats) → Lookup (department key) → staging destination. Route failures and lookup misses to an error table with source row, package execution id, column and error code. A final Execute SQL Task validates uniqueness and promotes the batch transactionally.

## Data handling

1. Import `data/employees.csv` as valid records and `data/employees-invalid.csv` as a mixture of duplicate, missing department, and invalid type examples.
2. Define staging columns as strings to avoid premature conversion failures. Retain source file and load batch id.
3. Convert EmployeeId, HireDate, and AnnualSalary using explicit formats and redirect conversion errors.
4. Trim text, normalize status, validate salary >= 0, and use a reference lookup for department.
5. Split invalid rows to `EmployeeLoadReject`; match duplicates against target keys and within the batch.
6. Load valid rows into staging. Promote with a transaction, logging counts and status in a package audit table.
7. Configure SSIS Catalog environments and SQL Agent schedules for deployment; use least privilege and externalized connection settings.

## Validation and operations

Test empty files, quoted delimiters, encoding, malformed dates, duplicate ids, missing departments, database outage, and rerun behavior. Review SSISDB execution messages, reject counts, source-to-target reconciliation, and idempotency. The web page's validation button is only a browser simulation; it does not execute SSIS.

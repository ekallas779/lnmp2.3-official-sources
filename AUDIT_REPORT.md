# LNMP v3.2 MySQL 8.4 SQL audit

## Root cause fixed

The LNMP manager matched only `8.0.x`. MySQL 8.4 therefore entered the legacy branch and generated `GRANT ... IDENTIFIED BY`, which is not valid MySQL 8 account-management syntax.

## Corrected behavior

- Detects the running server as MySQL `8.x` by querying `SELECT VERSION()`.
- Creates accounts with `CREATE USER IF NOT EXISTS ... IDENTIFIED BY`.
- Reconciles passwords for pre-existing accounts with `ALTER USER IF EXISTS ... IDENTIFIED BY`.
- Grants privileges in separate `GRANT` statements.
- Changes passwords with `ALTER USER`; it does not update `mysql.user` directly.
- Deletes accounts with `DROP USER IF EXISTS` and databases with `DROP DATABASE IF EXISTS`.
- Protects `information_schema`, `mysql`, `performance_schema`, and `sys` from deletion.
- Limits the shared database/user name to 32 characters and `[A-Za-z0-9_]`.
- Reads passwords without terminal echo or logging them.
- Escapes SQL quotes and fixes backslash semantics with session `NO_BACKSLASH_ESCAPES`.
- Uses a mode-0600 random client option file instead of predictable SQL files or overwriting `~/.my.cnf`.
- Propagates database command failures through the `lnmp` process exit status.
- Removes the database root password from the installation log output.

## Files changed

- `conf/lnmp`
- `conf/lnmpa`
- `conf/lamp`
- `include/main.sh`
- `include/mysql.sh`
- `include/end.sh`
- `include/upgrade_mariadb.sh`
- `tools/reset_mysql_root_password.sh`
- `tools/repair_lnmp_manager.sh`
- `tools/audit_mysql_sql.sh`

## Validation

- All shell and manager files pass `bash -n`.
- The repair tool installs a manager byte-identical to `conf/lnmp` and validates it before replacement.
- Mock MySQL 8.4 behavior tests confirm correct SQL for add, password change, and delete.
- Password test values containing both a single quote and a backslash produce syntactically escaped SQL.
- Existing official-source audit passes.

## Nginx HTTP/2 directive compatibility update

- Nginx 1.25.1 and newer virtual hosts use `listen 443 ssl;` plus `http2 on;`.
- Older Nginx versions continue to receive `listen 443 ssl http2;`.
- `lnmp vhost add`, LNMPA, the manager repair tool, and all bundled examples
  have been updated.
- IPv6 listen-line enablement supports both syntax forms.
- New configurations are syntax-checked before Nginx reload by the normal
  manager workflow; the standalone hotfix additionally performs transactional
  backup and rollback.

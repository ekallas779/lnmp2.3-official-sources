#!/usr/bin/env bash
set -euo pipefail
export PATH=$PATH:/bin:/sbin:/usr/bin:/usr/sbin:/usr/local/bin:/usr/local/sbin

[ "$(id -u)" = "0" ] || { echo "Error: run this script as root." >&2; exit 1; }

if command -v mysql >/dev/null 2>&1 && command -v mysqld >/dev/null 2>&1 && systemctl list-unit-files mysql.service --no-legend 2>/dev/null | grep -q '^mysql\.service'; then
    MYSQL_BIN=$(command -v mysql)
    MYSQLD_SAFE=$(command -v mysqld_safe 2>/dev/null || true)
    DB_SERVICE=mysql.service
elif [ -x /usr/local/mariadb/bin/mysql ] && [ -x /usr/local/mariadb/bin/mysqld_safe ]; then
    MYSQL_BIN=/usr/local/mariadb/bin/mysql
    MYSQLD_SAFE=/usr/local/mariadb/bin/mysqld_safe
    DB_SERVICE=mariadb.service
else
    echo "Supported MySQL/MariaDB installation was not found." >&2
    exit 1
fi

[ -n "${MYSQLD_SAFE}" ] || { echo "mysqld_safe is unavailable. Use the vendor recovery procedure for this MySQL package." >&2; exit 1; }

while :; do
    read -r -s -p "Enter new database root password: " DB_Root_Password; echo
    [ -n "${DB_Root_Password}" ] || { echo "Password cannot be empty."; continue; }
    read -r -s -p "Enter the new password again: " confirm; echo
    [ "${DB_Root_Password}" = "${confirm}" ] && break
    echo "Passwords do not match."
done
sql_password=${DB_Root_Password//\'/\'\'}

systemctl stop "${DB_SERVICE}" 2>/dev/null || true
"${MYSQLD_SAFE}" --skip-grant-tables --skip-networking >/var/log/lnmp-mysql-password-reset.log 2>&1 &
reset_pid=$!
cleanup() {
    kill "${reset_pid}" >/dev/null 2>&1 || true
    pkill -f '[m]ysqld.*--skip-grant-tables' >/dev/null 2>&1 || true
    systemctl start "${DB_SERVICE}" >/dev/null 2>&1 || true
}
trap cleanup EXIT
for _ in $(seq 1 30); do
    "${MYSQL_BIN}" -uroot --protocol=socket -Nse 'SELECT 1' >/dev/null 2>&1 && break
    sleep 1
done
"${MYSQL_BIN}" -uroot --protocol=socket <<EOF
FLUSH PRIVILEGES;
SET SESSION sql_mode = 'NO_BACKSLASH_ESCAPES';
ALTER USER 'root'@'localhost' IDENTIFIED BY '${sql_password}';
EOF
cleanup
trap - EXIT
MYSQL_PWD="${DB_Root_Password}" "${MYSQL_BIN}" -uroot --protocol=socket -Nse 'SELECT VERSION();' >/dev/null
echo "Database root password was reset successfully."

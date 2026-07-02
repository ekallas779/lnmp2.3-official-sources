#!/usr/bin/env bash

MySQL_APT_Fail() { Echo_Red "MySQL APT installation failed: $*"; return 1; }

MySQL_APT_Wait_Ready()
{
    local i
    for i in $(seq 1 60); do
        /usr/bin/mysqladmin --protocol=socket ping >/dev/null 2>&1 && return 0
        sleep 1
    done
    systemctl status mysql --no-pager -l 2>/dev/null || true
    journalctl -u mysql --no-pager -n 100 2>/dev/null || true
    return 1
}

MySQL_APT_Backup_Legacy_Install()
{
    local stamp backup_dir
    stamp=$(date +%Y%m%d%H%M%S)
    backup_dir="/root/lnmp-legacy-mysql-${stamp}"
    systemctl stop mysql.service >/dev/null 2>&1 || true
    if [ -f /etc/systemd/system/mysql.service ] && grep -q '/usr/local/mysql' /etc/systemd/system/mysql.service; then mkdir -p "${backup_dir}"; mv /etc/systemd/system/mysql.service "${backup_dir}/mysql.service"; fi
    if [ -f /etc/init.d/mysql ] && grep -q '/usr/local/mysql' /etc/init.d/mysql; then mkdir -p "${backup_dir}"; mv /etc/init.d/mysql "${backup_dir}/mysql.init"; fi
    if [ -e /etc/my.cnf ] && [ ! -L /etc/my.cnf ]; then mkdir -p "${backup_dir}"; mv /etc/my.cnf "${backup_dir}/my.cnf"; fi
    if [ -d /usr/local/mysql ] && ! dpkg-query -W -f='${Status}' mysql-community-server 2>/dev/null | grep -q 'install ok installed'; then mkdir -p "${backup_dir}"; mv /usr/local/mysql "${backup_dir}/mysql"; fi
    systemctl daemon-reload 2>/dev/null || true
}

MySQL_APT_Create_Compatibility_Links()
{
    local cmd libdir
    rm -rf /usr/local/mysql
    mkdir -p /usr/local/mysql/bin
    for cmd in mysql mysqladmin mysqlcheck mysqldump mysql_config myisamchk mysqld mysqld_safe; do
        command -v "${cmd}" >/dev/null 2>&1 && ln -sfn "$(command -v "${cmd}")" "/usr/local/mysql/bin/${cmd}"
    done
    [ -d /usr/include/mysql ] && ln -sfn /usr/include/mysql /usr/local/mysql/include
    if command -v mysql_config >/dev/null 2>&1; then
        libdir=$(mysql_config --variable=pkglibdir 2>/dev/null || true)
        [ -n "${libdir}" ] && [ -d "${libdir}" ] && ln -sfn "${libdir}" /usr/local/mysql/lib
    fi
    ln -sfn /var/lib/mysql /usr/local/mysql/var
    [ -f /etc/mysql/my.cnf ] && ln -sfn /etc/mysql/my.cnf /etc/my.cnf
}

MySQL_APT_Set_Root_Password()
{
    local sql_password
    sql_password=${DB_Root_Password//\\/\\\\}
    sql_password=${sql_password//\'/\'\'}
    if /usr/bin/mysql --protocol=socket -uroot -Nse 'SELECT 1' >/dev/null 2>&1; then
        /usr/bin/mysql --protocol=socket -uroot <<EOF
ALTER USER 'root'@'localhost' IDENTIFIED BY '${sql_password}';
DELETE FROM mysql.user WHERE User='';
DELETE FROM mysql.user WHERE User='root' AND Host NOT IN ('localhost','127.0.0.1','::1');
DROP DATABASE IF EXISTS test;
FLUSH PRIVILEGES;
EOF
    elif MYSQL_PWD="${DB_Root_Password}" /usr/bin/mysql --protocol=socket -uroot -Nse 'SELECT 1' >/dev/null 2>&1; then
        MYSQL_PWD="${DB_Root_Password}" /usr/bin/mysql --protocol=socket -uroot <<EOF
DELETE FROM mysql.user WHERE User='';
DELETE FROM mysql.user WHERE User='root' AND Host NOT IN ('localhost','127.0.0.1','::1');
DROP DATABASE IF EXISTS test;
FLUSH PRIVILEGES;
EOF
    else
        return 1
    fi
    Make_TempMycnf "${DB_Root_Password}"
    /usr/bin/mysql --defaults-file="${HOME}/.my.cnf" --protocol=socket -Nse 'SELECT VERSION();' >/dev/null 2>&1
}

Install_MySQL_APT()
{
    local apt_config_pkg os_id candidate_policy
    [ "${PM}" = "apt" ] || { MySQL_APT_Fail "only APT-based Debian/Ubuntu systems are supported"; return 1; }
    [ -r /etc/os-release ] || { MySQL_APT_Fail "/etc/os-release is missing"; return 1; }
    . /etc/os-release
    os_id=${ID:-}
    case "${os_id}" in ubuntu|debian) ;; *) MySQL_APT_Fail "detected unsupported distribution ${os_id:-unknown}"; return 1;; esac

    apt_config_pkg="${cur_dir}/src/mysql-apt-config_${Mysql_Apt_Config_Ver}_all.deb"
    if [ ! -s "${apt_config_pkg}" ]; then
        cd "${cur_dir}/src" || return 1
        Download_Files "https://dev.mysql.com/get/mysql-apt-config_${Mysql_Apt_Config_Ver}_all.deb" "mysql-apt-config_${Mysql_Apt_Config_Ver}_all.deb" || return 1
    fi

    Echo_Blue "[+] Installing MySQL 8.4 LTS from the official MySQL APT repository..."
    MySQL_APT_Backup_Legacy_Install || return 1
    DEBIAN_FRONTEND=noninteractive apt-get update || return 1
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends ca-certificates gnupg lsb-release debconf-utils || return 1
    echo 'mysql-apt-config mysql-apt-config/select-server select mysql-8.4-lts' | debconf-set-selections
    echo 'mysql-apt-config mysql-apt-config/select-product select Ok' | debconf-set-selections
    DEBIAN_FRONTEND=noninteractive dpkg -i "${apt_config_pkg}" || { DEBIAN_FRONTEND=noninteractive apt-get -f install -y || return 1; DEBIAN_FRONTEND=noninteractive dpkg -i "${apt_config_pkg}" || return 1; }
    DEBIAN_FRONTEND=noninteractive apt-get update || return 1

    candidate_policy=$(apt-cache policy mysql-community-server 2>/dev/null || true)
    echo "${candidate_policy}" | grep -q 'repo.mysql.com/apt' || { Echo_Red "mysql-community-server is not offered by repo.mysql.com; refusing another source."; echo "${candidate_policy}"; return 1; }
    printf '%s %s %s %s\n' mysql-community-server mysql-community-server/root-pass password "${DB_Root_Password}" | debconf-set-selections
    printf '%s %s %s %s\n' mysql-community-server mysql-community-server/re-root-pass password "${DB_Root_Password}" | debconf-set-selections
    DEBIAN_FRONTEND=noninteractive apt-get install -y mysql-server libmysqlclient-dev || return 1
    dpkg-query -W -f='${Status}\n' mysql-community-server 2>/dev/null | grep -q 'install ok installed' || { MySQL_APT_Fail "mysql-community-server package is not installed"; return 1; }

    systemctl unmask mysql.service >/dev/null 2>&1 || true
    systemctl enable --now mysql.service || return 1
    MySQL_APT_Wait_Ready || { MySQL_APT_Fail "mysql.service did not become ready"; return 1; }
    MySQL_APT_Set_Root_Password || { MySQL_APT_Fail "could not configure and verify the root account"; return 1; }
    MySQL_APT_Create_Compatibility_Links || return 1

    MySQL_Bin="/usr/bin/mysql"; MySQL_Config="/usr/bin/mysql_config"; MySQL_Dir="/usr/local/mysql"; MySQL_Data_Dir="/var/lib/mysql"
    systemctl is-active --quiet mysql.service || return 1
    /usr/bin/mysqladmin --protocol=socket ping >/dev/null 2>&1 || return 1
    Echo_Green "MySQL installed successfully from the official MySQL APT repository: $(/usr/bin/mysql --version)"
}

Install_MySQL_84() { Install_MySQL_APT; }
MySQL_Opt() { return 0; }

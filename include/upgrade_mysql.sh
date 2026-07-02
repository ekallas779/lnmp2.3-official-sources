#!/usr/bin/env bash
Upgrade_MySQL()
{
    [ "${PM}" = "apt" ] || { Echo_Red "MySQL upgrades are supported only through the official MySQL APT repository."; return 1; }
    dpkg-query -W -f='${Status}' mysql-community-server 2>/dev/null | grep -q 'install ok installed' || { Echo_Red "mysql-community-server is not installed by APT."; return 1; }
    apt-cache policy mysql-community-server 2>/dev/null | grep -q 'repo.mysql.com/apt' || { Echo_Red "The configured MySQL source is not repo.mysql.com."; return 1; }
    DEBIAN_FRONTEND=noninteractive apt-get update || return 1
    DEBIAN_FRONTEND=noninteractive apt-get install -y --only-upgrade mysql-server mysql-community-server mysql-community-client libmysqlclient-dev || return 1
    systemctl restart mysql.service || return 1
    MySQL_APT_Wait_Ready || return 1
    Echo_Green "MySQL APT upgrade completed: $(/usr/bin/mysql --version)"
}

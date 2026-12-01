#!/usr/bin/env bash
export PATH=$PATH:/bin:/sbin:/usr/bin:/usr/sbin:/usr/local/bin:/usr/local/sbin:~/bin

# Check if user is root
if [ $(id -u) != "0" ]; then
    echo "Error: You must be root to run this script, please use root to install lnmp"
    exit 1
fi

cur_dir=$(pwd)
Stack=$1
if [ "${Stack}" = "" ]; then
    Stack="lnmp"
else
    Stack=$1
fi

LNMP_Ver='2.2'
. lnmp.conf
. include/main.sh
. include/init.sh
. include/mysql.sh
. include/mariadb.sh
. include/php.sh
. include/nginx.sh
. include/apache.sh
. include/end.sh
. include/only.sh
. include/multiplephp.sh

Get_Dist_Name

if [ "${DISTRO}" = "unknow" ]; then
    Echo_Red "Unable to get Linux distribution name, or do NOT support the current distribution."
    exit 1
fi

if [[ "${Stack}" = "lnmp" || "${Stack}" = "lnmpa" || "${Stack}" = "lamp" ]]; then
    if [ -f /bin/lnmp ]; then
        Echo_Red "You have installed LNMP!"
        echo -e "If you want to reinstall LNMP, please BACKUP your data.\nand run uninstall script: ./uninstall.sh before you install."
        exit 1
    fi
fi

Check_LNMPConf

clear
echo "+------------------------------------------------------------------------+"
echo "|          LNMP V${LNMP_Ver} for ${DISTRO} Linux Server, Written by Licess          |"
echo "+------------------------------------------------------------------------+"
echo "|        A tool to auto-compile & install LNMP/LNMPA/LAMP on Linux       |"
echo "+------------------------------------------------------------------------+"
echo "|           For more information please visit https://lnmp.org           |"
echo "+------------------------------------------------------------------------+"

Init_Install()
{
    Press_Install
    Print_APP_Ver
    Get_Dist_Version
    Print_Sys_Info
    Check_Hosts
    Check_CMPT
    if [ "${CheckMirror}" != "n" ]; then
        Modify_Source
        Check_Mirror
    fi
    Add_Swap
    Set_Timezone
    if [ "$PM" = "yum" ]; then
        CentOS_InstallNTP
        CentOS_RemoveAMP
        CentOS_Dependent
    elif [ "$PM" = "apt" ]; then
        Deb_InstallNTP
        Xen_Hwcap_Setting
        Deb_RemoveAMP
        Deb_Dependent
    fi
    Disable_Selinux
    Check_Download || return 1
    Install_Libiconv
    Install_Freetype
    Install_Icu4c
    if [ "${SelectMalloc}" = "2" ]; then
        Install_Jemalloc
    elif [ "${SelectMalloc}" = "3" ]; then
        Install_TCMalloc
    fi
    if [ "$PM" = "yum" ]; then
        CentOS_Lib_Opt
    elif [ "$PM" = "apt" ]; then
        Deb_Lib_Opt
    fi
    if [ "${DBSelect}" = "11" ]; then
        Install_MySQL_APT || exit 1
    elif [[ "${DBSelect}" =~ ^(1|2|3|4|5)$ ]]; then
        Echo_Red "Legacy MySQL installation methods have been removed."
        exit 1
    elif [ "${DBSelect}" = "6" ]; then
        Install_MariaDB_5 || exit 1
    elif [ "${DBSelect}" = "7" ]; then
        Install_MariaDB_104 || exit 1
    elif [ "${DBSelect}" = "8" ]; then
        Install_MariaDB_105 || exit 1
    elif [ "${DBSelect}" = "9" ]; then
        Install_MariaDB_106 || exit 1
    elif [ "${DBSelect}" = "10" ]; then
        Install_MariaDB_1011 || exit 1
    elif [ "${DBSelect}" = "12" ]; then
        Install_MariaDB_114 || exit 1
    elif [ "${DBSelect}" = "13" ]; then
        Install_MariaDB_118 || exit 1
    fi
    TempMycnf_Clean
    Clean_DB_Src_Dir
    Check_PHP_Option || return 1
}

Install_PHP()
{
    if [ "${PHPSelect}" = "1" ]; then
        Echo_Red "PHP 5.2 is not supported by the official-source build."
        exit 1
    elif [ "${PHPSelect}" = "2" ]; then
        Install_PHP_53
    elif [ "${PHPSelect}" = "3" ]; then
        Install_PHP_54
    elif [ "${PHPSelect}" = "4" ]; then
        Install_PHP_55
    elif [ "${PHPSelect}" = "5" ]; then
        Install_PHP_56
    elif [ "${PHPSelect}" = "6" ]; then
        Install_PHP_7
    elif [ "${PHPSelect}" = "7" ]; then
        Install_PHP_71
    elif [ "${PHPSelect}" = "8" ]; then
        Install_PHP_72
    elif [ "${PHPSelect}" = "9" ]; then
        Install_PHP_73
    elif [ "${PHPSelect}" = "10" ]; then
        Install_PHP_74
    elif [ "${PHPSelect}" = "11" ]; then
        Install_PHP_80
    elif [ "${PHPSelect}" = "12" ]; then
        Install_PHP_81
    elif [ "${PHPSelect}" = "13" ]; then
        Install_PHP_82
    elif [[ "${PHPSelect}" =~ ^1[4-7]$ ]]; then
        Install_PHP_8 || return 1
    fi
    Clean_PHP_Src_Dir
}

LNMP_Stack()
{
    Init_Install || return 1
    Install_PHP || return 1
    LNMP_PHP_Opt
    Install_Nginx || return 1
    Creat_PHP_Tools
    Add_Iptables_Rules
    Add_LNMP_Startup
    Check_LNMP_Install
}

LNMPA_Stack()
{
    Apache_Selection || return 1
    Init_Install || return 1
    if [ "${ApacheSelect}" = "1" ]; then
        Install_Apache_22
    else
        Install_Apache_24
    fi
    Install_PHP || return 1
    Install_Nginx || return 1
    Creat_PHP_Tools
    Add_Iptables_Rules
    Add_LNMPA_Startup
    Check_LNMPA_Install
}

LAMP_Stack()
{
    Apache_Selection || return 1
    Init_Install || return 1
    if [ "${ApacheSelect}" = "1" ]; then
        Install_Apache_22
    else
        Install_Apache_24
    fi
    Install_PHP || return 1
    Creat_PHP_Tools
    Add_Iptables_Rules
    Add_LAMP_Startup
    Check_LAMP_Install
}

case "${Stack}" in
    lnmp)
        Dispaly_Selection
        Run_Logged /root/lnmp-install.log LNMP_Stack || exit $?
        ;;
    lnmpa)
        Dispaly_Selection
        Run_Logged /root/lnmp-install.log LNMPA_Stack || exit $?
        ;;
    lamp)
        Dispaly_Selection
        Run_Logged /root/lnmp-install.log LAMP_Stack || exit $?
        ;;
    nginx)
        Run_Logged /root/nginx-install.log Install_Only_Nginx || exit $?
        ;;
    db)
        Install_Only_Database
        ;;
    mphp)
        Install_Multiplephp
        ;;
    *)
        Echo_Red "Usage: $0 {lnmp|lnmpa|lamp}"
        Echo_Red "Usage: $0 {nginx|db|mphp}"
        ;;
esac

exit

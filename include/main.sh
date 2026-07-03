#!/usr/bin/env bash

DB_Info=('MySQL removed' 'MySQL removed' 'MySQL removed' 'MySQL removed' 'MySQL removed' 'MariaDB 5.5.68' 'MariaDB 10.4.33' 'MariaDB 10.5.24' 'MariaDB 10.6.25' 'MariaDB 10.11.16' 'MySQL 8.4 LTS via official MySQL APT repository' 'MariaDB 11.4.10 LTS' 'MariaDB 11.8.6 LTS')
PHP_Info=('PHP 5.2.17' 'PHP 5.3.29' 'PHP 5.4.45' 'PHP 5.5.38' 'PHP 5.6.40' 'PHP 7.0.33' 'PHP 7.1.33' 'PHP 7.2.34' 'PHP 7.3.33' 'PHP 7.4.33' 'PHP 8.0.30' 'PHP 8.1.34' 'PHP 8.2.30' 'PHP 8.3.30' 'PHP 8.4.20' 'PHP 8.5.5')
Apache_Info=('Apache 2.2.34' 'Apache 2.4.67')

Database_Selection()
{
    if [ -z "${DBSelect:-}" ]; then
        DBSelect="11"
        Echo_Yellow "Select the database to install."
        echo "6: Install ${DB_Info[5]}"
        echo "7: Install ${DB_Info[6]}"
        echo "8: Install ${DB_Info[7]}"
        echo "9: Install ${DB_Info[8]}"
        echo "10: Install ${DB_Info[9]}"
        echo "11: Install ${DB_Info[10]} (Default)"
        echo "12: Install ${DB_Info[11]}"
        echo "13: Install ${DB_Info[12]}"
        echo "0: DO NOT install MySQL/MariaDB"
        read -p "Enter your choice (6, 7, 8, 9, 10, 11, 12, 13 or 0): " DBSelect
    fi

    case "${DBSelect}" in
    11)
        echo "You will install ${DB_Info[10]}."
        MySQL_Install_Method="apt"
        Bin="apt"
        InstallInnodb="y"
        ;;
    6|7|8|9|10|12|13)
        db_index=$((DBSelect - 1))
        echo "You will install ${DB_Info[${db_index}]}"
        if [ -z "${Bin:-}" ]; then
            read -p "Using official generic binaries when available [y/N]: " Bin
        fi
        case "${Bin}" in
            [yY][eE][sS]|[yY]) Bin="y" ;;
            *) Bin="n" ;;
        esac
        if [ "${Bin}" = "y" ] && [ "${DB_ARCH}" != "x86_64" ]; then
            Echo_Yellow "Official MariaDB generic binaries are not consistently available for ${DB_ARCH}; using source compilation."
            Bin="n"
        fi
        ;;
    1|2|3|4|5)
        Echo_Red "Legacy MySQL source and generic-binary installation has been removed. Select 11 to use the official MySQL APT repository."
        exit 1
        ;;
    0)
        echo "Do not install MySQL/MariaDB!"
        ;;
    *)
        DBSelect="11"
        MySQL_Install_Method="apt"
        Bin="apt"
        InstallInnodb="y"
        echo "No valid input; ${DB_Info[10]} will be installed."
        ;;
    esac

    if [[ "${DBSelect}" =~ ^(7|8|9|10|12|13)$ ]] && [ "${Bin}" != "y" ] && [ "$(awk '/MemTotal/ {printf( "%d\n", $2 / 1024 )}' /proc/meminfo)" -le 1024 ]; then
        Echo_Red "Memory less than 1GB; this database version cannot be compiled safely."
        exit 1
    fi

    if [[ "${DBSelect}" =~ ^(6|7|8|9|10|12|13)$ ]]; then
        MySQL_Bin="/usr/local/mariadb/bin/mysql"
        MySQL_Config="/usr/local/mariadb/bin/mysql_config"
        MySQL_Dir="/usr/local/mariadb"
    elif [ "${DBSelect}" = "11" ]; then
        MySQL_Bin="/usr/bin/mysql"
        MySQL_Config="/usr/bin/mysql_config"
        MySQL_Dir="/usr/local/mysql"
        MySQL_Data_Dir="/var/lib/mysql"
    fi

    if [ "${DBSelect}" != "0" ]; then
        while [ -z "${DB_Root_Password:-}" ]; do
            echo "==========================="
            Echo_Yellow "Please set a non-empty database root password."
            read -r -s -p "Please enter: " DB_Root_Password
            echo
            [ -n "${DB_Root_Password}" ] || Echo_Red "The database root password cannot be empty."
        done
        echo "Database root password is configured and will not be printed in the installation log."

        if [ "${DBSelect}" = "11" ]; then
            InstallInnodb="y"
            echo "InnoDB is mandatory for MySQL 8.4 and will remain enabled."
        else
            if [ -z "${InstallInnodb:-}" ]; then
                InstallInnodb="y"
                read -p "Enable InnoDB [Y/n]: " InstallInnodb
            fi
            case "${InstallInnodb}" in
                [nN][oO]|[nN]) InstallInnodb="n" ;;
                *) InstallInnodb="y" ;;
            esac
        fi
    fi
}

PHP_Selection()
{
#which PHP Version do you want to install?
    if [ -z ${PHPSelect} ]; then
        echo "==========================="

        PHPSelect="14"
        Echo_Yellow "You have 16 options for your PHP install."
        echo "1: PHP 5.2 removed (no verified official PHP-FPM patch source)"
        echo "2: Install ${PHP_Info[1]}"
        echo "3: Install ${PHP_Info[2]}"
        echo "4: Install ${PHP_Info[3]}"
        echo "5: Install ${PHP_Info[4]} (Legacy)"
        echo "6: Install ${PHP_Info[5]}"
        echo "7: Install ${PHP_Info[6]}"
        echo "8: Install ${PHP_Info[7]}"
        echo "9: Install ${PHP_Info[8]}"
        echo "10: Install ${PHP_Info[9]}"
        echo "11: Install ${PHP_Info[10]}"
        echo "12: Install ${PHP_Info[11]}"
        echo "13: Install ${PHP_Info[12]}"
        echo "14: Install ${PHP_Info[13]} (Default)"
        echo "15: Install ${PHP_Info[14]}"
        echo "16: Install ${PHP_Info[15]}"
        read -p "Enter your choice (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16): " PHPSelect
    fi

    case "${PHPSelect}" in
    1)
        Echo_Red "PHP 5.2 installation was removed because its required PHP-FPM patch has no verified official source."
        exit 1
        ;;
    2)
        echo "You will install ${PHP_Info[1]}"
        ;;
    3)
        echo "You will Install ${PHP_Info[2]}"
        ;;
    4)
        echo "You will install ${PHP_Info[3]}"
        ;;
    5)
        echo "You will install ${PHP_Info[4]}"
        ;;
    6)
        echo "You will install ${PHP_Info[5]}"
        ;;
    7)
        echo "You will install ${PHP_Info[6]}"
        ;;
    8)
        echo "You will install ${PHP_Info[7]}"
        ;;
    9)
        echo "You will install ${PHP_Info[8]}"
        ;;
    10)
        echo "You will install ${PHP_Info[9]}"
        ;;
    11)
        echo "You will install ${PHP_Info[10]}"
        ;;
    12)
        echo "You will install ${PHP_Info[11]}"
        ;;
    13)
        echo "You will install ${PHP_Info[12]}"
        ;;
    14)
        echo "You will install ${PHP_Info[13]}"
        ;;
    15)
        echo "You will install ${PHP_Info[14]}"
        ;;
    16)
        echo "You will install ${PHP_Info[15]}"
        ;;
    *)
        echo "No input,You will install ${PHP_Info[13]}"
        PHPSelect="14"
    esac
}

MemoryAllocator_Selection()
{
#which Memory Allocator do you want to install?
    if [ -z ${SelectMalloc} ]; then
        echo "==========================="

        SelectMalloc="1"
        Echo_Yellow "You have 3 options for your Memory Allocator install."
        echo "1: Don't install Memory Allocator. (Default)"
        echo "2: Install Jemalloc"
        echo "3: Install TCMalloc"
        read -p "Enter your choice (1, 2 or 3): " SelectMalloc
    fi

    case "${SelectMalloc}" in
    1)
        echo "You will install not install Memory Allocator."
        ;;
    2)
        echo "You will install JeMalloc"
        ;;
    3)
        echo "You will Install TCMalloc"
        ;;
    *)
        echo "No input,You will not install Memory Allocator."
        SelectMalloc="1"
    esac

    if [ "${SelectMalloc}" =  "1" ]; then
        MySQL51MAOpt=''
        MySQLMAOpt=''
        NginxMAOpt=''
    elif [ "${SelectMalloc}" =  "2" ]; then
        MySQL51MAOpt='--with-mysqld-ldflags=-ljemalloc'
        MySQLMAOpt='[mysqld_safe]
malloc-lib=/usr/lib/libjemalloc.so'
        NginxMAOpt="--with-ld-opt='-ljemalloc'"
    elif [ "${SelectMalloc}" =  "3" ]; then
        MySQL51MAOpt='--with-mysqld-ldflags=-ltcmalloc'
        MySQLMAOpt='[mysqld_safe]
malloc-lib=/usr/lib/libtcmalloc.so'
        NginxMAOpt='--with-google_perftools_module'
    fi
}

Dispaly_Selection()
{
    Database_Selection
    PHP_Selection
    MemoryAllocator_Selection
}

Apache_Selection()
{
    echo "==========================="
    #set Server Administrator Email Address
    if [ -z ${ServerAdmin} ]; then
        ServerAdmin=""
        read -p "Please enter Administrator Email Address: " ServerAdmin
    fi
    if [ "${ServerAdmin}" == "" ]; then
        echo "Administrator Email Address will set to webmaster@example.com!"
        ServerAdmin="webmaster@example.com"
    else
        echo "==========================="
        echo Server Administrator Email: "${ServerAdmin}"
        echo "==========================="
    fi
    echo "==========================="

#which Apache Version do you want to install?
    if [ -z ${ApacheSelect} ]; then
        ApacheSelect="1"
        Echo_Yellow "You have 2 options for your Apache install."
        echo "1: Install ${Apache_Info[0]}"
        echo "2: Install ${Apache_Info[1]} (Default)"
        read -p "Enter your choice (1 or 2): " ApacheSelect
    fi

    if [ "${ApacheSelect}" = "1" ]; then
        echo "You will install ${Apache_Info[0]}"
    elif [ "${ApacheSelect}" = "2" ]; then
        echo "You will install ${Apache_Info[1]}"
    else
        echo "No input,You will install ${Apache_Info[1]}"
        ApacheSelect="2"
    fi
    if [[ "${PHPSelect}" = "1" && "${ApacheSelect}" = "2" ]]; then
        Echo_Red "PHP 5.2.17 is not compatible with Apache 2.4.*."
        Echo_Red "Force use Apache 2.2.31"
        ApacheSelect="1"
    fi
}

Kill_PM()
{
    if ps aux | grep -E "yum|dnf" | grep -qv "grep"; then
        kill -9 $(ps -ef|grep -E "yum|dnf"|grep -v grep|awk '{print $2}')
        if [ -s /var/run/yum.pid ]; then
            rm -f /var/run/yum.pid
        fi
    elif ps aux | grep -E "apt-get|dpkg|apt" | grep -qv "grep"; then
        kill -9 $(ps -ef|grep -E "apt-get|apt|dpkg"|grep -v grep|awk '{print $2}')
        if [[ -s /var/lib/dpkg/lock-frontend || -s /var/lib/dpkg/lock ]]; then
            rm -f /var/lib/dpkg/lock-frontend
            rm -f /var/lib/dpkg/lock
            dpkg --configure -a
        fi
    fi
}

Press_Install()
{
    if [ -z ${LNMP_Auto} ]; then
        echo ""
        Echo_Green "Press any key to install...or Press Ctrl+c to cancel"
        OLDCONFIG=`stty -g`
        stty -icanon -echo min 1 time 0
        dd count=1 2>/dev/null
        stty ${OLDCONFIG}
    fi
    . include/version.sh
    Kill_PM
}

Press_Start()
{
    echo ""
    Echo_Green "Press any key to start...or Press Ctrl+c to cancel"
    OLDCONFIG=`stty -g`
    stty -icanon -echo min 1 time 0
    dd count=1 2>/dev/null
    stty ${OLDCONFIG}
}

Install_LSB()
{
    echo "[+] Installing lsb..."
    if [ "$PM" = "yum" ]; then
        yum -y install redhat-lsb
    elif [ "$PM" = "apt" ]; then
        apt-get update
        apt-get --no-install-recommends install -y lsb-release
    fi
}

Get_Dist_Version()
{
    if command -v lsb_release >/dev/null 2>&1; then
        DISTRO_Version=$(lsb_release -sr)
    elif [ -f /etc/lsb-release ]; then
        . /etc/lsb-release
        DISTRO_Version="$DISTRIB_RELEASE"
    elif [ -f /etc/os-release ]; then
        . /etc/os-release
        DISTRO_Version="$VERSION_ID"
    fi
    if [[ "${DISTRO}" = "" || "${DISTRO_Version}" = "" ]]; then
        if command -v python2 >/dev/null 2>&1; then
            DISTRO_Version=$(python2 -c 'import platform; print platform.linux_distribution()[1]')
        elif command -v python3 >/dev/null 2>&1; then
            DISTRO_Version=$(python3 -c 'import platform; print(platform.linux_distribution()[1])')
        else
            Install_LSB
            DISTRO_Version=`lsb_release -rs`
        fi
    fi
    printf -v "${DISTRO}_Version" '%s' "${DISTRO_Version}"
}

Get_Dist_Name()
{
    if grep -Eqi "Alibaba" /etc/issue || grep -Eq "Alibaba Cloud Linux" /etc/*-release; then
        DISTRO='Alibaba'
        PM='yum'
    elif grep -Eqi "Aliyun" /etc/issue || grep -Eq "Aliyun Linux" /etc/*-release; then
        DISTRO='Aliyun'
        PM='yum'
    elif grep -Eqi "Amazon Linux" /etc/issue || grep -Eq "Amazon Linux" /etc/*-release; then
        DISTRO='Amazon'
        PM='yum'
    elif grep -Eqi "Fedora" /etc/issue || grep -Eq "Fedora" /etc/*-release; then
        DISTRO='Fedora'
        PM='yum'
    elif grep -Eqi "Oracle Linux" /etc/issue || grep -Eq "Oracle Linux" /etc/*-release; then
        DISTRO='Oracle'
        PM='yum'
    elif grep -Eqi "rockylinux" /etc/issue || grep -Eq "Rocky Linux" /etc/*-release; then
        DISTRO='Rocky'
        PM='yum'
    elif grep -Eqi "almalinux" /etc/issue || grep -Eq "AlmaLinux" /etc/*-release; then
        DISTRO='Alma'
        PM='yum'
    elif grep -Eqi "openEuler" /etc/issue || grep -Eq "openEuler" /etc/*-release; then
        DISTRO='openEuler'
        PM='yum'
    elif grep -Eqi "Anolis OS" /etc/issue || grep -Eq "Anolis OS" /etc/*-release; then
        DISTRO='Anolis'
        PM='yum'
    elif grep -Eqi "Kylin Linux Advanced Server" /etc/issue || grep -Eq "Kylin Linux Advanced Server" /etc/*-release; then
        DISTRO='Kylin'
        PM='yum'
    elif grep -Eqi "OpenCloudOS" /etc/issue || grep -Eq "OpenCloudOS" /etc/*-release; then
        DISTRO='OpenCloudOS'
        PM='yum'
    elif grep -Eqi "Huawei Cloud EulerOS" /etc/issue || grep -Eq "Huawei Cloud EulerOS" /etc/*-release; then
        DISTRO='HCE'
        PM='yum'
    elif grep -Eqi "CentOS" /etc/issue || grep -Eq "CentOS" /etc/*-release; then
        DISTRO='CentOS'
        PM='yum'
        if grep -Eq "CentOS Stream" /etc/*-release; then
            isCentosStream='y'
        fi
    elif grep -Eqi "Red Hat Enterprise Linux" /etc/issue || grep -Eq "Red Hat Enterprise Linux" /etc/*-release; then
        DISTRO='RHEL'
        PM='yum'
    elif grep -Eqi "Ubuntu" /etc/issue || grep -Eq "Ubuntu" /etc/*-release; then
        DISTRO='Ubuntu'
        PM='apt'
    elif grep -Eqi "Raspbian" /etc/issue || grep -Eq "Raspbian" /etc/*-release; then
        DISTRO='Raspbian'
        PM='apt'
    elif grep -Eqi "Deepin" /etc/issue || grep -Eq "Deepin" /etc/*-release; then
        DISTRO='Deepin'
        PM='apt'
    elif grep -Eqi "Mint" /etc/issue || grep -Eq "Mint" /etc/*-release; then
        DISTRO='Mint'
        PM='apt'
    elif grep -Eqi "Kali" /etc/issue || grep -Eq "Kali" /etc/*-release; then
        DISTRO='Kali'
        PM='apt'
    elif grep -Eqi "Debian" /etc/issue || grep -Eq "Debian" /etc/*-release; then
        DISTRO='Debian'
        PM='apt'
    elif grep -Eqi "UnionTech OS|UOS" /etc/issue || grep -Eq "UnionTech OS|UOS" /etc/*-release; then
        DISTRO='UOS'
        if command -v apt >/dev/null 2>&1; then
            PM='apt'
        elif command -v yum >/dev/null 2>&1; then
            PM='yum'
        fi
    elif grep -Eqi "Kylin Linux Desktop" /etc/issue || grep -Eq "Kylin Linux Desktop" /etc/*-release; then
        DISTRO='Kylin'
        PM='apt'
    else
        DISTRO='unknow'
    fi
    Get_OS_Bit
}

Get_RHEL_Version()
{
    Get_Dist_Name
    if [ "${DISTRO}" = "RHEL" ]; then
        if grep -Eqi "release 5." /etc/redhat-release; then
            echo "Current Version: RHEL Ver 5"
            RHEL_Ver='5'
        elif grep -Eqi "release 6." /etc/redhat-release; then
            echo "Current Version: RHEL Ver 6"
            RHEL_Ver='6'
        elif grep -Eqi "release 7." /etc/redhat-release; then
            echo "Current Version: RHEL Ver 7"
            RHEL_Ver='7'
        elif grep -Eqi "release 8." /etc/redhat-release; then
            echo "Current Version: RHEL Ver 8"
            RHEL_Ver='8'
        elif grep -Eqi "release 9." /etc/redhat-release; then
            echo "Current Version: RHEL Ver 9"
            RHEL_Ver='9'
        elif grep -Eqi "release 10." /etc/redhat-release; then
            echo "Current Version: RHEL Ver 10"
            RHEL_Ver='10'
        fi
        RHEL_Version="$(cat /etc/redhat-release | sed 's/.*release\ //' | sed 's/\ .*//')"
    fi
}

Get_OS_Bit()
{
    if [[ `getconf WORD_BIT` = '32' && `getconf LONG_BIT` = '64' ]] ; then
        Is_64bit='y'
        ARCH='x86_64'
        DB_ARCH='x86_64'
    else
        Is_64bit='n'
        ARCH='i386'
        DB_ARCH='i686'
    fi

    if uname -m | grep -Eqi "arm|aarch64"; then
        Is_ARM='y'
        if uname -m | grep -Eqi "armv7|armv6"; then
            ARCH='armhf'
        elif uname -m | grep -Eqi "aarch64"; then
            ARCH='aarch64'
            DB_ARCH='aarch64'
        else
            ARCH='arm'
        fi
    fi
}

Verify_Download_File()
{
    local FileName=$1
    local Checksum_File="${cur_dir}/src/checksums.sha256"
    local Expected_SHA256=""
    local Actual_SHA256=""

    [ "${Enable_Download_Checksum}" != "y" ] && return 0
    [ ! -s "${Checksum_File}" ] && return 0

    Expected_SHA256=$(awk -v file="${FileName}" '$1 !~ /^#/ && $2 == file {print $1; exit}' "${Checksum_File}")
    [ "${Expected_SHA256}" = "" ] && return 0

    if command -v sha256sum >/dev/null 2>&1; then
        Actual_SHA256=$(sha256sum "${FileName}" | awk '{print $1}')
    elif command -v shasum >/dev/null 2>&1; then
        Actual_SHA256=$(shasum -a 256 "${FileName}" | awk '{print $1}')
    else
        Echo_Red "sha256sum or shasum not found, cannot verify ${FileName}."
        return 1
    fi

    if [ "${Actual_SHA256}" != "${Expected_SHA256}" ]; then
        Echo_Red "SHA256 checksum mismatch for ${FileName}."
        rm -f "${FileName}"
        return 1
    fi
    Echo_Green "${FileName} SHA256 checksum ok."
}

Validate_Official_URL()
{
    local URL="$1"

    case "${URL}" in
        https://*) ;;
        *) Echo_Red "Rejected non-HTTPS download URL: ${URL}"; return 1 ;;
    esac

    # Initial links must be simple, canonical HTTPS paths. Redirect targets are
    # intentionally not revalidated, per the selected trust policy.
    if [[ "${URL}" =~ [[:space:]\\] ]] || [[ "${URL}" == *".."* ]] || \
       [[ "${URL}" == *"%"* ]] || [[ "${URL}" == *"?"* ]] || [[ "${URL}" == *"#"* ]]; then
        Echo_Red "Rejected malformed or non-canonical download URL: ${URL}"
        return 1
    fi

    case "${URL}" in
        https://ftp.gnu.org/gnu/autoconf/*|\
        https://ftp.gnu.org/gnu/libiconv/*|\
        https://download.savannah.gnu.org/releases/freetype/*|\
        https://curl.se/download/*|\
        https://archives.boost.io/release/1.59.0/source/*|\
        https://www.openssl.org/source/*|\
        https://nginx.org/download/*|\
        https://dev.mysql.com/get/mysql-apt-config_*_all.deb|\
        https://archive.mariadb.org/*/source/*|\
        https://archive.mariadb.org/*/bintar-linux-systemd-x86_64/*|\
        https://www.php.net/distributions/*|\
        https://museum.php.net/php5/*|\
        https://files.phpmyadmin.net/phpMyAdmin/*|\
        https://downloads.apache.org/httpd/*|\
        https://archive.apache.org/dist/httpd/*|\
        https://archive.apache.org/dist/apr/*|\
        https://download.pureftpd.org/pub/pure-ftpd/releases/*|\
        https://download.redis.io/releases/*|\
        https://pecl.php.net/get/*|\
        https://imagemagick.org/archive/releases/*|\
        https://downloads.ioncube.com/loader_downloads/*|\
        https://getcomposer.org/installer|\
        https://composer.github.io/installer.sig|\
        https://memcached.org/files/*|\
        https://libzip.org/download/*|\
        https://download.libsodium.org/libsodium/releases/*|\
        https://github.com/acmesh-official/acme.sh/archive/refs/tags/3.1.3.tar.gz|\
        https://github.com/aperezdc/ngx-fancyindex/archive/refs/tags/*|\
        https://github.com/awesomized/libmemcached/archive/refs/tags/1.1.4.tar.gz|\
        https://github.com/denyhosts/denyhosts/archive/refs/tags/v3.1.tar.gz|\
        https://github.com/fail2ban/fail2ban/archive/refs/tags/1.0.3.tar.gz|\
        https://github.com/gperftools/gperftools/releases/download/gperftools-2.9.1/*|\
        https://github.com/jemalloc/jemalloc/releases/download/5.3.0/*|\
        https://github.com/libunwind/libunwind/releases/download/v1.2.1/*|\
        https://github.com/nghttp2/nghttp2/releases/download/*|\
        https://github.com/openresty/lua-nginx-module/archive/refs/tags/*|\
        https://github.com/openresty/lua-resty-core/archive/refs/tags/*|\
        https://github.com/openresty/lua-resty-lrucache/archive/refs/tags/*|\
        https://github.com/openresty/luajit2/archive/refs/tags/*|\
        https://github.com/PCRE2Project/pcre1/releases/download/pcre-8.45/*|\
        https://github.com/unicode-org/icu/releases/download/*|\
        https://github.com/vision5/ngx_devel_kit/archive/refs/tags/*)
            return 0
            ;;
        *)
            Echo_Red "Rejected download URL outside the approved official project paths: ${URL}"
            return 1
            ;;
    esac
}

Download_Files()
{
    local URL=$1
    local FileName=$2
    local TmpFile=""

    [ "${FileName}" = "" ] && FileName="${URL##*/}"
    Validate_Official_URL "${URL}" || return 1

    if [ -s "${FileName}" ]; then
        echo "${FileName} [found]"
        Verify_Download_File "${FileName}"
        return $?
    fi

    echo "Notice: ${FileName} not found; downloading from approved official source..."
    TmpFile="${FileName}.part"
    rm -f "${TmpFile}"

    if command -v curl >/dev/null 2>&1; then
        curl --fail --location --proto '=https' --proto-redir '=https' --tlsv1.2 \
            --retry 3 --retry-delay 2 --connect-timeout 30 --max-time 1800 \
            --output "${TmpFile}" "${URL}"
    elif command -v wget >/dev/null 2>&1; then
        wget --https-only --secure-protocol=TLSv1_2 --tries=3 --timeout=30 \
            --prefer-family=IPv4 "${URL}" -O "${TmpFile}"
    else
        Echo_Red "curl or wget is required to download ${FileName}."
        return 1
    fi

    [ $? -ne 0 ] && { rm -f "${TmpFile}"; return 1; }
    [ ! -s "${TmpFile}" ] && { Echo_Red "Downloaded file is empty: ${FileName}"; rm -f "${TmpFile}"; return 1; }
    mv -f "${TmpFile}" "${FileName}"
    Verify_Download_File "${FileName}"
}


Tar_Cd()
{
    local FileName=$1
    local DirName=$2
    local extension=${FileName##*.}
    cd ${cur_dir}/src
    [[ -d "${DirName}" ]] && rm -rf ${DirName}
    echo "Uncompress ${FileName}..."
    if [ "$extension" == "gz" ] || [ "$extension" == "tgz" ]; then
        tar zxf "${FileName}"
    elif [ "$extension" == "bz2" ]; then
        tar jxf "${FileName}"
    elif [ "$extension" == "xz" ]; then
        tar Jxf "${FileName}"
    fi
    if [ -n "${DirName}" ]; then
        echo "cd ${DirName}..."
        cd ${DirName}
    fi
}

Check_LNMPConf()
{
    if [ ! -s "${cur_dir}/lnmp.conf" ]; then
        Echo_Red "lnmp.conf was not exsit!"
        exit 1
    fi
    if [[ "${MySQL_Data_Dir}" = "" || "${MariaDB_Data_Dir}" = "" || "${Default_Website_Dir}" = "" ]]; then
        Echo_Red "Can't get values from lnmp.conf!"
        exit 1
    fi
    if [[ "${MySQL_Data_Dir}" = "/" || "${MariaDB_Data_Dir}" = "/" || "${Default_Website_Dir}" = "/" ]]; then
        Echo_Red "Can't set MySQL/MariaDB/Website Directory to / !"
        exit 1
    fi
}

Print_APP_Ver()
{
    echo "You will install ${Stack} stack."
    if [ "${Stack}" != "lamp" ]; then
        echo "${Nginx_Ver}"
    fi

    if [ "${DBSelect}" = "11" ]; then
        echo "MySQL 8.4 LTS (official MySQL APT repository)"
    elif [[ "${DBSelect}" =~ ^(6|7|8|9|10|12|13)$ ]]; then
        echo "${Mariadb_Ver}"
    elif [ "${DBSelect}" = "0" ]; then
        echo "Do not install MySQL/MariaDB!"
    fi

    echo "${Php_Ver}"

    if [ "${Stack}" != "lnmp" ]; then
        echo "${Apache_Ver}"
    fi

    if [ "${SelectMalloc}" = "2" ]; then
        echo "${Jemalloc_Ver}"
    elif [ "${SelectMalloc}" = "3" ]; then
        echo "${TCMalloc_Ver}"
    fi
    echo "Enable InnoDB: ${InstallInnodb}"
    echo "Print lnmp.conf infomation..."
    echo "Download policy: official HTTPS sources only"
    echo "Nginx Additional Modules: ${Nginx_Modules_Options}"
    echo "PHP Additional Modules: ${PHP_Modules_Options}"
    if [ "${Enable_PHP_Fileinfo}" = "y" ]; then
        echo "enable PHP fileinfo."
    fi
    if [ "${Enable_Nginx_Lua}" = "y" ]; then
        echo "enable Nginx Lua."
    fi
    if [ "${DBSelect}" = "11" ]; then
        echo "Database Directory: /var/lib/mysql"
    elif [[ "${DBSelect}" =~ ^(6|7|8|9|10|12|13)$ ]]; then
        echo "Database Directory: ${MariaDB_Data_Dir}"
    elif [ "${DBSelect}" = "0" ]; then
        echo "Do not install MySQL/MariaDB!"
    fi
    echo "Default Website Directory: ${Default_Website_Dir}"
}

Print_Sys_Info()
{
    echo "LNMP Version: ${LNMP_Ver}"
    eval echo "${DISTRO} \${${DISTRO}_Version}"
    cat /etc/issue
    cat /etc/*-release
    uname -a
    MemTotal=$(awk '/MemTotal/ {printf( "%d\n", $2 / 1024 )}' /proc/meminfo)
    echo "Memory is: ${MemTotal} MB "
    df -h
    Check_Openssl
    Check_WSL
    Check_Docker
    if [ "${CheckMirror}" != "n" ]; then
        Get_Country
        echo "Server Location: ${country}"
    fi
}

StartUp()
{
    init_name=$1
    echo "Add ${init_name} service at system startup..."
    [[ "${isWSL}" = "" ]] && Check_WSL
    [[ "${isDocker}" = "" ]] && Check_Docker
    if [ "${isWSL}" = "n" ] && [ "${isDocker}" = "n" ] && command -v systemctl >/dev/null 2>&1 && [[ -s /etc/systemd/system/${init_name}.service || -s /lib/systemd/system/${init_name}.service || -s /usr/lib/systemd/system/${init_name}.service ]]; then
        systemctl daemon-reload
        systemctl enable ${init_name}.service
    else
        if [ "$PM" = "yum" ]; then
            chkconfig --add ${init_name}
            chkconfig ${init_name} on
        elif [ "$PM" = "apt" ]; then
            update-rc.d -f ${init_name} defaults
        fi
    fi
}

Remove_StartUp()
{
    init_name=$1
    echo "Removing ${init_name} service at system startup..."
    [[ "${isWSL}" = "" ]] && Check_WSL
    [[ "${isDocker}" = "" ]] && Check_Docker
    if [ "${isWSL}" = "n" ] && [ "${isDocker}" = "n" ] && command -v systemctl >/dev/null 2>&1 && [[ -s /etc/systemd/system/${init_name}.service || -s /lib/systemd/system/${init_name}.service || -s /usr/lib/systemd/system/${init_name}.service ]]; then
        systemctl disable ${init_name}.service
    else
        if [ "$PM" = "yum" ]; then
            chkconfig ${init_name} off
            chkconfig --del ${init_name}
        elif [ "$PM" = "apt" ]; then
            update-rc.d -f ${init_name} remove
        fi
    fi
}

Get_Country()
{
    country="UNKNOWN"
}

Check_Mirror()
{
    echo "Official-source mode enabled; no third-party mirror selection is performed."
}

Check_CMPT()
{
    if [ "${DBSelect}" = "11" ] && [ "${PM}" != "apt" ]; then
        Echo_Red "MySQL installation is supported only through the official MySQL APT repository on Debian or Ubuntu."
        exit 1
    fi
    if [[ "${PHPSelect}" =~ ^(10|1[1-6])$ ]]; then
        if echo "${Ubuntu_Version}" | grep -Eqi "^1[0-7]\." || echo "${Debian_Version}" | grep -Eqi "^[4-8]" || echo "${Raspbian_Version}" | grep -Eqi "^[4-8]" || echo "${CentOS_Version}" | grep -Eqi "^[4-6]"  || echo "${RHEL_Version}" | grep -Eqi "^[4-6]" || echo "${Fedora_Version}" | grep -Eqi "^2[0-3]"; then
            Echo_Red "PHP 7.4 and PHP 8.* please use latest linux distributions!"
            exit 1
        fi
    fi
    if [[ "${PHPSelect}" = "1" ]]; then
        if echo "${Ubuntu_Version}" | grep -Eqi "^19|2[0-7]\." || echo "${Debian_Version}" | grep -Eqi "^1[0-9]" || echo "${Raspbian_Version}" | grep -Eqi "^1[0-9]" || echo "${Deepin_Version}" | grep -Eqi "^2[0-9]" || echo "${UOS_Version}" | grep -Eqi "^2[0-9]" || echo "${Fedora_Version}" | grep -Eqi "^29|3[0-9]"; then
            Echo_Red "PHP 5.2 is not supported on very new linux versions such as Ubuntu 19+, Debian 10, Deepin 20+, Fedora 29+ etc."
            exit 1
        fi
    fi
}

Color_Text()
{
  echo -e " \e[0;$2m$1\e[0m"
}

Echo_Red()
{
  echo $(Color_Text "$1" "31")
}

Echo_Green()
{
  echo $(Color_Text "$1" "32")
}

Echo_Yellow()
{
  echo $(Color_Text "$1" "33")
}

Echo_Blue()
{
  echo $(Color_Text "$1" "34")
}

Get_PHP_Ext_Dir()
{
    Cur_PHP_Version="`/usr/local/php/bin/php-config --version`"
    zend_ext_dir="`/usr/local/php/bin/php-config --extension-dir`/"
}

Check_Stack()
{
    if [[ -s /usr/local/php/sbin/php-fpm && -s /usr/local/php/etc/php-fpm.conf && -s /etc/init.d/php-fpm && -s /usr/local/nginx/sbin/nginx ]]; then
        Get_Stack="lnmp"
    elif [[ -s /usr/local/nginx/sbin/nginx && -s /usr/local/apache/bin/httpd && -s /usr/local/apache/conf/httpd.conf && -s /etc/init.d/httpd && ! -s /usr/local/php/sbin/php-fpm ]]; then
        Get_Stack="lnmpa"
    elif [[ -s /usr/local/apache/bin/httpd && -s /usr/local/apache/conf/httpd.conf && -s /etc/init.d/httpd && ! -s /usr/local/php/sbin/php-fpm ]]; then
        Get_Stack="lamp"
    else
        Get_Stack="unknow"
    fi
}

DB_Defaults_File=""

Check_DB()
{
    if [[ -s /usr/local/mariadb/bin/mysql && -s /usr/local/mariadb/bin/mysqld_safe && -s /etc/my.cnf ]]; then
        MySQL_Bin="/usr/local/mariadb/bin/mysql"
        MySQL_Config="/usr/local/mariadb/bin/mysql_config"
        MySQL_Dir="/usr/local/mariadb"
        Is_MySQL="n"
        DB_Name="mariadb"
    elif command -v mysql >/dev/null 2>&1 && command -v mysqld >/dev/null 2>&1 && [ -d /etc/mysql ]; then
        MySQL_Bin="$(command -v mysql)"
        MySQL_Config="$(command -v mysql_config 2>/dev/null || true)"
        MySQL_Dir="/usr/local/mysql"
        Is_MySQL="y"
        DB_Name="mysql"
    else
        Is_MySQL="None"
        DB_Name="None"
    fi
}

Do_Query()
{
    Check_DB
    [ -n "${DB_Defaults_File:-}" ] && [ -r "${DB_Defaults_File}" ] || return 1
    printf '%s\n' "$1" | "${MySQL_Bin}" --defaults-extra-file="${DB_Defaults_File}" --protocol=socket --batch
}

Make_TempMycnf()
{
    local option_password
    TempMycnf_Clean
    DB_Defaults_File=$(mktemp "${TMPDIR:-/tmp}/lnmp-mysql-client.XXXXXX") || return 1
    chmod 600 "${DB_Defaults_File}" || return 1
    option_password=${1//\\/\\\\}
    option_password=${option_password//\"/\\\"}
    printf '[client]\nuser=root\npassword="%s"\nprotocol=socket\n' "${option_password}" > "${DB_Defaults_File}"
}

Verify_DB_Password()
{
    Check_DB
    status=1
    while [ $status -eq 1 ]; do
        read -r -s -p "Enter current root password of Database (Password will not shown): " DB_Root_Password
        echo
        Make_TempMycnf "${DB_Root_Password}" || return 1
        Do_Query "SELECT 1;" >/dev/null 2>&1
        status=$?
    done
    echo "OK, MySQL root password correct."
}

TempMycnf_Clean()
{
    if [ -n "${DB_Defaults_File:-}" ] && [ -e "${DB_Defaults_File}" ]; then
        rm -f -- "${DB_Defaults_File}"
    fi
    DB_Defaults_File=""
}

StartOrStop()
{
    local action=$1
    local service=$2
    [[ "${isWSL}" = "" ]] && Check_WSL
    [[ "${isDocker}" = "" ]] && Check_Docker
    if [ "${isWSL}" = "n" ] && [ "${isDocker}" = "n" ] && command -v systemctl >/dev/null 2>&1 && \
       { [ -s "/etc/systemd/system/${service}.service" ] || [ -s "/usr/lib/systemd/system/${service}.service" ] || [ -s "/lib/systemd/system/${service}.service" ]; }; then
        systemctl "${action}" "${service}.service"
    elif [ -x "/etc/init.d/${service}" ]; then
        "/etc/init.d/${service}" "${action}"
    else
        Echo_Red "Unable to locate service ${service}."
        return 1
    fi
}

Run_Logged()
{
    local log_file=$1
    shift
    set -o pipefail
    "$@" 2>&1 | tee "${log_file}"
    local command_status=${PIPESTATUS[0]}
    set +o pipefail
    return "${command_status}"
}

Install_LNMP_Manager()
{
    local source_file=$1
    local target_file=/bin/lnmp
    local temp_file="${target_file}.new.$$"

    if [ ! -f "${source_file}" ]; then
        Echo_Red "LNMP manager source file not found: ${source_file}"
        return 1
    fi

    rm -f "${temp_file}"
    if ! install -m 0755 "${source_file}" "${temp_file}"; then
        Echo_Red "Unable to stage the LNMP manager script."
        rm -f "${temp_file}"
        return 1
    fi

    if ! bash -n "${temp_file}"; then
        Echo_Red "Refusing to install an invalid LNMP manager script."
        rm -f "${temp_file}"
        return 1
    fi

    if ! mv -f "${temp_file}" "${target_file}"; then
        Echo_Red "Unable to install the LNMP manager script."
        rm -f "${temp_file}"
        return 1
    fi

    return 0
}

Check_WSL() {
    if [[ "$(< /proc/sys/kernel/osrelease)" == *[Mm]icrosoft* ]]; then
        echo "running on WSL"
        isWSL="y"
    else
        isWSL="n"
    fi
}

Check_Docker() {
    if [ -f /.dockerenv ]; then
        echo "running on Docker"
        isDocker="y"
    elif [ -f /proc/1/cgroup ] && grep -q docker /proc/1/cgroup; then
        echo "running on Docker"
        isDocker="y"
    elif [ -f /proc/self/cgroup ] && grep -q docker /proc/self/cgroup; then
        echo "running on Docker"
        isDocker="y"
    else
        isDocker="n"
    fi
}

Check_Openssl()
{
    if ! command -v openssl >/dev/null 2>&1; then
        Echo_Blue "[+] Installing openssl..."
        if [ "${PM}" = "yum" ]; then
            yum install -y openssl
        elif [ "${PM}" = "apt" ]; then
            apt-get update -y
            [[ $? -ne 0 ]] && apt-get update --allow-releaseinfo-change -y
            apt-get install -y openssl
        fi
    fi
    openssl version
    if openssl version | grep -Eqi "OpenSSL 3.*"; then
        isOpenSSL3='y'
    fi
}

#!/usr/bin/env bash

Upgrade_Nginx()
(
    local prefix=/usr/local/nginx
    local binary="$prefix/sbin/nginx"
    local backup="$binary.${Upgrade_Date}"
    local new_binary
    local default_version="${Nginx_Ver#nginx-}"
    local config="$prefix/conf/nginx.conf"

    if [[ ! -x "$binary" || ! -s "$config" ]]; then
        Echo_Red "LNMP Nginx was not found in $prefix."
        return 1
    fi

    if [ -s /usr/local/include/jemalloc/jemalloc.h ] && "$binary" -V 2>&1 | grep -Eqi 'ljemalloc'; then
        NginxMAOpt="--with-ld-opt=-ljemalloc"
    elif [ -s /usr/local/include/gperftools/tcmalloc.h ] && grep -qi google_perftools_profiles "$config"; then
        NginxMAOpt='--with-google_perftools_module'
    else
        NginxMAOpt=""
    fi

    "$binary" -v
    read -r -p "Nginx version to install [$default_version]: " Nginx_Version || return 1
    Nginx_Version="${Nginx_Version:-$default_version}"
    if [[ ! "$Nginx_Version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        Echo_Red "Enter a version in X.Y.Z format."
        return 1
    fi

    echo "Nginx will be upgraded to ${Nginx_Version}."
    Press_Start

    cd "${cur_dir}/src" || return 1
    Download_Files https://nginx.org/download/nginx-${Nginx_Version}.tar.gz "nginx-${Nginx_Version}.tar.gz" || return 1
    Prepare_Nginx_Build || return 1
    make -j "$(getconf _NPROCESSORS_ONLN)" || make || return 1

    new_binary=$(mktemp "$binary.new.XXXXXX") || return 1
    trap 'rm -f -- "$new_binary"' EXIT
    install -m 0755 objs/nginx "$new_binary" || return 1
    "$new_binary" -t -c "$config" || return 1
    if [ -e "$backup" ]; then
        Echo_Red "Nginx backup already exists at $backup."
        return 1
    fi
    cp -p -- "$binary" "$backup" || return 1
    mv -f -- "$new_binary" "$binary" || return 1

    # LNMP's systemd unit tracks the master PID. Restart through the service
    # manager so it picks up the new binary and tracks the new master.
    if ! StartOrStop restart nginx; then
        Echo_Red "Nginx restart failed. Restoring $backup."
        cp -p -- "$backup" "$new_binary" && mv -f -- "$new_binary" "$binary" &&
            StartOrStop restart nginx || Echo_Red "Nginx rollback needs attention. Backup: $backup"
        return 1
    fi

    "$binary" -v
    Echo_Green "Nginx upgrade completed. Previous binary: $backup"
)

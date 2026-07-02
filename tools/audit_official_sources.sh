#!/usr/bin/env bash

set -u

ROOT_DIR=$(cd "$(dirname "$0")/.." && pwd)
cd "${ROOT_DIR}" || exit 1

FAILED=0
CHECKED_SHELL=0
DOWNLOAD_CALLS=0

fail()
{
    printf 'FAIL: %s\n' "$1" >&2
    FAILED=1
}

pass()
{
    printf 'PASS: %s\n' "$1"
}

# Load the same URL validator used by the installer.
# main.sh defines functions and data only; sourcing it performs no downloads.
. "${ROOT_DIR}/include/main.sh"

mapfile -d '' AUDIT_FILES < <(
    find . -type f \
        ! -path './tools/audit_official_sources.sh' \
        ! -path './AUDIT_REPORT.md' \
        ! -path './OFFICIAL_SOURCES.md' \
        -print0
)

FORBIDDEN_PATTERN='soft[.]lnmp[.]com|soft[0-9]*[.]vpser[.]net|php[.]vpszt[.]com|ip[.]vpszt[.]com|ip[.]vpser[.]net|downloads[.]sourceforge[.]net|sourceforge[.]net|launchpad[.]net|mirrors[.]aliyun[.]com|mirrors[.]ustc[.]edu[.]cn|bbs[.]vpser[.]net|www[.]vpser[.]net|blog[.]licess[.]com|www[.]xxx[.]com|pool[.]ntp[.]org'
if printf '%s\0' "${AUDIT_FILES[@]}" | xargs -0 grep -nEI "${FORBIDDEN_PATTERN}"; then
    fail 'forbidden mirror, legacy archive, promotional, or fixed external service domain remains'
else
    pass 'no forbidden mirror, SourceForge, Launchpad, promotional, or fixed external service domain remains'
fi

if printf '%s\0' "${AUDIT_FILES[@]}" | xargs -0 grep -nE 'Download_Files[[:space:]]+http://'; then
    fail 'a Download_Files call still uses plaintext HTTP'
else
    pass 'all Download_Files calls use HTTPS'
fi

if printf '%s\0' "${AUDIT_FILES[@]}" | xargs -0 grep -nE '(wget[^#]*(--no-check-certificate)|curl[^#]*(--insecure|[[:space:]]-k([[:space:]]|$)))'; then
    fail 'TLS certificate verification bypass found'
else
    pass 'no TLS certificate verification bypass'
fi

if printf '%s\0' "${AUDIT_FILES[@]}" | xargs -0 grep -nE '(^|[[:space:]])pip[23]?[[:space:]]+install([[:space:]]|$)'; then
    fail 'direct pip package download remains'
else
    pass 'no direct pip package download remains'
fi

if grep -RInE 'Download_Mirror|Download_Insecure' \
    --exclude='audit_official_sources.sh' \
    --exclude='AUDIT_REPORT.md' \
    --exclude='OFFICIAL_SOURCES.md' .; then
    fail 'legacy mirror or insecure-download switch remains'
else
    pass 'legacy mirror and insecure-download switches removed'
fi

while IFS= read -r entry; do
    file=${entry%%:*}
    rest=${entry#*:}
    line_no=${rest%%:*}
    text=${rest#*:}
    template=$(printf '%s\n' "${text}" | sed -nE 's/.*Download_Files[[:space:]]+(https:\/\/[^[:space:]]+).*/\1/p')
    # Replace shell parameter expansions with a harmless token. The runtime
    # validator intentionally checks official host and project path, not version.
    test_url=$(printf '%s\n' "${template}" | sed -E 's/\$\{[^}]+\}/x/g')
    DOWNLOAD_CALLS=$((DOWNLOAD_CALLS + 1))
    if ! Validate_Official_URL "${test_url}" >/dev/null 2>&1; then
        printf '%s:%s: unapproved initial URL template: %s\n' "${file}" "${line_no}" "${template}" >&2
        FAILED=1
    fi
done < <(grep -RInE 'Download_Files[[:space:]]+https://' \
    --include='*.sh' --include='lnmp' --include='lamp' --include='lnmpa' . \
    | grep -vE '^[^:]+:[0-9]+:[[:space:]]*#')

if [ "${DOWNLOAD_CALLS}" -gt 0 ] && [ "${FAILED}" -eq 0 ]; then
    pass "${DOWNLOAD_CALLS} Download_Files calls match approved official host and project-path rules"
elif [ "${DOWNLOAD_CALLS}" -eq 0 ]; then
    fail 'no Download_Files calls found; audit scope may be broken'
fi

DIRECT_TRANSFER_LINES=$(grep -RInE 'curl .*-[oO][[:space:]]+[^[:space:]]+[[:space:]]+https?://' \
    --include='*.sh' --include='lnmp' --include='lamp' --include='lnmpa' . \
    | grep -v '/include/main[.]sh:' || true)
if [ -n "${DIRECT_TRANSFER_LINES}" ]; then
    BAD_DIRECT=$(printf '%s\n' "${DIRECT_TRANSFER_LINES}" \
        | grep -vE 'curl --fail --location --proto "=https" --proto-redir "=https" --tlsv1[.]2 .*https://github[.]com/acmesh-official/acme[.]sh/archive/refs/tags/3[.]1[.]3[.]tar[.]gz' || true)
    if [ -n "${BAD_DIRECT}" ]; then
        printf '%s\n' "${BAD_DIRECT}" >&2
        fail 'unapproved direct curl archive transfer found'
    else
        pass 'direct acme.sh transfers use the approved official repository path'
    fi
fi

if printf '%s\0' "${AUDIT_FILES[@]}" | xargs -0 grep -nE -- '--with-mcrypt|--with-mhash|Install_Libmcrypt|Install_Mcrypt|Install_Mhash|LibMcrypt_Ver|Mcypt_Ver|Mhash_Ver'; then
    fail 'removed mcrypt/mhash build feature still has executable references'
else
    pass 'SourceForge-only mcrypt/mhash build feature is fully removed'
fi

MYSQL_CODE_FILES=(install.sh upgrade.sh lnmp.conf include/main.sh include/init.sh include/mysql.sh include/only.sh include/end.sh include/upgrade_mysql.sh include/version.sh conf/lnmp conf/lamp conf/lnmpa)
if grep -nEI 'cdn[.]mysql[.]com|downloads[.]mysql[.]com|archives[.]mysql[.]com|mysql-[0-9.]+-linux-glibc|mysql-[0-9.]+[.]tar[.](gz|xz)' "${MYSQL_CODE_FILES[@]}"; then
    fail 'legacy MySQL source or generic-binary download path remains'
else
    pass 'legacy MySQL source and generic-binary download paths are absent'
fi

if grep -nE 'Install_MySQL_(51|55|56|57|80)|mysql_install_db|mysqld[[:space:]]+--initialize|cmake .*MYSQL|make install' include/mysql.sh; then
    fail 'legacy MySQL build or manual initialization logic remains'
else
    pass 'MySQL installer contains no source build, generic binary, or manual initialization path'
fi

if grep -q 'https://dev.mysql.com/get/mysql-apt-config_.*_all.deb' include/mysql.sh &&    grep -q "mysql-apt-config/select-server select mysql-8.4-lts" include/mysql.sh &&    grep -q "repo.mysql.com/apt" include/mysql.sh &&    grep -q 'apt-get install -y mysql-server libmysqlclient-dev' include/mysql.sh; then
    pass 'MySQL installation is pinned to the official MySQL 8.4 APT repository workflow'
else
    fail 'official MySQL APT repository workflow is incomplete'
fi

if grep -q 'systemctl enable --now mysql.service' include/mysql.sh &&    grep -q 'mysqladmin --protocol=socket ping' include/mysql.sh &&    grep -q "SELECT VERSION();" include/mysql.sh &&    grep -q 'mysql-community-server package is not installed' include/mysql.sh; then
    pass 'MySQL package, systemd, socket, and authenticated-query health checks are present'
else
    fail 'MySQL post-install health checks are incomplete'
fi

if grep -q 'Run_Logged /root/lnmp-install.log LNMP_Stack || exit' install.sh &&    grep -q 'Install_MySQL_APT || exit 1' install.sh; then
    pass 'MySQL failure propagates to the top-level installer and stops the stack installation'
else
    fail 'MySQL failure is still masked by the installation log pipeline'
fi

while IFS= read -r -d '' script; do
    CHECKED_SHELL=$((CHECKED_SHELL + 1))
    if ! bash -n "${script}"; then
        fail "shell syntax error in ${script}"
    fi
done < <(find . -type f \( -name '*.sh' -o -path './conf/lnmp' -o -path './conf/lamp' -o -path './conf/lnmpa' \) -print0)

if [ "${FAILED}" -eq 0 ]; then
    pass "bash syntax check completed for ${CHECKED_SHELL} shell files"
    printf '\nOFFICIAL-SOURCE AUDIT: PASS\n'
else
    printf '\nOFFICIAL-SOURCE AUDIT: FAIL\n' >&2
fi

exit "${FAILED}"

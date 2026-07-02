# Official-source download policy

This build accepts only approved initial HTTPS download links. Initial URLs are checked against vendor domains and project-specific paths in `include/main.sh`. Redirect targets are restricted to HTTPS but are not revalidated, matching the selected trust policy. Existing optional checksum behavior is unchanged.

## MySQL

MySQL is the exception to the archive-based component workflow: it is not downloaded as a source archive or generic binary.

- Repository setup package: `https://dev.mysql.com/get/mysql-apt-config_0.8.39-1_all.deb`
- Repository series: `mysql-8.4-lts`
- Required package origin: `repo.mysql.com/apt`
- Installation command uses the official `mysql-server` APT metapackage.

The installer refuses to use Ubuntu's MySQL package or another repository as a substitute when the official `mysql-community-server` package is not available from `repo.mysql.com/apt`.

## Other retained source classes

- Project or vendor download domains for NGINX, PHP, OpenSSL, MariaDB, Apache, Redis, phpMyAdmin, ionCube, Composer, memcached, libzip, libsodium and PECL.
- Explicit official GitHub organizations and repositories; no generic GitHub wildcard is accepted.
- GNU and Savannah archives for the exact retained projects.
- Packages installed through the target system's configured APT repositories, which are accepted under the selected policy.

## Removed automated features

- LNMP/VPSER private download mirrors and regional third-party archive mirrors.
- SourceForge and Launchpad archive downloads.
- MySQL source builds and generic binary packages.
- PHP 5.2 and its unavailable PHP-FPM patch path.
- Zend Optimizer, Zend Guard Loader, SourceGuardian, eAccelerator and XCache automatic installers.
- Third-party probe packages and direct pip2 fallback downloads.

Run `bash tools/audit_official_sources.sh` after local changes.

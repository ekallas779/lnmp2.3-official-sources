# MySQL 8.4 LTS APT-only installation

This build installs MySQL only through Oracle's official MySQL APT Repository on Debian or Ubuntu.

## Installation path

1. Download the official repository setup package from:
   `https://dev.mysql.com/get/mysql-apt-config_0.8.39-1_all.deb`
2. Configure the `mysql-8.4-lts` series with `mysql-apt-config`.
3. Run `apt-get update`.
4. Refuse installation unless `mysql-community-server` is offered by `repo.mysql.com/apt`.
5. Install the official `mysql-server` APT metapackage and `libmysqlclient-dev`.
6. Preseed the requested root password without printing it to the installation log.
7. Enable and start `mysql.service` through systemd.
8. Verify package status, service status, socket readiness, and an authenticated `SELECT VERSION()` query.

## Removed MySQL paths

The installer no longer supports MySQL source compilation or generic tarball installation. The removed paths include MySQL 5.1, 5.5, 5.6, 5.7, 8.0, and the previous MySQL 8.4 generic binary path.

No MySQL tar archive is downloaded, no `cmake` or `make install` step is used for MySQL, and the installer does not run `mysqld --initialize` itself. Package installation and initial data-directory setup are delegated to the official APT packages.

## Filesystem layout

- Client programs: `/usr/bin`
- Server program: `/usr/sbin/mysqld`
- Configuration: `/etc/mysql`
- Data directory: `/var/lib/mysql`
- Service: `mysql.service`

For compatibility with existing LNMP helper scripts, `/usr/local/mysql` is recreated as a symlink-based compatibility tree. It is not a separately installed MySQL copy.

## Failure behavior

Any failure in repository configuration, package installation, package-origin validation, service startup, socket readiness, password configuration, or authenticated SQL verification terminates the stack installation with a nonzero status. The installer no longer continues to PHP/Nginx after a MySQL failure and no longer reports success based only on the existence of binary files.

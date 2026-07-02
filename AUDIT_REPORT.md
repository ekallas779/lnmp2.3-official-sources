# LNMP 2.3 MySQL APT-only 修复审计报告 v3

审计日期：2026-07-02

## 修复目标

针对 Ubuntu 24.04 上 MySQL 8.4 通用二进制因缺少旧 ABI 库而无法启动的问题，本版本彻底删除 MySQL 源码编译和通用二进制安装链路。MySQL 仅允许通过 Oracle 官方 MySQL APT Repository 安装。

MariaDB 仍作为独立数据库选项保留，不属于本次 MySQL APT-only 限制。

## MySQL 安装链路

- 官方仓库配置包：`https://dev.mysql.com/get/mysql-apt-config_0.8.39-1_all.deb`
- 固定系列：`mysql-8.4-lts`
- 强制仓库来源：`repo.mysql.com/apt`
- 安装入口：官方 `mysql-server` APT 元包
- 开发库：`libmysqlclient-dev`
- 服务：`mysql.service`
- 数据目录：`/var/lib/mysql`
- 配置目录：`/etc/mysql`

安装程序在执行安装前检查 `mysql-community-server` 是否由 `repo.mysql.com/apt` 提供。安装后检查 `mysql-community-server` 的 dpkg 状态、systemd 服务状态、Unix socket 响应以及带认证的 `SELECT VERSION()` 查询。

## 已删除的 MySQL 路径

- MySQL 5.1、5.5、5.6、5.7 源码或二进制安装。
- MySQL 8.0 通用二进制安装。
- MySQL 8.4 `linux-glibc2.17` 通用二进制安装。
- MySQL tar.gz、tar.xz 下载地址及归档回退。
- MySQL `cmake`、`make install`、`mysql_install_db` 和手动 `mysqld --initialize` 安装流程。
- 自建 `/etc/init.d/mysql` 和自建 systemd unit 的安装流程。

## 错误处理修复

- APT 仓库配置失败立即停止。
- 官方仓库候选包验证失败立即停止。
- root 密码通过 debconf 非交互预配置，且不写入安装日志。
- `apt-get install` 失败立即停止。
- `mysql.service` 启动失败立即停止。
- socket 未就绪立即停止并输出 systemd/journal 信息。
- root 密码配置或认证查询失败立即停止。
- 顶层安装日志管道保留真实退出码，MySQL 失败后不再继续安装 PHP/Nginx。
- 最终成功判断不再只检查文件是否存在。

## 兼容处理

官方 APT 包按 Debian/Ubuntu 标准目录安装。为兼容 LNMP 现有 PHP 构建和管理脚本，安装完成后创建 `/usr/local/mysql` 兼容链接树，但其中不包含另一份 MySQL 安装。

管理脚本优先使用 `mysql.service`，并保留 MariaDB 与旧 SysV 环境的兼容回退。

## 自动审计结果

执行：

```bash
bash tools/audit_official_sources.sh
```

结果：

```text
PASS: no forbidden mirror, SourceForge, Launchpad, promotional, or fixed external service domain remains
PASS: all Download_Files calls use HTTPS
PASS: no TLS certificate verification bypass
PASS: no direct pip package download remains
PASS: legacy mirror and insecure-download switches removed
PASS: 119 Download_Files calls match approved official host and project-path rules
PASS: direct acme.sh transfers use the approved official repository path
PASS: SourceForge-only mcrypt/mhash build feature is fully removed
PASS: legacy MySQL source and generic-binary download paths are absent
PASS: MySQL installer contains no source build, generic binary, or manual initialization path
PASS: MySQL installation is pinned to the official MySQL 8.4 APT repository workflow
PASS: MySQL package, systemd, socket, and authenticated-query health checks are present
PASS: MySQL failure propagates to the top-level installer and stops the stack installation
PASS: bash syntax check completed for 53 shell files

OFFICIAL-SOURCE AUDIT: PASS
```

## 验证范围

已完成静态代码审计、下载 URL 策略检查、MySQL 安装路径检查、失败状态传播检查以及所有 Shell 文件语法检查。当前执行环境未以 root 身份配置 Oracle APT 仓库并完成真实 MySQL 安装，因此仍应先在一次性 Ubuntu 24.04 或 Debian 测试机上执行端到端安装。

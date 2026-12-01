# lnmp2.3-official-sources
原版mysql安装有问题，修改后仅支持apt安装

## PHP 和 Nginx

- 新装 LNMP 默认使用 PHP 8.6.0（选项 17）和 Nginx 1.31.10 主线版。
- PHP 选项 13–16 分别对应 8.2.36、8.3.37、8.4.28、8.5.13。
- Nginx 源码来自 nginx.org，默认搭配 OpenSSL 3.5.9 LTS 和 PCRE2 10.49。

在安装包目录以 root 运行。升级前将原安装包的自定义编译选项带入新版 `lnmp.conf`。

| 操作 | 命令 | 版本 |
| --- | --- | --- |
| 升级 LNMP 主 PHP | `bash upgrade.sh php` | 回车选择 8.6.0 |
| 升级 Nginx | `bash upgrade.sh nginx` | 回车选择主线版 1.31.10，稳定分支输入 `1.30.8` |
| 并行安装 PHP 8.6 | `bash install.sh mphp` | 选择 17，在目标站点引用 `enable-php8.6.conf` |
| 更新并行安装的 PHP | `bash upgrade.sh mphp` | 选择已安装的分支并输入补丁版本 |

升级到 PHP 8.3–8.6 时，脚本先编译并保留原有 PHP 配置，再切换服务。跨 PHP 分支时会停用旧的共享扩展加载项，需按新版本重新编译或安装扩展。PHP 8.5 起 OPcache 已内置。

Nginx 升级先用新二进制检查当前配置，再重启 Nginx。已有站点使用的自定义模块请沿用原编译参数。源码策略可用 `bash tools/audit_official_sources.sh` 检查。

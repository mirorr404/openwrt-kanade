# openwrt-kanade

[![Build ipk and release](https://github.com/mirorr404/openwrt-kanade/actions/workflows/build.yml/badge.svg)](https://github.com/mirorr404/openwrt-kanade/actions/workflows/build.yml)
[![Latest release](https://img.shields.io/github/v/release/mirorr404/openwrt-kanade)](https://github.com/mirorr404/openwrt-kanade/releases/latest)

OpenWrt / LuCI plugin for [Kanade](https://github.com/ShirabeNetwork/Kanade),
a censorship-resistant HTTP/3 transport built on Chromium's network stack
(libcronet). Prebuilt packages (x86_64 / aarch64 / all) are on the
[Releases](https://github.com/mirorr404/openwrt-kanade/releases) page:
`.ipk` for OpenWrt 24.10 and older (opkg), `.apk` for OpenWrt 25.12+
(apk). GitHub Actions rebuilds them when upstream releases a new version.

给 [Kanade](https://github.com/ShirabeNetwork/Kanade) 0.3.1 做的 OpenWrt 插件：
LuCI 界面（服务 → Kanade）+ 官方客户端核心，在路由器上开 SOCKS5 入口。

**已在真机验证运行正常**（2026-12-28，路由器架构/OpenWrt 版本未记录）。

## 它是什么 / 不是什么

- Kanade 是 Chromium 网络栈（libcronet）HTTP/3 传输 + 抗丢包修复的代理协议，
  伪装成浏览器访问真网站。
- 客户端只有 **SOCKS5 + 端口转发，没有 TUN、没有分流**。装上后路由器在
  局域网开一个 SOCKS5（默认 `0.0.0.0:1080`），手机/电脑要手动填这个代理，
  不会全家自动走隧道。
- 服务端不在这个包里：需要 Linux VPS + 双 Envoy 前置（TCP 443 / UDP 443
  同证书同网站）+ kanade-server，按上游部署指南搭。

## glibc 随包方案

官方 Linux 客户端要求 glibc 2.34+，OpenWrt 是 musl，直接跑不了。
这个包的办法是**随包带一套 glibc**（Debian trixie glibc 2.41 的
ld-linux + libc/libm/libdl/libpthread/libgcc_s/nss 等，约 3 MB），
用随包 loader 启动官方二进制：

```
/usr/lib/kanade/glibc/ld-linux-*.so --library-path /usr/lib/kanade/glibc \
    /usr/lib/kanade/kanade-client
```

已验证：x86_64 Linux 上用随包文件实测 client 能启动、能 dlopen
libcronet.so、SOCKS5 能监听、能发起 QUIC 连接；并且已在真机
OpenWrt 路由器上运行正常。

如果装上起不来，先看日志：`logread | grep -i kanade`，
再手动跑 `/usr/bin/kanade-client --version` 看报错。

## 体积 / 闪存

核心包解压后约 16 MB（kanade-client 4.3 MB + libcronet.so 8.4 MB +
glibc 约 3 MB，aarch64 略小），ipk/apk 本身约 7 MB。
闪存至少留 20 MB 空余，普通小闪存路由器装不下，适合 x86 软路由 /
大闪存 arm64。

## 安装

支持 x86_64 和 aarch64_generic 两架构。

### OpenWrt 24.10 及更早（ipk）

```sh
opkg update
opkg install kanade_0.3.1-1_x86_64.ipk luci-app-kanade_0.3.1-1_all.ipk
# aarch64 路由器（架构名是 aarch64_cortex-a53 等时加 --force-architecture）：
opkg install --force-architecture kanade_0.3.1-1_aarch64_generic.ipk luci-app-kanade_0.3.1-1_all.ipk
```

### OpenWrt 25.12 及更新（apk）

本地包无签名，要加 `--allow-untrusted`，LuCI 网页上传装不了：

```sh
apk update
apk add --allow-untrusted ./kanade-0.3.1-r1-x86_64.apk ./luci-app-kanade-0.3.1-r1.apk
# 或 aarch64：
apk add --allow-untrusted ./kanade-0.3.1-r1-aarch64_generic.apk ./luci-app-kanade-0.3.1-r1.apk
```

## 用法

LuCI **服务 → Kanade**：填 `kanade://` 链接，或服务器地址/端口/SNI/
用户名/密码，选抗丢包模式（b2on 默认 / b2on+recovery 实验性），
启用后保存应用。状态、重启、日志都在同一页。

设备侧填 SOCKS5 代理：`路由器IP:1080`（TCP+UDP）。
SOCKS5 默认监听 0.0.0.0 且无认证，**不要把 1080 暴露到公网**；
只给本机用就把监听地址改 127.0.0.1，或给 SOCKS5 设用户名密码。

命令行排查：

```sh
/usr/bin/kanade-client --version
/usr/libexec/kanade-ctl status
logread | grep -i kanade
curl -x socks5h://127.0.0.1:1080 https://example.org/
```

## 卸载

```sh
/etc/init.d/kanade stop
opkg remove luci-app-kanade kanade        # 24.10 及更早
apk del luci-app-kanade kanade            # 25.12+
```

## 从源码打包

不用 buildroot，脚本会下载并校验官方 client、libcronet 和随包
glibc（版本针脚在 `scripts/versions.sh`）：

```sh
sh scripts/build-ipk.sh dist
# apk 需要 apk-tools 3.x 的 apk 命令：
APK_BIN=/path/to/apk sh scripts/build-apk.sh dist
```

GitHub Actions 每周一检查上游 Kanade 新版，自动更新版本针脚、
重打 ipk/apk 并发布 Release；libcronet 与 glibc 针脚固定，
手动更新后需真机复测。

## 来源与许可证

- kanade-client 0.3.1、libcronet 154.0.8037.49 均为官方预编译包，
  下载后按上游 SHA256SUMS 校验；glibc 来自 Debian trixie
  （libc6 2.41-12+deb13u5、libgcc-s1 14.2.0-19），按固定哈希校验。
- Kanade 是 **AGPL-3.0 + No Capture**，源码可见但**不是 OSI 开源**；
  本插件按其条款分发，许可证文本见仓库 `LICENSE`/`COPYING`/`NOTICE`
  和核心包 `/usr/share/doc/kanade/`。随包 glibc 为 LGPL，
  以独立共享库文件形式未修改分发，可替换，说明见 `NOTICE`。

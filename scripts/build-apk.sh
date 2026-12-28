#!/bin/sh
# Build .apk packages for OpenWrt 25.12+ (apk package manager).
# OpenWrt 24.10 and older use .ipk instead; see scripts/build-ipk.sh.
# Usage: scripts/build-apk.sh [outdir]
# APK_BIN must be apk-tools 3.x (apk mkpkg, ADB format), e.g. the static
# binary from Alpine's apk-tools-static package.
set -eu
cd "$(dirname "$0")/.."
. ./scripts/versions.sh
OUT="${1:-dist}"
APK="${APK_BIN:-apk}"
mkdir -p "$OUT"
OUT_ABS="$(cd "$OUT" && pwd)"
TMPBASE="$PWD/.build-tmp"
mkdir -p "$TMPBASE"
. ./scripts/common.sh
ensure_assets

make_apk() {
	pkg="$1"; arch="$2"; data="$3"; depends="$4"; desc="$5"; postinst="${6:-}"
	normalize "$data"
	outname="${7:-${pkg}-${VERSION}-r${PKGREL}.apk}"
	set -- "$APK" mkpkg \
		--info "name:$pkg" \
		--info "version:${VERSION}-r${PKGREL}" \
		--info "arch:$arch" \
		--info "description:$desc" \
		--info "license:AGPL-3.0+NoCapture" \
		--info "maintainer:Chow's Muse" \
		--info "url:https://github.com/mirorr404/openwrt-kanade" \
		--info "depends:$depends" \
		--files "$data" \
		--output "$OUT_ABS/$outname"
	[ -n "$postinst" ] && set -- "$@" --script "post-install:$postinst"
	"$@"
	echo "built $OUT/$outname"
}

stage="$(stage_luci)"
make_apk luci-app-kanade noarch "$stage/data" "libc luci-base" \
	"LuCI support for Kanade client (SOCKS5)" "$stage/postinst"
rm -rf "$stage"

for spec in "x64 amd64 x86_64 ld-linux-x86-64.so.2" "arm64 arm64 aarch64_generic ld-linux-aarch64.so.1"; do
	set -- $spec
	stage="$(stage_core "$1" "$2" "$4")"
	make_apk kanade "$3" "$stage/data" "libc" \
		"Kanade client $VERSION + libcronet + bundled glibc" "" \
		"kanade-${VERSION}-r${PKGREL}-$3.apk"
	rm -rf "$stage"
done

ls -lh "$OUT"

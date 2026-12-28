#!/bin/sh
# Build .ipk packages for OpenWrt 24.10 and older (opkg), without a
# full OpenWrt buildroot. Core = official kanade-client + libcronet +
# bundled Debian glibc (see scripts/fetch-kanade.sh).
# Usage: scripts/build-ipk.sh [outdir]
set -eu
cd "$(dirname "$0")/.."
. ./scripts/versions.sh
OUT="${1:-dist}"
mkdir -p "$OUT"
OUT_ABS="$(cd "$OUT" && pwd)"
TMPBASE="$PWD/.build-tmp"
mkdir -p "$TMPBASE"
. ./scripts/common.sh
ensure_assets

make_ipk() {
	pkg="$1"; arch="$2"; data="$3"; depends="$4"; desc="$5"
	normalize "$data"
	work="$(mktemp -d -p "$TMPBASE")"
	mkdir -p "$work/control"
	cat > "$work/control/control" <<EOF
Package: $pkg
Version: $VERSION-$PKGREL
Architecture: $arch
Maintainer: Chow's Muse
Section: net
Priority: optional
Depends: $depends
License: AGPL-3.0+NoCapture
Description: $desc
EOF
	[ -f "$data/../conffiles" ] && cp "$data/../conffiles" "$work/control/conffiles"
	if [ -f "$data/../postinst" ]; then
		cp "$data/../postinst" "$work/control/postinst"
		chmod 755 "$work/control/postinst"
	fi
	echo "2.0" > "$work/debian-binary"
	(cd "$data" && tar --owner=0 --group=0 --numeric-owner -czf "$work/data.tar.gz" .)
	(cd "$work/control" && tar --owner=0 --group=0 --numeric-owner -czf "$work/control.tar.gz" .)
	(cd "$work" && tar --owner=0 --group=0 --numeric-owner -czf "$OUT_ABS/${pkg}_${VERSION}-${PKGREL}_${arch}.ipk" ./debian-binary ./data.tar.gz ./control.tar.gz)
	rm -rf "$work"
	echo "built $OUT/${pkg}_${VERSION}-${PKGREL}_${arch}.ipk"
}

stage="$(stage_luci)"
make_ipk luci-app-kanade all "$stage/data" "libc, luci-base" \
	"LuCI support for Kanade client (SOCKS5)"
rm -rf "$stage"

for spec in "x64 amd64 x86_64 ld-linux-x86-64.so.2" "arm64 arm64 aarch64_generic ld-linux-aarch64.so.1"; do
	set -- $spec
	stage="$(stage_core "$1" "$2" "$4")"
	make_ipk kanade "$3" "$stage/data" "libc" \
		"Kanade client $VERSION + libcronet + bundled glibc"
	rm -rf "$stage"
done

ls -lh "$OUT"

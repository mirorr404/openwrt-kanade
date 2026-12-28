#!/bin/sh
# Download everything the core package bundles, verify checksums, and
# lay it out under DESTDIR:
#   DESTDIR/x64/client/kanade-client     (+ LICENSE/COPYING/NOTICE)
#   DESTDIR/x64/cronet/libcronet.so      (+ LICENSES.txt)
#   DESTDIR/arm64/...                    (same)
#   DESTDIR/glibc/amd64/*                (Debian glibc loader+libs)
#   DESTDIR/glibc/arm64/*
# Usage: scripts/fetch-kanade.sh DESTDIR
# Versions come from scripts/versions.sh.
set -eu
cd "$(dirname "$0")/.."
. ./scripts/versions.sh
dest="${1:?usage: fetch-kanade.sh DESTDIR}"
mkdir -p "$dest"
dest="$(cd "$dest" && pwd)"

verify() {
	# $1 file  $2 expected sha256
	actual="$(sha256sum "$1" | awk '{print $1}')"
	if [ "$actual" != "$2" ]; then
		echo "SHA256 mismatch for $1: expected=$2 actual=$actual" >&2
		exit 1
	fi
}

verify_from_sums() {
	# $1 sums file  $2 asset name  $3 downloaded file
	expected="$(awk -v n="$2" '$2 == n || $2 == "*"n {print $1}' "$1")"
	[ -n "$expected" ] || { echo "$2 not in $1" >&2; exit 1; }
	verify "$3" "$expected"
}

dl="$dest/dl"
mkdir -p "$dl"

# --- official kanade-client (x64/arm64) ---
kbase="https://github.com/ShirabeNetwork/Kanade/releases/download/v${VERSION}"
curl -L --fail -o "$dl/SHA256SUMS-kanade" "$kbase/SHA256SUMS" >&2
for arch in x64 arm64; do
	name="kanade-client-${VERSION}-linux-${arch}.tar.gz"
	curl -L --fail -o "$dl/$name" "$kbase/$name" >&2
	verify_from_sums "$dl/SHA256SUMS-kanade" "$name" "$dl/$name"
	mkdir -p "$dest/$arch/client"
	tar -xzf "$dl/$name" -C "$dest/$arch/client" --strip-components=1
done

# --- libcronet (Kanade-Cronet release) ---
cbase="https://github.com/ShirabeNetwork/Kanade-Cronet/releases/download/${CRONET_TAG}"
curl -L --fail -o "$dl/SHA256SUMS-cronet" "$cbase/SHA256SUMS" >&2
for arch in x64 arm64; do
	name="libcronet-${CRONET_VERSION}-linux-${arch}.tar.gz"
	curl -L --fail -o "$dl/$name" "$cbase/$name" >&2
	verify_from_sums "$dl/SHA256SUMS-cronet" "$name" "$dl/$name"
	mkdir -p "$dest/$arch/cronet"
	tar -xzf "$dl/$name" -C "$dest/$arch/cronet" --strip-components=1
done

# --- Debian glibc loader+libs (bundled for musl OpenWrt) ---
# Extract only the libraries kanade-client/libcronet need.
extract_deb_libs() {
	# $1 deb file  $2 output dir
	work="$(mktemp -d)"
	(cd "$work" && ar x "$1" && tar -xf data.tar.*)
	find "$work" -type f \( \
		-name 'ld-linux-*.so.*' -o -name 'libc.so.6' -o \
		-name 'libm.so.6' -o -name 'libdl.so.2' -o \
		-name 'libpthread.so.0' -o -name 'libresolv.so.2' -o \
		-name 'libnss_dns.so.2' -o -name 'libnss_files.so.2' -o \
		-name 'libgcc_s.so.1' \) -exec cp {} "$2/" \;
	rm -rf "$work"
}
for spec in "amd64 $LIBC6_AMD64_SHA256 $LIBGCC_AMD64_SHA256" \
            "arm64 $LIBC6_ARM64_SHA256 $LIBGCC_ARM64_SHA256"; do
	set -- $spec
	darch="$1"
	mkdir -p "$dest/glibc/$darch"
	libc6="libc6_${LIBC6_VERSION}_${darch}.deb"
	libgcc="libgcc-s1_${LIBGCC_VERSION}_${darch}.deb"
	curl -L --fail -o "$dl/$libc6" \
		"https://deb.debian.org/debian/pool/main/g/glibc/$libc6" >&2
	verify "$dl/$libc6" "$2"
	curl -L --fail -o "$dl/$libgcc" \
		"https://deb.debian.org/debian/pool/main/g/gcc-14/$libgcc" >&2
	verify "$dl/$libgcc" "$3"
	extract_deb_libs "$dl/$libc6" "$dest/glibc/$darch"
	extract_deb_libs "$dl/$libgcc" "$dest/glibc/$darch"
done

echo "$dest" >&2
echo "$dest"

# Central version pins for openwrt-kanade. Sourced by the build scripts;
# scripts/update-version.sh bumps VERSION (and README) on new upstream
# Kanade releases. CRONET_* and GLIBC_* are pinned separately and only
# change by hand, after re-testing on a real router.
VERSION="0.3.1"
PKGREL="1"
CRONET_VERSION="154.0.8037.49"
CRONET_TAG="v154.0.8037.49-2"
# Debian trixie glibc 2.41 loader+libs, bundled so the official glibc
# client runs on musl OpenWrt. Hashes are the .deb files as downloaded
# from deb.debian.org.
LIBC6_VERSION="2.41-12+deb13u5"
LIBC6_AMD64_SHA256="b59b0625cd1a791375d40dab23a4d5d3d0641e3d0a773501becdc3725b7f99cf"
LIBC6_ARM64_SHA256="0966fc3da1a26cc57647c68b5736f791b6e7eb498173a7993f63b6c89b4ed4f5"
LIBGCC_VERSION="14.2.0-19"
LIBGCC_AMD64_SHA256="3c71917b490d1a17aed43196a2787a256ecf060526cdb20216a74bedc061b150"
LIBGCC_ARM64_SHA256="1108bc87879833d6d9a145f22a4a15cddb34e065b4b5f4b97bee586adbac2851"

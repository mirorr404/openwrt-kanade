# SPDX-License-Identifier: LicenseRef-AGPL-3.0-NoCapture
#
# Repackages the official prebuilt kanade-client (glibc build) together
# with libcronet and a bundled Debian glibc loader+libs, so it runs on
# musl OpenWrt. The supported way to build the release packages is
# scripts/build-ipk.sh / scripts/build-apk.sh, which fetch and verify
# all three inputs (scripts/fetch-kanade.sh); this Makefile documents
# the package for buildroot users and expects the same fetched layout
# in $(DL_DIR)/kanade-assets (see scripts/fetch-kanade.sh).
include $(TOPDIR)/rules.mk

PKG_NAME:=kanade
PKG_VERSION:=0.3.1
PKG_RELEASE:=1

ifeq ($(ARCH),x86_64)
  KANADE_ARCH:=x64
  GLIBC_ARCH:=amd64
  KANADE_LOADER:=ld-linux-x86-64.so.2
else ifeq ($(ARCH),aarch64)
  KANADE_ARCH:=arm64
  GLIBC_ARCH:=arm64
  KANADE_LOADER:=ld-linux-aarch64.so.1
endif

PKG_LICENSE:=AGPL-3.0+NoCapture
PKG_LICENSE_FILES:=LICENSE COPYING NOTICE
PKG_MAINTAINER:=ShirabeNetwork (upstream), OpenWrt packaging by Chow's Muse

include $(INCLUDE_DIR)/package.mk

define Package/kanade
  SECTION:=net
  CATEGORY:=Network
  TITLE:=Kanade client (HTTP/3 transport, SOCKS5)
  URL:=https://github.com/ShirabeNetwork/Kanade
endef

define Package/kanade/description
  Kanade is a censorship-resistant transport reusing Chromium's
  network stack (libcronet) over HTTP/3, with packet-loss recovery
  inspired by tsubasa. This package installs the official client
  binary, libcronet, and a bundled glibc loader+libs (the official
  build needs glibc; OpenWrt is musl). SOCKS5 only, no TUN.
  Source-available under AGPL-3.0 + No Capture, not OSI open source.
endef

define Build/Prepare
	@if [ -z "$(KANADE_ARCH)" ]; then \
		echo "kanade: no prebuilt upstream binary for ARCH=$(ARCH) (only x86_64 and aarch64)"; \
		exit 1; \
	fi
	@if [ ! -f "$(DL_DIR)/kanade-assets/$(KANADE_ARCH)/client/kanade-client" ]; then \
		echo "kanade: run scripts/fetch-kanade.sh $(DL_DIR)/kanade-assets first"; \
		exit 1; \
	fi
	mkdir -p $(PKG_BUILD_DIR)
endef

define Build/Compile
endef

define Package/kanade/install
	$(INSTALL_DIR) $(1)/usr/bin $(1)/usr/lib/kanade/glibc \
		$(1)/usr/share/doc/kanade
	$(INSTALL_BIN) $(DL_DIR)/kanade-assets/$(KANADE_ARCH)/client/kanade-client \
		$(1)/usr/lib/kanade/kanade-client
	$(INSTALL_DATA) $(DL_DIR)/kanade-assets/$(KANADE_ARCH)/cronet/libcronet.so \
		$(1)/usr/lib/kanade/libcronet.so
	$(INSTALL_BIN) $(DL_DIR)/kanade-assets/glibc/$(GLIBC_ARCH)/* \
		$(1)/usr/lib/kanade/glibc/
	printf '#!/bin/sh\nexec /usr/lib/kanade/glibc/$(KANADE_LOADER) --library-path /usr/lib/kanade/glibc /usr/lib/kanade/kanade-client "$$@"\n' \
		> $(1)/usr/bin/kanade-client
	chmod 755 $(1)/usr/bin/kanade-client
	$(INSTALL_DATA) $(DL_DIR)/kanade-assets/$(KANADE_ARCH)/client/LICENSE \
		$(DL_DIR)/kanade-assets/$(KANADE_ARCH)/client/COPYING \
		$(DL_DIR)/kanade-assets/$(KANADE_ARCH)/client/NOTICE \
		$(DL_DIR)/kanade-assets/$(KANADE_ARCH)/cronet/LICENSES.txt \
		$(1)/usr/share/doc/kanade/
endef

$(eval $(call BuildPackage,kanade))

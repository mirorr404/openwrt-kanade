# Shared staging helpers for build-ipk.sh / build-apk.sh.
# Sourced after scripts/versions.sh; expects TMPBASE to be set.
# Assets layout comes from scripts/fetch-kanade.sh (KANADE_ASSETS).

ensure_assets() {
	if [ -z "${KANADE_ASSETS:-}" ]; then
		KANADE_ASSETS="$(sh scripts/fetch-kanade.sh "$(mktemp -d -p "$TMPBASE")/assets")"
	fi
}

normalize() {
	find "$1" -type d -exec chmod 0755 {} +
	find "$1" -exec chmod g-s {} +
	find "$1" -type f -exec chmod a+r {} +
	[ -f "$1/etc/config/kanade" ] && chmod 600 "$1/etc/config/kanade"
	return 0
}

stage_luci() {
	stage="$(mktemp -d -p "$TMPBASE")"
	mkdir -p "$stage/data"
	cp -r luci-app-kanade/root/. "$stage/data/"
	mkdir -p "$stage/data/www/luci-static/resources/view"
	cp luci-app-kanade/htdocs/luci-static/resources/view/kanade.js \
	   "$stage/data/www/luci-static/resources/view/"
	chmod 755 "$stage/data/etc/init.d/kanade" \
	          "$stage/data/usr/libexec/kanade-ctl" \
	          "$stage/data/etc/uci-defaults/99_luci-app-kanade"
	chmod 600 "$stage/data/etc/config/kanade"
	echo "/etc/config/kanade" > "$stage/conffiles"
	cat > "$stage/postinst" <<'EOF'
#!/bin/sh
[ -n "$IPKG_INSTROOT" ] || {
	chmod 600 /etc/config/kanade 2>/dev/null
	rm -f /tmp/luci-indexcache
	rm -rf /tmp/luci-modulecache/*
	/etc/init.d/rpcd reload 2>/dev/null
}
exit 0
EOF
	echo "$stage"
}

stage_core() {
	# $1 x64|arm64  $2 amd64|arm64 (glibc dir)  $3 loader name
	stage="$(mktemp -d -p "$TMPBASE")"
	mkdir -p "$stage/data/usr/bin" "$stage/data/usr/lib/kanade/glibc" \
	         "$stage/data/usr/share/doc/kanade"
	install -m 0755 "$KANADE_ASSETS/$1/client/kanade-client" \
		"$stage/data/usr/lib/kanade/kanade-client"
	install -m 0644 "$KANADE_ASSETS/$1/cronet/libcronet.so" \
		"$stage/data/usr/lib/kanade/libcronet.so"
	for f in "$KANADE_ASSETS/glibc/$2"/*; do
		install -m 0755 "$f" "$stage/data/usr/lib/kanade/glibc/"
	done
	cat > "$stage/data/usr/bin/kanade-client" <<EOF
#!/bin/sh
# Official glibc build on musl OpenWrt: run via bundled glibc loader.
exec /usr/lib/kanade/glibc/$3 --library-path /usr/lib/kanade/glibc /usr/lib/kanade/kanade-client "\$@"
EOF
	chmod 755 "$stage/data/usr/bin/kanade-client"
	cp "$KANADE_ASSETS/$1/client/LICENSE" \
	   "$KANADE_ASSETS/$1/client/COPYING" \
	   "$KANADE_ASSETS/$1/client/NOTICE" \
	   "$KANADE_ASSETS/$1/cronet/LICENSES.txt" \
	   "$stage/data/usr/share/doc/kanade/" 2>/dev/null || true
	echo "$stage"
}

#!/bin/sh
# Package the TunnelMCP 1.0.3 build (verified on device) as a roothide deb.
set -eu
: "${APELIN_PACKAGE_DIR:?run this through apelin_project_build}"
: "${APELIN_PROJECT_ROOT:?}" "${APELIN_BOOTSTRAP:?}" "${APELIN_ARCHITECTURE:?}"
: "${APELIN_BUILD_ID:?}" "${TMPDIR:?}"
: "${APELIN_PREFIX?}"
[ "$APELIN_BOOTSTRAP" = roothide ] || { echo "only roothide is packaged here" >&2; exit 1; }

SRC="/var/containers/Bundle/Application/.jbroot-4A56E77E7C2029F0/var/mobile/Documents/wiki.qaq.apelin/Projects/TunnelMCP"
VERSION=1.0.3
stage="$(mktemp -d "${TMPDIR:?}stage.XXXXXX")"
trap 'rm -rf -- "${stage:?}"' EXIT

mkdir -p "$stage/Applications/TunnelMCP.app" "$stage/usr/libexec" "$stage/Library/LaunchDaemons" "$stage/DEBIAN"

# App bundle: exact binary and resources verified on device, version bumped.
cp /Applications/TunnelMCP.app/TunnelMCP "$stage/Applications/TunnelMCP.app/TunnelMCP"
cp /Applications/TunnelMCP.app/Info.plist "$stage/Applications/TunnelMCP.app/Info.plist"
python3 - "$stage/Applications/TunnelMCP.app/Info.plist" "$VERSION" <<'PY'
import plistlib, sys
p, v = sys.argv[1], sys.argv[2]
d = plistlib.load(open(p, 'rb'))
d['CFBundleShortVersionString'] = v
d['CFBundleVersion'] = v
plistlib.dump(d, open(p, 'wb'))
PY
cp /Applications/TunnelMCP.app/AppIcon60x60@2x.png "$stage/Applications/TunnelMCP.app/"
cp /Applications/TunnelMCP.app/AppIcon60x60@3x.png "$stage/Applications/TunnelMCP.app/"
cp /Applications/TunnelMCP.app/AppIcon76x76.png "$stage/Applications/TunnelMCP.app/"
cp /Applications/TunnelMCP.app/cloudflared "$stage/Applications/TunnelMCP.app/cloudflared"
chmod 755 "$stage/Applications/TunnelMCP.app/TunnelMCP" "$stage/Applications/TunnelMCP.app/cloudflared"

# Daemon and its cloudflared binary (same copies running on device).
cp /usr/libexec/tunnelmcpd "$stage/usr/libexec/tunnelmcpd"
cp /usr/libexec/tunnelmcp-cloudflared "$stage/usr/libexec/tunnelmcp-cloudflared"
chmod 755 "$stage/usr/libexec/tunnelmcpd" "$stage/usr/libexec/tunnelmcp-cloudflared"

# LaunchDaemon plist with bootstrap prefixes substituted for roothide.
cp "$SRC/Daemon/com.mingzi88066.tunnelmcpd.plist" "$stage/Library/LaunchDaemons/com.mingzi88066.tunnelmcpd.plist"
sed -i 's|@PREFIX@||g; s|@ROOTFS@|/rootfs|g' "$stage/Library/LaunchDaemons/com.mingzi88066.tunnelmcpd.plist"
chmod 644 "$stage/Library/LaunchDaemons/com.mingzi88066.tunnelmcpd.plist"

# Maintainer scripts with the same token substitution.
for s in postinst prerm postrm; do
  sed 's|@PREFIX@||g; s|@ROOTFS@|/rootfs|g' "$SRC/Daemon/$s" > "$stage/DEBIAN/$s"
  chmod 755 "$stage/DEBIAN/$s"
done

size=$(du -sk "$stage" | awk '{print $1}')
cat > "$stage/DEBIAN/control" <<CTL
Package: com.mingzi88066.tunnelmcp
Version: $VERSION
Architecture: $APELIN_ARCHITECTURE
Description: 一键开启 8090 端口公网隧道并验证返回
Name: MCP 隧道
Icon: https://owngoal-dev.github.io/Apelin/icons/wiki.qaq.apelin.dev.app.png
Author: mingzi88066
Maintainer: mingzi88066
Section: Applications
Depends: firmware (>= 16.0), uikittools
Installed-Size: $size
CTL

dpkg-deb -b --root-owner-group "$stage" "$APELIN_PACKAGE_DIR/" >/dev/null

#!/bin/bash
# Build and install the two launcher apps the LaunchAgents run as:
#
#   ~/Applications/CyberPipe Scheduler.app        -> com.asitminz.cyberpipe.scheduler
#   ~/Applications/CyberPipe Telegram Poller.app  -> com.asitminz.cyberpipe.poller
#
# Both are the same compiled cyberpipe-launcher.c (it only execs run-service.sh with
# the plist's argument); they are two bundles so that System Settings > General >
# Login Items shows two readable names instead of "CyberPipe Services" twice
# (2026-11-30; before that one shared "CyberPipe Services.app" drove both).
# See the header of cyberpipe-launcher.c for why a launcher exists at all.
#
#   ./deploy/build-launcher.sh
#
# Full Disk Access is probably not needed (the repo is outside ~/Documents). If the
# launchd logs ever show "Operation not permitted" or exit 126, grant it by hand to
# BOTH apps: System Settings > Privacy & Security > Full Disk Access > +.
#
# Re-running this rebuilds the binaries, which changes their cdhash, which can make
# macOS ask about the background items again. All the logic lives in run-service.sh,
# which each bundle only execs.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

# service | display name | executable name (no spaces)
APPS="
scheduler|CyberPipe Scheduler|CyberPipeScheduler
poller|CyberPipe Telegram Poller|CyberPipeTelegramPoller
"

while IFS='|' read -r service name exe; do
  [ -z "$service" ] && continue
  APP="$HOME/Applications/$name.app"
  BIN="$APP/Contents/MacOS/$exe"
  ID="com.asitminz.cyberpipe.launcher.$service"
  mkdir -p "$APP/Contents/MacOS"

  cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>$name</string>
    <key>CFBundleDisplayName</key><string>$name</string>
    <key>CFBundleIdentifier</key><string>$ID</string>
    <key>CFBundleExecutable</key><string>$exe</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <!-- No Dock icon, no menu bar: it execs a shell and exits. -->
    <key>LSBackgroundOnly</key><true/>
</dict>
</plist>
PLIST

  cc -O2 -Wall -Wextra \
     -DSCRIPT_PATH="\"$ROOT/deploy/run-service.sh\"" \
     -o "$BIN" "$ROOT/deploy/cyberpipe-launcher.c"

  # Ad-hoc signature. TCC needs a stable code identity to hang a grant on; an
  # unsigned binary gets re-evaluated and the grant does not stick.
  codesign --force --sign - --identifier "$ID" "$APP"
  codesign --verify --strict "$APP"

  echo "built  $APP  (com.asitminz.cyberpipe.$service)"
done <<< "$APPS"

echo "  target: $ROOT/deploy/run-service.sh"

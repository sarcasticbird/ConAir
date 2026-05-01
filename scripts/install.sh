#!/bin/bash
set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

DAEMON_DIR="$HOME/.conair_daemon"
LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"
PLIST_NAME="com.conair.mic.daemon.plist"
APP_BUNDLE="$PROJECT_ROOT/.build/ConAir.app"
INSTALLED_APP="/Applications/ConAir.app"

echo "Installing ConAir..."

# --- Uninstall old version ---
echo "Removing old installation..."

if [ -f "$LAUNCH_AGENTS_DIR/$PLIST_NAME" ]; then
    launchctl unload "$LAUNCH_AGENTS_DIR/$PLIST_NAME" 2>/dev/null || true
    rm "$LAUNCH_AGENTS_DIR/$PLIST_NAME"
fi

rm -rf "$DAEMON_DIR"

if [ -d "$INSTALLED_APP" ]; then
    killall "ConAir" 2>/dev/null || true
    rm -rf "$INSTALLED_APP"
fi

# --- Install daemon ---
echo "Installing ConAir Daemon..."
mkdir -p "$DAEMON_DIR"

swiftc "$PROJECT_ROOT/ConAirDaemon/src/conair_daemon.swift" -o "$DAEMON_DIR/conair_daemon" -O
echo -e "${GREEN}ConAir Daemon compiled.${NC}"

mkdir -p "$LAUNCH_AGENTS_DIR"
cat > "$LAUNCH_AGENTS_DIR/$PLIST_NAME" << EOL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.conair.mic.daemon</string>
    <key>ProgramArguments</key>
    <array>
        <string>$DAEMON_DIR/conair_daemon</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>StandardErrorPath</key>
    <string>$DAEMON_DIR/conair_daemon.log</string>
    <key>StandardOutPath</key>
    <string>$DAEMON_DIR/conair_daemon.log</string>
</dict>
</plist>
EOL

launchctl load "$LAUNCH_AGENTS_DIR/$PLIST_NAME"

# --- Build widget app ---
echo "Building ConAir..."
BUILD_CONFIG=release "$SCRIPT_DIR/build.sh"

if [ ! -d "$APP_BUNDLE" ]; then
    echo -e "${RED}Build failed — app bundle not found.${NC}"
    exit 1
fi

# --- Install to /Applications ---
cp -R "$APP_BUNDLE" "$INSTALLED_APP"
xattr -cr "$INSTALLED_APP" 2>/dev/null || true

/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$INSTALLED_APP"

open "$INSTALLED_APP"

echo ""
echo -e "${GREEN}ConAir installed successfully!${NC}"
echo "The app will appear in your menu bar."
echo "The daemon is running and will automatically start on login."
echo "Logs: $DAEMON_DIR/conair_daemon.log"

#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

BUILD_CONFIG="${BUILD_CONFIG:-debug}"
APP_BUNDLE="$PROJECT_DIR/.build/ConAir.app"
ENTITLEMENTS="$PROJECT_DIR/Sources/ConAir/ConAirWidget.entitlements"
CERT_NAME="ConAir Dev"
BUNDLE_ID="com.conair.widget"

cd "$PROJECT_DIR"

echo "==> Building ($BUILD_CONFIG)..."
BIN_PATH="$(swift build -c "$BUILD_CONFIG" --show-bin-path)"
swift build -c "$BUILD_CONFIG" 2>&1
BINARY="$BIN_PATH/ConAir"

echo "==> Assembling app bundle..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"
cp "$BINARY" "$APP_BUNDLE/Contents/MacOS/ConAir"
cp "$PROJECT_DIR/Sources/ConAir/Info.plist" "$APP_BUNDLE/Contents/Info.plist"

# --- App Icon ---
ICON_SOURCE="$SCRIPT_DIR/icon_source.png"

if [ -f "$ICON_SOURCE" ] && command -v iconutil > /dev/null 2>&1 && command -v sips > /dev/null 2>&1; then
    echo "==> Generating app icon..."
    ICONSET_DIR=$(mktemp -d)/AppIcon.iconset
    mkdir -p "$ICONSET_DIR"
    for size in 16 32 128 256 512; do
        sips -z $size $size "$ICON_SOURCE" --out "$ICONSET_DIR/icon_${size}x${size}.png" > /dev/null 2>&1
    done
    for size in 32 64 256 512 1024; do
        half=$((size / 2))
        sips -z $size $size "$ICON_SOURCE" --out "$ICONSET_DIR/icon_${half}x${half}@2x.png" > /dev/null 2>&1
    done
    iconutil --convert icns "$ICONSET_DIR" --output "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
    rm -rf "$(dirname "$ICONSET_DIR")"
    echo "==> App icon generated."
else
    echo "==> Skipping app icon (no iconutil+sips available)"
fi

# --- Codesign ---
if security find-identity -v -p codesigning 2>/dev/null | grep -q "$CERT_NAME"; then
    echo "==> Signing with '$CERT_NAME' certificate..."
    codesign --force --sign "$CERT_NAME" \
        --identifier "$BUNDLE_ID" \
        --entitlements "$ENTITLEMENTS" \
        --options runtime \
        "$APP_BUNDLE"
else
    echo "==> Ad-hoc signing (run scripts/create-cert.sh for persistent identity)"
    codesign --force --sign - \
        --identifier "$BUNDLE_ID" \
        --entitlements "$ENTITLEMENTS" \
        "$APP_BUNDLE"
fi

echo "==> Done: $APP_BUNDLE"

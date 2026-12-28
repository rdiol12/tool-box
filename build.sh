#!/bin/bash
# Build unsigned IPA locally
set -e

APP_NAME=toolbox
cd "$(dirname "$0")"

echo "[*] Toolbox Build Script"
rm -rf build *.ipa

mkdir -p build

CONFIG="Release"
if [[ $* == *--debug* ]]; then
    CONFIG="Debug"
    echo "[*] Debug build"
fi

echo "[*] Building ($CONFIG)..."
xcodebuild \
    -project "$APP_NAME.xcodeproj" \
    -scheme "$APP_NAME" \
    -configuration "$CONFIG" \
    -derivedDataPath build/DerivedData \
    -destination 'generic/platform=iOS' \
    clean build \
    CODE_SIGN_IDENTITY="" \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGN_ENTITLEMENTS="" \
    CODE_SIGNING_ALLOWED="NO"

APP_PATH="build/DerivedData/Build/Products/$CONFIG-iphoneos/$APP_NAME.app"

echo "[*] Stripping signature..."
rm -rf "$APP_PATH/_CodeSignature" "$APP_PATH/embedded.mobileprovision" 2>/dev/null

echo "[*] Applying entitlements..."
ldid -SConfig/toolbox.entitlements "$APP_PATH/$APP_NAME" 2>/dev/null || true

echo "[*] Packaging IPA..."
mkdir -p build/Payload
cp -r "$APP_PATH" build/Payload/
cd build
zip -r9 "../$APP_NAME.ipa" Payload
cd ..

shasum -a 256 "$APP_NAME.ipa" > "$APP_NAME.ipa.sha256"

echo "[*] Cleaning up..."
rm -rf build/

if [[ $* == *--debug* ]]; then
    mv "$APP_NAME.ipa" "$APP_NAME.debug.ipa"
    echo "[✓] Built: $APP_NAME.debug.ipa"
else
    echo "[✓] Built: $APP_NAME.ipa"
fi
cat "$APP_NAME.ipa.sha256"

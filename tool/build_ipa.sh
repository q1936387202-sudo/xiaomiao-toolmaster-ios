#!/usr/bin/env bash
# 在 macOS 上生成未签名 IPA（自签用）
set -euo pipefail
cd "$(dirname "$0")/.."

flutter pub get
flutter build ios --release --no-codesign

APP="build/ios/iphoneos/Runner.app"
IPA="build/ios/iphoneos/xiaomiao_unsigned.ipa"
rm -rf build/ios/iphoneos/Payload "$IPA"
mkdir -p build/ios/iphoneos/Payload
cp -R "$APP" build/ios/iphoneos/Payload/
cd build/ios/iphoneos
zip -qr xiaomiao_unsigned.ipa Payload
echo "OK -> $(pwd)/xiaomiao_unsigned.ipa"

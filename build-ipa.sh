#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

# 在这里填你的 Apple Developer Team ID（或设置环境变量 TEAM_ID）
TEAM_ID="${TEAM_ID:-__TEAM_ID__}"

if [[ "$TEAM_ID" == "__TEAM_ID__" || -z "$TEAM_ID" ]]; then
  echo "请先设置 Team ID："
  echo "  TEAM_ID=ABCDE12345 ./build-ipa.sh"
  echo "（Team ID 可在 Apple Developer 控制台 > Membership 查看；Xcode 也可在 Signing & Capabilities 看到）"
  exit 1
fi

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "缺少 XcodeGen，请先安装："
  echo "  brew install xcodegen"
  exit 1
fi

if ! xcodebuild -version >/dev/null 2>&1; then
  echo "未找到 Xcode/xcodebuild，请先安装 Xcode 并运行: xcode-select -s /Applications/Xcode.app"
  exit 1
fi

xcodegen generate

mkdir -p build

sed "s/__TEAM_ID__/${TEAM_ID}/" ExportOptions.plist > build/ExportOptions.plist

xcodebuild \
  -project ZhiyanWebView.xcodeproj \
  -scheme ZhiyanWebView \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/ZhiyanWebView.xcarchive \
  DEVELOPMENT_TEAM="$TEAM_ID" \
  archive

xcodebuild \
  -exportArchive \
  -archivePath build/ZhiyanWebView.xcarchive \
  -exportPath build \
  -ExportOptionsPlist build/ExportOptions.plist \
  DEVELOPMENT_TEAM="$TEAM_ID"

echo
echo "完成：build/ZhiyanWebView.ipa"
ls -l build/*.ipa

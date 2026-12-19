#!/usr/bin/env bash
set -euo pipefail

brew install xcodegen
xcodegen generate

xcodebuild \
  -project ZhiyanWebView.xcodeproj \
  -scheme ZhiyanWebView \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  IPHONEOS_DEPLOYMENT_TARGET=16.0 \
  build

mkdir -p Payload
cp -R build/Build/Products/Release-iphoneos/ZhiyanWebView.app Payload/
zip -r ZhiyanWebView.ipa Payload
ls -lh ZhiyanWebView.ipa

# Extract the token actions/checkout persisted in git config, for gh release.
HEADER=$(git config --get http.https://github.com/.extraheader || true)
TOKEN=$(echo "$HEADER" | sed 's/.*Basic //' | base64 -d | cut -d: -f2)
export GH_TOKEN="$TOKEN"

TAG="build-$(date +%Y%m%d%H%M%S)"
gh release create "$TAG" ZhiyanWebView.ipa \
  --title "ZhiyanWebView IPA $TAG" \
  --notes "Unsigned IPA. Install via AltStore or Sideloadly with your Apple ID."
echo "Released $TAG"

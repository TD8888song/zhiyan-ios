name: Build IPA

on:
  push:
    branches: [main]
  workflow_dispatch:

permissions:
  contents: write

jobs:
  build:
    runs-on: macos-14
    steps:
      - uses: actions/checkout@v4

      - name: Install XcodeGen
        run: brew install xcodegen

      - name: Generate Xcode project
        run: xcodegen generate

      - name: Build unsigned app
        run: |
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
            build

      - name: Package IPA
        run: |
          mkdir -p Payload
          cp -R build/Build/Products/Release-iphoneos/ZhiyanWebView.app Payload/
          zip -r ZhiyanWebView.ipa Payload
          ls -lh ZhiyanWebView.ipa

      - name: Publish release with IPA
        run: GH_TOKEN=${{ secrets.GITHUB_TOKEN }} gh release create "build-${{ github.run_number }}" ZhiyanWebView.ipa --title "ZhiyanWebView IPA build ${{ github.run_number }}" --notes "Unsigned IPA. Install via AltStore or Sideloadly with your Apple ID."
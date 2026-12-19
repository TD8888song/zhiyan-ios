# 纸砚PDF iOS 包装（WKWebView）

这是一个 iOS 应用壳：用 WKWebView 打开远程部署的纸砚PDF 网页版。PDF 的解析、字段识别、OCR、排版和导出仍由 Mac 上运行的 纸砚PDF（Python + PyMuPDF）负责，所以功能基本保留原版。

**重要**：我这边是 Linux/iOS 沙箱，没有 macOS/Xcode 签名环境，无法编译/签名 IPA。你需要在 Mac 上用 Xcode 构建并导出 IPA（步骤见下）。如果你只想用，不想构建，可直接用 Safari 打开 HTTPS 地址 → 分享 → 添加到主屏幕。

---

## 前提

- 你的 Mac 已安装并能运行纸砚PDF（用你那个 .dmg 安装）。
- 手机要远程访问，所以 Mac 需要开着，并且能通过公网访问（Cloudflare Tunnel / ngrok 等）。
- 纸砚PDF 可能没有登录/权限校验。**不要裸露到公网**，请务必加认证（Cloudflare Access、反向代理 Basic Auth、ngrok basic auth 等）。PDF 可能包含敏感内容。

---

## 第一步：在 Mac 上运行纸砚PDF，找到本地服务端口

1. 启动纸砚PDF，确认它能正常打开。
2. 终端中查找监听端口（应用启动时运行）：
   ```bash
   lsof -nP -iTCP -sTCP:LISTEN
   ```
   找进程名含 纸砚PDF / Python / app 的条目，记下端口（PORT）。也可以在浏览器里打开 `http://127.0.0.1:PORT/` 查看是否是纸砚PDF 页面。
3. 用 Safari 打开 `http://127.0.0.1:PORT/` 确认界面正常。
4. 如果应用只监听 `127.0.0.1`，没关系；隧道/代理会把公网请求转发到它。

> 如果找不到明显端口或 Safari 打不开，说明它可能不是常规 HTTP 服务（或端口随机/需要 token）。把 `lsof` 输出（隐藏敏感信息）和页面现象给我，我可以帮你判断是用反向代理还是别的办法。

---

## 第二步：暴露到公网（HTTPS + 认证）

### 临时测试（无认证，仅本地/短期）
Cloudflare Tunnel 快速隧道：
```bash
brew install cloudflared
cloudflared tunnel --url http://127.0.0.1:PORT
```
输出类似 `https://随机.trycloudflare.com`，把这个地址给 iOS App 即可。注意：临时域名可能变化，且**没有登录保护**，不要放敏感文档。

### 推荐：长期 + 认证
- **Cloudflare Tunnel + Cloudflare Access**（需要 Cloudflare 账号/域名）：公网 HTTPS 地址 + 邮箱 OTP/Google 等登录。iOS 网页会先跳登录，登录后 cookie 保持。
- **ngrok**：`ngrok http http://127.0.0.1:PORT`，可在 ngrok 配置/控制台加 Basic Auth（以你版本为准）。
- 也可以在 Mac 上跑一个带 Basic Auth/密码的反向代理（Caddy/nginx）转发到 `127.0.0.1:PORT`，再把这个代理暴露出去。

### 安全清单
- 用 HTTPS（Cloudflare/ngrok 默认 HTTPS）。
- 强认证/白名单；不用时关闭 tunnel。
- 不要把完整 PDF 目录/无认证服务直接公开。
- Mac 需常开/不休眠（设置 > 电源/能量 相关），否则访问会中断。

---

## 第三步：构建 iOS 应用并导出 IPA

### 方式 A：XcodeGen（推荐，快速）
1. 安装 XcodeGen：
   ```bash
   brew install xcodegen
   ```
2. 生成项目：
   ```bash
   cd zhiyan-ios
   xcodegen generate
   ```
3. 打开 `ZhiyanWebView.xcodeproj`。
4. 选择 Signing & Team：
   - 付费 Apple Developer 账号：选择 Team。
   - 免费账号：选择 Personal Team，Bundle ID 需唯一；侧载受限（7 天有效、最多 3 个 App）。
5. 改 `project.yml` 里的 `PRODUCT_BUNDLE_IDENTIFIER`（如需），再重新 `xcodegen generate`。
6. 真机/模拟器运行，打开 App → 点齿轮 → 粘贴 HTTPS 地址 → 保存。
7. 导出 IPA：
   - Xcode：Product > Archive；在 Organizer 选择 archive，Distribute App / Export（导出 .ipa），需正确签名。
   - 或命令行归档 + export（需要 ExportOptions.plist 和签名；可按 Xcode 向导）。

### 方式 B：手动创建 Xcode 项目
1. Xcode > File > New > Project > App > SwiftUI，产品名如 `ZhiyanWebView`，Bundle ID 自己定。
2. 把 `Sources/ZhiyanWebViewApp.swift`、`ContentView.swift`、`WebViewProvider.swift` 加入 Target（确保 Target Membership 勾选）。
3. 用 `Sources/Info.plist` 替换项目 Info.plist（或把其中的 ATS 设置并入）。注意 `NSAllowsArbitraryLoads` 目前是 true，便于 HTTP 测试；生产请改 false 并用 HTTPS，或只放行具体域名。
4. 选择 Team/签名，运行到真机，设置地址，归档导出 IPA。

### 免费账户/侧载
- 免费 Apple ID 签名的 App 7 天后失效，需要用 AltStore/Sideloadly 等重新签；且同时限 3 个 App。
- 付费账户可通过 Xcode 导出稳定 IPA 分发。

---

## 一键构建 IPA（Mac）

1. 安装 XcodeGen：`brew install xcodegen`
2. 运行：
   ```bash
   cd zhiyan-ios
   TEAM_ID=你的TeamID ./build-ipa.sh
   ```
   脚本会自动 `xcodegen generate`、archive、export，输出 `build/ZhiyanWebView.ipa`。
3. 首次运行若提示签名/Team 问题，打开 Xcode 检查 Signing & Capabilities 并选择 Team；或用 Xcode Organizer 归档/导出。

`ExportOptions.plist` 目前用 `method = development`（适合直接安装/侧载，免费账号 7 天有效）。要做 Ad Hoc/App Store，修改 `method`（`ad-hoc` / `app-store-connect`）后重新导出。

## 目录

```
zhiyan-ios/
  project.yml                 # XcodeGen 配置
  Sources/
    ZhiyanWebViewApp.swift    # App 入口
    ContentView.swift         # 页面、工具栏、服务器地址设置
    WebViewProvider.swift     # WKWebView 包装、进度/返回/错误
    Info.plist                # 信息与 ATS（开发期允许 HTTP）
```

---

## 已知限制/排查

- 包装器只加载远程网页；如果纸砚PDF 的本地服务禁止远程、校验 Origin/Referer 或需要本地文件，可能出现白屏/403/上传失败。请把错误页面/日志给我。
- 手机上的文件选择/上传依赖网页的文件输入；WKWebView 一般支持，若不行可在网页/代理层调整。
- iOS 应用需要签名；我无法替你完成编译/签名/IPA 输出。
- `NSAllowsArbitraryLoads` 为开发便利开启；上线前请关闭并使用 HTTPS（或限定域名）。

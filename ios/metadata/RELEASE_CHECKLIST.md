# iOS Release Checklist — Attention Forge

## 🗺 可用市场

App Store Connect → **Pricing and Availability** → 勾选除中国大陆外所有国家/地区，手动排除以下 6 个市场：

| 排除市场 | 原因 | 日后可加回？ |
|---------|------|------------|
| 🇨🇳 中国大陆 | 需版号 + ICP 备案 | ⚠️ 需版号，难 |
| 🇻🇳 越南 | G1 游戏牌照审批 | ✅ 需代理 |
| 🇰🇷 韩国 | GRAC 评级 + 防沉迷法 | ✅ 可评 |
| 🇹🇭 泰国 | 文化部游戏内容许可证 | ✅ 可申请 |
| 🇮🇩 印尼 | 通信部正列表登记 | ✅ 可登记 |
| 🇷🇺 俄罗斯 | 游戏注册 + 数据本地化 + 支付制裁 | ❌ 不建议 |

✅ **保留 170+ 市场**，含台湾、香港、澳门、新加坡、日本、美欧等。

## ✅ 已完成

| # | 材料 | 位置 |
|---|------|------|
| 1 | **App 名** | `ios/metadata/name.txt` → *Attention Forge* |
| 2 | **副标题** | `ios/metadata/subtitle.txt` → *Forge Your Focus* |
| 3 | **App 描述** | `ios/metadata/description.txt` |
| 4 | **关键词** | `ios/metadata/keywords.txt` |
| 5 | **推广文本** | `ios/metadata/promotional_text.txt` |
| 6 | **App Icon** | ✅ 已在 `Assets.xcassets` 中 (18种尺寸) |
| 7 | **隐私政策页面** | `site/privacy.html` |
| 8 | **支持页面** | `site/support.html` |
| 9 | **隐私清单** | ✅ `PrivacyInfo.xcprivacy` 已配置 |
| 10 | **隐私政策URL** | `ios/metadata/privacy_url.txt` |
| 11 | **支持URL** | `ios/metadata/support_url.txt` |
| 12 | **营销URL** | `ios/metadata/marketing_url.txt` |
| 13 | **App版本号** | `pubspec.yaml` → `1.0.0+1` |

## ❗ 需要你手动处理

| # | 步骤 | 说明 |
|---|------|------|
| 1 | **App Store Connect 创建 App** | 登录 https://appstoreconnect.apple.com → 新建 App → Bundle ID 需先在开发者中心注册 |
| 2 | **Bundle ID 确认** | 当前使用 Xcode 变量 `$(PRODUCT_BUNDLE_IDENTIFIER)`。需要确定最终值（如 `com.yourname.attentionforge`） |
| 3 | **截图** | 需要在真机或模拟器上截取。App Store 需要：<br>- iPhone 6.5" (iPhone 14 Pro Max / 15 Pro Max): **3-4张**<br>- iPhone 5.5" (iPhone 8 Plus): **3-4张**<br>- iPad 12.9" (可选): **2-3张** |
| 4 | **部署页面** | `site/privacy.html` 和 `site/support.html` 需要托管到可访问的 URL（可用 Railway 部署静态站，或 GitHub Pages） |
| 5 | **AdMob 更换为正式 ID** | `Info.plist` 中 `GADApplicationIdentifier` 当前是 Google 测试 ID。发布前需替换为你的正式 AdMob App ID |
| 6 | **Apple Developer 账号** | 需要有效的 Apple Developer Program 会员（$99/年） |
| 7 | **证书和描述文件** | 在 Xcode 中配置签名：`Runner` Target → Signing & Capabilities → 选择你的 Team |
| 8 | **App Store Connect 截图上传** | 上传截图到对应设备尺寸的位置 |
| 9 | **审核信息** | 在 App Store Connect 中填写：<br>- 联系信息<br>- 演示账号说明（非必须，单机游戏）<br>- 是否需要审核备注 |

## 🔧 建议优先做

1. **确定 Bundle ID** 并在 Apple Developer Center 注册
2. **部署隐私/支持页面** 到可公开访问的 URL
3. **截取截图**：在 iOS 模拟器上运行游戏，使用 Command+S 截图
4. **创建 App Store Connect 记录** 并填入以上材料

## 技术栈

- Flutter 3.41.6 / Dart 3.11.4
- Flame 1.25.0 (游戏引擎)
- Riverpod 2.6.1 (状态管理)
- Hive 2.2.3 (本地存储)
- Go 1.22 (后端 API)
- PostgreSQL 16 (数据库)

## 后端

API 服务（排行榜、认证、订阅）已通过集成测试和压测验证。

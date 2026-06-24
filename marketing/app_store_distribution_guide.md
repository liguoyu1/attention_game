# BrainGymG App Store 全球分发教程

覆盖地区：全球 175+ 国家/地区
支持语言：English、简体中文、日本語、한국어

> 以下教程基于现有 `marketing/` 目录的宣发素材，按实际操作顺序排列。

---

## 一、前置准备

### 1.1 确认 App 信息

| 项目 | 值 |
|------|----|
| App Name | BrainGymG |
| Bundle ID | `com.zgcard.warringStatesCard` |
| 开发者账号 | 958186555@qq.com (QKN7CQ2AT7) / 19292192297 (N7R33K778S) |
| 正式分发签名 | V4PPRC9SN4 |
| 版本号 | 1.0.0+12（当前） |

### 1.2 素材清单

从 `marketing/` 目录各文件提取所需内容：

| 素材 | 来源文件 | 说明 |
|------|----------|------|
| App 描述（EN） | `app_description_en.md` → App Store 完整描述 | 3999 字符内 |
| App 描述（CN） | `app_description_zh.md` → 完整描述 | 简体中文 |
| App 描述（JA） | `app_description_ja.md` → 完全説明 | 日本語 |
| App 描述（KO） | `app_description_ko.md` → 전체 설명 | 한국어 |
| 宣传文本 | `promo_headlines.md` → App Store Promotional Text | 每语言 170 字符内 |
| 关键词 | `promo_headlines.md` + App Store 行业关键词 | 英文 100 字符，每语言独立 |
| 截图文案 | `screenshots_suggestions.md` | 6 张截图 × 4 语言 |
| 社媒素材 | `social_media_copy.md` | 上线后推广用 |

---

## 二、App Store Connect 配置

### 2.1 创建/更新 App 页面

**入口**：https://appstoreconnect.apple.com → My Apps → BrainGymG

### 2.2 填写 App Information

| 字段 | 值 |
|------|----|
| Name | BrainGymG |
| Subtitle | Forge Your Focus |
| Bundle ID | `com.zgcard.warringStatesCard` |
| SKU | `brain_gym_g` |
| Apple ID | 已有，确认即可 |
| Primary Language | English (UK) |

**年龄分级**：

- 进入 Age Rating 页面
- 选择 **4+**（游戏无暴力/色情内容，仅认知训练）
- 无需分级 ID（无用户生成内容、无抽奖、无医疗信息）

**定价**：

- 当前版本免费下载 + 应用内购买（IAP）
- 如果有 IAP 产品，在 **In-App Purchases** 添加对应产品

### 2.3 设置 Price Schedule

- 选择 **Free**（免费下载）
- 可用地区：全球所有市场（App Store 可覆盖全球 175 国）

---

## 三、版本页面上架信息（Version/Prepare for Submission）

### 3.1 App Store 描述（Description）

**英文（Primary Language）**：

在 App Store Connect → Version → Description 粘贴 `app_description_en.md` 中 `## App Store Full Description` 部分。

字数限制：**4000 字符**以内。当前文案约 2500 字符，安全通过。

**中文描述**：

1. 在 Version 页面往下翻到 **Localizable Information** 部分
2. 点 **Add Language** → 选择 **简体中文**
3. 粘贴 `app_description_zh.md` 中 `## App Store 完整描述` 部分

**日语描述**：

1. Add Language → **日本語**
2. 粘贴 `app_description_ja.md` 中 `## App Store 完全説明` 部分

**韩语描述**：

1. Add Language → **한국어**
2. 粘贴 `app_description_ko.md` 中 `## 앱 스토어 전체 설명` 部分

### 3.2 关键字段（Keywords）

**英文关键词**（在 Primary Language 下填写 Keywords 字段）：

从 `ios/metadata/keywords.txt` 提取，合并优化后的版本：

```
brain training,cognition,memory,reaction speed,focus,attention,N-Back,Stroop,mental workout,cognitive training,working memory,reflex
```

字数限制：**100 字符**。含逗号（逗号不计入字符数）。

**中文关键词**（中文本地化下填写）：

```
脑力训练,注意力,记忆力,反应力,认知训练,专注力,大脑锻炼,益智,思维训练,脑科学
```

**日语关键词**：

```
脳トレ,認知トレーニング,注意力,記憶力,集中力,ワーキングメモリー,Nバック,ストループ,反射神経
```

**韩语关键词**：

```
두뇌훈련,인지훈련,주의력,기억력,반응속도,집중력,N-Back,스트루프,워킹메모리
```

### 3.3 宣传文本（Promotional Text）

每个语言下填写。用于 App Store 搜索结果上方展示，字数限制 **170 字符**。

从 `promo_headlines.md` → `## App Store Promotional Text (Short)` 段落复制。

各语言版本：

EN:
```
Forge Your Focus. Science-backed brain training with 5 classic cognitive games. 10 min/day sharpens attention, memory, reaction & focus. Free, no account needed.
```

中文：
```
锻造专注力。基于认知科学的5款经典脑力游戏。每天10分钟，提升注意力、记忆力、反应力。免费，无需注册。
```

日本語：
```
集中力を鍛えよう。5つの古典的認知ゲームで脳トレ。1日10分で注意力・記憶力・反応力アップ。無料、アカウント不要。
```

한국어：
```
집중력을 단련하세요. 5가지 고전 인지 게임으로 두뇌 훈련. 하루 10분이 주의력, 기억력, 반응력을 향상. 무료, 계정 불필료.
```

### 3.4 支持 URL（Support URL）

填写用户支持页面。可以写 GitHub Issues 或自建页面：

```
https://github.com/guoyuli/attention_game/issues
```

### 3.5 营销 URL（Marketing URL）

可选，如有推广页面可填写。留空也可。

### 3.6 隐私政策 URL（Privacy Policy）

必须填写。如尚无，需要准备一个。可用 GitHub Pages 托管或第三方（如 privacypolicies.com）：

```
https://github.com/guoyuli/attention_game/blob/main/PRIVACY.md
```

---

## 四、截图上传

### 4.1 截图规格要求

| 设备 | 尺寸 | 数量 | 说明 |
|------|------|------|------|
| iPhone 6.7" (Pro Max) | 1290×2796 px | 6 张 | 主截图组 |
| iPhone 6.5" (Plus) | 1242×2688 px | 可选 | 自动缩放 |
| iPad Pro (optional) | 2048×2732 px | 可选 | 如支持 iPad |

**建议**：最少上传 **6 张 iPhone 6.7" 截图**用于所有 iPhone 尺⼨（系统自动缩放）。

### 4.2 每张截图的文案覆盖

按 `screenshots_suggestions.md` 在每个语言的截图管理页面上传对应语言的截图。如果无法为每个语言做单独截图，可以上传英文版并勾选"Use English screenshots for all languages"。

**推荐做法**：制作英文+中文两套截图（因为中文字体渲染不同），日文和韩文沿用英文截图。

### 4.3 预览视频（可选）

可上传 15-30 秒 App Preview 视频。Not required but recommended for conversion.

---

## 五、本地化（Localization）设置

### 5.1 添加二次语言

在 App Store Connect → App Information → Primary Language 旁边点 **Add Language**：

1. 添加 **简体中文（Simplified Chinese）**
2. 添加 **Japanese（日本語）**
3. 添加 **Korean（한국어）**

### 5.2 为每个语言填写内容

每个语言的 Localization 页面需填写：

| 字段 | 填写来源 |
|------|----------|
| App Description | 对应语言描述文件 |
| Keywords | 对应语言关键词 |
| Promotional Text | `promo_headlines.md` 对应语言段落 |
| Screenshots | 截图文件（可共用英文截图） |
| What's New | 同上（见下文） |

### 5.3 应用名称翻译（可选）

在 App Store，app 名称可以每个语言不同：

| 语言 | 显示名称 |
|------|----------|
| English | BrainGymG |
| 简体中文 | BrainGymG（或⚠️品牌名保持原名） |
| 日本語 | BrainGymG |
| 한국어 | BrainGymG |

> **建议**：品牌名保持统一 `BrainGymG` 在所有语言一致，利于品牌认知。

---

## 六、版本发布说明（What's New in This Version）

**英文**：
```
Initial release with 5 cognitive training games, daily challenges, weekly tournaments, friend challenges, brain age metric & AI training plans.
```

**中文**：
```
首个版本，包含5种认知训练游戏、每日挑战、每周锦标赛、好友挑战、大脑年龄评估和AI训练计划。
```

**日本語**：
```
初版リリース。5つの認知トレーニングゲーム、デイリーチャレンジ、ウィークリートーナメント、友達チャレンジ、脳年齢指標、AIトレーニングプランを搭載。
```

**한국어**：
```
최초 출시. 5가지 인지 훈련 게임, 데일리 챌린지, 주간 토너먼트, 친구 챌린지, 두뇌 나이 평가 및 AI 훈련 계획을 제공합니다.
```

---

## 七、审核注意事项（Review Notes）

### 7.1 需要勾选的选项

在 Version → App Review Information → **Sign-In Required**

- 选择 **No**（不要求登录，app 无需账号即可使用全部功能）

### 7.2 Review Notes（审核备注）

如果 app 有需要审核人员注意的操作，在此说明。本 app 如有以下情况需备注：

```
No account is required. All features are accessible without login.
Game levels use interstitial and rewarded ads via Google AdMob.
```

如果 app 有 IAP，说明 IAP 测试账号。

### 7.3 常见被拒风险

| 风险点 | 对策 |
|--------|------|
| 4.0 Design: 截图与 app 实际界面不符 | 确认截图（特别是游戏界面截图）与运行版本一致 |
| 5.1.1 Privacy: 未提供隐私政策 | 必须有隐私政策 URL |
| 3.1.1 IAP: 使用非 IAP 支付 | 确认没有通过微信/支付宝等第三方支付 |
| 2.1 App Completeness: 崩溃/Bug | 提交前用 TestFlight 全面测试 |
| Ads (4.7): 广告遮挡内容 | 确认广告位置不遮挡游戏交互区域 |
| 5.2.1 Intellectual Property | 不要使用任何未授权的字体/图片/音效 |

### 7.4 Accelerate Review（加速审核）

提交后在 Review 页面可申请加急审核（每年 2 次免费额度）。仅在修 Bug 或紧急上线时使用。

---

## 八、使用 Xcode Cloud 或 Transporter 上传构建

### 8.1 通过 Xcode 归档上传

```bash
# 1. 清理构建
flutter clean
flutter pub get

# 2. 构建归档
cd ios
flutter build ios --release

# 3. 在 Xcode 中 Archive
open ios/Runner.xcworkspace
# Product → Archive → Distribute App → App Store Connect
```

### 8.2 通过 Transporter.app 上传（备选）

1. 在 Xcode Archive → Export → 导出 .ipa 文件
2. 打开 Transporter.app
3. 登录开发者账号
4. 拖入 .ipa 文件 → 验证 → 提交

### 8.3 使用 Command Line（fastlane 方式）

如果配置了 fastlane：

```bash
fastlane deliver --description "marketing/app_description_en.md" ...
```

本仓库尚未配置 fastlane，建议后续加入自动化上架。

---

## 九、提交审核（Submit for Review）

1. 在 Version 页面最上方点击 **Add for Review**（或 Save → Submit for Review）
2. 确认所有必填项已填完（绿色勾号）
3. 确认出口合规信息（通常选择 Yes → No 答完问卷）
4. 提交后状态变为 **Waiting for Review**

### 审核周期

- 标准审核：4-48 小时
- 新上架：通常 1-3 天
- 更新版本：通常 1-2 天

### 审核状态跟踪

App Store Connect → My Apps → BrainGymG → 选择版本 → 看顶部状态栏。

---

## 十、上线后的推广行动清单

### 10.1 社媒发布

从 `social_media_copy.md` 选取帖文发布于：

| 平台 | 帖文 |
|------|------|
| X/Twitter | Post 1（Launch）— EN |
| 小红书 | 种草笔记 1 或 2 |
| 抖音 | 15 秒或 30 秒口播脚本 |
| Instagram | Short Form Caption |
| 微信群/朋友圈 | 简短分享文案 |

### 10.2 Push 推送配置

上架后在 App Store Connect → App Store → Feature 页面可申请编辑推荐。

### 10.3 用户评价管理

- 在 `ios/metadata/` 目录下的 `app_review_reply.md` 已有英文评价回复模板
- 定期监控 App Store Connect → Ratings & Reviews
- 及时回复用户反馈

### 10.4 版本更新迭代

后续版本更新时：

1. 更新 `marketing/` 对应文案
2. 按上述流程重复 二 → 八
3. 特别是 `What's New` 需要写清楚改动

---

## 附录：文件索引

| 文件路径 | 用途 |
|----------|------|
| `marketing/README.md` | 目录索引 |
| `marketing/app_description_en.md` | 英文 App Store 描述 |
| `marketing/app_description_zh.md` | 中文 App Store 描述 |
| `marketing/app_description_ja.md` | 日文 App Store 描述 |
| `marketing/app_description_ko.md` | 韩文 App Store 描述 |
| `marketing/social_media_copy.md` | 社媒宣发文案（多语言+多种格式） |
| `marketing/promo_headlines.md` | Taglines、推送文案、短描述 |
| `marketing/screenshots_suggestions.md` | 截图文案覆盖 |
| `ios/metadata/description.txt` | 当前 iOS 元数据（旧版，建议替换） |
| `ios/metadata/keywords.txt` | 当前关键词（建议按本文更新） |
| `ios/metadata/promotional_text.txt` | 当前宣传文本 |

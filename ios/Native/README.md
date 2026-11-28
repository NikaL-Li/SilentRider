# 译路畅通 · iPhone 原生客户端

当前工程为 **1.0（build 1）**，SwiftUI，目标为 iOS 18.2 及以上的 iPhone。根目录保留独立的[浏览器 / PWA 客户端](../../README.md)。

## 在 Mac 上运行

1. 安装包含 iPhone 模拟器运行时的完整 Xcode。本次公开快照以 Xcode 自带的 iOS 27.2 模拟器 SDK 编译验证；最低部署版本不代表所有旧版 Xcode 均能编译最新界面 API。
2. 从仓库根目录执行 `open ios/Native/YLCTNative.xcodeproj`，选择 **YLCTNative** 和一台 iPhone 模拟器，点击运行。项目文件已提交，不需要先生成工程。
3. 在模拟器中将[演示订单](../../docs/ios/media/demo-order.jpg)拖入照片图库。进入「我要取餐 → 识别取餐截图」选择它，随后去「我要送餐」核对同一单。见[逐项验收](../../docs/ios/acceptance.md)。
4. 真机运行时在 Signing & Capabilities 选择自己的 Team 和可用的 Bundle Identifier。本仓库不提供面向公众安装的签名 IPA。

命令行验证构建（在本目录）：

```sh
xcodebuild -project YLCTNative.xcodeproj -scheme YLCTNative \
  -destination 'generic/platform=iOS Simulator' build
```

## 服务与隐私

- App 默认请求既有 HTTPS 服务。账户、天气、壁纸和订单识别入口位于 [Models.swift](Sources/Models.swift)，常用语合成入口位于 [CustomPhrases.swift](Sources/CustomPhrases.swift)。自建后端时这两处均应指向自己的 HTTPS 服务；服务密钥只在服务器配置。
- 系统照片选择器只交给 App 本次所选图片。识图通常先将该图上传后端，失败或无可用订单时才尝试本机 Vision；当前没有承诺每次都仅在设备处理。公开演示只用虚构订单。
- 固定预设直接读取随包 WAV，自定义常用语在添加或修改时在线生成后保存本机，临时文字由系统朗读。现场转写使用系统语音识别，是否能离线取决于设备和语言支持。
- 通话辅助需系统权限、相关设置和兼容通话。状态条不是对端收到音频的回执。实时字幕显示由 iPhone 系统负责，App 不读取蜂窝通话下行音频、也不保存通话录音。
- 记录页统计本机确认送达的订单；Web 的云端地址簿和订单同步不等于 iOS 本机记录已同步。

## 源码与测试

| 从哪里看 | 负责什么 |
|---|---|
| [RootView](Sources/RootView.swift)、[HomeView](Sources/HomeView.swift) | 引导、首页、入口与导航 |
| [Sheets](Sources/Sheets.swift)、[Models](Sources/Models.swift)、[AppState](Sources/AppState.swift) | 表单、OCR 分单、号码判断、同步回填 |
| [DialogueView](Sources/DialogueView.swift)、[CallInjection](Sources/CallInjection.swift)、[SpeechRecognizer](Sources/SpeechRecognizer.swift) | 面对面文字、语音播报、现场转写、电话状态 |
| [CustomPhrases](Sources/CustomPhrases.swift)、[资源清单](Tests/BundledReplyManifest.json) | 内置与自定义音频、双声、混合排序 |
| [OnboardingView](Sources/OnboardingView.swift)、[LiveCaptionGuide](Sources/LiveCaptionGuide.swift) | 首次引导、字幕教程和手动重播 |

[模型与资源检查](Tests/README.md)可直接从本目录运行；[UI 测试](Tests/UI/README.md)使用脚本生成单独的测试工程。运行 UI 测试应选择测试专用模拟器。

## 图片署名

首页离线青岛照片《俯瞰青岛港湾》的照片与摄影者信息见 [Pexels 原作](https://www.pexels.com/photo/16154628/) / [Pexels License](https://www.pexels.com/license/)。演示订单为人工排版的虚构数据；教程图片取自模拟器系统设置界面。

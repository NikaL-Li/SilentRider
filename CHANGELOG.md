# Changelog

译路畅通（英文代号 SilentRider）由三位协作者接力迭代。

## iOS 1.0（build 1）— 2026-11-28 · 原生源码快照

与 Web 的 `v1.0.0` 独立编号；不代表 App Store 上架。这里记录当前可构建的骑手版，原有 Web 标签与贡献记录保留。

- **订单：** 相册选图、云 OCR 和本机 Vision、分单选择、取送双页回填；地图核对和防止尾号误拨。
- **沟通：** 面对面双向文字、现场转写、即时系统播报、大字牌；电话状态条与四步系统字幕引导。
- **音频：** 10 条内置回复 × 男女声，添加自定义回复时生成两份音频，预设与自定义混排；可视进度与完成提示。
- **入口与验收：** 离线首图、可收起的首页、可重看的引导、本机订单记录；新增可复用样单与模拟器演示。
- [逐版更新和源码对比](docs/ios/iterations.md) · [运行原生工程](ios/Native/README.md)

## iOS 0.x 开发快照

| 版本 | 本版新增 |
|---|---|
| [iOS 0.1.0](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v0.1.0) · 手机通话验证原型 | 在 iPhone 里打开原有配送网页，增加原生通话注入开关和权限状态。 |
| [iOS 0.2.0](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v0.2.0) · 骑手工作台原生化 | 用 SwiftUI 重做首页、取餐、送餐和沟通页面，核心操作不再依赖内嵌网页。 |
| [iOS 0.2.1](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v0.2.1) · 面对面双向聊天 | 对方的话转成文字后，骑手可以在同一页打字，让手机读出回复。 |
| [iOS 0.3.0](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v0.3.0) · 订单地址带进沟通 | 送餐表单增加地图地址核对、联系顾客和号码确认，只有尾号时不允许拨打。 |
| [iOS 0.4.0](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v0.4.0) · 自定义双声常用语 | 支持添加、编辑、删除和试听自己的常用语；同一句分别生成男声与女声，并保存到本机。 |
| [iOS 0.4.1](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v0.4.1) · 通话状态条与混合排序 | 电话页收起大块说明，改为紧凑状态条；点开可看权限、开关和等待通话等状态。 |
| [iOS 0.5.0](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v0.5.0) · 首次使用引导 | 首次打开增加分步引导，介绍沟通、订单操作和权限；支持跳过。 |
| [iOS 0.5.1](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v0.5.1) · 看得见的播放进度 | 播报时可看到进度、已播时间和结束状态，听不到声音也能判断是否播完。 |
| [iOS 0.6.0](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v0.6.0) · 常用回复离线即播 | 固定 10 条常用回复的男女声共 20 个 WAV 随 App 打包，首次使用也不需要在线生成。 |

## Web v1.0.0 — 2026-11-08

**正式版 · @hejioxue、@IREXS-JPG、@NikaL-Li**

- 统一 SilentRider 品牌与项目结构；
- 修复连续点击语音时多次 TTS 叠加播放的竞态：最新点击打断旧播放；
- 首页重排：天气 → 送餐/取餐 → 大字牌 → 演示；
- 删除标题下的冗余解释文案；
- 记录页：近 30 天 + 近 7 天/本月/今年合计；
- 整理 README、AUTHORS、CHANGELOG、贡献指南与 Release 说明。

## v0.1.3 — 2026-11-08

**@NikaL-Li · 产品化整合**

- 登录、多用户、订单记录、地址簿云同步；
- 高德定位/天气、城市壁纸、每日 5 张轮播；
- 腾讯云 OCR + 本地 Tesseract 兜底；
- 取餐→送餐同步、双地址订单解析；
- Ubuntu + Cloudflare Tunnel 部署；
- 移动端 UI/文案收敛。

## v0.1.2 — 2026-11-08

**@IREXS-JPG · 语音与 TTS**

- 接入模型与音色选型；
- 数字读法规则多轮迭代（手机号、取餐码、楼层）；
- 男/女声切换；
- 修复端口占用问题。

## v0.1.0 — 2026-11-08

**@hejioxue · 初始原型**

- 首个可运行版本「传声」；
- 语音识别、预设话术、TTS；
- 大字举牌；
- 演示引导。

# 译路畅通 · iOS 版本迭代

每个版本号均可点进独立的 GitHub Release，查看本版新增功能与源码。0.x 为按留存工程整理的开发快照，正式版保持 iOS 1.0（build 1）。 每个源码标签对应不同的工程快照，没有改写 App 内的版本字段或原有发布日期。

| 版本 | 本版新增 | 对照源码 |
|---|---|---|
| [iOS 0.1.0](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v0.1.0) · 手机通话验证原型 | 在 iPhone 里打开原有配送网页，增加原生通话注入开关和权限状态。 加入测试语句和系统设置入口，可在兼容真机通话里核对是否能听见。 | [查看改动](https://github.com/NikaL-Li/SilentRider/compare/8f55356..ios-v0.1.0) |
| [iOS 0.2.0](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v0.2.0) · 骑手工作台原生化 | 用 SwiftUI 重做首页、取餐、送餐和沟通页面，核心操作不再依赖内嵌网页。 加入本机送达记录、权限管理、天气和壁纸入口。 | [查看改动](https://github.com/NikaL-Li/SilentRider/compare/ios-v0.1.0..ios-v0.2.0) |
| [iOS 0.2.1](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v0.2.1) · 面对面双向聊天 | 对方的话转成文字后，骑手可以在同一页打字，让手机读出回复。 新增「请对方打字」和草稿放大；已开启聆听时，播报前暂停收音，结束后按条件恢复。 | [查看改动](https://github.com/NikaL-Li/SilentRider/compare/ios-v0.2.0..ios-v0.2.1) |
| [iOS 0.3.0](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v0.3.0) · 订单地址带进沟通 | 送餐表单增加地图地址核对、联系顾客和号码确认，只有尾号时不允许拨打。 分开首页和订单的入口：从首页用过面对面，下一单送餐仍默认电话沟通，地址与备注随单保留。 | [查看改动](https://github.com/NikaL-Li/SilentRider/compare/ios-v0.2.1..ios-v0.3.0) |
| [iOS 0.4.0](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v0.4.0) · 自定义双声常用语 | 支持添加、编辑、删除和试听自己的常用语；同一句分别生成男声与女声，并保存到本机。 电话及面对面可复用已保存的回复；生成不完整时保留原数据。 | [查看改动](https://github.com/NikaL-Li/SilentRider/compare/ios-v0.3.0..ios-v0.4.0) |
| [iOS 0.4.1](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v0.4.1) · 通话状态条与混合排序 | 电话页收起大块说明，改为紧凑状态条；点开可看权限、开关和等待通话等状态。 增加直接排序入口：预设和自定义可任意穿插拖动，松手保存，重启后顺序仍在。 | [查看改动](https://github.com/NikaL-Li/SilentRider/compare/ios-v0.4.0..ios-v0.4.1) |
| [iOS 0.5.0](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v0.5.0) · 首次使用引导 | 首次打开增加分步引导，介绍沟通、订单操作和权限；支持跳过。 在「我的」增加重新打开引导的入口；日常使用无须重复完成教程。 | [查看改动](https://github.com/NikaL-Li/SilentRider/compare/ios-v0.4.1..ios-v0.5.0) |
| [iOS 0.5.1](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v0.5.1) · 看得见的播放进度 | 播报时可看到进度、已播时间和结束状态，听不到声音也能判断是否播完。 整页保留一个完整播放状态区，常用语按钮只保留颜色推进，减少重复提示和刷新卡顿。 | [查看改动](https://github.com/NikaL-Li/SilentRider/compare/ios-v0.5.0..ios-v0.5.1) |
| [iOS 0.6.0](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v0.6.0) · 常用回复离线即播 | 固定 10 条常用回复的男女声共 20 个 WAV 随 App 打包，首次使用也不需要在线生成。 面对面输入即时走系统语音；常用回复常驻。新增自定义语句时生成双声，保存成功只提示、不自动播放。 | [查看改动](https://github.com/NikaL-Li/SilentRider/compare/ios-v0.5.1..ios-v0.6.0) |
| [iOS 1.0](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v1.0) · 取送订单双页识图 | 一张图同时填好取餐与送餐，支持多单选择、云 OCR 与设备 Vision 回退。 首页换为可收起的大图，实时字幕教程配有设置截图、定位放大和手动重播。 | [查看改动](https://github.com/NikaL-Li/SilentRider/compare/ios-v0.6.0..ios-v1.0) |

## 当时的界面

| 0.2.1 · 双向聊天 | 0.4.0 · 自定义语音 | 0.4.1 · 混排 | 0.5.0 · 引导 |
|---|---|---|---|
| <img src="media/versions/ios-v0.2.1.jpg" width="180" alt="双向文字对话"> | <img src="media/versions/ios-v0.4.0.jpg" width="180" alt="为一条回复准备男女声"> | <img src="media/versions/ios-v0.4.1.jpg" width="180" alt="内置与自定义语音混排"> | <img src="media/versions/ios-v0.5.0.jpg" width="180" alt="首次引导"> |

[正式版 74 秒功能演示](media/demo.mp4) · [订单识图验收](acceptance.md) · [Web 历史与协作者](../开发历程.md)

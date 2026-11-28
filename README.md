# 译路畅通 · SilentRider

译路畅通是为听障配送骑手做的沟通工具。骑手从相册选一张订单截图，取餐页得到店名和取餐码，送餐页得到目的地和备注；到了现场，可以把对方说的话转成文字，也可以打字让手机说出来。

**[看 74 秒 iPhone 功能演示](docs/ios/media/demo.mp4)** · **[打开 iOS 工程](ios/Native)** · **[体验网页版](https://ylct.lzc2006.cn/)** · **[看逐版更新](docs/开发历程.md)** · **[版本发布](https://github.com/NikaL-Li/SilentRider/releases)**

| iPhone 首页 | 同一张截图：取餐 | 同一张截图：送餐 |
|:--:|:--:|:--:|
| <img src="docs/ios/media/home.jpg" width="230" alt="海岸壁纸首页，下方是面对面沟通和取送餐入口"> | <img src="docs/ios/media/pickup.jpg" width="230" alt="星河咖啡店的取餐码 A123 和商家地址"> | <img src="docs/ios/media/delivery.jpg" width="230" alt="云帆公寓 A 栋 15 楼，四位尾号不可拨打"> |

## 从一张订单截图开始

1. **识别一次，填好两页。** 在「我要取餐」或「我要送餐」选图；同一单有两站时同时回填。识别出多单先选单，当前表单已有内容时先确认替换。地址、取餐码、电话尾号分别保存。
2. **带着订单去沟通。** 送餐页能核对地图搜索地址，完整号码确认后可拨；只有尾号就禁用电话按钮。进入电话沟通本身不会拨号或播音。首页「开始沟通」始终是独立的面对面入口。
3. **选择最合适的表达方式。** 面对面时可以开麦看转写、请对方在屏幕上打字，或自己输入让手机立即朗读。需要安静时，输入的同一句话可以直接变成大字牌。播放状态和结束提示都看得见。
4. **让高频回复离线可用。** App 自带 10 条回复、20 份男女声音频。自己添加一句话时生成并保存两份 MiMo 音频，添加成功不自动播放；预设与自定义可以放在一起排序。
5. **电话辅助分两边。** 骑手说给对方听，使用兼容通话中的系统音频注入，状态条可展开核对；骑手看对方的话，使用 iPhone 系统实时字幕，App 内有四步图解。App 不录取对方的蜂窝通话音频。

想自己复现？从相册导入这张[虚构演示订单](docs/ios/media/demo-order.jpg)，对照[验收步骤和预期字段](docs/ios/acceptance.md)。

## 两个客户端如何分工

| | Web / PWA | iPhone 原生 App |
|---|---|---|
| 运行 | 浏览器直接打开，可添加到主屏幕 | SwiftUI 原生页面；用 Xcode 运行 |
| 截图 | 服务端识别，历史版本多单取首单 | 服务端 OCR + 设备 Vision 回退；识别到多单可选择 |
| 语音 | 浏览器能力及服务端合成，兼容性随浏览器变化 | 临时文字走系统语音；固定回复读本地音频；支持系统通话注入 |
| 记录 | 登录后支持订单和地址簿云同步 | 确认送达后在本机记单，可撤销；不把本机记录描述为云同步 |
| 入口 | [Web 使用与部署](docs/项目介绍与使用说明.md) | [构建与运行](ios/Native/README.md) |

## iOS 版本迭代

每个版本号均可点进独立的 GitHub Release，查看本版新增功能与源码。0.x 为按留存工程整理的开发快照，正式版保持 iOS 1.0（build 1）。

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
| [iOS 1.0](https://github.com/NikaL-Li/SilentRider/releases/tag/ios-v1.0) · 取送订单双页识图 | 一张图同时填好取餐与送餐，支持多单选择、云 OCR 与设备 Vision 回退。 |

[逐版对比与历史截图](docs/ios/iterations.md) · [全部 Releases](https://github.com/NikaL-Li/SilentRider/releases)

### 更早的 Web / PWA 版本

| 版本 | 本版新增 |
|---|---|
| [Web v0.1.0](https://github.com/NikaL-Li/SilentRider/releases/tag/v0.1.0) · 传声 | @hejioxue 完成单文件原型：识别对方语音、点话术播报、全屏举牌。 |
| [Web v0.1.2](https://github.com/NikaL-Li/SilentRider/releases/tag/v0.1.2) · 模型与声音 | @IREXS-JPG 接入 TTS，调整取餐码和手机号读法，支持男女声。 |
| [Web v0.1.3](https://github.com/NikaL-Li/SilentRider/releases/tag/v0.1.3) · 跑单工具 | @NikaL-Li 接入订单、账户、天气和 OCR，把取送地址和公网部署串起来。 |
| [Web v1.0.0](https://github.com/NikaL-Li/SilentRider/releases/tag/v1.0.0) · 网页正式版 | 三人合并版本；解决连点时声音叠播，完善首页、订单统计和交付文档。 |

## 运行与参与

- **iOS：** 在 Mac 上打开 `ios/Native/YLCTNative.xcodeproj`，选择 iPhone 模拟器运行。日常演示无需签名或拨真实电话。[真机、在线依赖及测试说明](ios/Native/README.md)
- **Web：** 在仓库根目录运行 `python3 server.py`，打开 `http://127.0.0.1:8818`。云 OCR、天气、MiMo 需要在服务端配置相应密钥；见[环境配置示例](deploy/ylct.env.example)和[部署手册](docs/Ubuntu部署.md)。
- **维护：** [贡献指南](CONTRIBUTING.md) · [路线图](ROADMAP.md) · [安全反馈](SECURITY.md) · [MIT 代码许可](LICENSE)。首页青岛照片[摄影来源](ios/Native/README.md#图片署名)。

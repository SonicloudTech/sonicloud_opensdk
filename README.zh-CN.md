<h1 align="center">声云 Ai Recorder</h1>

<p align="center">
  <a href="https://github.com/SonicloudTech/sonicloud_opensdk/forks"><img src="https://img.shields.io/github/forks/SonicloudTech/sonicloud_opensdk?color=8ae8ff&amp;labelColor=black&amp;style=flat-square" alt="Forks"></a>
  <a href="https://github.com/SonicloudTech/sonicloud_opensdk/stargazers"><img src="https://img.shields.io/github/stars/SonicloudTech/sonicloud_opensdk?color=ffcb47&amp;labelColor=black&amp;style=flat-square" alt="Stars"></a>
  <a href="https://github.com/SonicloudTech/sonicloud_opensdk/releases/latest"><img src="https://img.shields.io/github/release-date/SonicloudTech/sonicloud_opensdk?labelColor=black&amp;style=flat-square" alt="Release date"></a>
  <a href="https://github.com/SonicloudTech/sonicloud_opensdk/releases/latest"><img src="https://img.shields.io/github/v/release/SonicloudTech/sonicloud_opensdk?color=369eff&amp;labelColor=black&amp;logo=github&amp;style=flat-square" alt="Release"></a>
</p>

<p align="center"><strong>语言 / Language:</strong> 简体中文 | <a href="README.md">English</a></p>

> 一张录音卡片，一套完整的 BLE 接入方案。

声云 Ai Recorder 是面向硬件厂商、软件开发者和行业集成商的开源示例项目。我们以 **录音卡片硬件** 为核心产品，同时开放录音卡 BLE 通讯协议 SDK、跨平台接入示例和桌面端 Demo，帮助团队从“连接设备”快速走到“录音、传输、转写和业务落地”。

<img src="DOC/img/录音卡片.png" alt="声云录音卡片" width="480" style="max-width: 100%; height: auto;">

## 项目定位

本项目提供“标准 BLE 指令 + 厂商适配层 + 跨平台 SDK 封装”的录音硬件接入参考。录音卡负责采集和保存音频，SDK 负责 BLE 会话、协议收发、设备状态和数据流管理，应用负责业务 UI、音频解码、存储、转写及行业集成。杰理、蓝讯、炬芯、BK 等方案的服务 UUID、特征值、分包方式和私有命令差异收敛在适配层，应用开发者面向统一接口接入不同硬件。

本仓库提供四类资源：

| 资源                 | 适用对象                        | 内容                                             |
| ------------------ | --------------------------- | ---------------------------------------------- |
| 移动端 SDK            | Android、iOS、鸿蒙及 Flutter 开发者 | 平台封装、蓝牙搜索连接、录音控制、实时音频、文件传输、Wi-Fi、OTA、设备信息和事件回调 |
| Windows/macOS Demo | PC 应用和工具开发者                 | Python BLE 协议实现、命令行 REPL、Web 控制台、可复用离线 ASR/TTS |
| 协议与测试资料            | 需要深度定制的团队                   | BLE GATT、帧格式、CRC、文件下载、录音事件和兼容策略                |
| 集成与方案文档            | 硬件方案商、App 团队和项目评审人员         | 三端 SDK 集成流程，以及标准 BLE 指令 SDK 的技术方案说明            |

## 能做什么

- 为 Android、iOS、HarmonyOS 和 Flutter 应用提供统一的扫描、连接、录音控制和设备事件入口
- 处理实体按键发起的开始、暂停、继续、停止请求，并由 App 确认后执行
- 接收 16 kHz、单声道、Opus 裸字节实时音频，交给应用自己的解码、播放、ASR 或会议纪要服务
- 获取录音文件列表，按文件名和 offset 分段下载、断点续传、校验、落盘和删除
- 获取电量、容量、固件版本、SN、授权码、录音状态、时长、增益等设备信息
- 通过 BLE 控制设备 Wi-Fi 热点，再以 Wi-Fi/TCP 传输录音文件或固件；纯 BLE 不承担 OTA 固件传输
- 在 Windows/macOS Demo 中完成扫描、连接、巡检、录音控制、文件下载、试听和转写验证
- 提供独立的 sherpa-onnx 离线 Voice Engine，包含 SenseVoice ASR、Kokoro 中英文 TTS、模型清单、SHA-256 校验，以及 Flutter/Android/iOS 移动端桥接入口
- 以标准命令和 VendorAdapter 适配新芯片、新型号及行业 App，减少硬件和应用的重复联调

<br>

## 目录导航

```text
recorder/
├── pnote-android-sdk/                  # Android AAR
├── pnote-ios-sdk/                      # iOS 静态库与头文件
├── pnote-harmony-sdk/                  # 鸿蒙 HAR SDK
├── pnote-flutter-sdk/                  # 纯 Dart Flutter 插件（BLE 协议全实现 + 实时音频流 + 文档）
├── pnote-sdk-flutter-demo-main/        # Flutter 联调 Demo（旧版，基于原生 SDK）
├── pnote-flutter-project/              # Flutter App 工程（新版：录音 + 实时转写 + AI 纪要/思维导图）
├── pnote-web-win&Mac-demo/             # BLE 命令行与 Web Demo
│   ├── recorder/                       # 协议、BLE、设备会话和 Web 后端
│   ├── web/                            # 前端页面
│   ├── tests/                          # 协议与设备模拟测试
│   └── docs/协议.md                    # CB08 通讯协议 V1.0
├── DOC/                                  # 产品文档与图片
│   ├── img/
│   │   ├── 录音卡片.png                   # 产品图片
│   │   ├── 硬件参数.png                   # 硬件参数图
│   │   └── 微信.png                      # 联系二维码
│   └── 声云录音产品参数表.xlsx
├── SDK/SDK 集成引导.docx                 # SDK 集成流程与平台接入引导
├── demo.mp4                            # 演示视频
└── LICENSE                             # MIT License
```

## 五分钟运行桌面 Demo

[查看桌面 Demo 快速启动指南](pnote-web-win%26Mac-demo/QUICKSTART.zh-CN.md)

<br>

## 移动端接入

开始接入前，请先阅读 [SDK 集成引导（Word）](SDK/SDK%20%E9%9B%86%E6%88%90%E5%BC%95%E5%AF%BC.docx)，了解权限、依赖、初始化、回调、音频处理、文件续传和 OTA 验收流程。

### Flutter 联调工程

**纯 Dart 插件（推荐）**——`pnote-flutter-sdk/` 基于 flutter_blue_plus 用纯 Dart 实现完整 BLE 协议，不依赖任何原生 SDK。直接从本仓库引入：

```yaml
pnote_flutter_sdk:
  git:
    url: https://github.com/SonicloudTech/sonicloud_opensdk.git
    path: pnote-flutter-sdk
```

覆盖扫描连接、设备信息、录音控制、实时 opus 音频流（`recordDataStream`）、文件列表/下载/删除，以及与 iOS 端对齐的 AppJson 兼容层。完整 API 与协议 cmd 说明见 [README](SDK/pnote-flutter-sdk/README.md)。

**旧版联调 Demo（基于原生 SDK）**：

```bash
cd pnote-sdk-flutter-demo-main
flutter pub get
flutter run
```

请使用真机验证蓝牙、录音、Wi-Fi 和 OTA。核心入口是 `lib/provider_record_pen.dart`，详见 [Flutter Demo README](pnote-sdk-flutter-demo-main/README.md)。

## 协议实现要点

- 分层结构：App/业务层 → SDK 核心与状态机 → 标准 BLE 协议层 → VendorAdapter 厂商适配层 → 硬件固件
- BLE GATT 参考：Service `0xAE20`；写特征 `AE21`；数据通知 `AE22`；按键通知 `AE23`
- 通用帧：`MAGIC(0x5A) + SEQ + CRC-16/XMODEM + LEN + TYPE/CMD/PARAMS`；按长度缓存、校验、去重、重组并关联请求应答
- 通知数据支持半帧、多帧、噪声和跨包重组；数据通知与按键通知使用独立解析缓存，发送端按 MTU 分片并保持帧内顺序
- 关键命令覆盖设备信息、电量容量、录音状态、文件列表/下载、时间同步、按键响应、Wi-Fi 状态、参数设置和 OTA 状态；未知命令应返回可识别错误
- 文件列表以 `finish=1` 或平台 SDK 的完成状态作为结束条件；下载使用 4 字节小端 `offset`，应用应校验文件大小和音频可解码性
- 实时录音和文件回调是 Opus 裸字节，基本参数为 16 kHz、单声道、40 字节/帧、20 ms；SDK 不负责解码或生成 WAV 头
- OTA 先由 BLE 完成模式和环境控制，再由 Wi-Fi/TCP 传输固件；升级前检查电量、版本和 TCP 状态，任一链路断开应停止任务并等待恢复

协议字段、命令表、真实抓包帧和兼容策略见 [docs/协议.md](pnote-web-win%26Mac-demo/docs/%E5%8D%8F%E8%AE%AE.md)。

## 集成建议

1. 先用桌面 Demo 对真实样机完成扫描、连接、时间同步、巡检和至少一个文件下载。
2. 移动端按目标系统申请蓝牙权限；初始化 SDK 后注册设备事件、实时录音和文件数据回调，再开始扫描。
3. 使用扫描事件返回的连接标识发起连接；连接成功后先同步时间，再读取电量、容量、版本和文件列表。
4. 把回调转换到应用自己的事件队列或状态管理层，方法调用只代表请求提交，业务完成以异步事件为准。
5. 音频按 40 字节 Opus 帧交给独立解码任务；文件按完成状态收尾、记录 offset，并校验大小和可解码性后再展示。
6. OTA 仅在 Wi-Fi/TCP 建链、版本需要更新且电量不低于 20% 时执行；升级中 BLE 或 Wi-Fi 断开都应标记失败，不要无条件重发完整固件。
7. 硬件新增芯片或型号时优先扩展 VendorAdapter、能力位和版本协商，不要让厂商私有字段渗透到 App 业务层。
8. 云端 ASR 密钥、设备授权码和真实录音不得硬编码或提交到仓库；日志和抓包应脱敏。

## 适用场景

适用于会议记录、采访采集、课堂培训、内容创作、巡检记录、智能硬件配套 App、企业礼赠录音设备，以及需要将杰理、蓝讯、炬芯、BK 等方案快速接入同一 App 的软硬件联合项目。硬件方案商可复用标准适配契约，应用团队可复用跨平台业务模型，双方共同扩展录音硬件产品生态。

<br>

## 硬件适配与技术支持

硬件接入可按“能力确认 → VendorAdapter 适配 → SDK 集成 → 真机联调”的流程推进。硬件方案侧提供芯片能力、BLE 服务/特征和私有命令信息，适配层负责将差异映射到标准接口；App 团队再使用 Android、iOS、HarmonyOS 或 Flutter 接口完成业务集成。接入前请准备目标设备、固件版本、协议资料和测试场景，以便确认功能范围并安排联调。

<img src="DOC/img/微信.png" alt="微信" width="200" style="max-width: 100%; height: auto;">

<br>

**商务与技术联系：** [xu_heng_yu@sinicloud.com](mailto:xu_heng_yu@sinicloud.com)

如需获取硬件规格、样机、鸿蒙 SDK、协议完整版、微信二维码或技术支持资料，请联系 **安徽声云**（官网：[sinicloud.com](https://www.sinicloud.com/)）。咨询时请说明目标平台、预计数量和应用场景。

[声云录音产品参数表（Excel）](DOC/声云录音产品参数表.xlsx)

## 许可与使用边界

仓库示例代码以 [MIT License](LICENSE) 发布。AAR、静态库、HAR、固件、设备私有协议和部分文档可能包含声云或厂商专有内容，不等同于全部开源，具体使用、再分发和商用范围以随包说明及双方商务协议为准。接口字段、命令编号和行为以最新 SDK、固件、协议版本及真机联调结果为准；SDK 不替代应用侧的 Opus 解码、文件存储、权限管理或安全控制。请勿将私有协议用于未获授权的硬件或产品。

具体字段、接口行为和兼容性以仓库中的协议文档、SDK 版本及真实设备联调结果为准。

<br>

## 相关仓库

| 仓库 | 说明 |
| --- | --- |
| [mouse-sdk](https://github.com/SonicloudTech/mouse-sdk) | 跨平台智能鼠标 SDK，通过 C ABI 提供 USB HID 和 BLE 接入，支持按键事件与音频。 |
| [mouse-mcp](https://github.com/SonicloudTech/mouse-mcp) | 面向兼容 uMouse 设备的 Windows x64 MCP 服务，提供 USB HID 控制和语音听写。 |
| [dsh-sonicloud-device](https://github.com/SonicloudTech/dsh-sonicloud-device) | DeepSeek Harness 智能鼠标插件，支持语音打字、翻译、搜索和 AI 对话。 |
| [sonicloud-open-hardware](https://github.com/SonicloudTech/sonicloud-open-hardware) | K001 可编程键盘及 M2、X5 语音鼠标的固件和硬件设计资料。 |

原 `uMouse/` 目录的迁移说明见 [uMouse/README.md](uMouse/README.md)。

## 反馈与问题

提交问题时请附上操作系统与版本、目标平台、SDK/Demo 版本、设备固件版本、复现步骤，以及必要的日志或收发帧 hex。涉及真实设备数据时，请先脱敏序列号、地址、授权码和录音内容。

## 鸣谢

[AtomGit](https://atomgit.com/SonicloudTech/sonicloud_opensdk):荣获 AtomGit 官方 G-Star 优质项目认证

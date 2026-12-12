# SileroVAD 链接说明（非双声道设备不需要导入）

SDK 交付包含 `libPNote.a`、`PNode.h` 和已签名的 [SileroVAD.xcframework.zip](SileroVAD.xcframework.zip)。SileroVAD 支持 iOS 15.1 及以上的 arm64 真机。模型、隐私清单和许可证都在框架内。

## 接入工程

1. 在宿主 App target 的 **Build Phases → Link Binary With Libraries** 中加入 `libPNote.a`。在 Objective-C 源文件或 Swift Bridging Header 中导入 `PNode.h`。
2. 解压 ZIP，在宿主 App target 的 **General → Frameworks, Libraries, and Embedded Content** 中添加整个 `SileroVAD.xcframework`，选择 **Embed & Sign**。XCFramework 的供应商签名随包交付，Xcode 构建时会用客户的签名身份签署嵌入 App 的框架。
3. 构建真机版 App，确认 `AppName.app/Frameworks/SileroVAD.framework/` 下同时有 `silero_vad.onnx` 和 `PrivacyInfo.xcprivacy`。L09 进入贴合模式后，可收到骨麦检测结果。

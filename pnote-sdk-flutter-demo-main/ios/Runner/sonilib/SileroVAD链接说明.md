# SileroVAD 链接说明
仅productType = 201需要添加

App 使用右声道人声检测（VAD）时需要集成 [SileroVAD.xcframework](SileroVAD.xcframework/)。该框架支持 iOS 15.1 及以上的 arm64 真机，内含模型、隐私清单和许可证。

## 接入工程

1. 在宿主 App target 的 **Build Phases → Link Binary With Libraries** 中加入 `libPNote.a`。在 Objective-C 源文件或 Swift Bridging Header 中导入 `PNode.h`。
2. 如果 SDK 交付的是 ZIP 文件，先解压得到 `SileroVAD.xcframework`。在宿主 App target 的 **General → Frameworks, Libraries, and Embedded Content** 中添加整个 `SileroVAD.xcframework`，选择 **Embed & Sign**。XCFramework 的供应商签名随包交付，Xcode 构建时会用客户的签名身份签署嵌入 App 的框架。
3. 构建真机版 App，确认 `AppName.app/Frameworks/SileroVAD.framework/` 下同时有 `silero_vad.onnx` 和 `PrivacyInfo.xcprivacy`。支持手机贴合检测时，可在进入贴合状态后验证 `deviceStereoAudioData:sourceType:data:` 的右声道人声检测结果。

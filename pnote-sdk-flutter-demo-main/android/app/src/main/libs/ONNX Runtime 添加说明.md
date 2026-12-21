# Android SDK 接入 ONNX Runtime
仅productType = 201需要添加

SDK AAR 提供 Silero 人声检测模型和 VAD 原生库。**宿主 App 负责提供 Sherpa-ONNX 使用的 ONNX Runtime `1.28.2`**。SDK 支持 `arm64-v8a` 和 `armeabi-v7a`，请为宿主发布的每个受支持 ABI 提供对应的 `libonnxruntime.so`。

## 添加运行库

宿主若已通过 Sherpa-ONNX 打包同一份 `1.28.2` 运行库，可直接复用。最终 APK 中每个 ABI 只保留一份 `libonnxruntime.so`。宿主已有其他版本时，先将使用 ONNX Runtime 的各组件对齐到同一构建版本，再打包。

需要手动添加时，下载并解压 `onnxruntime-android-1.28.2.zip`，按下表复制对应文件。表中以 `app` 为宿主 Android 应用模块名。 [ONNX Runtime 1.28.2 Android 发行包](https://github.com/csukuangfj/onnxruntime-libs/releases/download/v1.28.2/onnxruntime-android-1.28.2.zip)

| ABI | 压缩包内路径 | 宿主工程中的路径 |
| --- | --- | --- |
| `arm64-v8a` | `jni/arm64-v8a/libonnxruntime.so` | `app/src/main/jniLibs/arm64-v8a/libonnxruntime.so` |
| `armeabi-v7a` | `jni/armeabi-v7a/libonnxruntime.so` | `app/src/main/jniLibs/armeabi-v7a/libonnxruntime.so` |

## 验证 APK

构建宿主 APK 后，用以下命令查看包内的运行库。将 `path/to/host.apk` 替换为待发布的 APK 路径。

```bash
unzip -Z1 path/to/host.apk 'lib/*/libonnxruntime.so'
```

确认结果覆盖宿主发布的 ABI。例如，64 位 ARM APK 应包含 `lib/arm64-v8a/libonnxruntime.so`。若日志出现 `dlopen failed` 并提示找不到 `OrtGetApiBase`，从最终 APK 解压出对应 ABI 的 `.so`，用 Android NDK 的 `llvm-readelf --dyn-syms --wide` 确认它导出 `OrtGetApiBase@@VERS_1.28.2`。

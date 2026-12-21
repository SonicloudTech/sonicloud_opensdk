# Android SDK 开发文档

本文介绍 App 如何集成 Android SDK、调用公开接口并处理回调。JSON 回调使用 `cmd` 区分事件，`state` 表示本次回调是否正常，具体操作结果以 `data` 中的结果字段为准。

[English SDK guide](Android-SDK-Guide.en.md) · [Demo README](../../../../../README.md)

## 一、集成 SDK

将 SDK 的 AAR 文件复制到 App 模块的 `src/main/libs/`，并在模块的 Gradle 配置中添加 AAR 和依赖。

```groovy
dependencies {
    implementation fileTree(dir: 'src/main/libs', include: ['*.aar', '*.jar'])

    implementation 'com.polidea.rxandroidble2:rxandroidble:1.17.2'
    implementation 'io.reactivex.rxjava2:rxandroid:2.1.1'
    implementation 'io.reactivex.rxjava2:rxjava:2.2.8'

    implementation 'com.squareup.retrofit2:retrofit:2.5.0'
    implementation 'com.squareup.retrofit2:adapter-rxjava2:2.5.0'
    implementation 'com.squareup.retrofit2:converter-gson:2.5.0'
    implementation 'com.squareup.retrofit2:converter-scalars:2.5.0'

    implementation "io.reactivex.rxjava3:rxjava:3.1.8"

    implementation 'org.greenrobot:eventbus:3.3.1'
    implementation 'org.greenrobot:greendao:3.2.2'
    implementation 'com.koushikdutta.async:androidasync:3.1.0'
}
```

启用右声道人声检测（VAD）时，按说明添加或复用宿主 App 的 ONNX Runtime。 [ONNX Runtime 接入说明](<ONNX Runtime 添加说明.md>)

## 二、SDK 初始化

调用 `PNote.init(Context context, DeviceDataListener listener)` 初始化 SDK。`context` 可传 App 或 Activity 的上下文。`PNote` 和 `DeviceDataListener` 位于 `com.wind.pnote.ui`。

| 回调                                                               | 返回内容                  |
| ---------------------------------------------------------------- | --------------------- |
| `onDeviceDataEvent(String data)`                                 | JSON 操作结果和设备事件        |
| `onDeviceRecordData(byte[] data)`                                | 实时录音的 Opus 音频         |
| `onDeviceFileData(byte[] data)`                                  | 文件传输的 Opus 音频         |
| `onDeviceStereoAudioData(int type, int sourceType, byte[] data)` | 双声道录音的左声道数据或右声道人声检测结果 仅productType = 201需要添加|

## 三、接口与回调

### 1、扫描与连接

| 操作     | SDK 接口                                       | 结果        |
| ------ | -------------------------------------------- | --------- |
| 开始扫描   | `startSearch()`                              | `cmd="1"` |
| 停止扫描   | `stopSearch()`                               |           |
| 连接设备   | `connectDevice(String name, String address)` | `cmd="2"` |
| 查询连接状态 | `isDeviceConnected()`                        | `cmd="2"` |
| 断开连接   | `closeConnect()`                             | `cmd="2"` |

扫描与连接事件通过 `onDeviceDataEvent` 返回。收到扫描事件后，将 `data.name` 和 `data.address` 原样传给连接接口。`data.productType` 是 SDK 返回的产品类型字符串。

```json
{
  "cmd": "1",
  "state": "0",
  "data": {
    "name": "Soni Recorder",
    "address": "00:11:22:33:44:55",
    "productType": "<SDK 返回值>"
  }
}
```

连接事件返回设备的 `name`、`address` 和 `connect_state`。在 `data.connect_state` 中，`"true"` 表示已连接，`"false"` 表示已断开。设备关机等原因导致连接中断时，SDK 也会上报断开事件。

```json
{
  "cmd": "2",
  "state": "0",
  "data": {
    "name": "Soni Recorder",
    "address": "00:11:22:33:44:55",
    "connect_state": "true"
  }
}
```

#### AuthKey 认证

以下接口用于支持 AuthKey 的设备，调用前需完成 SDK 初始化并保持蓝牙连接。

```java
/// 蓝牙连接后进行 AuthKey 认证
public static void authkeyConnect(String authkey);
```

`authkey` 为 64 位十六进制字符，对应 32 字节密钥；允许大小写十六进制字符、可选的 `0x` / `0X` 前缀和首尾空白。前缀不计入 64 位长度，传入字符串即可，由 SDK 校验。

Android SDK 对无效参数抛出 `IllegalArgumentException`。

结果通过 `onDeviceDataEvent(String data)` 异步返回：

| 方法             | cmd | data 字段       | 功能                |
| -------------- | --- | ------------- | ----------------- |
| authkeyConnect | 31  | authkey_state | 使用设备当前 AuthKey 认证 |

认证结果格式示例：

```json
{
  "cmd": "31",
  "state": "0",
  "data": {
    "authkey_state": "0"
  }
}
```

`data.authkey_state` 为十进制字符串，`"0"` 表示认证成功，`"1"` 表示认证失败。

调用示例：

```java
// 在蓝牙连接成功回调后调用，示例值需替换成设备当前 AuthKey。
String authkey = "00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff";
PNote.authkeyConnect(authkey);
```

认证使用设备当前 AuthKey，调用 `authkeyConnect` 后需等待设备回调（`cmd=31`）并确认认证成功，再执行需要认证的操作。

#### 修改与重置 AuthKey

修改和重置 AuthKey 都按以下步骤操作。

1. 通过蓝牙连接设备。
2. 使用设备当前的 AuthKey 调用 `authkeyConnect`，等待 `cmd=31` 回调并确认认证成功。
3. 保持蓝牙连接，调用 `ResetAuthkey` 修改为新的 AuthKey，或调用 `UnbondAuthkey` 解绑并重置为出厂默认 AuthKey。

```java
/// 修改为新的 AuthKey，参数格式及无效参数处理同 authkeyConnect
public static void ResetAuthkey(String authkey);

/// 解除绑定并恢复出厂默认 AuthKey
public static void UnbondAuthkey();
```

方法名区分大小写。结果通过 `onDeviceDataEvent(String data)` 异步返回：

| 方法            | cmd | data 字段       | 功能                |
| ------------- | --- | ------------- | ----------------- |
| ResetAuthkey  | 32  | authkey_state | 修改设备 AuthKey      |
| UnbondAuthkey | 33  | authkey_state | 解绑并恢复出厂默认 AuthKey |

三个 AuthKey 回调使用同一 JSON 结构。`data.authkey_state` 为十进制字符串，`"0"` 表示对应操作成功，`"1"` 表示失败。App 应检查该字段确认结果。

设备确认操作成功后，修改或重置将在下一次蓝牙连接时生效。下次连接后，修改过的设备使用新 AuthKey 认证，重置过的设备使用出厂默认 AuthKey 认证。

**修改 AuthKey 时，请提示用户牢记并妥善保管新的认证码。认证码丢失后无法找回。**

#### 设备名称设置与复位

```java
/// 设置设备名称
public static void SetDeviceName(String name);

/// 恢复出厂默认设备名称
public static void ResetDeviceName();
```

`name` 仅支持 2-16 位英文字母或数字（`[A-Za-z0-9]`），调用前在 App 侧校验。

结果通过 `onDeviceDataEvent(String data)` 返回，设置名称的 `cmd=25`，复位名称的 `cmd=26`，共用以下格式：

```json
{
  "cmd": "25",
  "state": "0",
  "data": {
    "device_name_state": "0"
  }
}
```

`device_name_state`：`0` 表示成功，`1` 表示失败。

#### 重置设备

```java
/// 重置设备
public static void RestDevice();

// 调用示例（方法名以 SDK 的 RestDevice 为准）
PNote.RestDevice();
```

重置结果通过 `onDeviceDataEvent(String data)` 异步返回，`cmd=35`：

```json
{
  "cmd": "35",
  "state": "0",
  "data": {
    "reset_device_state": "0"
  }
}
```

`state`：`0` 表示正常，非 `0` 表示异常。`reset_device_state`：`0` 表示重置成功，`1` 表示重置失败。

Demo 在“设置设备名”后提供“重置”按钮，Flutter 通过 `resetDevice` 通道调用此方法，收到回调后在页面日志显示重置结果。调用通道返回仅表示已调用 SDK，设备执行结果以 `cmd=35` 回调为准。

### 2、录音

    /// 获取录音笔录音状态
    public static void getRecordState();
    
    结果在onDeviceDataEvent接口返回，json格式：
    {
      "cmd":"cmd",
      "state":"state",
      "data":
      {
        "recordState":" recordState"
      }
    }
    说明：
    名称    描述
    cmd    标记：9
    state    标记：0 表示正常，非0表示异常
    recordState    1  小机在录音状态 2小机不在录音状态
    
    
    /// 获取录音笔正在录音中时候的录音文件名称
    public static void getFileNameOnlyRecording();
    
    结果在onDeviceDataEvent接口返回，json格式：
    {
      "cmd":"cmd",
      "state":"state",
      "data":
      {
        "recordName":" recordName"
      }
    }
    说明：
    名称    描述
    cmd    标记：11
    state    标记：0 表示正常，非0表示异常
    recordName    文件名称
    
    
    ///获取当前录音时长，当录音笔设备是在录音状态的时候
    public static void getTimeOnlyRecording();
    
    结果在onDeviceDataEvent接口返回，json格式：
    {
      "cmd":"cmd",
      "state":"state",
      "data":
      {
        "recordTime":" recordTime"
      }
    }
    说明：
    名称    描述
    cmd    标记：10
    state    标记：0 表示正常，非0表示异常
    recordTime    当前录音时长，按秒为单位
    
    
    ** 由app端发起
    
    /// 启动录音
    public static void startRecord();
    
    /// 支持麦克风选择时，指定麦克风并开始录音
    public static void startRecord(int boneMic);
    
    参数 boneMic：
    0：关闭骨麦，开启数字麦。
    1：开启骨麦，关闭数字麦。
    其他值会抛出 IllegalArgumentException。
    
    调用示例（Java）：
    PNote.startRecord(0); // 使用数字麦开始录音
    PNote.startRecord(1); // 使用骨麦开始录音，与上一行二选一调用
    
    原无参数 startRecord() 接口保留；带参数接口的录音状态和实时音频回调沿用下方说明。
    
    /// 暂停录音
    public static void pauseRecord();
    
    /// 继续录音
    public static void continueRecord() ;
    
    /// 停止录音
    public static void stopRecord();
    
    结果在onDeviceDataEvent接口返回，录音json交互：
    格式：
    {
      "cmd":"cmd",
      "state":"state",
      "data":
      {
        "record_state":"record_state",
        "fileName":"fileName"
      }
    }
    说明：
    名称    描述
    cmd    标记：3
    state    标记：0 表示正常，非0表示异常
    record_state    0表示没有在录音或者停止录音，1表示正在录音， 2 暂停
    fileName  文件名
    
    单声道录音数据在onDeviceRecordData接口返回，数据是opus格式，16k，40字节一帧；
    
    ** 由录音笔点击按键发起
    
    当录音笔连接上app的时候，用户点击录音笔的录音按键进行录音，暂停录音、继续录音、保存录音等操作的时候，app端需要返回对应响应，录音笔才会进入对应的操作；
    
    //为了区别app后台及前台，发送app当前状态给录音笔； 1 app进入前台  2 app进入后台，此方法需实现
    public static void sendAppShowState(int state);
    
    /// 返回按键开始录音
    public static void startBtnBackRecord();
    
    /// 返回按键暂停录音
    public static void pauseBtnBackRecord();
    
    /// 返回按键继续录音
    public static void continueBtnBackRecord();
    
    /// 返回按键停止录音
    public static void stopBtnBackRecord() ;
    
    
    录音笔按钮按键json数据：
     格式：
    {
      "cmd":"cmd",
      "state":"state",
      "data":
      {
        "event":"event"
      }
    }
    说明：
    名称    描述
    cmd    标记：8
    state    标记：0 表示正常，非0表示异常
    event    开始录音  1  保存录音 3  暂停录音 5  继续录音 7
    
    当app收到event为1的时候，表示录音笔请求进入录音，app做完成UI及逻辑处理后，调用startBtnBackRecord函数，录音笔进入开始录音操作；
    当app收到event为3的时候，表示录音笔请求停止录音，app做完成UI及逻辑处理后，调用stopBtnBackRecord函数，录音笔进入停止录音操作；
    当app收到event为5的时候，表示录音笔请求暂停录音，app做完成UI及逻辑处理后，调用pauseBtnBackRecord函数，录音笔进入暂停录音操作；
    当app收到event为7的时候，表示录音笔请求继续录音，app做完成UI及逻辑处理后，调用continueBtnBackRecord函数，录音笔进入继续录音操作；

#### 双声道音频回调

SDK 识别到双声道输入后，通过 `DeviceDataListener.onDeviceStereoAudioData(int type, int sourceType, byte[] data)` 返回数据。`sourceType=0`（`AUDIO_SOURCE_REALTIME`）表示实时录音，`sourceType=1`（`AUDIO_SOURCE_FILE`）表示离线文件传输。

| `type`                          | `sourceType` | `data`                                                                                        |
| ------------------------------- | ------------ | --------------------------------------------------------------------------------------------- |
| `0`（`AUDIO_REALTIME_LEFT_MONO`） | `0`          | 实时录音的左声道。每次返回一个可变长度的 48 kHz、20 ms 裸单声道 Opus 包。                                                |
| `1`（`AUDIO_FILE_LEFT_MONO`）     | `1`          | BLE 或 Wi-Fi 离线文件的左声道，格式与实时左声道相同。                                                              |
| `2`（`AUDIO_RIGHT_VAD_RESULT`）   | `0`          | 实时通话人声检测结果。`data` 为单字节数组，`data[0]` 的 `0` 表示无人声，`1` 表示有人声，`2` 表示检测不可用（例如 Android 7.0 以下或推理失败）。 |

离线续传的 `offset` 按原始录音文件的字节位置计算。

构建 SDK 时可通过 `pnote.forwardStereoChannelDebug` 启用 `onDeviceStereoChannelDebugData` 的左右声道调试回调。

#### 手机贴合状态

支持手机贴合检测时，SDK 通过 `DeviceDataListener.onDeviceDataEvent(String data)` 返回贴合状态，`cmd` 为 `"104"`，`state="0"` 表示正常回调。以下示例表示已贴合手机。

```json
{
  "cmd": "104",
  "state": "0",
  "data": {
    "mode": "1"
  }
}
```

| `data.mode` | 含义    |
| ----------- | ----- |
| `"0"`       | 未贴合手机 |
| `"1"`       | 已贴合手机 |

### 3、文件操作

    /// 获取文件列表
    public static void getRecordFileList();
    录音文件名列表json交互：
    格式：
    {
      "cmd":"cmd",
      "state":"state",
      "data":
      [
        {
          "size":"size",
          "time":"time",
          "name":"name"
        }
      ]
    }
    说明：
    名称    描述
    cmd    标记：4
    state    标记：0 表示正常，非0表示异常
    finish    标记：0 表示正在传输，1表示传输完成
    size    文件大小，字节
    time    文件时长，秒
    name    文件名
    
    
    /// 开始传输录音文件，参数fileName  文件名，非空， 参数offset，偏移量，从哪里开始传递，如果整个文件传输，可以传递为0
    public static void startGetFile(String fileName, int offset);
    
    /// 开始传输录音文件  参数fileName  文件名，非空， 参数offset，偏移量，从哪里开始传递，参数end，传递到哪里截止，end 要比offset 大
    public static void startGetFileByFromToEnd(String fileName, int offset, int end);
    
    /// 停止传输录音文件  参数fileName  文件名，非空，
    public static void stopGetFile(String fileName);
    
    结果在onDeviceDataEvent接口返回，文件传输数据json格式：
    {
      "cmd":"cmd",
      "state":"state",
      "data":
      {
        "record_file_state":"record_file_state",
        "name":"name"
      }
    }
    说明：
    名称    描述
    cmd    标记：5
    state    标记：0 表示正常，非0表示异常
    record_file_state    0：传输完成； 1：文件不存在； 2：offset过大（预留）； 3：其他停止 4 : 传输中 5: stopGetFile方法停止
    name    文件名称
    
    
    ///删除录音笔文件   参数文件名，文件名非空
    public static void deleteReordFile(String fileName);
    
    ///删除全部录音笔文件
    public static void deleteAllReordFile();
    
    结果在onDeviceDataEvent接口返回，删除单个和删除全部文件json格式：
    {
      "cmd":"cmd",
      "state":"state",
      "data":
      {
        "delete_state":"delete_state"
      }
    }
    说明：
    名称    描述
    cmd    标记：14
    state    标记：0 表示正常，非0表示异常
    delete_state    0：成功； 1：失败；

### 4、WIFI操作管理（建议使用快速连接设备 Wi-Fi）

    /// 获取是否连接上设备WiFi
    public static void getDeviceWiFiState();
    操作成功后，会在cmd 12的接口返回WiFi状态；
    /// 获取WiFi热点是否被手机连接上
    public static void getWiFiHotspotState();
    操作成功后，会在cmd 12的接口返回WiFi状态:4 有手机连接设备WiFi热点   5当前没有手机连接设备WiFi热点
    /// 打开WiFi（建议使用快速连接设备 Wi-Fi）
    public static void openWiFi();
    操作成功后，会在cmd 12的接口返回WiFi状态:0表示WiFi热点打开 1 表示WiFi热点关闭
    /// 关闭WiFi
    public static void closeWiFi();
    操作成功后，会在cmd 12的接口返回WiFi状态:0表示WiFi热点打开 1 表示WiFi热点关闭
    /// 连接WiFi（建议使用快速连接设备 Wi-Fi）
    public static void connectDeviceWiFi();
    操作成功后，会在cmd 12的接口返回WiFi状态：2表示WiFi连接成功，3表示WiFi断开连接
    /// 断开WiFi
    public static void disconnectDeviceWiFi();
    操作成功后，会在cmd 12的接口返回WiFi状态：2表示WiFi连接成功，3表示WiFi断开连接
    
    结果在onDeviceDataEvent接口返回，格式：
    {
        "cmd":"cmd",
        "state":"state",
        "data":
        {
            "wifi_state":" wifi_state",
            "wifiName":" wifiName"
        }
    }
    说明：
    名称    描述
    cmd    标记：12
    state    标记：0 表示正常，非0表示异常
    wifi_state    WiFi状态，0表示WiFi热点打开 1 表示WiFi热点关闭 2表示WiFi连接成功，3表示WiFi断开连接  4 有手机WiFi连接  5当前没有手机连接设备WiFi热点
    wifiName    Wifi名称
    
    当手机连接上设备WiFi热点的时候，设备也会主动推送cmd为12的json数据:4 有手机连接设备WiFi热点；

#### 快速连接设备 Wi-Fi（需要断开Wi-Fi或连接失败需调用 disconnectDeviceWiFi + closeWiFi）

当前 SDK 的快速连接仅提供以下三参数方法，不再提供无参或双参重载。有密码和无密码热点均调用此方法，无密码时将 `password` 传为空字符串 `""`。

调用前保持蓝牙连接；需要认证的设备先完成 AuthKey 认证。SDK 打开设备热点、连接热点并建立 TCP，结果通过现有 `cmd=12` 回调返回。只有 `data.wifi_state=2` 才表示 TCP 连接成功，热点打开或手机加入热点的回调不能作为文件传输就绪条件。

```java
/// 打开设备热点并自动连接，指定超时时间（单位：秒）及热点密码
public static void quickConnectDeviceWiFi(String password, int wifiTimeout, int tcpTimeout);
```

`wifiTimeout` 为快速连接总超时，`tcpTimeout` 为单次 TCP 连接超时。两个参数必须大于 0 且不超过 2147483 秒，并且 `wifiTimeout > tcpTimeout`；否则 SDK 抛出 `IllegalArgumentException`。

宿主 App 需完成对应 Android 版本要求的蓝牙、定位及附近 Wi-Fi 权限授权，并处理系统可能弹出的网络连接确认。

```java
// 连接有密码的热点
PNote.quickConnectDeviceWiFi("12345678", 30, 10);
// 连接无密码热点，密码必须传入空字符串
PNote.quickConnectDeviceWiFi("", 30, 10);
```

`password` 为设备热点当前密码；连接无密码热点时传入空字符串 `""`。Demo 点击“一键连接WiFi”后弹出与“密码连接”相同的密码输入框，允许留空；确认后将密码原样传入 SDK，取消则不发起连接。2-16个字符[英文、数字]

#### 设置设备热点密码

```java
public static void SetWifiPassword(String password);
```

`password` 为 8-16 个字符。调用前保持蓝牙连接；热点已经开启时，新密码在下次开启热点时生效。Android SDK 对无效密码抛出 `IllegalArgumentException`。

结果通过 `onDeviceDataEvent(String data)` 返回：

```json
{
  "cmd": "34",
  "state": "0",
  "data": {
    "wifi_password_state": "0"
  }
}
```

`wifi_password_state` 是十进制结果字符串，`"0"` 表示设置成功，`"1"` 表示失败。收到成功回调后，新密码在下次开启热点时生效。

此接口修改的是设备自身热点密码；下方直传 Wi-Fi 接口的 `password` 是设备连接外部网络时使用的密码。

#### Wi-Fi 直传配置

以下接口用于支持 Wi-Fi 直传的设备，调用前保持蓝牙连接。`ssid`、`password` 和上传 URL 使用 UTF-8 编码，单个字段不得超过 65535 字节。

```java
/// 设置设备直传网络的 SSID 和密码
public static void SetWifi(String ssid, String password);

/// 设置音频直传服务器上传 URL
public static void SetRemoteURL(String remoteUrl);

/// 复位直传 Wi-Fi 参数
public static void ResetWifi();

/// 获取当前直传 Wi-Fi 的 SSID 和连接状态
public static void GetWifi();
```

设置 SSID / 密码的结果 `cmd=27`，设置上传 URL 的结果 `cmd=28`，共用以下格式：

```json
{
  "cmd": "27",
  "state": "0",
  "data": {
    "wifi_direct_state": "0"
  }
}
```

`wifi_direct_state`：`0` 表示设置成功，`1` 表示设置失败。`cmd=27` 和 `cmd=28` 均使用此字段。

复位参数的回调格式：

```json
{
  "cmd": "29",
  "state": "0",
  "data": {}
}
```

查询当前直传 Wi-Fi 的回调格式：

```json
{
  "cmd": "30",
  "state": "0",
  "data": {
    "ssid": "OfficeWiFi",
    "status": "0"
  }
}
```

`ssid` 为当前直传 Wi-Fi 名称，`status` 为连接状态（`0` 表示成功，`1` 表示失败），此字段仅用于 `cmd=30`。设置参数成功后，可调用查询接口确认设备的直传网络状态。

### 5、固件升级

#### 传入固件文件

以下是 Demo 使用 Wi-Fi 升级 `.ufw` 固件的流程。结果通过 `onDeviceDataEvent` 返回。

1. 确认电量高于 20%，并等待 `cmd="12"` 的 `data.wifi_state="2"`。
2. 调用 `getDeviceVersionCode()`，从 `cmd="18"` 读取 `data.versionCode`（例如 `"0001"`）。目标固件版本高于当前版本时继续。
3. 调用 `requestDeviceGotoOtaMode()` 并等待 `cmd="19"`。`data.prepareState` 为 `"0"` 或 `"3"` 时可以升级，`"1"` 表示设备无法进入升级模式（例如存储空间不足），`"2"` 表示升级所需的连接未建立。
4. 调用 `sendOtaFile(byte[] data)`，一次传入完整固件文件。通过 `cmd="20"` 的 `data.progress` 和 `data.total` 读取当前进度和总字节数。传输期间蓝牙或 Wi-Fi 断开时，设备退出升级模式。
5. 等待 `cmd="21"`。`data.receiveState="0"` 表示文件已接收、设备准备重启，`"1"` 表示文件传输失败。设备重启后重新连接蓝牙，再次查询版本号并与目标版本比较。

#### 传入固件下载地址

调用 `getBKHDVersion()` 查询当前版本。需要升级时，通过 `setBK_UPGRADEHD(String url)` 传入设备能访问的 HTTP 或 HTTPS 下载地址。下载响应需提供 `Content-Length`。文件名有特殊字符时，对 URL 路径中的文件名部分做百分号编码后传入完整地址。

处理 `cmd="41"` 回调中的 `data.type` 和 `data.value`，这两个字段均为字符串。

| `data.type` | `data.value` 的含义           |
| ----------- | -------------------------- |
| `"1"`       | 当前固件版本                     |
| `"8"`       | 下载地址设置结果，`"0"` 成功，`"1"` 失败 |
| `"9"`       | 下载进度百分比，范围为 0–100          |
| `"10"`      | 固件校验结果，`"0"` 成功，`"1"` 失败   |

```json
{"cmd":"41","state":"0","data":{"type":"9","value":"70"}}
```

升级完成后重新查询固件版本，与目标版本比较以确认结果。

### 6、心跳与设备设置

#### 设备心跳

设备支持心跳时可调用以下接口，调用前需保持蓝牙连接。

```java
/// 设置设备是否发送心跳：0 关闭，1 开启
public static void setHeartbeatDataState(int state);

/// 收到 cmd=101 后回复设备心跳
public static void sendBackHeartbeatData();
```

`setHeartbeatDataState` 仅接受 `0` 或 `1`，其他值抛出 `IllegalArgumentException`。

| SDK 回调 `cmd` | 含义           |
| ------------ | ------------ |
| `"101"`      | 收到设备心跳       |
| `"102"`      | 收到设备心跳开关设置结果 |

心跳通过 `onDeviceDataEvent(String data)` 返回：

```json
{
  "cmd": "101",
  "state": "0",
  "data": {}
}
```

在 `DeviceDataListener.onDeviceDataEvent` 中处理心跳的示例：

```java
JSONObject event = new JSONObject(data);
if ("101".equals(event.optString("cmd"))
        && "0".equals(event.optString("state"))) {
    PNote.sendBackHeartbeatData();
}
```

示例使用 `org.json.JSONObject`，解析异常由回调实现处理。App 需自行接入心跳回复逻辑；Demo 在 Flutter 的 `RecordPenProvider` 收到 `cmd=101` 后按“自动回复”开关调用回复接口，默认开启自动回复。

开关设置示例（按需二选一调用）：

```java
PNote.setHeartbeatDataState(1); // 开启设备心跳
PNote.setHeartbeatDataState(0); // 关闭设备心跳
```

设备通过 `cmd=102` 返回开关状态，例如开启后的回调：

```json
{
  "cmd": "102",
  "state": "0",
  "data": {
    "heartbeat_state": "00"
  }
}
```

`heartbeat_state` 为设备当前状态：`"00"` 表示开启，`"01"` 表示关闭。注意它与调用参数的含义不同：传入 `1` 开启，对应回调 `"00"`；传入 `0` 关闭，对应回调 `"01"`。顶层 `state` 表示回调状态，需结合 `heartbeat_state` 确认实际开关状态。

部分回调的 `data` 可能为空对象，App 应兼容字段缺失；此时不能从回调读取设备当前开关值。Demo 会使用当前待确认的设置值，并在 5 秒内未收到应答时显示超时。此超时是 Demo 的等待策略。

Demo 的“设备发送”和“自动回复”分别控制设备心跳开关、App 是否回复心跳。连接状态变化时 Demo 将“设备发送”的界面状态重置为开启，该界面初值不代表新收到设备状态回调。

#### 设备信息与设置

    /// 连接成功后同步时间，AuthKey 认证成功后再调用一次。
    public static void syncTime();
    
    ///获取电池电量
    public static void getCBC();
    
    结果在onDeviceDataEvent接口返回，格式：
    {
      "cmd":"cmd",
      "state":"state",
      "data":
      {
        "cbc":"cbc"
      }
    }
    说明：
    名称    描述
    cmd    标记：6
    state    标记：0 表示正常，非0表示异常
    cbc    电量百分比  0~100 电量百分比   110   充电中
    
    
    ///获取SN码
    public static void getSn();
    格式：
    {
      "cmd":"cmd",
      "state":"state",
      "data":
      {
        "sn":"sn"
      }
    }
    说明：
    名称    描述
    cmd    标记：7
    state    标记：0 表示正常，非0表示异常
    sn    sn码
    
    
    /// 获取容量大小
    public static void getDeviceCapacity();
    
    结果在onDeviceDataEvent接口返回，容量数据返回
    格式：
    {
      "cmd":"cmd",
      "state":"state",
      "data":
      {
        "residueSpace":"residueSpace",
        "totalSpace":"totalSpace"
      }
    }
    说明：
    名称    描述
    cmd    标记：13
    state    标记：0 表示正常，非0表示异常
    residueSpace    剩余空间，KB
    totalSpace    总空间，KB
    
    
    /// 获取当前增益
    public static void getDeviceGain();
    结果在onDeviceDataEvent接口返回，格式：
    {
      "cmd":"cmd",
      "state":"state",
      "data":
      {
        "gain":"gain"
      }
    }
    说明：
    名称    描述
    cmd    标记：15
    state    标记：0 表示正常，非0表示异常
    gain    1：低   2：中   3：高
    
    /// 设置当前增益  参数：gain 值：1：低   2：中   3：高
    public static void setDeviceGain(int gain);
    结果在onDeviceDataEvent接口返回，格式：
    {
      "cmd":"cmd",
      "state":"state",
      "data":
      {
        "gain_state":"gain_state "
      }
    }
    说明：
    名称    描述
    cmd    标记：16
    state    标记：0 表示正常，非0表示异常
    gain_state    0：成功； 1：失败；
    
    ///获取版本号
    public static void getDeviceVersion();
    结果在onDeviceDataEvent接口返回，格式：
    {
      "cmd":"cmd",
      "state":"state",
      "data":
      {
        "version":"version"
      }
    }
    说明：
    名称    描述
    cmd    标记：17
    state    标记：0 表示正常，非0表示异常
    version    版本号，字符串
    
    
    /// 获取当前设备是否低功耗录音模式，此函数主要是用于长时间续航
    public static void getDeviceLowPowerRecordMode();
    结果在onDeviceDataEvent接口返回，格式：
    {
      "cmd":"cmd",
      "state":"state",
      "data":
      {
         "low_power_state":"low_power_state"
      }
    }
    说明：
    名称    描述
    cmd    标记：22
    state    标记：0 表示正常，非0表示异常
    low_power_state    0 不是  1是
    
    
    /// 设置当前设备低功耗录音模式  1是进入低功耗，0 是退出低功耗
    public static void setDeviceLowPowerRecordMode(int state);
    
    结果在onDeviceDataEvent接口返回，格式：
    {
      "cmd":"cmd",
      "state":"state",
      "data":
      {
          "low_power_state":" low_power_state "
      }
    }
    说明：
    名称    描述
    cmd    标记：23
    state    标记：0 表示正常，非0表示异常
    low_power_state    0：设置成功； 1：设置失败；

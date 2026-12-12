//
//  PNode.h
//  PNode
//
//  Created by hMac on 2023/11/7.
//

#import <Foundation/Foundation.h>





#pragma mark -   🟧WindBleDelegate 代理

typedef NS_ENUM(NSInteger, PNoteAudioSource) {
    PNoteAudioSourceRealtime = 0,
    PNoteAudioSourceFile = 1,
};

typedef NS_ENUM(NSInteger, PNoteStereoAudioType) {
    PNoteStereoAudioRealtimeLeftChannel = 0,
    PNoteStereoAudioOfflineLeftChannel = 1,
    PNoteStereoAudioRightVADResult = 2,
    /// 旧版实时和离线音频类型名，当前数据均为左声道。
    PNoteStereoAudioMixedMono = PNoteStereoAudioRealtimeLeftChannel,
    PNoteStereoAudioOriginalStereo = PNoteStereoAudioOfflineLeftChannel,
    /// 保留旧版离线调试类型值，SDK 不再发送这两种事件。
    PNoteStereoAudioFileLeftChannel = 3,
    PNoteStereoAudioFileRightChannel = 4,
};

typedef NS_ENUM(NSInteger, PNoteAudioChannel) {
    PNoteAudioChannelLeft = 0,
    PNoteAudioChannelRight = 1,
};

typedef NS_ENUM(uint8_t, PNoteAudioVADResult) {
    PNoteAudioVADNoSpeech = 0,
    PNoteAudioVADSpeech = 1,
    PNoteAudioVADUnavailable = 2,
};

@protocol WindBleDelegate <NSObject>

/// 设备数据回调
- (void)deviceDataEvent:(NSString *)data;
/// 实时录音 Opus 数据。单声道数据原样返回。双声道录音在未实现可选音频回调时通过此方法返回左声道。
- (void)deviceRecordData:(NSData *)recordData;
/// BLE 或 Wi-Fi 离线文件 Opus 数据。单声道数据原样返回。双声道文件在未实现可选音频回调时通过此方法返回左声道。
- (void)deviceFileData:(NSData *)fileData;
/// log
- (void)logInfo:(NSString *)log;

@optional
/// 双声道录音的实时和离线音频均返回左声道，每次为一个可变长度的 48 kHz、20 ms 裸单声道 Opus 包。
/// 贴合模式下，实时右声道每满 3 秒在后台执行 VAD，并在主线程返回单字节 PNoteAudioVADResult。
- (void)deviceStereoAudioData:(PNoteStereoAudioType)type sourceType:(PNoteAudioSource)sourceType data:(NSData *)data;
/// 实时录音的左声道调试回调，每次返回一个可变长度的 20 ms 裸单声道 Opus 包。
- (void)deviceStereoChannelDebugData:(PNoteAudioChannel)channel sourceType:(PNoteAudioSource)sourceType data:(NSData *)data;
@end

#pragma mark -   🟧PNode 蓝牙工具类
@interface PNode : NSObject

+ (instancetype)Shared;

/// 同步返回 SDK 版本号，无需初始化 SDK 或连接设备。
+ (NSString *)getSDKVersion;

@property (nonatomic,weak) id<WindBleDelegate> delegate;///< delegate

/// 旧版离线调试开关，保留用于兼容。BLE 和 Wi-Fi 双声道文件始终返回左声道。
@property (atomic, assign) BOOL debugSplitFileStereoChannels;

///是否显示日志
+(void)setShowLog:(BOOL)showLog;

///是否连接设备
- (BOOL)isDeviceConnected;

///开始搜索
-(void)startSearch;

///停止搜索
-(void)stopSearch;

- (void)connectDevice:(NSString *)name;

/// 使用扫描回调的 address 连接。49 型设备传外设 UUID，名称可为空。其他设备传广播 MAC 和设备名称。
- (void)connectDeviceAndAddress:(NSString *)deviceName :(NSString *)address;

/// 容量大小
-(void) getDeviceCapacity;

//获取电池电量
-(void)getCBC;

///同步设备时间。
-(void)syncTime;

/// 设置离线文件传输间隔，单位为毫秒。
-(void)sendFileTimeInterval:(uint8_t)interval;
/// 收到 cmd=101 后回复设备心跳。
-(void)sendBackHeartbeatData;
/// 设备上报贴合模式时 SDK 自动回复。手动回复时，0 表示成功，1 表示失败。
-(void)replyPhoneAttachment:(int)code;
/// 0 关闭，1 开启。其他值抛出 NSInvalidArgumentException。
-(void)setHeartbeatDataState:(int)state;

///获取SN
-(void)getSn;

///断开连接
-(void)closeConnect;

///启动录音
-(void)startRecord;

///启动录音并选择麦克风：0 关闭骨麦、开启数字麦；1 开启骨麦、关闭数字麦；其他值无效
-(void)startRecord:(NSInteger)boneMic;

///暂停录音
-(void)pauseRecord;

///继续录音
-(void)continueRecord;

///停止录音
-(void)stopRecord;

///获取文件列表
-(void)getRecordFileList;

/// 从设备录音源文件的字节偏移 offset 开始传输。双声道文件从偏移后的第一个完整包开始回调左声道。
-(void)startGetFile:(NSString *)fileName : (NSString*) offset;

/// 按设备录音源文件的字节范围传输。双声道文件从 offset 后的第一个完整包开始回调左声道。
-(void)startGetFileByFromToEnd:(NSString *)fileName : (NSString*) offset :(NSString*) end ;

///停止传输录音文件
-(void)stopGetFile:(NSString *)fileName;

///删除录音文件
-(void)delFileData:(NSString *)fileName;

///删除全部录音文件
-(void)delAllFileData;

///发送app当前状态 1 app进入前台  2 app进入后台
-(void)sendAppShowState:(int)state;

///返回按键开始录音
-(void)startBtnBackRecord;

///返回按键暂停录音
-(void)pauseBtnBackRecord;

///返回按键继续录音
-(void)continueBtnBackRecord;

///返回按键停止录音
-(void)stopBtnBackRecord;

///获取录音状态
-(void)getRecordState;

///获取文件名称，当录音笔设备是在录音状态的时候，调用此方法
-(void)getFileNameOnlyRecording;

///获取当前录音时长，当录音笔设备是在录音状态的时候，调用此方法
-(void)getTimeOnlyRecording;

/// 获取当前增益
-(void)getDeviceGain;

/// 设置当前增益  参数：gain 值：1：低   2：中   3：高
-(void)setDeviceGain:(int) gain;

//获取版本号
-(void)getDeviceVersion;

//获取版本Code
-(void)getDeviceVersionCode;

//请求进入升级模式
-(void)requestDeviceGotoOtaMode;

//发送文件数据
-(void)sendOtaFile:(NSData *)data;

//获取BK固件版本号
-(void)getBKHDVersion;

//下发BK升级固件URL地址
-(void)setBKUpgradeHD:(NSString *)url;

///打开WiFi
-(void)openWiFi;

///关闭WiFi
-(void)closeWiFi;

///获取设备热点连接状态，是否有手机连接上设备WiFi热点
-(void)getWiFiHotspotState;

///连接设备WiFi
-(void)connectDeviceWiFi;

///打开设备热点并自动连接热点，TCP连接成功后返回wifi_state=2
///使用前宿主App必须满足以下条件：
///1. 在Target > Signing & Capabilities中启用Hotspot Configuration；
///2. 确保证书和Provisioning Profile包含对应entitlement：
///   com.apple.developer.networking.HotspotConfiguration；
///3. App需位于前台，并由用户处理系统可能弹出的WiFi加入确认。
/// @param wifiTimeout WiFi快速连接总超时时间，单位：秒，传入非正数使用默认30秒
/// @param tcpTimeout 单次TCP连接超时时间，单位：秒，传入非正数使用默认10秒
/// @param password WiFi密码，传入空字符串或nil时默认连接无密码热点
-(void)quickConnectDeviceWiFiWithWiFiTimeout:(NSTimeInterval)wifiTimeout tcpTimeout:(NSTimeInterval)tcpTimeout password:(NSString *)password;

///断开设备WiFi连接
-(void)disconnectDeviceWiFi;

///获取app与设备TCP/IP连接状态
-(void)getDeviceWiFiState;

/// 获取当前设备是否低功耗录音模式
-(void)getDeviceLowPowerRecordMode;

/// 设置当前设备低功耗录音模式
-(void)setDeviceLowPowerRecordMode:(int)state;

///设置设备名称，仅支持 2-16 位英文或数字
-(void)setDeviceName:(NSString *)name;

///AuthKey十六进制认证，64位十六进制字符，支持首尾空白及0x/0X前缀；无效参数不发送，结果JSON cmd=31
-(void)authkeyConnect:(NSString *)authkey;

///修改AuthKey，64位十六进制字符，支持首尾空白及0x/0X前缀；无效参数不发送，结果JSON cmd=32
-(void)resetAuthkey:(NSString *)authkey;

///解除绑定并恢复出厂默认AuthKey；结果JSON cmd=33
-(void)unbondAuthkey;

///设置设备热点密码，8-16个字符，热点已开启时下次开启生效；结果JSON cmd=34
-(void)setWifiPassword:(NSString *)password;

///复位设备名称为出厂默认值
-(void)resetDeviceName;

///恢复出厂设置，设备回复后删除全部音频、恢复默认蓝牙名称并重启；结果JSON cmd=35
-(void)restDevice;

///设置Wifi直传SSID和密码
-(void)setWiFiDirectSSID:(NSString *)ssid password:(NSString *)password;

///设置音频直传服务器URL
-(void)setRemoteURL:(NSString *)remoteURL;

///复位Wifi直传参数
-(void)resetWiFiDirect;

///获取当前Wifi直传SSID和连接状态
-(void)getWiFiDirect;

@end

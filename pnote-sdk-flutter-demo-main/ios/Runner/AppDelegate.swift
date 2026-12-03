import Flutter
import UIKit
import Darwin

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
    private var fileShareResult: FlutterResult?
    private let stereoFileAudioBatch = StereoFileAudioBatch()
    private let stereoFileAudioLock = NSLock()

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        PNode.shared().delegate = self
        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
        GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
        let messenger = engineBridge.applicationRegistrar.messenger()
        let eventChannel = FlutterEventChannel(
            name: "com.soni.soni_sdk_demo/eventChannel",
            binaryMessenger: messenger
        )
        eventChannel.setStreamHandler(self)
        let channel = FlutterMethodChannel(name: "com.soni.soni_sdk_demo/recordPen", binaryMessenger: messenger)
        channel.setMethodCallHandler { (call: FlutterMethodCall, result: @escaping FlutterResult) -> Void in
            print("iOS原生收到指令\(call.method)    参数：\(call.arguments)");
            switch(call.method) {
            case "getPhoneInfo":
                var systemInfo = utsname()
                uname(&systemInfo)
                let hardware = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ??
                    withUnsafeBytes(of: &systemInfo.machine) { bytes in
                        String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
                    }
                result([
                    "model": "\(UIDevice.current.model)（\(hardware)）",
                    "systemName": UIDevice.current.systemName,
                    "systemVersion": UIDevice.current.systemVersion,
                ])
            case "shareFile":
                self.shareFile(call, result: result)
            case "connect": // 链接蓝牙
                if let args = call.arguments as? [String: Any],
                   let name = args["name"] as? String {
                    
                    if let address = args["address"] as? String, !address.isEmpty {
                        print("蓝牙 name: \(name), address: \(address)")
                        PNode.shared().connectDeviceAndAddress(name, address)
                    } else {
                        PNode.shared().connectDevice(name)
                        print("address为空，使用connectDevice方法")
                    }
                    
                } else {
                    print("参数错误，name缺失")
                }
                
                result(nil)
            case "authkeyConnect":
                guard let args = call.arguments as? [String: Any],
                      let authkey = args["authkey"] as? String else {
                    result(FlutterError(code: "INVALID_AUTHKEY", message: "AuthKey 需为十六进制字符串", details: nil))
                    return
                }
                PNode.shared().authkeyConnect(authkey)
                result(nil)
            case "resetAuthkey":
                guard let args = call.arguments as? [String: Any],
                      let authkey = args["authkey"] as? String else {
                    result(FlutterError(code: "INVALID_AUTHKEY", message: "AuthKey 需为十六进制字符串", details: nil))
                    return
                }
                PNode.shared().resetAuthkey(authkey)
                result(nil)
            case "unbondAuthkey":
                PNode.shared().unbondAuthkey()
                result(nil)
            case "setWifiPassword":
                guard let args = call.arguments as? [String: Any],
                      let password = args["password"] as? String,
                      (8...16).contains(password.utf16.count) else {
                    result(FlutterError(code: "INVALID_PASSWORD", message: "热点密码需为 8-16 个字符", details: nil))
                    return
                }
                PNode.shared().setWifiPassword(password)
                result(nil)
            case "close"://断开链接
                self.stereoFileAudioLock.withLock { self.stereoFileAudioBatch.clear() }
                PNode.shared().closeConnect()
                result(nil)
            case "startRecord"://开始录音
                PNode.shared().startRecord()
                result(nil)
            case "startRecordWithBoneMic":
                guard let args = call.arguments as? [String: Any],
                      let enabled = args["enabled"] as? Bool else {
                    result(FlutterError(code: "INVALID_BONE_MIC", message: "骨麦开关需为布尔值", details: nil))
                    return
                }
                PNode.shared().startRecord(enabled ? 1 : 0)
                result(nil)
            case "pauseRecord"://暂停录音
                PNode.shared().pauseRecord()
                result(nil)
            case "stopRecord"://停止录音
                PNode.shared().stopRecord()
                result(nil)
            case "deleteReordFile"://删除录音
                if let args = call.arguments as? [String: Any], let fileName = args["fileName"] as? String {
                    print("删除文件 name: \(fileName)")
                    PNode.shared().delFileData(fileName)
                }
                result(nil)
            case "continueRecord"://继续录音
                PNode.shared().continueRecord()
                result(nil)
            case "startSearch"://开始扫描
                PNode.shared().startSearch()
                PNode.setShowLog(true)
                result(nil)
            case "stopSearch"://停止扫描
                PNode.shared().stopSearch()
                result(nil)
            case "syncTime"://同步时间
                PNode.shared().syncTime()
                result(nil)
            case "getRecordFileList"://文件列表
                PNode.shared().getRecordFileList();
                result(nil)
            case "getCBC"://电量
                PNode.shared().getCBC()
                result(nil)
                
                
            case "getSN":
                PNode.shared().getSn()
                result(nil)
            case "startGetFile"://传输文件
                if let args = call.arguments as? [String: Any],let fileName = args["fileName"] as? String {
                    let offset = args["offset"] as? Int ?? 0
                    self.stereoFileAudioLock.withLock { self.stereoFileAudioBatch.start(fileName) }
                    PNode.shared().startGetFile(fileName, String(offset))
                } else {
                    print("文件名为空")
                }
                
                result(nil)
            case "stopGetFile"://停止传输
                if let args = call.arguments as? [String: Any], let fileName = args["fileName"] as? String {
                    print("Received message from Flutter: \(fileName)")
                    self.stereoFileAudioLock.withLock { self.stereoFileAudioBatch.requestStop(fileName) }
                    PNode.shared().stopGetFile(fileName)
                } else {
                    print("文件名为空")
                }
                result(nil)
                
            case "startBtnBackRecord":
                print("开始了吗")
                PNode.shared().startBtnBackRecord()
                print("开始了")
                result(nil)
            case "pauseBtnBackRecord":
                PNode.shared().pauseBtnBackRecord()
                result(nil)
            case "continueBtnBackRecord":
                PNode.shared().continueBtnBackRecord()
                result(nil)
            case "stopBtnBackRecord":
                PNode.shared().stopBtnBackRecord()
                result(nil)
            case "sendAppShowState":
                if let stateInt = call.arguments as? Int {
                    let state = Int32(stateInt)
                    print("发送App状态: \(state)")
                    PNode.shared().sendAppShowState(state)
                    result(nil)
                }
            case "recordState":
                PNode.shared().getRecordState()
                result(nil)
            case "getFileName":
                PNode.shared().getFileNameOnlyRecording()
                result(nil)
            case "getTimeOnlyRecording":
                PNode.shared().getTimeOnlyRecording()
                result(nil)
            case "getDeviceCapacity":
                PNode.shared().getDeviceCapacity()
                result(nil)
            case "isDeviceConnected":
                PNode.shared().isDeviceConnected()
                result(nil)
            case "deleteAllReordFile":
                PNode.shared().delAllFileData()
                result(nil)
            case "getDeviceGain":
                PNode.shared().getDeviceGain()
                result(nil)
            case "setDeviceGain":
                if let args = call.arguments as? [String: Any],
                   let gain = args["gain"] as? Int32 {
                    PNode.shared().setDeviceGain(gain)
                    result(nil)
                }
                
            case "startGetFileByFromToEnd":
                if let args = call.arguments as? [String: Any],
                   let fileName = args["fileName"] as? String,
                   let end = args["end"] as? String {
                    print("startGetFileByFrom，fileName \(fileName) isNew \(end)")
                    
                    self.stereoFileAudioLock.withLock { self.stereoFileAudioBatch.start(fileName) }
                    PNode.shared().startGetFileByFrom(toEnd: fileName, "0", end)
                } else {
                    print("参数错误，fileName 或 end 缺失")
                }
                result(nil)
            case "getDeviceVersion":
                PNode.shared().getDeviceVersion()
                result(nil)
            case "getDeviceVersion":
          
                PNode.shared().getDeviceVersion()
             
                result(nil)
            case "getDeviceVersionCode":
          
                PNode.shared().getDeviceVersionCode()
             
                result(nil)
            case "getDeviceWiFiState":
                PNode.shared().getDeviceWiFiState()
                result(nil)
            case "openWiFi":
          
                PNode.shared().openWiFi()
             
                result(nil)
            case "closeWiFi":
          
                PNode.shared().closeWiFi()
             
                result(nil)
            case "connectDeviceWiFi":
          
                PNode.shared().connectDeviceWiFi()
             
                result(nil)
            case "quickConnectDeviceWiFi":
                let args = call.arguments as? [String: Any]
                let password = args?["password"] as? String ?? ""
                PNode.shared().quickConnectDeviceWiFi(withWiFiTimeout: 30, tcpTimeout: 10, password: password)

                result(nil)
            case "disconnectDeviceWiFi":

                PNode.shared().disconnectDeviceWiFi()
             
                result(nil)
            case "getWiFiHotspotState":
                PNode.shared().getWiFiHotspotState()
                result(nil)
            case "setDeviceName":
                guard let args = call.arguments as? [String: Any],
                      let name = args["name"] as? String else {
                    result(FlutterError(code: "INVALID_ARGUMENT", message: "设备名称不能为空", details: nil))
                    return
                }
                PNode.shared().setDeviceName(name)
                result(nil)
            case "resetDevice":
                PNode.shared().restDevice()
                result(nil)
            case "resetDeviceName":
                PNode.shared().resetDeviceName()
                result(nil)
            case "setWifiDirect":
                guard let args = call.arguments as? [String: Any],
                      let ssid = args["ssid"] as? String,
                      let password = args["password"] as? String else {
                    result(FlutterError(code: "INVALID_ARGUMENT", message: "Wi-Fi 名称和密码不能为空", details: nil))
                    return
                }
                PNode.shared().setWiFiDirectSSID(ssid, password: password)
                result(nil)
            case "setRemoteUrl":
                guard let args = call.arguments as? [String: Any],
                      let url = args["url"] as? String else {
                    result(FlutterError(code: "INVALID_ARGUMENT", message: "上传 URL 不能为空", details: nil))
                    return
                }
                PNode.shared().setRemoteURL(url)
                result(nil)
            case "resetWifiDirect":
                PNode.shared().resetWiFiDirect()
                result(nil)
            case "getWifiDirect":
                PNode.shared().getWiFiDirect()
                result(nil)
            case "requestDeviceGotoOtaMode":
                PNode.shared().requestDeviceGotoOtaMode()
                result(nil)
            case "sendOtaFile":
                guard let args = call.arguments as? [String: Any],
                      let filePath = args["filePath"] as? String else {
                    result(FlutterError(code: "INVALID_ARGUMENT", message: "文件路径不能为空", details: nil))
                    return
                }
                do {
                    let data = try Data(contentsOf: URL(fileURLWithPath: filePath))
                    PNode.shared().sendOtaFile(data)
                    result(nil)
                } catch {
                    result(FlutterError(code: "FILE_ERROR", message: "读取固件文件失败: \(error.localizedDescription)", details: nil))
                }
            case "getDeviceLowPowerRecordMode":
                PNode.shared().getDeviceLowPowerRecordMode()
                result(nil)
            case "setDeviceLowPowerRecordMode":
                if let args = call.arguments as? [String: Any],
                   let state = args["state"] as? Int {
                    print("setDeviceLowPowerRecordMode, state \(state)")
                    PNode.shared().setDeviceLowPowerRecordMode(Int32(state))
                } else {
                    print("参数错误，state 缺失")
                }
                result(nil)
            case "sendFileTimeInterval":
                guard let args = call.arguments as? [String: Any],
                      let interval = args["interval"] as? Int,
                      (13...255).contains(interval) else {
                    result(FlutterError(code: "INVALID_ARGUMENT", message: "传输间隔须为 13–255 毫秒", details: nil))
                    return
                }
                PNode.shared().sendFileTimeInterval(UInt8(interval))
                result(nil)
            case "setHeartbeatDataState":
                guard let args = call.arguments as? [String: Any],
                      let state = args["state"] as? Int,
                      (0...1).contains(state) else {
                    result(FlutterError(code: "INVALID_ARGUMENT", message: "心跳开关仅支持 0 或 1", details: nil))
                    return
                }
                PNode.shared().setHeartbeatDataState(Int32(state))
                result(nil)
            case "sendBackHeartbeatData":
                PNode.shared().sendBackHeartbeatData()
                result(nil)
            case "replyPhoneAttachment":
                guard let args = call.arguments as? [String: Any],
                      let code = args["code"] as? Int,
                      (0...1).contains(code) else {
                    result(FlutterError(code: "INVALID_ARGUMENT", message: "贴合模式回复仅支持 0 或 1", details: nil))
                    return
                }
                PNode.shared().replyPhoneAttachment(Int32(code))
                result(nil)
            case "getBKHDVersion":
                PNode.shared().getBKHDVersion()
                result(nil)
            case "setBK_UPGRADEHD":
                guard let args = call.arguments as? [String: Any],
                      let url = args["url"] as? String,
                      !url.isEmpty else {
                    result(FlutterError(code: "INVALID_ARGUMENT", message: "BK 升级 URL 不能为空", details: nil))
                    return
                }
                PNode.shared().setBKUpgradeHD(url)
                result(nil)
            default:
                result(nil)
            }
        }
    }
    
    var eventSink: FlutterEventSink?

    private func sendDeviceEvent(_ event: Any) {
        DispatchQueue.main.async { [weak self] in
            self?.eventSink?(event)
        }
    }

    private func shareFile(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard fileShareResult == nil else {
            result(FlutterError(code: "FILE_SHARE_BUSY", message: "正在分享文件", details: nil))
            return
        }
        guard let args = call.arguments as? [String: Any],
              let path = args["path"] as? String,
              FileManager.default.isReadableFile(atPath: path) else {
            result(FlutterError(code: "INVALID_SHARE_FILE", message: "分享文件不存在", details: nil))
            return
        }
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
        guard var presenter = window?.rootViewController else {
            result(FlutterError(code: "FILE_SHARE_FAILED", message: "无法打开系统分享界面", details: nil))
            return
        }
        while let presented = presenter.presentedViewController {
            presenter = presented
        }
        let picker = UIActivityViewController(
            activityItems: [URL(fileURLWithPath: path)], applicationActivities: nil
        )
        picker.completionWithItemsHandler = { [weak self] _, completed, _, error in
            guard let self = self else { return }
            let reply = self.fileShareResult
            self.fileShareResult = nil
            if let error = error {
                reply?(FlutterError(code: "FILE_SHARE_FAILED", message: "分享文件失败", details: error.localizedDescription))
            } else {
                reply?(completed)
            }
        }
        if let popover = picker.popoverPresentationController {
            popover.sourceView = presenter.view
            popover.sourceRect = CGRect(x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 1, height: 1)
            popover.permittedArrowDirections = []
        }
        fileShareResult = result
        presenter.present(picker, animated: true)
    }
}

extension AppDelegate: WindBleDelegate {
    func deviceDataEvent(_ data: String) {
        print("设备数据回调:\(data)")
        if let event = try? JSONSerialization.jsonObject(with: Data(data.utf8)) as? [String: Any],
           event["cmd"] as? String == "5",
           let file = event["data"] as? [String: Any],
           let statusText = file["record_file_state"] as? String,
           let status = Int(statusText), (0...3).contains(status) || status == 5 {
            let name = (file["name"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            stereoFileAudioLock.withLock {
                if let tail = stereoFileAudioBatch.finish(name: name, status: status, success: event["state"] as? String == "0") {
                    sendStereoFileBatch(tail)
                }
                sendDeviceEvent(data)
            }
            return
        }
        sendDeviceEvent(data)
    }
    
    func deviceRecord(_ recordData: Data) {
        print("设备实时录音数据 opus格式:\(recordData.count)")
        sendDeviceEvent([
            "audioType": "record",
            "audio": FlutterStandardTypedData(bytes: recordData),
        ])
    }
    
    func deviceFileData(_ fileData: Data) {
        sendDeviceEvent([
            "audioType": "file",
            "audio": FlutterStandardTypedData(bytes: fileData),
        ])
    }

    func deviceStereoAudioData(_ type: PNoteStereoAudioType, sourceType: PNoteAudioSource, data: Data) {
        switch type {
        case .mixedMono:
            sendStereoAudio(channel: 4, source: sourceType, data: data)
        case .originalStereo:
            if sourceType == .file {
                stereoFileAudioLock.withLock {
                    if let batch = stereoFileAudioBatch.append(data) {
                        sendStereoFileBatch(batch)
                    }
                }
            } else {
                sendStereoAudio(channel: 2, source: sourceType, data: data)
            }
        case .rightVADResult:
            guard sourceType == .realtime, data.count == 1,
                  let value = data.first, let vad = PNoteAudioVADResult(rawValue: value) else { return }
            let status: String
            switch vad {
            case .noSpeech: status = "无人声"
            case .speech: status = "有人声"
            case .unavailable: status = "检测不可用"
            @unknown default: return
            }
            sendDeviceEvent(["sdkLog": "[蓝牙调试][人声检测] 右声道 \(status)"])
        @unknown default:
            return
        }
    }

    func deviceStereoChannelDebugData(_ channel: PNoteAudioChannel, sourceType: PNoteAudioSource, data: Data) {
        switch channel {
        case .left: sendStereoAudio(channel: 0, source: sourceType, data: data)
        case .right: sendStereoAudio(channel: 1, source: sourceType, data: data)
        @unknown default: return
        }
    }

    private func sendStereoFileBatch(_ data: Data) {
        sendDeviceEvent([
            "audioType": "file",
            "audioChannel": 2,
            "audioPacketSize": StereoFileAudioBatch.packetBytes,
            "audio": FlutterStandardTypedData(bytes: data),
        ])
    }

    private func sendStereoAudio(channel: Int, source: PNoteAudioSource, data: Data) {
        guard !data.isEmpty else { return }
        let audioType: String
        switch source {
        case .realtime: audioType = "record"
        case .file: audioType = "file"
        @unknown default: return
        }
        sendDeviceEvent([
            "audioType": audioType,
            "audioChannel": channel,
            "audio": FlutterStandardTypedData(bytes: data),
        ])
    }
    
    func logInfo(_ log: String!) {
        if let log = log {
            sendDeviceEvent(["sdkLog": log])
        }
    }
    
}
extension AppDelegate: FlutterStreamHandler {
    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        eventSink = events
        return nil
    }
    
    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        stereoFileAudioLock.withLock { stereoFileAudioBatch.clear() }
        eventSink = nil
        return nil
    }
}

final class StereoFileAudioBatch {
    static let packetBytes = 80
    private static let batchBytes = packetBytes * 10

    private var data = Data()
    private var fileName: String?
    private var pendingStopName: String?
    private var pendingStopIsCurrent = false

    func start(_ name: String) {
        fileName = name
        data.removeAll(keepingCapacity: true)
        pendingStopIsCurrent = false
    }

    func requestStop(_ name: String) {
        pendingStopName = name
        pendingStopIsCurrent = fileName == name
    }

    func append(_ packet: Data) -> Data? {
        guard fileName != nil, packet.count == Self.packetBytes else { return nil }
        data.append(packet)
        guard data.count == Self.batchBytes else { return nil }
        let batch = data
        data.removeAll(keepingCapacity: true)
        return batch
    }

    func finish(name: String?, status: Int, success: Bool) -> Data? {
        if (status == 3 || status == 5), let pendingStopName, name == nil || name == pendingStopName {
            let stopIsCurrent = pendingStopIsCurrent
            self.pendingStopName = nil
            pendingStopIsCurrent = false
            guard stopIsCurrent else { return nil }
        }
        guard let fileName, name == nil || name == fileName, status != 5 || success else { return nil }

        let tail = !data.isEmpty && (status == 0 || status == 3 || status == 5) ? data : nil
        self.fileName = nil
        data.removeAll(keepingCapacity: true)
        return tail
    }

    func clear() {
        fileName = nil
        data.removeAll(keepingCapacity: true)
        pendingStopName = nil
        pendingStopIsCurrent = false
    }
}

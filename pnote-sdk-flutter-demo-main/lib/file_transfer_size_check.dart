/// 按设备源文件的字节数校验传输。
class FileTransferSizeCheck {
  const FileTransferSizeCheck({
    required this.fileName,
    required this.receivedBytes,
    required this.expectedBytes,
  });

  final String fileName;
  final int receivedBytes;
  final int? expectedBytes;

  bool? get matches =>
      expectedBytes == null ? null : receivedBytes == expectedBytes;
}

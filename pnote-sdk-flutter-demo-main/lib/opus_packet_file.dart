import 'dart:io';
import 'dart:typed_data';

import 'package:opus_dart/opus_dart.dart';

import 'wave_write.dart';

Future<String?> latestSavedAudioName(
  Directory directory,
  Iterable<String> names,
) async {
  String? latestName;
  DateTime? latestModified;
  for (final name in names) {
    final stat = await File('${directory.path}/$name').stat();
    if (stat.type != FileSystemEntityType.file) continue;
    if (latestModified == null || stat.modified.isAfter(latestModified)) {
      latestName = name;
      latestModified = stat.modified;
    }
  }
  return latestName;
}

abstract interface class OpusPacketFile {
  File get file;
  double get durationSeconds;
  Future<void> addPacket(Uint8List packet);
  Future<bool> close({bool save = true});
}

class WavOpusFile implements OpusPacketFile {
  WavOpusFile(this.file, {required String source, required int channels})
    : _channels = channels,
      _pcmFile = File('${file.path}.$source.pcm.part'),
      _pending = File('${file.path}.$source.wav.part'),
      _decoder = SimpleOpusDecoder(sampleRate: _sampleRate, channels: channels);

  static const _sampleRate = 16000;

  @override
  final File file;
  final int _channels;
  final File _pcmFile;
  final File _pending;
  final SimpleOpusDecoder _decoder;
  IOSink? _pcm;
  int _bufferedBytes = 0;
  int _samples = 0;
  Future<bool>? _closing;

  @override
  double get durationSeconds => _samples / (_sampleRate * _channels);

  @override
  Future<void> addPacket(Uint8List packet) async {
    if (_closing != null) throw StateError('WAV writer is closed');
    final samples = _decoder.decode(input: packet);
    final bytes = Uint8List(samples.length * 2);
    final pcm = ByteData.sublistView(bytes);
    for (var i = 0; i < samples.length; i++) {
      pcm.setInt16(i * 2, samples[i], Endian.little);
    }
    final sink = _pcm ??= (_pcmFile.openWrite()..done.ignore());
    sink.add(bytes);
    _samples += samples.length;
    _bufferedBytes += bytes.length;
    if (_bufferedBytes >= 64 * 1024) {
      await sink.flush();
      _bufferedBytes = 0;
    }
  }

  @override
  Future<bool> close({bool save = true}) => _closing ??= _finish(save);

  Future<bool> _finish(bool save) async {
    try {
      _decoder.destroy();
      try {
        if (save) await _pcm?.flush();
      } finally {
        await _pcm?.close();
      }
      if (!save || _samples == 0) return false;
      await WavWriter.writeWavFile(
        filePath: _pending.path,
        pcmFile: _pcmFile,
        sampleRate: _sampleRate,
        channels: _channels,
      );
      await _pending.rename(file.path);
      return true;
    } finally {
      if (await _pcmFile.exists()) await _pcmFile.delete();
      if (await _pending.exists()) await _pending.delete();
    }
  }
}

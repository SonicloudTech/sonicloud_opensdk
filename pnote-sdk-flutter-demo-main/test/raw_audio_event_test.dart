import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soni_sdk_demo/provider_record_pen.dart';

void main() {
  testWidgets('demo forwards audio callbacks from either known source', (
    tester,
  ) async {
    final binding = tester.binding;
    final messenger = binding.defaultBinaryMessenger;
    const channel = MethodChannel('com.soni.soni_sdk_demo/recordPen');
    const events = MethodChannel('com.soni.soni_sdk_demo/eventChannel');
    messenger.setMockMethodCallHandler(channel, (_) async => null);
    messenger.setMockMethodCallHandler(events, (_) async => null);
    final provider = RecordPenProvider();
    final received = <Map<String, dynamic>>[];
    final channelChanges = <String>[];
    final subscription = provider.streamController.stream.listen((event) {
      if (event['fileTransferChannel'] case final String channel) {
        channelChanges.add(channel);
      } else {
        received.add(event);
      }
    });
    try {
      await provider.init();
      for (final type in [AudioDataType.record, AudioDataType.file]) {
        received.clear();
        final bytes = Uint8List.fromList(List.generate(43, (i) => i));
        await messenger.handlePlatformMessage(
          events.name,
          const StandardMethodCodec().encodeSuccessEnvelope({
            'audioType': type,
            'audio': bytes,
          }),
          (_) {},
        );
        await tester.pump();
        expect(received.first['audioType'], type);
        expect(received.first['rawAudio'], bytes);
        expect(received.last['audio'], bytes.sublist(0, 40));
      }
      final leftPackets = [Uint8List(27), Uint8List(97)..[0] = 123];
      for (final type in [AudioDataType.record, AudioDataType.file]) {
        received.clear();
        await messenger.handlePlatformMessage(
          events.name,
          const StandardMethodCodec().encodeSuccessEnvelope({
            'audioType': type,
            'audioPackets': leftPackets,
          }),
          (_) {},
        );
        await tester.pump();
        expect(
          received.where((event) => event.containsKey('audio')),
          [
            for (final packet in leftPackets)
              {
                'audioType': type,
                if (type == AudioDataType.file)
                  'audioChannel': AudioChannel.fileLeft,
                'audio': packet,
              },
          ],
        );
        expect(
          received.where((event) => event.containsKey('rawAudio')).toList(),
          [
            for (final packet in leftPackets)
              {'audioType': type, 'rawAudio': packet},
          ],
        );
      }
      received.clear();
      final left = Uint8List.fromList(List.generate(27, (i) => i));
      final right = Uint8List.fromList(List.generate(73, (i) => 255 - i));
      final stereo = Uint8List.fromList(List.generate(80, (i) => 255 - i));
      final mono = Uint8List.fromList([0xf8, 0xff, 0xfe]);
      const monoLog = '单声道文件传输';
      const stereoLeftLog = '双声道左声道传输';
      expect(channelChanges, [monoLog, stereoLeftLog]);
      for (final type in [AudioDataType.record, AudioDataType.file]) {
        provider.resetAudioRate(type);
        for (final (channel, packet) in [
          (0, left),
          (1, right),
          (2, stereo),
          (4, mono),
          (4, Uint8List(0)),
        ]) {
          await messenger.handlePlatformMessage(
            events.name,
            const StandardMethodCodec().encodeSuccessEnvelope({
              'audioType': type,
              'audioChannel': channel,
              'audio': packet,
            }),
            (_) {},
          );
        }
        await tester.pump();
      }
      expect(
        received,
        [
          for (final type in [AudioDataType.record, AudioDataType.file])
            for (final (channel, packet) in [
              (AudioChannel.left, left),
              (AudioChannel.right, right),
              (AudioChannel.stereo, stereo),
              (AudioChannel.processedMono, mono),
            ])
              {'audioType': type, 'audioChannel': channel, 'audio': packet},
        ],
      );
      expect(provider.audioReceivedBytes(AudioDataType.record), 83);
      expect(provider.audioReceivedBytes(AudioDataType.file), 83);
      received.clear();
      for (final count in [10, 3]) {
        final batch = Uint8List.fromList(List.generate(count * 80, (i) => i % 251));
        await messenger.handlePlatformMessage(
          events.name,
          const StandardMethodCodec().encodeSuccessEnvelope({
            'audioType': AudioDataType.file,
            'audioChannel': 2,
            'audioPacketSize': 80,
            'audio': batch,
          }),
          (_) {},
        );
        await tester.pump();
        expect(
          received.map((event) => event['audio']).toList(),
          [for (var i = 0; i < count; i++) batch.sublist(i * 80, (i + 1) * 80)],
        );
        received.clear();
      }
      expect(provider.audioReceivedBytes(AudioDataType.file), 83 + 13 * 80);
      provider.resetAudioRate(AudioDataType.file);
      received.clear();
      provider.setAudioDecodeAndStoreEnabled(false);
      await messenger.handlePlatformMessage(
        events.name,
        const StandardMethodCodec().encodeSuccessEnvelope({
          'audioType': AudioDataType.file,
          'audio': Uint8List(40),
        }),
        (_) {},
      );
      await messenger.handlePlatformMessage(
        events.name,
        const StandardMethodCodec().encodeSuccessEnvelope({
          'audioType': AudioDataType.file,
          'audioChannel': 2,
          'audio': stereo,
        }),
        (_) {},
      );
      await messenger.handlePlatformMessage(
        events.name,
        const StandardMethodCodec().encodeSuccessEnvelope({
          'audioType': AudioDataType.record,
          'audioChannel': 4,
          'audio': mono,
        }),
        (_) {},
      );
      await tester.pump();
      expect(received, isEmpty);
      expect(provider.audioReceivedBytes(AudioDataType.record), 86);
      expect(provider.audioReceivedBytes(AudioDataType.file), 120);
      expect(channelChanges, [monoLog, stereoLeftLog, monoLog]);

      for (final (payload, expectedChannelChanges) in [
        ({'audio': Uint8List(40)}, 3),
        ({'audioPackets': [Uint8List(0)]}, 3),
        ({'audioPackets': leftPackets}, 4),
        ({'audioPackets': leftPackets}, 4),
        ({'audio': Uint8List(0)}, 4),
      ]) {
        provider.resetAudioRate(AudioDataType.file);
        await messenger.handlePlatformMessage(
          events.name,
          const StandardMethodCodec().encodeSuccessEnvelope({
            'audioType': AudioDataType.file,
            ...payload,
          }),
          (_) {},
        );
        await tester.pump();
        expect(channelChanges, hasLength(expectedChannelChanges));
      }
      expect(channelChanges, [monoLog, stereoLeftLog, monoLog, stereoLeftLog]);
      expect(received, isEmpty);
    } finally {
      binding.removeObserver(provider);
      provider.dispose();
      await tester.runAsync(() async {
        await subscription.cancel();
        await provider.streamController.close();
      });
      messenger.setMockMethodCallHandler(channel, null);
      messenger.setMockMethodCallHandler(events, null);
    }
  });
}

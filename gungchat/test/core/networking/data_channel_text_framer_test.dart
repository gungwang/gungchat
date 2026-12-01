import 'package:flutter_test/flutter_test.dart';
import 'package:gungchat/core/networking/data_channel_text_framer.dart';

void main() {
  test('frames and reassembles long transport messages', () {
    final framer = DataChannelTextFramer(
      maxFramePayloadLength: 8,
      nextMessageId: () => 'chunk-1',
    );
    const message = 'abcdefghijklmnopqrstuvwxyz';

    final frames = framer.frame(message).toList(growable: false);

    expect(frames.length, greaterThan(1));

    String? reassembled;
    for (final frame in frames) {
      reassembled = framer.consumeFrame(frame) ?? reassembled;
    }

    expect(reassembled, message);
  });

  test('passes through short transport messages unchanged', () {
    final framer = DataChannelTextFramer(maxFramePayloadLength: 64);

    const message = '{"kind":"message"}';

    expect(framer.frame(message), <String>[message]);
    expect(framer.consumeFrame(message), message);
  });

  test('a transfer that keeps progressing for over two minutes completes', () {
    var now = DateTime.utc(2026);
    final framer = DataChannelTextFramer(
      maxFramePayloadLength: 4,
      now: () => now,
    );
    const message = 'abcdefghijklmnop';
    String? received;
    for (final frame in framer.frame(message)) {
      received = framer.consumeFrame(frame);
      now = now.add(const Duration(seconds: 45));
    }
    expect(received, message);
  });

  test('duplicate frames do not keep an abandoned transfer alive', () {
    var now = DateTime.utc(2026);
    final framer = DataChannelTextFramer(
      maxFramePayloadLength: 3,
      now: () => now,
    );
    final frames = framer.frame('abcdef').toList();
    expect(framer.consumeFrame(frames.first), isNull);
    now = now.add(const Duration(seconds: 90));
    expect(framer.consumeFrame(frames.first), isNull);
    now = now.add(const Duration(seconds: 31));
    expect(framer.consumeFrame(frames.last), isNull);
    expect(framer.consumeFrame(frames.first), 'abcdef');
  });
}

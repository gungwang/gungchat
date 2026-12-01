import 'dart:convert';

class DataChannelTextFramer {
  DataChannelTextFramer({
    this.maxFramePayloadLength = 12000,
    this.reassemblyTtl = const Duration(minutes: 2),
    String Function()? nextMessageId,
    DateTime Function()? now,
  })  : _nextMessageId = nextMessageId ?? _defaultMessageId,
        _now = now ?? DateTime.now;

  static const String _chunkPrefix = '__gc_chunk__:';

  final int maxFramePayloadLength;
  final Duration reassemblyTtl;
  final String Function() _nextMessageId;
  final DateTime Function() _now;
  final Map<String, _PendingFrameBuffer> _pendingBuffers =
      <String, _PendingFrameBuffer>{};

  Iterable<String> frame(String message) sync* {
    if (message.length <= maxFramePayloadLength) {
      yield message;
      return;
    }

    final messageId = _nextMessageId();
    final totalChunks = (message.length / maxFramePayloadLength).ceil();
    for (var index = 0; index < totalChunks; index++) {
      final start = index * maxFramePayloadLength;
      final end = start + maxFramePayloadLength > message.length
          ? message.length
          : start + maxFramePayloadLength;
      final chunkPayload = message.substring(start, end);
      yield _chunkPrefix +
          jsonEncode(<String, Object?>{
            'id': messageId,
            'index': index,
            'total': totalChunks,
            'payload': chunkPayload,
          });
    }
  }

  String? consumeFrame(String frame) {
    _purgeExpiredBuffers();
    if (!frame.startsWith(_chunkPrefix)) {
      return frame;
    }

    final chunk = Map<String, Object?>.from(
      jsonDecode(frame.substring(_chunkPrefix.length)) as Map<String, dynamic>,
    );
    final messageId = chunk['id']! as String;
    final index = chunk['index']! as int;
    final total = chunk['total']! as int;
    final payload = chunk['payload']! as String;
    if (total <= 0 || index < 0 || index >= total) {
      throw const FormatException('Malformed chunked data-channel frame.');
    }
    final buffer = _pendingBuffers.putIfAbsent(
      messageId,
      () => _PendingFrameBuffer(
        lastProgress: _now(),
        total: total,
      ),
    );

    if (buffer.total != total) {
      _pendingBuffers.remove(messageId);
      throw const FormatException('Malformed chunked data-channel frame.');
    }

    buffer.parts.putIfAbsent(index, () {
      buffer.lastProgress = _now();
      return payload;
    });
    if (buffer.parts.length != total) {
      return null;
    }

    _pendingBuffers.remove(messageId);
    return Iterable.generate(total, (i) => buffer.parts[i]!).join();
  }

  void clear() {
    _pendingBuffers.clear();
  }

  void _purgeExpiredBuffers() {
    final now = _now();
    final expiredIds = _pendingBuffers.entries
        .where(
          (entry) => now.difference(entry.value.lastProgress) > reassemblyTtl,
        )
        .map((entry) => entry.key)
        .toList(growable: false);
    for (final messageId in expiredIds) {
      _pendingBuffers.remove(messageId);
    }
  }

  static int _messageSeed = 0;

  static String _defaultMessageId() {
    _messageSeed += 1;
    return 'chunk-${DateTime.now().microsecondsSinceEpoch}-$_messageSeed';
  }
}

class _PendingFrameBuffer {
  _PendingFrameBuffer({
    required this.lastProgress,
    required this.total,
  });

  DateTime lastProgress;
  final int total;
  final parts = <int, String>{};
}

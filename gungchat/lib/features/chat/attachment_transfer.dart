import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as path;
import 'package:uuid/uuid.dart';

import '../../core/encryption/crypto_service.dart';
import '../../models/message.dart';
import 'attachment_message_service.dart';

/// One ordered transfer in each direction per negotiated peer session.
class AttachmentTransfer {
  AttachmentTransfer({
    required this.sessionId,
    required this.remoteFingerprint,
    required this.conversationId,
    required this.crypto,
    required this.secret,
    required this.sendText,
    required this.storageDirectory,
    required this.saveMessage,
    required this.onError,
  });

  static const capability = 'attachmentStreamV1';
  static const prefix = '__gc_file_v1__:';
  static const _blockBytes = 256 * 1024;
  static const _idleTimeout = Duration(minutes: 2);

  final String sessionId;
  final String remoteFingerprint;
  final String conversationId;
  final CryptoService crypto;
  final SecretKey secret;
  final Future<void> Function(String) sendText;
  final Future<Directory> Function() storageDirectory;
  final Future<void> Function(Message) saveMessage;
  final void Function(String) onError;

  bool _closed = false;
  String? _outgoing;
  int _sequence = 0;
  Completer<bool>? _ack;
  _Incoming? _incoming;
  Timer? _idle;
  Future<void> _work = Future.value();

  Future<void> _send(Map<String, Object?> packet) async {
    final payload = await crypto.encryptString(
      plaintext: jsonEncode({'session': sessionId, ...packet}),
      secretKey: secret,
    );
    if (_closed) throw StateError('File transfer channel closed.');
    await sendText('$prefix${payload.encodeTransportString()}');
  }

  Future<void> send(Message message) async {
    if (_outgoing != null) throw StateError('A file transfer is in progress.');
    _outgoing = message.id;
    _sequence = 0;
    Future<void> exchange(Map<String, Object?> packet) async {
      if (message.isExpired) {
        throw StateError(
            'The message expired before its attachments were delivered.');
      }
      final ack = _ack = Completer<bool>();
      await _send({'id': message.id, 'seq': _sequence, ...packet});
      if (!await ack.future.timeout(_idleTimeout, onTimeout: () {
        throw TimeoutException(
            'No attachment acknowledgement from the peer.', _idleTimeout);
      })) {
        throw StateError('The peer stopped accepting the file transfer.');
      }
      _sequence++;
    }

    try {
      final manifest = <Map<String, Object?>>[];
      for (final a in message.attachments) {
        manifest.add({
          ...(a.toJson()..remove('filePath')),
          'file': a.hasFilePath,
          if (a.hasFilePath) 'sizeBytes': await File(a.filePath!).length(),
        });
      }
      await exchange({
        'op': 'start',
        'attachments': manifest,
        'type': message.type.name,
        'created': message.createdAt.toIso8601String(),
        'expires': message.expiresAt?.toIso8601String(),
        'burn': message.burnAfterRead,
        'replyId': message.replyToMessageId,
        'replyBody': message.replyToBody,
      });
      for (var i = 0; i < manifest.length; i++) {
        final attachment = message.attachments[i];
        if (!attachment.hasFilePath) continue;
        var remaining = manifest[i]['sizeBytes']! as int;
        final file = await File(attachment.filePath!).open();
        try {
          while (remaining > 0) {
            final bytes = await file.read(min(remaining, _blockBytes));
            if (bytes.isEmpty) throw StateError('Attachment was truncated.');
            await exchange(
                {'op': 'data', 'file': i, 'data': base64Encode(bytes)});
            remaining -= bytes.length;
          }
          if (await file.position() != await file.length()) {
            throw StateError('Attachment size changed during transfer.');
          }
        } finally {
          await file.close();
        }
      }
      await exchange({'op': 'finish'});
    } catch (_) {
      if (!_closed) {
        try {
          await _send({'op': 'cancel', 'id': message.id});
        } catch (error) {
          onError('Could not notify the peer of transfer cancellation: $error');
        }
      }
      rethrow;
    } finally {
      _ack = null;
      _outgoing = null;
    }
  }

  // RTC callbacks are synchronous; serialize decryption, writes and teardown.
  void receive(String frame) {
    _work = _work.then((_) async {
      if (_closed) return;
      final body = await crypto.decryptString(
        payload: EncryptedPayload.decodeTransportString(
            frame.substring(prefix.length)),
        secretKey: secret,
      );
      if (body == null) {
        throw const FormatException('Unauthenticated file packet.');
      }
      final p = jsonDecode(body) as Map<String, dynamic>;
      if (_closed) return;
      if (p['session'] != sessionId) {
        throw const FormatException('File packet is for a different session.');
      }
      final id = p['id'] as String;
      final op = p['op'] as String;
      if (op == 'cancel') {
        if (_incoming?.message.id == id) await _discard();
        return;
      }
      final seq = p['seq'] as int;
      if (op == 'ack') {
        final ack = _ack;
        if (id == _outgoing &&
            seq == _sequence &&
            ack != null &&
            !ack.isCompleted) {
          ack.complete(p['ok'] as bool);
        }
        return;
      }
      try {
        await _accept(id, seq, op, p);
      } catch (_) {
        if (_incoming?.message.id == id) await _discard();
        if (!_closed) {
          await _send({'op': 'ack', 'id': id, 'seq': seq, 'ok': false});
        }
        rethrow;
      }
      if (!_closed) {
        await _send({'op': 'ack', 'id': id, 'seq': seq, 'ok': true});
      }
    }).catchError((Object error) {
      if (!_closed) onError('Incoming file transfer failed: $error');
    });
  }

  Future<void> _accept(
      String id, int seq, String op, Map<String, dynamic> p) async {
    if (op == 'start') {
      if (_incoming != null || seq != 0) {
        throw StateError('Unexpected file manifest.');
      }
      final directory = await storageDirectory();
      final attachments = <Attachment>[];
      for (final entry in p['attachments'] as List) {
        final a = Attachment.fromJson(entry as Map<String, dynamic>)
            .copyWith(clearFilePath: true);
        if (entry['file'] == true) {
          if (a.sizeBytes == null || a.sizeBytes! < 0) {
            throw const FormatException('Invalid file length.');
          }
          final suffix =
              AttachmentMessageService.storageExtension(a.displayName, a.type);
          attachments.add(a.copyWith(
              filePath:
                  path.join(directory.path, '${const Uuid().v4()}$suffix')));
        } else {
          attachments.add(a);
        }
      }
      final incoming = _incoming = _Incoming(Message(
        id: id,
        conversationId: conversationId,
        senderId: remoteFingerprint,
        body: '',
        type: MessageType.values.byName(p['type'] as String),
        deliveryState: MessageDeliveryState.delivered,
        createdAt: DateTime.parse(p['created'] as String),
        isOutgoing: false,
        burnAfterRead: p['burn'] as bool,
        expiresAt: p['expires'] == null
            ? null
            : DateTime.parse(p['expires'] as String),
        replyToMessageId: p['replyId'] as String?,
        replyToBody: p['replyBody'] as String?,
        attachments: attachments,
      ));
      for (final a
          in incoming.message.attachments.where((a) => a.hasFilePath)) {
        await File(a.filePath!).create(exclusive: true);
        incoming.createdFiles.add(File(a.filePath!));
      }
    } else {
      final incoming = _incoming;
      if (incoming == null ||
          incoming.message.id != id ||
          seq != incoming.nextSequence) {
        throw const FormatException('Out-of-order file transfer packet.');
      }
      _idle?.cancel();
      if (op == 'data') {
        final i = p['file'] as int;
        final a = incoming.message.attachments[i];
        final data = p['data'] as String;
        if (!a.hasFilePath || data.length > ((_blockBytes + 2) ~/ 3) * 4) {
          throw const FormatException('Invalid attachment block.');
        }
        final bytes = base64Decode(data);
        final count = incoming.written[i] + bytes.length;
        if (bytes.isEmpty ||
            bytes.length > _blockBytes ||
            count > a.sizeBytes!) {
          throw const FormatException(
              'Attachment exceeds its declared length.');
        }
        await File(a.filePath!).writeAsBytes(bytes, mode: FileMode.append);
        incoming.written[i] = count;
        incoming.nextSequence++;
      } else if (op == 'finish') {
        final attachments = incoming.message.attachments;
        for (var i = 0; i < attachments.length; i++) {
          if (attachments[i].hasFilePath &&
              incoming.written[i] != attachments[i].sizeBytes) {
            throw const FormatException('Attachment is incomplete.');
          }
        }
        if (_closed) throw StateError('File transfer channel closed.');
        if (incoming.message.isExpired) {
          throw StateError('The incoming message expired.');
        }
        await saveMessage(incoming.message);
        _incoming = null;
        _idle?.cancel();
        return;
      } else {
        throw const FormatException('Unknown file transfer operation.');
      }
    }
    _idle?.cancel();
    final pending = _incoming;
    _idle = Timer(_idleTimeout, () {
      _work = _work.then((_) async {
        if (!identical(_incoming, pending)) return;
        await _discard();
        if (!_closed) {
          onError('Incoming file transfer timed out waiting for the peer.');
        }
      }).catchError((Object error) {
        onError('Could not remove incomplete attachments: $error');
      });
    });
  }

  Future<void> _discard() async {
    _idle?.cancel();
    final incoming = _incoming;
    _incoming = null;
    if (incoming != null) {
      for (final file in incoming.createdFiles) {
        await file.delete();
      }
    }
  }

  Future<void> close() {
    _closed = true;
    _idle?.cancel();
    final ack = _ack;
    if (ack != null && !ack.isCompleted) ack.complete(false);
    return _work.then((_) => _discard());
  }
}

class _Incoming {
  _Incoming(this.message)
      : written = List.filled(message.attachments.length, 0);
  final Message message;
  final List<int> written;
  final createdFiles = <File>[];
  int nextSequence = 1;
}

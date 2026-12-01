import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gungchat/app/providers.dart';
import 'package:gungchat/core/encryption/crypto_service.dart';
import 'package:gungchat/core/encryption/key_manager.dart';
import 'package:gungchat/core/networking/ice_manager.dart';
import 'package:gungchat/core/networking/data_channel_text_framer.dart';
import 'package:gungchat/core/networking/signaling_service.dart';
import 'package:gungchat/core/networking/webrtc_manager.dart';
import 'package:gungchat/features/chat/lan_signaling_service.dart';
import 'package:gungchat/features/chat/presence_status.dart';
import 'package:gungchat/features/chat/peer_session_controller.dart';
import 'package:gungchat/features/chat/reaction_service.dart';
import 'package:gungchat/features/chat/voice_message_service.dart';
import 'package:gungchat/features/chat/attachment_message_service.dart';
import 'package:gungchat/features/chat/attachment_transfer.dart';
import 'package:gungchat/features/chat/message_service.dart';
import 'package:gungchat/features/contacts/contact_exchange_service.dart';
import 'package:gungchat/features/contacts/discovery_service.dart';
import 'package:gungchat/models/contact.dart';
import 'package:gungchat/models/message.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' hide MessageType;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as path;

void main() {
  group('PeerTransportEnvelope', () {
    final payload = EncryptedPayload(
      nonce: Uint8List.fromList(const [1, 2, 3]),
      cipherText: Uint8List.fromList(const [4, 5, 6]),
      mac: Uint8List.fromList(const [7, 8, 9]),
    );

    test('round-trips secure message envelopes', () {
      final envelope = PeerTransportEnvelope.message(
        messageId: 'message-1',
        senderFingerprint: 'aa:bb:cc:dd',
        payload: payload,
        createdAt: DateTime.utc(2025, 1, 2, 3, 4, 5),
        burnAfterRead: true,
        replyToMessageId: 'message-0',
        replyToBody: 'earlier encrypted message',
      );

      final decoded = PeerTransportEnvelope.decodeTransportString(
        envelope.encodeTransportString(),
      );

      expect(decoded.kind, PeerTransportEnvelopeKind.message);
      expect(decoded.messageId, 'message-1');
      expect(decoded.senderFingerprint, 'aa:bb:cc:dd');
      expect(decoded.burnAfterRead, isTrue);
      expect(decoded.replyToMessageId, 'message-0');
      expect(decoded.replyToBody, 'earlier encrypted message');
      expect(decoded.payload, isNotNull);
      expect(decoded.payload!.cipherText, payload.cipherText);
    });

    test('round-trips typing envelopes', () {
      final envelope = PeerTransportEnvelope.typing(
        senderFingerprint: 'ff:ee:dd:cc',
        createdAt: DateTime.utc(2025, 1, 2, 3, 4, 5),
        isTyping: true,
      );

      final decoded = PeerTransportEnvelope.decodeTransportString(
        envelope.encodeTransportString(),
      );

      expect(decoded.kind, PeerTransportEnvelopeKind.typing);
      expect(decoded.senderFingerprint, 'ff:ee:dd:cc');
      expect(decoded.isTyping, isTrue);
      expect(decoded.messageId, isNull);
      expect(decoded.payload, isNull);
    });

    test('round-trips delivery receipt envelopes', () {
      final envelope = PeerTransportEnvelope.receipt(
        messageId: 'message-2',
        senderFingerprint: '55:66:77:88',
        createdAt: DateTime.utc(2025, 1, 2, 3, 4, 5),
        receiptState: MessageDeliveryState.delivered,
      );

      final decoded = PeerTransportEnvelope.decodeTransportString(
        envelope.encodeTransportString(),
      );

      expect(decoded.kind, PeerTransportEnvelopeKind.receipt);
      expect(decoded.messageId, 'message-2');
      expect(decoded.senderFingerprint, '55:66:77:88');
      expect(decoded.receiptState, MessageDeliveryState.delivered);
      expect(decoded.payload, isNull);
      expect(decoded.isTyping, isNull);
    });

    test('round-trips presence envelopes', () {
      final envelope = PeerTransportEnvelope.presence(
        senderFingerprint: '12:34:56:78',
        createdAt: DateTime.utc(2025, 1, 2, 3, 4, 5),
        presenceStatus: PeerPresenceStatus.away,
      );

      final decoded = PeerTransportEnvelope.decodeTransportString(
        envelope.encodeTransportString(),
      );

      expect(decoded.kind, PeerTransportEnvelopeKind.presence);
      expect(decoded.senderFingerprint, '12:34:56:78');
      expect(decoded.presenceStatus, PeerPresenceStatus.away);
      expect(decoded.payload, isNull);
      expect(decoded.isTyping, isNull);
      expect(decoded.receiptState, isNull);
    });

    test('round-trips custom status text envelopes', () {
      final envelope = PeerTransportEnvelope.statusText(
        senderFingerprint: '22:33:44:55',
        createdAt: DateTime.utc(2025, 1, 2, 3, 4, 5),
        statusText: 'In a meeting',
      );

      final decoded = PeerTransportEnvelope.decodeTransportString(
        envelope.encodeTransportString(),
      );

      expect(decoded.kind, PeerTransportEnvelopeKind.statusText);
      expect(decoded.senderFingerprint, '22:33:44:55');
      expect(decoded.statusText, 'In a meeting');
    });

    test('round-trips read receipt envelopes', () {
      final envelope = PeerTransportEnvelope.receipt(
        messageId: 'message-3',
        senderFingerprint: '99:aa:bb:cc',
        createdAt: DateTime.utc(2025, 1, 2, 3, 4, 5),
        receiptState: MessageDeliveryState.read,
      );

      final decoded = PeerTransportEnvelope.decodeTransportString(
        envelope.encodeTransportString(),
      );

      expect(decoded.kind, PeerTransportEnvelopeKind.receipt);
      expect(decoded.messageId, 'message-3');
      expect(decoded.receiptState, MessageDeliveryState.read);
    });

    test('round-trips reaction envelopes', () {
      final envelope = PeerTransportEnvelope.reaction(
        messageId: 'message-4',
        senderFingerprint: '00:11:22:33',
        createdAt: DateTime.utc(2025, 1, 2, 3, 4, 5),
        reactions: const {
          '👍': ['00:11:22:33'],
          '❤️': ['44:55:66:77', '00:11:22:33'],
        },
      );

      final decoded = PeerTransportEnvelope.decodeTransportString(
        envelope.encodeTransportString(),
      );

      expect(decoded.kind, PeerTransportEnvelopeKind.reaction);
      expect(decoded.messageId, 'message-4');
      expect(decoded.reactions, const {
        '👍': ['00:11:22:33'],
        '❤️': ['44:55:66:77', '00:11:22:33'],
      });
    });

    test('round-trips message edit envelopes', () {
      final envelope = PeerTransportEnvelope.messageEdit(
        messageId: 'message-5',
        senderFingerprint: 'ab:cd:ef:12',
        createdAt: DateTime.utc(2025, 1, 2, 3, 4, 5),
        content: 'updated body',
      );

      final decoded = PeerTransportEnvelope.decodeTransportString(
        envelope.encodeTransportString(),
      );

      expect(decoded.kind, PeerTransportEnvelopeKind.messageEdit);
      expect(decoded.messageId, 'message-5');
      expect(decoded.content, 'updated body');
    });

    test('round-trips message delete envelopes', () {
      final envelope = PeerTransportEnvelope.messageDelete(
        messageId: 'message-6',
        senderFingerprint: 'ab:cd:ef:34',
        createdAt: DateTime.utc(2025, 1, 2, 3, 4, 5),
        deleteMode: MessageDeleteMode.hardDelete,
      );

      final decoded = PeerTransportEnvelope.decodeTransportString(
        envelope.encodeTransportString(),
      );

      expect(decoded.kind, PeerTransportEnvelopeKind.messageDelete);
      expect(decoded.messageId, 'message-6');
      expect(decoded.deleteMode, MessageDeleteMode.hardDelete);
    });

    test('decodes legacy message envelopes without kind', () {
      final legacyJson = jsonEncode({
        'messageId': 'legacy-message',
        'senderFingerprint': '11:22:33:44',
        'payload': payload.toJson(),
        'createdAt': DateTime.utc(2025, 1, 2, 3, 4, 5).toIso8601String(),
        'burnAfterRead': false,
      });

      final decoded =
          PeerTransportEnvelope.decodeTransportString(legacyJson);

      expect(decoded.kind, PeerTransportEnvelopeKind.message);
      expect(decoded.messageId, 'legacy-message');
      expect(decoded.burnAfterRead, isFalse);
      expect(decoded.payload, isNotNull);
    });
  });

  group('PeerSessionController', () {
    group('file transfer', () {
      late Directory dir;
      late _FakeWebRtcManager a, b;
      late _FakeMessageService receiverMessages, senderMessages;
      late PeerSessionController sender, receiver;

      Future<void> connect({bool legacy = false}) async {
        dir = await Directory.systemTemp.createTemp('gungchat-transfer-');
        addTearDown(() => dir.delete(recursive: true));
        a = _FakeWebRtcManager();
        b = _FakeWebRtcManager();
        a.peer = b;
        b.peer = a;
        final crypto = CryptoService();
        receiverMessages = _FakeMessageService(cryptoService: crypto);
        senderMessages = _FakeMessageService(cryptoService: crypto);
        final storage = _TestAttachmentStorage(dir);
        Future<PeerSessionController> peer(
            _FakeWebRtcManager rtc, _FakeMessageService db) async {
          final identity = await _buildIdentity(crypto);
          final controller = PeerSessionController(
            loadIdentity: () async => identity,
            loadMessageService: () async => db,
            loadVoiceMessageService: () => _UnusedVoiceMessageService(),
            loadAttachmentMessageService: () => storage,
            refreshConversation: (_) {},
            reactionService: const ReactionService(),
            webRtcManager: rtc,
            signalingService: const ManualSignalingService(),
            cryptoService: crypto,
            dispatchLocalSignal: (
                {required encodedSignal, required targetAddress}) async {},
            isBlockedFingerprint: (_) => false,
            loadBurnAfterReadDelay: () => const Duration(seconds: 30),
          );
          addTearDown(rtc.dispose);
          addTearDown(controller.dispose);
          return controller;
        }

        sender = await peer(a, senderMessages);
        receiver = await peer(b, receiverMessages);
        await sender.startOffer();
        await receiver
            .applyRemoteSignal(sender.state.localSignals.single.encoded);
        const signaling = ManualSignalingService();
        final answer =
            signaling.decode(receiver.state.localSignals.single.encoded);
        if (legacy) answer.payload.remove(AttachmentTransfer.capability);
        await sender.applyRemoteSignal(signaling.encode(answer));
        b.emitState(WebRtcSessionState.open);
        a.emitState(WebRtcSessionState.open);
        await Future<void>.delayed(Duration.zero);
      }

      test('delivers a video over 100 MiB intact in bounded packets', () async {
        await connect();
        final source = File(path.join(dir.path, 'video.mp4'));
        final output = await source.open(mode: FileMode.write);
        final block = Uint8List(1024 * 1024);
        for (var i = 0; i < 101; i++) {
          block.fillRange(0, block.length, i);
          await output.writeFrom(block);
        }
        await output.writeFrom([1, 2, 3]);
        await output.close();
        final attachment = Attachment(
          id: 'video',
          type: AttachmentType.video,
          displayName: 'video.mp4',
          filePath: source.path,
          sizeBytes: await source.length(),
        );
        final ok = await sender.sendAttachments(
          messageType: MessageType.video,
          attachments: [attachment],
          burnAfterRead: false,
        );
        expect(ok, isTrue,
            reason: sender.state.lastError ?? receiver.state.lastError);
        final message = receiverMessages.messages.values
            .singleWhere((m) => m.hasAttachments);
        final saved = File(message.attachments.single.filePath!);
        expect(await saved.length(), 101 * 1024 * 1024 + 3);
        Future<Hash> checksum(File file) async {
          final sink = Sha256().newHashSink();
          await file.openRead().forEach(sink.add);
          sink.close();
          return sink.hash();
        }

        expect(await checksum(saved), await checksum(source));
        expect(senderMessages.deliveryStates[message.id],
            MessageDeliveryState.delivered);
        expect(a.maxPacketLength, lessThan(512 * 1024));
      }, timeout: const Timeout(Duration(minutes: 3)));

      test('disconnect after a block fails the send and removes partial files',
          () async {
        await connect();
        final source = File(path.join(dir.path, 'video.mp4'));
        await source.writeAsBytes(Uint8List(1024 * 1024));
        final attachment = Attachment(
            id: 'v',
            type: AttachmentType.video,
            displayName: 'video.mp4',
            filePath: source.path);
        final partialWritten = Completer<void>();
        b.interruptAfterAcks = 2;
        b.onInterrupted = partialWritten.complete;
        final pending = sender.sendAttachments(
            messageType: MessageType.video,
            attachments: [attachment],
            burnAfterRead: false);
        await partialWritten.future.timeout(const Duration(seconds: 10));
        await Future.wait([sender.resetSession(), receiver.resetSession()]);
        expect(await pending, isFalse);
        expect(senderMessages.deliveryStates.values,
            contains(MessageDeliveryState.failed));
        expect(receiverMessages.messages.values.where((m) => m.hasAttachments),
            isEmpty);
        expect(await dir.list().map((entry) => entry.path).toList(),
            [source.path]);
      });

      test('sends small files to a peer without the streaming capability',
          () async {
        await connect(legacy: true);
        final source = File(path.join(dir.path, 'image.png'));
        const bytes = [1, 73, 255];
        await source.writeAsBytes(bytes);
        final saved = receiverMessages.nextAttachment.future;
        expect(
            await sender.sendAttachments(
              messageType: MessageType.image,
              attachments: [
                Attachment(
                    id: 'img',
                    type: AttachmentType.image,
                    displayName: 'image.png',
                    filePath: source.path)
              ],
              burnAfterRead: false,
            ),
            isTrue);
        final message = await saved.timeout(const Duration(seconds: 5));
        expect(await File(message.attachments.single.filePath!).readAsBytes(),
            bytes);
        expect(a.sentStreamPacket, isFalse);
      });
    });

    test('reconnects a saved peer at its new LAN address after disconnect', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({});
      final cryptoService = CryptoService();
      final remoteIdentity = await _buildIdentity(cryptoService);
      final peer = Contact(
        id: remoteIdentity.fingerprint,
        displayName: 'Saved peer',
        fingerprint: remoteIdentity.fingerprint,
        lastKnownAddress: '192.168.1.20:45454',
        trustLevel: ContactTrustLevel.verified,
      );
      final webRtcManager = _FakeWebRtcManager();
      final discovery = _ReconnectDiscoveryService();
      final lan = _RecordingLanSignalingService();
      final container = ProviderContainer(
        overrides: [
          webRtcManagerProvider.overrideWithValue(webRtcManager),
          discoveryServiceProvider.overrideWithValue(discovery),
          lanSignalingServiceProvider.overrideWithValue(lan),
          messageServiceProvider.overrideWith(
            (ref) async => _FakeMessageService(cryptoService: cryptoService),
          ),
        ],
      );
      addTearDown(webRtcManager.dispose);
      addTearDown(lan.dispose);
      addTearDown(container.dispose);
      final controller = container.read(peerSessionControllerProvider.notifier);
      PeerSessionState session() => container.read(peerSessionControllerProvider);

      Future<void> answerWith(DeviceIdentity identity, Contact contact) async {
        final answer = SignalingEnvelope(
          type: SignalingEnvelopeType.answer,
          sessionId: session().sessionId!,
          payload: {
            'description': RTCSessionDescription('answer-sdp', 'answer').toMap(),
            'identity': {
              'publicKey': base64Encode(identity.publicKey),
              'fingerprint': identity.fingerprint,
            },
          },
          sentAt: DateTime.now(),
        );
        await controller.applyRemoteSignal(
          const ManualSignalingService().encode(answer),
          targetContact: contact,
        );
      }

      await controller.startOffer(targetContact: peer);
      expect(await lan.nextTarget, peer.lastKnownAddress);
      await answerWith(remoteIdentity, peer);
      webRtcManager.emitState(WebRtcSessionState.open);
      await Future<void>.delayed(Duration.zero);
      expect(session().isTransportReady, isTrue);
      final firstSessionId = session().sessionId;
      webRtcManager.emitState(WebRtcSessionState.disconnected);
      await Future<void>.delayed(Duration.zero);
      discovery.currentAddress = '192.168.1.42:45454';

      await controller.startOffer(targetContact: peer);

      expect(await lan.nextTarget, discovery.currentAddress);
      expect(session().sessionId, isNot(firstSessionId));

      final otherIdentity = await _buildIdentity(cryptoService);
      await answerWith(
        otherIdentity,
        peer.copyWith(fingerprint: otherIdentity.fingerprint),
      );
      expect(session().lastError, contains('does not match the selected contact'));
      expect(session().hasSharedSecret, isFalse);
      expect(session().expectedRemoteFingerprint, peer.fingerprint);

      await answerWith(remoteIdentity, peer);
      webRtcManager.emitState(WebRtcSessionState.open);
      await Future<void>.delayed(Duration.zero);
      expect(session().targetAddress, discovery.currentAddress);
      expect(session().isTransportReady, isTrue);
    });

    test('sends hello automatically when QR-initiated session opens', () async {
      final cryptoService = CryptoService();
      final localIdentity = await _buildIdentity(cryptoService);
      final remoteIdentity = await _buildIdentity(cryptoService);
      final remoteContactCard = ContactCard(
        displayName: 'Device B',
        fingerprint: remoteIdentity.fingerprint,
        addresses: const ['192.168.1.25'],
        port: DiscoveryService.discoveryPort,
      );
      final remoteContact =
          const ContactExchangeService().contactFromCard(remoteContactCard);
      final webRtcManager = _FakeWebRtcManager();
      final messageService = _FakeMessageService(
        cryptoService: cryptoService,
      );
      final controller = PeerSessionController(
        loadIdentity: () async => localIdentity,
        loadMessageService: () async => messageService,
        loadVoiceMessageService: () => _UnusedVoiceMessageService(),
        loadAttachmentMessageService: () => _UnusedAttachmentMessageService(),
        refreshConversation: (_) {},
        reactionService: const ReactionService(),
        webRtcManager: webRtcManager,
        signalingService: const ManualSignalingService(),
        cryptoService: cryptoService,
        dispatchLocalSignal: ({
          required encodedSignal,
          required targetAddress,
        }) async {},
        isBlockedFingerprint: (_) => false,
        loadBurnAfterReadDelay: () => const Duration(seconds: 30),
      );
      addTearDown(controller.dispose);
      addTearDown(webRtcManager.dispose);

      await controller.startOffer(targetContact: remoteContact);
      final answer = SignalingEnvelope(
        type: SignalingEnvelopeType.answer,
        sessionId: controller.state.sessionId!,
        payload: {
          'description': RTCSessionDescription('answer-sdp', 'answer').toMap(),
          'identity': {
            'publicKey': base64Encode(remoteIdentity.publicKey),
            'fingerprint': remoteIdentity.fingerprint,
          },
        },
        sentAt: DateTime.now(),
      );
      await controller.applyRemoteSignal(
        const ManualSignalingService().encode(answer),
        targetContact: remoteContact,
      );

      webRtcManager.emitState(WebRtcSessionState.open);
      await Future<void>.delayed(Duration.zero);

      expect(messageService.createdLocalBodies, ['hello']);
      expect(webRtcManager.sentTexts, hasLength(1));
      expect(controller.state.lastEvent, 'Secure message sent.');
    });

    test(
      'schedules burn-after-read deletion after the configured delay',
      () async {
        final cryptoService = CryptoService();
        final localIdentity = await _buildIdentity(cryptoService);
        final webRtcManager = _FakeWebRtcManager();
        final messageService = _FakeMessageService(
          cryptoService: cryptoService,
        );
        final controller = PeerSessionController(
          loadIdentity: () async => localIdentity,
          loadMessageService: () async => messageService,
          loadVoiceMessageService: () => _UnusedVoiceMessageService(),
          loadAttachmentMessageService: () => _UnusedAttachmentMessageService(),
          refreshConversation: (_) {},
          reactionService: const ReactionService(),
          webRtcManager: webRtcManager,
          signalingService: const ManualSignalingService(),
          cryptoService: cryptoService,
          dispatchLocalSignal: ({
            required encodedSignal,
            required targetAddress,
          }) async {},
          isBlockedFingerprint: (_) => false,
          loadBurnAfterReadDelay: () => const Duration(seconds: 30),
        );
        addTearDown(controller.dispose);
        addTearDown(webRtcManager.dispose);

        final message = Message(
          id: 'burn-after-read-1',
          conversationId: 'peer:test',
          senderId: 'peer-device',
          body: 'secret',
          type: MessageType.text,
          deliveryState: MessageDeliveryState.delivered,
          createdAt: DateTime.now(),
          isOutgoing: false,
          burnAfterRead: true,
        );
        messageService.seedMessage(message);

        final beforeRead = DateTime.now();
        await controller.markMessagesRead(
          conversationId: message.conversationId,
          messageIds: [message.id],
          sendReceipt: false,
        );

        final updatedMessage = await messageService.getMessage(message.id);
        expect(updatedMessage, isNotNull);
        expect(messageService.deletedMessageIds, isEmpty);
        expect(updatedMessage!.deliveryState, MessageDeliveryState.read);
        expect(updatedMessage.expiresAt, isNotNull);
        expect(
          updatedMessage.expiresAt!.difference(beforeRead),
          greaterThanOrEqualTo(const Duration(seconds: 29)),
        );
        expect(
          updatedMessage.expiresAt!.difference(beforeRead),
          lessThan(const Duration(seconds: 31)),
        );
      },
    );
  });
}

class _ReconnectDiscoveryService extends DiscoveryService {
  _ReconnectDiscoveryService() : super(readLocalFingerprint: () => null);

  String? currentAddress;

  @override
  Future<String?> findPeerAddress(
    String fingerprint, {
    Duration timeout = const Duration(seconds: 1),
  }) async => currentAddress;
}

class _RecordingLanSignalingService extends LanSignalingService {
  Completer<String> _target = Completer<String>();

  Future<String> get nextTarget async {
    final target = await _target.future.timeout(const Duration(seconds: 2));
    _target = Completer<String>();
    return target;
  }

  @override
  Future<void> sendSignal({
    required String encodedSignal,
    required String targetAddress,
    required DeviceIdentity identity,
    String? displayName,
    Duration timeout = const Duration(seconds: 4),
  }) async {
    _target.complete(targetAddress);
  }
}

Future<DeviceIdentity> _buildIdentity(CryptoService cryptoService) async {
  final keyPair = await cryptoService.generateIdentityKeyPair();
  final publicKey = Uint8List.fromList(keyPair.publicKey.bytes);
  final privateKey = Uint8List.fromList(keyPair.bytes);
  final digest = await Sha256().hash(publicKey);
  final fingerprint = digest.bytes
      .take(8)
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join(':');

  return DeviceIdentity(
    publicKey: publicKey,
    privateKey: privateKey,
    fingerprint: fingerprint,
  );
}

class _FakeWebRtcManager extends WebRtcManager {
  _FakeWebRtcManager() : super(iceManager: const IceManager());

  final StreamController<WebRtcSessionState> _states =
      StreamController<WebRtcSessionState>.broadcast();
  final List<String> sentTexts = <String>[];
  _FakeWebRtcManager? peer;
  final framer = DataChannelTextFramer();
  void Function(String)? onText;
  int maxPacketLength = 0;
  bool sentStreamPacket = false;
  int? interruptAfterAcks;
  void Function()? onInterrupted;

  @override
  Stream<WebRtcSessionState> get states => _states.stream;

  @override
  bool get isOpen => true;

  @override
  Future<void> initialize({
    required bool initiator,
    required void Function(String message) onMessage,
    void Function(RTCIceCandidate candidate)? onIceCandidate,
  }) async {
    onText = onMessage;
  }

  @override
  Future<RTCSessionDescription> createAnswer(
      RTCSessionDescription remoteOffer) async {
    return RTCSessionDescription('answer-sdp', 'answer');
  }

  @override
  Future<RTCSessionDescription> createOffer() async {
    return RTCSessionDescription('offer-sdp', 'offer');
  }

  @override
  Future<void> applyRemoteDescription(RTCSessionDescription description) async {}

  @override
  Future<void> addIceCandidate(RTCIceCandidate candidate) async {}

  @override
  Future<void> sendText(String message) async {
    final other = peer;
    if (other == null) {
      sentTexts.add(message);
      return;
    }
    if (message.length > maxPacketLength) maxPacketLength = message.length;
    if (message.startsWith(AttachmentTransfer.prefix)) sentStreamPacket = true;
    if (interruptAfterAcks != null &&
        message.startsWith(AttachmentTransfer.prefix)) {
      interruptAfterAcks = interruptAfterAcks! - 1;
      if (interruptAfterAcks == 0) {
        onInterrupted!();
        return;
      }
    }
    for (final frame in framer.frame(message)) {
      final packet = other.framer.consumeFrame(frame);
      if (packet != null) other.onText!(packet);
    }
  }

  @override
  Future<void> close() async {}

  void emitState(WebRtcSessionState state) {
    _states.add(state);
  }

  void dispose() {
    _states.close();
  }
}

class _FakeMessageService implements MessageService {
  _FakeMessageService({required CryptoService cryptoService})
      : _cryptoService = cryptoService;

  final CryptoService _cryptoService;
  final List<String> createdLocalBodies = <String>[];
  final Map<String, Message> messages = <String, Message>{};
  final Map<String, MessageDeliveryState> deliveryStates =
      <String, MessageDeliveryState>{};
  final List<String> deletedMessageIds = <String>[];
  final nextAttachment = Completer<Message>();

  void seedMessage(Message message) {
    messages[message.id] = message;
    deliveryStates[message.id] = message.deliveryState;
  }

  @override
  Future<Message> createLocalMessage({
    required String conversationId,
    required String senderId,
    required String body,
    MessageType type = MessageType.text,
    bool burnAfterRead = true,
    Duration? ttl,
    MessageDeliveryState deliveryState = MessageDeliveryState.local,
    String? replyToMessageId,
    String? replyToBody,
    String? audioFilePath,
    int? audioDurationMs,
    List<Attachment> attachments = const <Attachment>[],
  }) async {
    createdLocalBodies.add(body);
    final message = Message(
      id: 'message-${createdLocalBodies.length}',
      conversationId: conversationId,
      senderId: senderId,
      body: body,
      type: type,
      deliveryState: deliveryState,
      createdAt: DateTime.now(),
      isOutgoing: true,
      burnAfterRead: burnAfterRead,
      expiresAt: null,
      replyToMessageId: replyToMessageId,
      replyToBody: replyToBody,
      audioFilePath: audioFilePath,
      audioDurationMs: audioDurationMs,
      attachments: attachments,
    );
    messages[message.id] = message;
    deliveryStates[message.id] = deliveryState;
    return message;
  }

  @override
  Future<EncryptedPayload> encryptForTransport({
    required String body,
    required SecretKey sharedSecret,
  }) {
    return _cryptoService.encryptString(
      plaintext: body,
      secretKey: sharedSecret,
    );
  }

  @override
  Future<String?> decryptFromTransport({
    required EncryptedPayload payload,
    required SecretKey sharedSecret,
  }) =>
      _cryptoService.decryptString(payload: payload, secretKey: sharedSecret);

  @override
  Future<void> saveInboundMessage(Message message) async {
    seedMessage(message);
    if (message.hasAttachments && !nextAttachment.isCompleted) {
      nextAttachment.complete(message);
    }
  }

  @override
  Future<void> updateDeliveryState(
    String messageId,
    MessageDeliveryState deliveryState,
  ) async {
    deliveryStates[messageId] = deliveryState;
    final message = messages[messageId];
    if (message != null) {
      messages[messageId] = message.copyWith(deliveryState: deliveryState);
    }
  }

  @override
  Future<Message?> getMessage(String messageId) async {
    return messages[messageId];
  }

  @override
  Future<void> updateMessageExpiry({
    required String messageId,
    DateTime? expiresAt,
  }) async {
    final message = messages[messageId];
    if (message == null) {
      return;
    }
    messages[messageId] = expiresAt == null
        ? message.copyWith(clearExpiresAt: true)
        : message.copyWith(expiresAt: expiresAt);
  }

  @override
  Future<void> deleteMessage(String messageId) async {
    deletedMessageIds.add(messageId);
    messages.remove(messageId);
  }

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedVoiceMessageService implements VoiceMessageService {
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedAttachmentMessageService implements AttachmentMessageService {
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestAttachmentStorage extends AttachmentMessageService {
  const _TestAttachmentStorage(this.directory);
  final Directory directory;
  @override
  Future<Directory> storageDirectory() async => directory;
}

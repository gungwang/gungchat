import 'package:flutter_test/flutter_test.dart';
import 'package:gungchat/core/networking/signaling_service.dart';
import 'package:gungchat/features/chat/incoming_connection_controller.dart';
import 'package:gungchat/models/contact.dart';

void main() {
  late List<String> applied;
  late int ringStarts;
  late int ringStops;
  late IncomingConnectionController controller;

  const contact = Contact(
    id: 'alice',
    displayName: 'Alice',
    fingerprint: 'fp-alice',
    trustLevel: ContactTrustLevel.verified,
  );

  SignalingEnvelope envelope(SignalingEnvelopeType type, String sessionId) {
    return SignalingEnvelope(
      type: type,
      sessionId: sessionId,
      payload: const {},
      sentAt: DateTime(2024),
    );
  }

  setUp(() {
    applied = [];
    ringStarts = 0;
    ringStops = 0;
    controller = IncomingConnectionController(
      applySignal: (raw, _) async => applied.add(raw),
      startRinging: () async => ringStarts++,
      stopRinging: () async => ringStops++,
    );
  });

  test('holds the offer and rings until accepted, then applies offer and ICE',
      () async {
    controller.receiveOffer(
      contact: contact,
      envelope: envelope(SignalingEnvelopeType.offer, 's1'),
      rawSignal: 'offer',
    );
    expect(
      controller.bufferIce(envelope(SignalingEnvelopeType.iceCandidate, 's1'), 'ice1'),
      isTrue,
    );
    expect(
      controller.bufferIce(envelope(SignalingEnvelopeType.iceCandidate, 'other'), 'x'),
      isFalse,
    );

    expect(applied, isEmpty);
    expect(ringStarts, 1);
    expect(controller.state?.contact.displayName, 'Alice');

    await controller.accept();

    expect(applied, ['offer', 'ice1']);
    expect(controller.state, isNull);
    expect(ringStops, 1);
  });

  test('decline drops the offer and stops ringing', () {
    controller.receiveOffer(
      contact: contact,
      envelope: envelope(SignalingEnvelopeType.offer, 's1'),
      rawSignal: 'offer',
    );
    controller.decline();

    expect(controller.state, isNull);
    expect(ringStops, 1);
    expect(applied, isEmpty);
    expect(
      controller.bufferIce(envelope(SignalingEnvelopeType.iceCandidate, 's1'), 'ice'),
      isFalse,
    );
  });

  test('unanswered request stops ringing after the timeout', () async {
    final timed = IncomingConnectionController(
      applySignal: (raw, _) async => applied.add(raw),
      startRinging: () async => ringStarts++,
      stopRinging: () async => ringStops++,
      ringTimeout: const Duration(milliseconds: 20),
    );
    timed.receiveOffer(
      contact: contact,
      envelope: envelope(SignalingEnvelopeType.offer, 's1'),
      rawSignal: 'offer',
    );
    await Future<void>.delayed(const Duration(milliseconds: 60));

    expect(timed.state, isNull);
    expect(ringStops, 1);
    expect(applied, isEmpty);
  });
}
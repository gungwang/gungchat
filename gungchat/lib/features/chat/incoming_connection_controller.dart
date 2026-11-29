import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/networking/signaling_service.dart';
import '../../models/contact.dart';

typedef ApplyIncomingSignal = Future<void> Function(
  String rawSignal,
  Contact contact,
);

@immutable
class IncomingConnectionRequest {
  const IncomingConnectionRequest({
    required this.contact,
    required this.sessionId,
    required this.offerSignal,
    this.iceSignals = const [],
  });

  final Contact contact;
  final String sessionId;
  final String offerSignal;
  final List<String> iceSignals;

  IncomingConnectionRequest withIce(String rawSignal) {
    return IncomingConnectionRequest(
      contact: contact,
      sessionId: sessionId,
      offerSignal: offerSignal,
      iceSignals: [...iceSignals, rawSignal],
    );
  }
}

/// Holds a LAN offer from a saved contact until the user accepts it, ringing
/// meanwhile, so connecting behaves like an incoming phone call.
class IncomingConnectionController
    extends StateNotifier<IncomingConnectionRequest?> {
  IncomingConnectionController({
    required ApplyIncomingSignal applySignal,
    required Future<void> Function() startRinging,
    required Future<void> Function() stopRinging,
    this.ringTimeout = const Duration(seconds: 45),
  })  : _applySignal = applySignal,
        _startRinging = startRinging,
        _stopRinging = stopRinging,
        super(null);

  final ApplyIncomingSignal _applySignal;
  final Future<void> Function() _startRinging;
  final Future<void> Function() _stopRinging;
  final Duration ringTimeout;
  Timer? _timeoutTimer;
  String? _acceptingSessionId;
  final List<String> _lateIce = [];

  void receiveOffer({
    required Contact contact,
    required SignalingEnvelope envelope,
    required String rawSignal,
  }) {
    final alreadyRinging = state != null;
    state = IncomingConnectionRequest(
      contact: contact,
      sessionId: envelope.sessionId,
      offerSignal: rawSignal,
    );
    _timeoutTimer?.cancel();
    _timeoutTimer = Timer(ringTimeout, decline);
    if (!alreadyRinging) {
      unawaited(_startRinging());
    }
  }

  /// Returns true when the ICE payload belongs to the pending request.
  bool bufferIce(SignalingEnvelope envelope, String rawSignal) {
    if (_acceptingSessionId != null &&
        _acceptingSessionId == envelope.sessionId) {
      _lateIce.add(rawSignal);
      return true;
    }
    final request = state;
    if (request == null || request.sessionId != envelope.sessionId) {
      return false;
    }
    state = request.withIce(rawSignal);
    return true;
  }

  Future<void> accept() async {
    final request = state;
    if (request == null) {
      return;
    }
    _clear();
    // ICE that arrives while the offer is still being applied is queued too.
    _acceptingSessionId = request.sessionId;
    _lateIce
      ..clear()
      ..addAll(request.iceSignals);
    try {
      await _applySignal(request.offerSignal, request.contact);
      while (_lateIce.isNotEmpty) {
        await _applySignal(_lateIce.removeAt(0), request.contact);
      }
    } finally {
      _acceptingSessionId = null;
      _lateIce.clear();
    }
  }

  void decline() {
    if (state == null) {
      return;
    }
    _clear();
  }

  void _clear() {
    _timeoutTimer?.cancel();
    _timeoutTimer = null;
    state = null;
    unawaited(_stopRinging());
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    unawaited(_stopRinging());
    super.dispose();
  }
}

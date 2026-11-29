import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

class DiscoveryService {
  DiscoveryService({
    required String? Function() readLocalFingerprint,
    int port = discoveryPort,
    InternetAddress? lookupAddress,
  }) : _readLocalFingerprint = readLocalFingerprint,
       _port = port,
       _lookupAddress = lookupAddress ?? InternetAddress('255.255.255.255');

  static const int discoveryPort = 45454;
  static const _lookupPrefix = 'gungchat:find-peer:';
  static const _replyPrefix = 'gungchat:peer-address:';

  final String? Function() _readLocalFingerprint;
  final int _port;
  final InternetAddress _lookupAddress;
  RawDatagramSocket? _responder;
  Future<void>? _startup;
  bool _disposed = false;

  Future<void> ensureListening() {
    return _startup ??= _startResponder();
  }

  Future<void> _startResponder() async {
    final RawDatagramSocket socket;
    try {
      socket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        _port,
        reuseAddress: false,
      );
    } on SocketException {
      _startup = null;
      rethrow;
    }

    if (_disposed) {
      socket.close();
      return;
    }

    _responder = socket;
    socket.listen(
      (event) {
        if (event != RawSocketEvent.read) {
          return;
        }
        for (var datagram = socket.receive();
            datagram != null;
            datagram = socket.receive()) {
          final request = utf8.decode(datagram.data, allowMalformed: true);
          if (!request.startsWith(_lookupPrefix)) {
            continue;
          }
          final fingerprint = _readLocalFingerprint();
          if (fingerprint == null || request != '$_lookupPrefix$fingerprint') {
            continue;
          }
          socket.send(
            utf8.encode('$_replyPrefix$fingerprint'),
            datagram.address,
            datagram.port,
          );
        }
      },
      onError: (Object error) {
        debugPrint('LAN discovery listener failed: $error');
        socket.close();
        _responder = null;
        _startup = null;
      },
      onDone: () {
        _responder = null;
        _startup = null;
      },
      cancelOnError: true,
    );
  }

  Future<String?> findPeerAddress(
    String fingerprint, {
    Duration timeout = const Duration(seconds: 1),
  }) async {
    final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    socket.broadcastEnabled = true;
    final result = Completer<String?>();
    final subscription = socket.listen(
      (event) {
        if (event != RawSocketEvent.read || result.isCompleted) {
          return;
        }
        for (var datagram = socket.receive();
            datagram != null;
            datagram = socket.receive()) {
          if (datagram.port == _port &&
              utf8.decode(datagram.data, allowMalformed: true) ==
                  '$_replyPrefix$fingerprint') {
            result.complete('${datagram.address.address}:${datagram.port}');
            return;
          }
        }
      },
      onError: (Object error, StackTrace stack) {
        if (!result.isCompleted) {
          result.completeError(error, stack);
        }
      },
    );

    try {
      final request = utf8.encode('$_lookupPrefix$fingerprint');
      if (socket.send(request, _lookupAddress, _port) != request.length) {
        throw const SocketException('Could not send LAN discovery request.');
      }
      // The reply only supplies a route. The session still verifies the peer.
      return await result.future.timeout(timeout, onTimeout: () => null);
    } finally {
      await subscription.cancel();
      socket.close();
    }
  }

  void dispose() {
    _disposed = true;
    _responder?.close();
  }

  Uri buildManualConnectionUri({
    required String host,
    required int port,
    String? fingerprint,
  }) {
    return Uri(
      scheme: 'gungchat',
      host: host,
      port: port,
      queryParameters: {
        if (fingerprint != null) 'fingerprint': fingerprint,
      },
    );
  }
}

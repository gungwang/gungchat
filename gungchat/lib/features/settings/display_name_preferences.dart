import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The name this device shows to peers (QR code and connection requests).
/// An empty value means "use the default GungChat XXXX name".
class DisplayNameController extends StateNotifier<String> {
  DisplayNameController() : super('') {
    unawaited(_load());
  }

  static const _key = 'settings.localDisplayName';
  int _version = 0;

  Future<void> setName(String value) async {
    final version = ++_version;
    state = value.trim();
    final preferences = await SharedPreferences.getInstance();
    if (_version == version) {
      await preferences.setString(_key, state);
    }
  }

  Future<void> _load() async {
    final version = _version;
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getString(_key) ?? '';
    if (_version == version && mounted) {
      state = saved;
    }
  }
}

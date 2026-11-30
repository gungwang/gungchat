import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether the user has told the app they subscribed to support GungChat.
/// When true, the Settings support card and the chat pill are not shown.
class SupporterController extends StateNotifier<bool> {
  SupporterController() : super(false) {
    unawaited(_load());
  }

  static const _key = 'settings.isSupporter';
  int _version = 0;

  Future<void> setSupporter(bool value) async {
    final version = ++_version;
    state = value;
    final preferences = await SharedPreferences.getInstance();
    if (_version == version) {
      await preferences.setBool(_key, value);
    }
  }

  Future<void> _load() async {
    final version = _version;
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getBool(_key) ?? false;
    if (_version == version && mounted) {
      state = saved;
    }
  }
}

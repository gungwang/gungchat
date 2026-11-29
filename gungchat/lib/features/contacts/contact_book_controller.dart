import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/contact.dart';
import 'contact_book_storage.dart';

class ContactBookController extends StateNotifier<List<Contact>> {
  ContactBookController({required ContactBookStorage storage})
      : _storage = storage,
        super(const []) {
    unawaited(_hydrate());
  }

  final ContactBookStorage _storage;

  Future<void> _hydrate() async {
    final contacts = await _storage.loadContacts();
    if (contacts.isEmpty) {
      return;
    }

    final next = [...contacts]..sort(_byMostContacted);
    state = List<Contact>.unmodifiable(next);
  }

  /// Most contacted first, then alphabetical — like a phone's favorites.
  static int _byMostContacted(Contact left, Contact right) {
    final byCount = right.contactCount.compareTo(left.contactCount);
    if (byCount != 0) {
      return byCount;
    }
    return left.displayName.toLowerCase().compareTo(
          right.displayName.toLowerCase(),
        );
  }

  /// Counts one more conversation with [fingerprint].
  void recordContact(String fingerprint) {
    if (!state.any((contact) => contact.fingerprint == fingerprint)) {
      return;
    }
    _commit([
      for (final contact in state)
        if (contact.fingerprint == fingerprint)
          contact.copyWith(
            contactCount: contact.contactCount + 1,
            lastSeenAt: DateTime.now(),
          )
        else
          contact,
    ]);
  }

  /// Saves [contact] and returns the stored version, which keeps any name
  /// the user gave this contact.
  Contact addOrUpdate(Contact contact) {
    final next = [...state];
    final index = next.indexWhere(
      (existing) => existing.fingerprint == contact.fingerprint,
    );

    final Contact saved;
    if (index == -1) {
      saved = contact;
      next.add(saved);
    } else {
      final existing = next[index];
      saved = existing.copyWith(
        displayName:
            existing.hasCustomName ? existing.displayName : contact.displayName,
        lastKnownAddress: contact.lastKnownAddress,
        lastSeenAt: contact.lastSeenAt,
        isLanDiscovered: contact.isLanDiscovered,
        trustLevel: contact.trustLevel == ContactTrustLevel.unknown
            ? existing.trustLevel
            : contact.trustLevel,
        note: contact.note ?? existing.note,
      );
      next[index] = saved;
    }

    _commit(next);
    return saved;
  }

  void rename(String fingerprint, String displayName) {
    final name = displayName.trim();
    if (name.isEmpty) {
      return;
    }
    final next = [
      for (final contact in state)
        if (contact.fingerprint == fingerprint)
          contact.copyWith(displayName: name, hasCustomName: true)
        else
          contact,
    ];
    _commit(next);
  }

  void updateDetails(
    String fingerprint, {
    String? phoneNumber,
    String? email,
    String? postalAddress,
  }) {
    _commit([
      for (final contact in state)
        if (contact.fingerprint == fingerprint)
          contact.withDetails(
            phoneNumber: phoneNumber,
            email: email,
            postalAddress: postalAddress,
          )
        else
          contact,
    ]);
  }

  void _commit(List<Contact> next) {
    next.sort(_byMostContacted);
    state = List<Contact>.unmodifiable(next);
    unawaited(_storage.saveContacts(state));
  }

  void clear() {
    state = const [];
    unawaited(_storage.saveContacts(state));
  }
}

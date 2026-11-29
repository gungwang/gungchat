import 'package:flutter/foundation.dart';

String conversationIdForFingerprint(String fingerprint) => 'peer:$fingerprint';

enum ContactTrustLevel {
  unknown,
  verified,
  blocked,
}

@immutable
class Contact {
  const Contact({
    required this.id,
    required this.displayName,
    required this.fingerprint,
    this.lastKnownAddress,
    this.lastSeenAt,
    this.trustLevel = ContactTrustLevel.unknown,
    this.isLanDiscovered = false,
    this.note,
    this.hasCustomName = false,
    this.phoneNumber,
    this.email,
    this.postalAddress,
    this.contactCount = 0,
  });

  final String id;
  final String displayName;
  final String fingerprint;
  final String? lastKnownAddress;
  final DateTime? lastSeenAt;
  final ContactTrustLevel trustLevel;
  final bool isLanDiscovered;
  final String? note;

  /// True when the user renamed this contact; the peer's advertised name
  /// must not overwrite it.
  final bool hasCustomName;

  // Local-only details the user attached; never sent to the peer.
  final String? phoneNumber;
  final String? email;
  final String? postalAddress;

  /// How many times a session with this contact has opened; ranks the list.
  final int contactCount;

  /// Replaces all local details; blank values clear the field.
  Contact withDetails({
    String? phoneNumber,
    String? email,
    String? postalAddress,
  }) {
    String? clean(String? value) =>
        value == null || value.trim().isEmpty ? null : value.trim();
    return Contact(
      id: id,
      displayName: displayName,
      fingerprint: fingerprint,
      lastKnownAddress: lastKnownAddress,
      lastSeenAt: lastSeenAt,
      trustLevel: trustLevel,
      isLanDiscovered: isLanDiscovered,
      note: note,
      hasCustomName: hasCustomName,
      phoneNumber: clean(phoneNumber),
      email: clean(email),
      postalAddress: clean(postalAddress),
      contactCount: contactCount,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'displayName': displayName,
      'fingerprint': fingerprint,
      'lastKnownAddress': lastKnownAddress,
      'lastSeenAt': lastSeenAt?.toIso8601String(),
      'trustLevel': trustLevel.name,
      'isLanDiscovered': isLanDiscovered,
      'note': note,
      'hasCustomName': hasCustomName,
      'phoneNumber': phoneNumber,
      'email': email,
      'postalAddress': postalAddress,
      'contactCount': contactCount,
    };
  }

  factory Contact.fromJson(Map<String, dynamic> json) {
    return Contact(
      id: json['id'] as String,
      displayName: json['displayName'] as String,
      fingerprint: json['fingerprint'] as String,
      lastKnownAddress: json['lastKnownAddress'] as String?,
      lastSeenAt: json['lastSeenAt'] == null
          ? null
          : DateTime.parse(json['lastSeenAt'] as String),
      trustLevel: ContactTrustLevel.values.byName(
        json['trustLevel'] as String? ?? ContactTrustLevel.unknown.name,
      ),
      isLanDiscovered: json['isLanDiscovered'] as bool? ?? false,
      note: json['note'] as String?,
      hasCustomName: json['hasCustomName'] as bool? ?? false,
      phoneNumber: json['phoneNumber'] as String?,
      email: json['email'] as String?,
      postalAddress: json['postalAddress'] as String?,
      contactCount: json['contactCount'] as int? ?? 0,
    );
  }

  Contact copyWith({
    String? id,
    String? displayName,
    String? fingerprint,
    String? lastKnownAddress,
    DateTime? lastSeenAt,
    ContactTrustLevel? trustLevel,
    bool? isLanDiscovered,
    String? note,
    bool? hasCustomName,
    int? contactCount,
    bool clearLastKnownAddress = false,
    bool clearLastSeenAt = false,
    bool clearNote = false,
  }) {
    return Contact(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      fingerprint: fingerprint ?? this.fingerprint,
      lastKnownAddress: clearLastKnownAddress
          ? null
          : lastKnownAddress ?? this.lastKnownAddress,
      lastSeenAt: clearLastSeenAt ? null : lastSeenAt ?? this.lastSeenAt,
      trustLevel: trustLevel ?? this.trustLevel,
      isLanDiscovered: isLanDiscovered ?? this.isLanDiscovered,
      note: clearNote ? null : note ?? this.note,
      hasCustomName: hasCustomName ?? this.hasCustomName,
      phoneNumber: phoneNumber,
      email: email,
      postalAddress: postalAddress,
      contactCount: contactCount ?? this.contactCount,
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter_contacts/flutter_contacts.dart' as device;

/// Details picked from the phone's own address book.
@immutable
class DeviceContactDetails {
  const DeviceContactDetails({
    required this.displayName,
    this.phoneNumber,
    this.email,
    this.postalAddress,
  });

  final String displayName;
  final String? phoneNumber;
  final String? email;
  final String? postalAddress;
}

class DeviceContactPermissionDenied implements Exception {
  const DeviceContactPermissionDenied({required this.permanently});

  final bool permanently;
}

/// Opens the system contact picker (with its built-in search) and returns
/// the picked person's phone, email, and address.
class DeviceContactPicker {
  const DeviceContactPicker();

  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Returns null when the user cancels the picker.
  Future<DeviceContactDetails?> pick() async {
    final status = await device.FlutterContacts.permissions.request(
      device.PermissionType.read,
    );
    if (status != device.PermissionStatus.granted &&
        status != device.PermissionStatus.limited) {
      throw DeviceContactPermissionDenied(
        permanently: status == device.PermissionStatus.permanentlyDenied ||
            status == device.PermissionStatus.restricted,
      );
    }

    final picked = await device.FlutterContacts.native.showPicker(
      properties: {
        device.ContactProperty.phone,
        device.ContactProperty.email,
        device.ContactProperty.address,
      },
    );
    if (picked == null) {
      return null;
    }

    return DeviceContactDetails(
      displayName: picked.displayName?.trim() ?? '',
      phoneNumber: _preferred(picked.phones, (p) => p.isPrimary, (p) => p.number),
      email: _preferred(picked.emails, (e) => e.isPrimary, (e) => e.address),
      postalAddress: picked.addresses.isEmpty
          ? null
          : formatAddress(picked.addresses.first),
    );
  }

  Future<void> openSettings() =>
      device.FlutterContacts.permissions.openSettings();

  static String? _preferred<T>(
    List<T> items,
    bool? Function(T) isPrimary,
    String Function(T) value,
  ) {
    if (items.isEmpty) {
      return null;
    }
    final primary = items.where((item) => isPrimary(item) ?? false);
    return value(primary.isNotEmpty ? primary.first : items.first);
  }

  @visibleForTesting
  static String? formatAddress(device.Address address) {
    final formatted = address.formatted?.trim();
    if (formatted != null && formatted.isNotEmpty) {
      return formatted;
    }
    final parts = [
      address.street,
      address.city,
      address.state,
      address.postalCode,
      address.country,
    ].whereType<String>().map((part) => part.trim()).where((p) => p.isNotEmpty);
    return parts.isEmpty ? null : parts.join(', ');
  }
}

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/message.dart';

/// Shares received attachments or opens them in another app.
class AttachmentActions {
  const AttachmentActions();

  static bool get _isDesktop =>
      !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

  /// A file name with an extension, derived from the attachment when needed.
  static String suggestedFileName(Attachment attachment) {
    var name = p.basename(attachment.displayName.trim());
    if (name.isEmpty) {
      name = attachment.id;
    }
    if (p.extension(name).isEmpty) {
      final extension = attachment.mimeType == null
          ? null
          : extensionFromMime(attachment.mimeType!);
      if (extension != null) {
        name = '$name.$extension';
      }
    }
    return name;
  }

  /// Whether the stored file is still present on this device.
  Future<bool> isAvailable(Attachment attachment) async {
    return attachment.hasFilePath && await File(attachment.filePath!).exists();
  }

  /// Hands the file to another app. Returns false when that is not possible.
  Future<bool> openExternally(Attachment attachment) async {
    final path = attachment.filePath;
    if (path == null) {
      return false;
    }
    try {
      if (_isDesktop) {
        return await launchUrl(Uri.file(path));
      }
      await Share.shareXFiles(
        [XFile(path, mimeType: attachment.mimeType, name: suggestedFileName(attachment))],
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/message.dart';

/// Result of a save request. [cancelled] is true when the user dismissed the
/// save dialog.
class AttachmentSaveResult {
  const AttachmentSaveResult({this.location, this.cancelled = false});

  final String? location;
  final bool cancelled;
}

/// Saves received attachments out of app storage and opens them elsewhere.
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

  Future<AttachmentSaveResult> save(Attachment attachment) async {
    final bytes = await File(attachment.filePath!).readAsBytes();
    final fileName = suggestedFileName(attachment);
    final target = await FilePicker.platform.saveFile(
      dialogTitle: fileName,
      fileName: fileName,
      bytes: bytes,
    );
    if (target == null) {
      return const AttachmentSaveResult(cancelled: true);
    }
    if (_isDesktop) {
      var path = target;
      if (p.extension(path).isEmpty && p.extension(fileName).isNotEmpty) {
        path = '$path${p.extension(fileName)}';
      }
      await File(path).writeAsBytes(bytes, flush: true);
      return AttachmentSaveResult(location: path);
    }
    return AttachmentSaveResult(location: target);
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

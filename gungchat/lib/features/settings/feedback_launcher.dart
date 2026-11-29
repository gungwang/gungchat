import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

const feedbackEmailAddress = 'gungwang@outlook.com';

/// Opens the user's email app with a pre-addressed feedback draft.
class FeedbackLauncher {
  const FeedbackLauncher();

  static Uri buildUri() {
    final platform = kIsWeb ? 'web' : defaultTargetPlatform.name;
    // Encode with %20 rather than '+', which many mail apps show literally.
    final subject = Uri.encodeComponent('GungChat Feedback');
    final body = Uri.encodeComponent('\n\n---\nPlatform: $platform');
    return Uri.parse('mailto:$feedbackEmailAddress?subject=$subject&body=$body');
  }

  /// Returns false when no email app could handle the request.
  Future<bool> open() async {
    try {
      return await launchUrl(buildUri());
    } catch (_) {
      return false;
    }
  }
}

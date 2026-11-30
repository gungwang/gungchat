import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'support_payment_screen.dart';

// Public identifier of the PayPal subscription plan (not a secret).
const paypalSubscriptionPlanId = 'P-65D67159W2526262JNMG2GXQ';

/// Build-time switch for in-app donations. Store builds that must not take
/// payments outside the store's billing can pass
/// `--dart-define=SUPPORT_DONATIONS=false`.
const supportDonationsEnabled = bool.fromEnvironment(
  'SUPPORT_DONATIONS',
  defaultValue: true,
);

/// Opens PayPal's hosted subscription page for the GungChat support plan.
class SupportLauncher {
  const SupportLauncher();

  static Uri buildUri() => Uri.https(
        'www.paypal.com',
        '/webapps/billing/plans/subscribe',
        {'plan_id': paypalSubscriptionPlanId},
      );

  /// Shows the subscription page inside the app.
  Future<void> open(BuildContext context) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const SupportPaymentScreen()),
    );
  }

  /// Returns false when the browser could not be opened.
  Future<bool> openInBrowser() async {
    return _launchExternal(buildUri());
  }

  /// Opens PayPal's page for reviewing or cancelling automatic payments.
  Future<bool> openManageSubscription() async {
    return _launchExternal(Uri.https('www.paypal.com', '/myaccount/autopay/'));
  }

  Future<bool> _launchExternal(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}

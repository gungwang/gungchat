import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'support_payment_screen.dart';

// Public identifier of the PayPal subscription plan (not a secret).
const paypalSubscriptionPlanId = 'P-65D67159W2526262JNMG2GXQ';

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
    try {
      return await launchUrl(buildUri(), mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gungchat/features/settings/support_prompt.dart';
import 'package:gungchat/l10n/app_localizations.dart';

Widget _app({required bool active}) {
  return ProviderScope(
    child: MaterialApp(
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(
        body: Stack(
          children: [
            Positioned(
              right: 0,
              bottom: 0,
              child: SupportNudge(
                isChatActive: active,
                interval: const Duration(seconds: 10),
                visibleFor: const Duration(seconds: 4),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  const label = 'Enjoying GungChat? Support it';

  testWidgets('nudge appears after each interval of chatting and hides itself', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(active: true));

    await tester.pump(const Duration(seconds: 9));
    expect(find.text(label), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(label), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(label), findsNothing);

    // Shows again after another full interval.
    await tester.pump(const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(label), findsOneWidget);
  });

  testWidgets('nudge does not count time while no chat is active', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(active: false));

    await tester.pump(const Duration(seconds: 30));
    expect(find.text(label), findsNothing);
  });

  testWidgets('closing the nudge dismisses it', (WidgetTester tester) async {
    await tester.pumpWidget(_app(active: true));
    await tester.pump(const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(label), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(label), findsNothing);
  });
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gungchat/app/providers.dart';
import 'package:gungchat/features/chat/attachment_actions.dart';
import 'package:gungchat/features/chat/widgets/message_bubble.dart';
import 'package:gungchat/l10n/app_localizations.dart';
import 'package:gungchat/models/message.dart';

class _FakeAttachmentActions extends AttachmentActions {
  int saveCount = 0;
  int openCount = 0;

  @override
  Future<AttachmentSaveResult> save(Attachment attachment) async {
    saveCount++;
    return const AttachmentSaveResult(location: '/saved/brief.pdf');
  }

  @override
  Future<bool> openExternally(Attachment attachment) async {
    openCount++;
    return true;
  }
}

Message _messageWith(Attachment attachment) {
  return Message(
    id: 'att-1',
    conversationId: 'bootstrap',
    senderId: 'peer-a',
    body: '',
    type: MessageType.multiAttachment,
    deliveryState: MessageDeliveryState.delivered,
    createdAt: DateTime(2026, 11, 30, 12),
    isOutgoing: false,
    attachments: [attachment],
  );
}

Widget _app(Widget child, AttachmentActions actions) {
  return ProviderScope(
    overrides: [attachmentActionsProvider.overrideWithValue(actions)],
    child: MaterialApp(
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: child),
    ),
  );
}

// The viewer checks the stored file with real I/O, which fake-async pumps skip.
Future<void> _settleViewer(WidgetTester tester) async {
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 200)),
  );
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  late Directory tempDir;
  late File storedFile;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('attachment_viewer_test');
    storedFile = File('${tempDir.path}${Platform.pathSeparator}brief.pdf');
    await storedFile.writeAsBytes(<int>[1, 2, 3]);
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  test('suggestedFileName keeps names and adds a missing extension', () {
    expect(
      AttachmentActions.suggestedFileName(
        const Attachment(
          id: 'a',
          type: AttachmentType.document,
          displayName: '../brief.pdf',
        ),
      ),
      'brief.pdf',
    );
    expect(
      AttachmentActions.suggestedFileName(
        const Attachment(
          id: 'a',
          type: AttachmentType.image,
          displayName: 'photo',
          mimeType: 'image/png',
        ),
      ),
      'photo.png',
    );
  });

  testWidgets('tapping a received file opens the viewer and can save it', (
    WidgetTester tester,
  ) async {
    final actions = _FakeAttachmentActions();
    final attachment = Attachment(
      id: 'doc-1',
      type: AttachmentType.document,
      displayName: 'brief.pdf',
      filePath: storedFile.path,
      mimeType: 'application/pdf',
      sizeBytes: 3000,
    );

    await tester.pumpWidget(
      _app(MessageBubble(message: _messageWith(attachment)), actions),
    );
    await tester.tap(find.text('brief.pdf'));
    await _settleViewer(tester);

    expect(find.byTooltip('Save to device'), findsOneWidget);
    expect(find.byTooltip('Open with another app'), findsOneWidget);

    await tester.tap(find.byTooltip('Save to device'));
    await tester.pumpAndSettle();

    expect(actions.saveCount, 1);
    expect(find.text('Saved brief.pdf'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Open with another app'));
    await tester.pumpAndSettle();
    expect(actions.openCount, 1);
  });

  testWidgets('viewer explains when the stored file is gone', (
    WidgetTester tester,
  ) async {
    final actions = _FakeAttachmentActions();
    final attachment = Attachment(
      id: 'doc-2',
      type: AttachmentType.document,
      displayName: 'gone.pdf',
      filePath: '${tempDir.path}${Platform.pathSeparator}gone.pdf',
    );

    await tester.pumpWidget(
      _app(MessageBubble(message: _messageWith(attachment)), actions),
    );
    await tester.tap(find.text('gone.pdf'));
    await _settleViewer(tester);

    expect(find.text('This file is no longer available on this device.'), findsOneWidget);
    expect(find.byTooltip('Save to device'), findsNothing);
  });
}

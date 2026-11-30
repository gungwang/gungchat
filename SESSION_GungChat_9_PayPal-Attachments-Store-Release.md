# GungChat Daily Technical Handoff — November 30, 2026

Scope: all recorded GungChat work on November 30, 2026 (EST), plus the Send Feedback feature finished late on November 28 after the [previous handoff](SESSION_GungChat_8_Display-Name-Contacts-Windows-Installer.md) was written. The session store holds one session for this period (`7f787a32…`, created Nov 28, last updated Nov 30). There were no separate sessions on Nov 30, so everything below came from that session and its git history.

**Final release candidates (version `2.1.1`, build `211`)**

| Target | File | Size | SHA-256 |
| --- | --- | --- | --- |
| GitHub / sideload APK (PayPal on) | [gungchat-2.1.1-android.apk](gungchat/build/app/outputs/flutter-apk/gungchat-2.1.1-android.apk) | 119,294,837 | `1B3D41D6B23827E0304EA569E5B80BBF789C381C88DFF0C882C9A60DA01324CF` |
| Google Play bundle (PayPal off) | [gungchat-2.1.1-play.aab](gungchat/build/app/outputs/bundle/release/gungchat-2.1.1-play.aab) | 81,033,998 | `30BC8D8C8C6842E0E803E48A5307A95F952BDEA03D8EB1C5AC3C6953D9C46CA4` |
| Microsoft Store package | [gungchat-2.1.1-store.msix](gungchat/installer/output/gungchat-2.1.1-store.msix) | 51,786,117 | `53EF5FE39AD1E1D306C03588AA81DAD5E91EA8B7F55DBF36E21EC0E7C3A1A436` |
| Windows 10/11 installer (GitHub) | [gungchat-setup-2.1.1.exe](gungchat/installer/output/gungchat-setup-2.1.1.exe) | 35,246,843 | `7D51A8480A9F62B825FC03E22C187AAA6283CD9F630B86633C2BD5C95DE78C14` |

All were built locally. None was uploaded or installed on a physical device. The MSIX still carries a placeholder identity (section 8) and cannot be submitted yet.

## 1. Send Feedback (late Nov 28)

Goal: a Settings entry that emails feedback to `gungwang@outlook.com`.

- Added `url_launcher` (`flutter pub add url_launcher`).
- [feedback_launcher.dart](gungchat/lib/features/settings/feedback_launcher.dart) builds a `mailto:` URI with subject `GungChat Feedback` and a body containing the platform name. Subject and body are encoded with `Uri.encodeComponent`, so spaces become `%20`; many mail apps show `+` literally.
- `launchUrl` returns false or throws when no mail app exists; the launcher turns both into `false`, and Settings shows a snackbar with the address.
- [providers.dart](gungchat/lib/app/providers.dart) exposes `feedbackLauncherProvider` so tests can substitute a fake.
- [AndroidManifest.xml](gungchat/android/app/src/main/AndroidManifest.xml) gained a `<queries>` entry for `android.intent.action.SENDTO` with scheme `mailto`; Android 11+ package visibility needs it. iOS needed no `Info.plist` change because the code does not call `canLaunchUrl`.
- Strings `sendFeedbackTitle`, `sendFeedbackSubtitle`, `sendFeedbackUnavailable` added in all 5 locales.
- Tests: URI shape and fallback snackbar. Builds: APK `2.0.33` (`AB297595FA0B181F112579E23C2459A44756BD37F8E70F1CB972C24D2A3DC655`) and Windows installer `2.0.33` (`FC687AF87CFA5B9AFF09C7D34ABBF48809350F3BD1534109B38FA6667BB2AC96`). Committed by the user as `26ddcc2`.

## 2. PayPal Support Subscription

Request: embed the PayPal subscription from the `.paypal` file as a friendly, non-noisy in-app donation.

**Design decision.** The `.paypal` file is a JavaScript SDK button for a web page. Flutter has no web view on Windows by default, so the app uses PayPal's hosted subscribe page for the same plan: `https://www.paypal.com/webapps/billing/plans/subscribe?plan_id=P-65D67159W2526262JNMG2GXQ`. The plan ID is a public identifier. The SDK client ID and the notes files stay out of source (the `.paypal` file and `.env` are excluded via `.git/info/exclude`).

- [support_launcher.dart](gungchat/lib/features/settings/support_launcher.dart): `SupportLauncher.buildUri()`, `open(context)` (pushes the in-app screen), `openInBrowser()`, and `openManageSubscription()` (PayPal's `/myaccount/autopay/` page).
- Settings gets a tinted "Support GungChat ♥" card at the top. Tapping it opens a short dialog (optional, no ads, cancel any time in PayPal) with **Not now** and **Subscribe with PayPal**, so nobody reaches PayPal by accident.
- 5-locale strings: `supportTitle`, `supportSubtitle`, `supportDialogBody`, `supportNotNow`, `supportWithPayPal`, `supportOpenFailed`. The dialog copy promises "no ads and no tracking"; the owner should confirm this is accurate.

### In-app payment page (2.0.35)

Request: pay inside the app instead of opening a browser.

- Dependencies: `webview_flutter` (Android/iOS) and `webview_windows` (Edge WebView2). The Windows plugin bundles `WebView2Loader.dll`; the machine had WebView2 runtime `158.0.4370.45`.
- [support_payment_screen.dart](gungchat/lib/features/settings/support_payment_screen.dart) picks the Windows controller on Windows (`setPopupWindowPolicy(sameWindow)` so PayPal pop-ups stay in the window) and `WebViewController` elsewhere. If initialization throws, it falls back to the external browser. An **Open in browser** app-bar action is the manual fallback; string `supportOpenInBrowser`.
- The app does not receive a payment-success callback from PayPal. Payment details never pass through GungChat.

## 3. Received Attachments: Full-screen Viewer and Save (2.0.36)

Request: received images, videos, audio, and files should open full screen and be savable.

- Dependency: `video_player` (`flutter pub add video_player`).
- [attachment_actions.dart](gungchat/lib/features/chat/attachment_actions.dart):
  - `suggestedFileName` strips path components and appends an extension from the MIME type when missing (`mime` package).
  - `save` uses `FilePicker.platform.saveFile(bytes: …)`; on desktop it also writes the file to the chosen path because `saveFile` only returns a path there.
  - `openExternally` uses `launchUrl(Uri.file(path))` on desktop and `Share.shareXFiles` on mobile.
  - `isAvailable` checks that the stored file still exists.
- [attachment_viewer_screen.dart](gungchat/lib/features/chat/attachment_viewer_screen.dart): images use `PhotoView` with pinch-zoom; audio uses `audioplayers` with a seek bar; video plays with `video_player` on Android/iOS and on Windows shows a file card that opens the default player; other types show a file card with **Save to device** and **Open with another app**. A missing file shows an explanation instead of an empty screen.
- [message_bubble.dart](gungchat/lib/features/chat/widgets/message_bubble.dart): `_AttachmentTile` is wrapped in an `InkWell` that opens the viewer. File rows show an expand icon. Tiles without a stored path stay non-interactive.
- `attachmentActionsProvider` is overridable. Strings: `attachmentSave`, `attachmentOpenWith`, `attachmentSaved` (with `{name}` placeholder, declared in the English ARB only), `attachmentSaveFailed`, `attachmentOpenFailed`, `attachmentFileMissing`.
- Tests in [attachment_viewer_test.dart](gungchat/test/features/chat/attachment_viewer_test.dart): file-name derivation, viewer open → save → open-with, and the missing-file message. The viewer checks the file with real I/O, which a widget test's fake clock never completes, so a helper wraps `tester.runAsync(Future.delayed(200 ms))` between pumps.
- Unverified: actual playback and the OS save dialog on a device.

## 4. Support Pop-up on the Chat Screen (2.0.37)

Request: after 1 hour of chat, show the donate button for a while, hide it automatically, then repeat each hour.

- [support_prompt.dart](gungchat/lib/features/settings/support_prompt.dart) holds the shared `showSupportDialog` (Settings reuses it) and `SupportNudge`.
- `SupportNudge` ticks every second while `isChatActive` (the peer session's `isTransportReady`). At 3600 seconds it shows a small "♥ Enjoying GungChat? Support it" pill for 20 seconds, then fades out, resets, and counts again. An × button dismisses it early.
- Accumulated seconds live in `supportNudgeSecondsProvider` (`StateProvider<int>`), so leaving and re-entering the chat screen keeps progress. It is not saved to disk and resets at app restart.
- [chat_screen.dart](gungchat/lib/features/chat/chat_screen.dart) overlays it with a `Stack` + `Positioned` at the bottom right of the message list, so it does not push the chat up on small phones.
- Interval and visible duration are constructor parameters. [support_nudge_test.dart](gungchat/test/features/settings/support_nudge_test.dart) uses 10 s and 4 s to cover show, auto-hide, repeat, inactive time, and manual close.
- String `supportNudgeLabel`. Test suite was 73 passing.

## 5. Version 2.1.x Store Release Preparation

Request: build final 2.1.0 for Google Play and the Microsoft Store.

**Repo state.** The user had created branch `realease-2.0` from `main` before the nudge commit was merged. `git merge --ff-only alpha.1` failed because `main` had a merge commit, so a normal `git merge alpha.1` brought in `42c3386`. The user later committed the release changes and moved on to `2.1.1`.

**Android.**
- [build.gradle.kts](gungchat/android/app/build.gradle.kts): `applicationId` changed from `com.example.gungchat` to `io.github.gungwang.gungchat` because Play rejects `com.example.*`. Only `applicationId` changed; `namespace` and `MainActivity` stay `com.example.gungchat`, so that string still appears inside the bundle's manifest and is expected. The new ID cannot update the old sideloaded APKs; it installs as a separate app.
- Manifest label changed from `gungchat` to `GungChat`.
- The existing signing setup already requires `android/key.properties` (git-ignored) and `upload-keystore.jks`. Neither is tracked (`git ls-files` matched no key, keystore, or pfx files).
- `pubspec.yaml` version set to `2.1.0+210`, later `2.1.1+211`.

**Play policy switch.** [support_launcher.dart](gungchat/lib/features/settings/support_launcher.dart) defines `supportDonationsEnabled = bool.fromEnvironment('SUPPORT_DONATIONS', defaultValue: true)`. The Settings card and the chat pill are skipped when it is false. The Play bundle is built with `--dart-define=SUPPORT_DONATIONS=false` because Google Play requires its own billing for in-app payments and PayPal risks rejection. GitHub and Microsoft Store builds keep it on.

**Windows MSIX.** Adding `msix` as a dev dependency resolved to `0.2.1-nullsafety.0` (a pre-release incompatible with this project), so it was removed and `dart pub global activate msix` (3.18.0) is used instead. `pubspec.yaml` has an `msix_config` block: display name, `identity_name: GungChat.GungChat`, placeholder publisher `CN=00000000-0000-0000-0000-000000000000`, `msix_version`, a logo from the Android mipmap, 5 languages, and capabilities `internetClient`, `privateNetworkClientServer`, `microphone`, `webcam`, `location`. `runFullTrust` is added by the tool.

### Build commands

```powershell
Set-Location C:\AI\intel-ai\gungchat\gungchat

# Google Play (signed with the upload key, PayPal off)
flutter build appbundle --release --build-name 2.1.1 --build-number 211 --dart-define=SUPPORT_DONATIONS=false
Copy-Item build\app\outputs\bundle\release\app-release.aab build\app\outputs\bundle\release\gungchat-2.1.1-play.aab

# GitHub APK (PayPal on)
flutter build apk --release --build-name 2.1.1 --build-number 211
Copy-Item build\app\outputs\flutter-apk\app-release.apk build\app\outputs\flutter-apk\gungchat-2.1.1-android.apk

# Windows build, Store package, and installer
flutter build windows --release --build-name 2.1.1 --build-number 211
dart pub global run msix:create --store --build-windows false
Move-Item build\windows\x64\runner\Release\gungchat.msix installer\output\gungchat-2.1.1-store.msix
Set-Location installer
& "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe" /Q gungchat.iss
```

Move the `.msix` out of the `Release` folder before running Inno Setup, since the installer packs that whole folder. Inno Setup's `MyAppVersion` in [gungchat.iss](gungchat/installer/gungchat.iss) must be bumped by hand; a stale value silently produces an installer with the old version.

### Verification of the Play bundle

- `flutter build appbundle` exits with "Release app bundle failed to strip debug symbols from native libraries". The verbose log shows the real cause: `Failed to find cmdline-tools when checking final appbundle for debug symbols`. Gradle itself reports `BUILD SUCCESSFUL`, and the `.aab` is written. The NDK (`28.2.13676358`) and `llvm-strip.exe` exist.
- Direct inspection instead: native libraries are present for arm64-v8a, armeabi-v7a and x86_64 (`libflutter.so` 11,317,744 bytes for arm64), a `readelf -S` filter for `symtab|debug` returned nothing, and the debug-symbols directory is present in `BUNDLE-METADATA`.
- `keytool -printcert -jarfile` shows signer `CN=GungChat, OU=Development, O=GungChat`, valid until Sep 2053, SHA-256 `58:1A:46:38:88:E3:89:00:96:93:04:2E:80:E9:4A:28:38:8A:B8:CA:75:77:06:47:6A:5E:AA:04:04:B3:22:D1`. The manifest contains `io.github.gungwang.gungchat` and version `2.1.0` (later `2.1.1`).
- Installing Android `cmdline-tools` via the SDK Manager should clear the exit code.

### Build-pipeline pitfalls found

- Two rebuilds mixed versions because the installer script and `pubspec.yaml` were bumped independently (the user's `release 2.1.1` commit changed only `gungchat.iss`). All artifacts were deleted and rebuilt consistently as 2.1.1+211, including `msix_version: 2.1.1.0`.
- ARB files were first rewritten with `json.dumps(indent=2)`, which reformatted whole files (19 spurious deletions in `app_en.arb`). They were restored from `HEAD` and only new keys appended, leaving a clean diff.

## 6. Hide Support After Subscribing (2.1.1)

Request: after the user pays via PayPal, hide or disable the Settings support card and the chat pop-up.

The app cannot confirm payments with PayPal. Verifying them would need a server receiving PayPal webhooks, which was not built. Instead the app asks the user.

- [supporter_preferences.dart](gungchat/lib/features/settings/supporter_preferences.dart): `SupporterController` (`StateNotifier<bool>`) persisted in `SharedPreferences` under `settings.isSupporter`, with a version counter to ignore stale async writes (same pattern as `DisplayNameController`). `isSupporterProvider` in [providers.dart](gungchat/lib/app/providers.dart).
- The support dialog gained **I've already subscribed**, which sets the flag without opening PayPal. After the in-app PayPal screen closes, a confirmation asks **Did you subscribe?** with **Yes, I subscribed** and **Not yet**.
- When the flag is set, Settings shows `SupportThanksCard` ("Thank you for supporting GungChat"). Its dialog offers **Manage in PayPal** (`openManageSubscription`) and **Show support options again** (flag back to false), which covers mistaken taps and later cancellation.
- The chat pill is built only when `supportDonationsEnabled && !ref.watch(isSupporterProvider)`.
- Nine new strings in 5 locales: `supportAlreadySubscribed`, `supportConfirmTitle`, `supportConfirmBody`, `supportConfirmYes`, `supportConfirmNo`, `supportThanksTitle`, `supportThanksSubtitle`, `supportManage`, `supportShowAgain`.
- Tests: the existing support test now covers the confirmation step; three new tests cover confirm → thank-you card and persistence, already-subscribed without launching PayPal, and restoring the prompts. Result: 75 passing.
- Limitation: a user can tap "Yes" without paying. No feature is locked behind payment, so this only hides prompts. Reinstalling resets the flag; the user can use "I've already subscribed".

## 7. Localization Workflow Notes

- ARB locales: `en`, `es`, `fr`, `zh`, `zh_TW` under `gungchat/lib/l10n/`. Placeholders are declared only in the English file.
- Keys were appended with a Python script that reads the existing text (`utf-8-sig`), removes the final `}`, appends entries, validates with `json.loads`, and writes UTF-8 without a BOM (`newline='\n'`). `flutter gen-l10n` regenerates the Dart files.
- Settings test layout: the new top card pushed the quick-reply form below the 600-pixel test viewport. One existing test now calls `tester.ensureVisible` before typing.

## 8. Validation Summary

| Step | Result |
| --- | --- |
| `flutter analyze lib test/features` | No issues after each change |
| `flutter test test/features` | 61 → 67 → 70 → 73 → 75 tests, all passing |
| Windows release smoke test | `gungchat.exe` stayed alive for 6–8 seconds after each build; product version `2.1.1+211` |
| Visual check of the donation UI | Not done: Computer Use access to GungChat was declined, so the app was never driven or screenshotted |
| APK/AAB aapt and signing checks | AAB certificate and package verified. For the final APK, `aapt` confirmed `io.github.gungwang.gungchat`, versionCode `211`; `apksigner` printed no certificate line, so the APK signature was not confirmed |

`test/widget_test.dart` has 13 failures that predate this work and were not touched.

## 9. Intermediate Builds (Nov 30)

Superseded by the 2.1.1 set. The Windows installers for 2.0.33–2.0.37 were later removed from `installer/output`.

| Version | Purpose | APK SHA-256 | Installer SHA-256 |
| --- | --- | --- | --- |
| `2.0.34` | First PayPal card (external browser) | `F2957287C58893B9BC55EF5455D5DAC1CBB941F5DD3EBEA8C8F5D4742B10215A` | `BBCEB9F2F7516253116FB867564A15560AEB8D89AE9124990F90AFB91F0A3A1B` |
| `2.0.35` | In-app PayPal web view | `E1A9E138CAB3A9E32C17F80F31EECE8ED0F194EE4FA9EA0B3A9660CE4EFF294A` | `EFE9F898CBD73DE9E3F63BC7BD45F998760EDDCEEE21F4CF4DD5FFFC35D0BE96` |
| `2.0.36` | Attachment viewer and save | `242F9944DA2CE25D5E397E6AA6239C9E1388F50A733F0313551627886B3C769A` | `4299D8BFE1E204B591550E8C7F4B326C3AA4DF79338AC0E244F465B579802CD0` |
| `2.0.37` | Chat-screen support pill | `FE921A5E360CCF28EFEECE64D854EB482689B1CAB5C31445236A6F9BB84CF415` | `D85DE51718E26D38CC984D1ECFF64B6FE8DB2E13B87C2316B4E8704F4EE1FF19` |

## 10. Source History

| Local time (EST) | Commit | Work captured |
| --- | --- | --- |
| Nov 28 22:46 | `26ddcc2` | Send Feedback |
| Nov 30 12:23 | `c65c282` | PayPal support, in-app payment page, attachment viewer |
| Nov 30 13:00 | `42c3386` | Chat-screen support pill (branch `alpha.1`) |
| Nov 30 14:34 | `05fd683` | Release prep: application ID, label, version, `SUPPORT_DONATIONS` switch, MSIX config |
| Nov 30 14:40 / 14:44 | `f1ede1d`, `3c0e605` | Final 2.1.0 build, then release 2.1.1 (installer script) |
| Nov 30 15:26 | `813acc5` | Hide support options after subscribing |

At handoff the branch was `main` with a clean working tree. The merged branches `alpha.1`, `realease-2.0`, `realease-2.1.1`, and `realease-3.0.1` are the user's naming.

## Remaining Checks and Next Steps

1. **Microsoft Store identity.** Replace `identity_name`, `publisher`, and `publisher_display_name` in `msix_config` with the values from Partner Center > Product identity, then rebuild the MSIX. The Store signs the package. Also supply 300×300 and higher-resolution logos; the current ones are scaled from a 192-pixel Android icon.
2. **Google Play.** Confirm the application ID before first upload (it is permanent). Prepare the privacy policy URL, 512×512 icon, feature graphic, screenshots, Data safety form, and declarations for microphone, contacts, and location. Install Android `cmdline-tools` for a clean exit code. Back up `android/upload-keystore.jks` and `android/key.properties`; neither is in git.
3. **GitHub APK users.** The new application ID installs next to the old `com.example.gungchat` builds and cannot update them; chats and trust must be re-established. Keeping the old ID for GitHub builds would allow in-place updates but diverge from the Play ID.
4. **Physical-device passes.** In-app PayPal page on Android; the confirm/hide flow after a real subscription; attachment open, save, audio, and video on Android and Windows; the chat pill after a real hour of connected chat; the Moto G6 layout with the new overlay.
5. **Windows installer.** Test install, upgrade, and uninstall on clean Windows 10 and 11. The installer is unsigned (SmartScreen may warn). The in-app PayPal page requires the WebView2 runtime; without it the app opens the browser instead.
6. **Pre-existing items from earlier handoffs.** Two-device trusted reconnect after an IP change, incoming ringtone, and phone-book import on iOS remain unverified.

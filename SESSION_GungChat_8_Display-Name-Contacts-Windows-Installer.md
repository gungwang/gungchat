# GungChat Daily Technical Handoff — November 28, 2026

Scope: all recorded GungChat work on November 28, 2026 (EST), including the early reconnect fix, intermediate Android builds, and final Windows packaging. This follows the earlier [Session 7 handoff](SESSION_GungChat_7_Multilingual-Calls-QR-Windows-Packaging.md).

**Latest release candidates:** [Android 2.0.32 APK](gungchat/build/app/outputs/flutter-apk/gungchat-2.0.32-android.apk) and [Windows 10/11 x64 installer](gungchat/installer/output/gungchat-setup-2.0.32.exe). Both were built locally. The Windows app launched directly, but the installer lifecycle and a live trusted reconnect on physical devices remain unverified.

## 1. Trusted Reconnect After Inactivity

The QR-first design already stored trust, but a reconnect could send its offer to a stale LAN address. The regression test reproduced the symptom: the offer went to the old address rather than the address returned by discovery.

- [peer_session_controller.dart](gungchat/lib/features/chat/peer_session_controller.dart) now resolves the current LAN address by the saved contact fingerprint before sending a trusted reconnect offer. It falls back to the last-known address if discovery produces no result. The manual **New Offer** path keeps its previous routing.
- [discovery_service.dart](gungchat/lib/features/contacts/discovery_service.dart) provides targeted fingerprint lookup and an app-lifetime responder. [providers.dart](gungchat/lib/app/providers.dart) wires the lookup into peer sessions; [app_shell.dart](gungchat/lib/app/app_shell.dart) starts the responder at launch/resume.
- Discovery uses UDP `45454`; LAN signaling uses TCP `45454`. A discovery reply is a route hint, not proof of identity. The handshake checks the fingerprint derived from the remote public key against the saved fingerprint. Metadata from an incoming answer cannot replace the expected identity or the freshly resolved route.
- [chat_screen.dart](gungchat/lib/features/chat/chat_screen.dart) and [contacts_screen.dart](gungchat/lib/features/contacts/contacts_screen.dart) allow one-tap **Connect** for a verified contact even without a cached address. This is persistent trust, not an always-open transport or a guarantee of reachability when the other app is offline.
- The [technical README](README.TECH.md) documents LAN constraints and the physical two-device changed-IP verification procedure. Twenty-three focused tests passed, including stale-address refresh, wrong-identity rejection, discovery, QR exchange and contact storage/UI. Scoped analysis and `git diff --check` also passed.

## 2. Windows and Android Emulator Smoke Test

Both updated debug apps built and launched on Windows 11 and a Pixel 10 emulator (`emulator-5554`, Android 17/API 37). Toolchain: Flutter `3.41.9`, Dart `3.11.5`, and Visual Studio 2022 Build Tools `17.14.37`.

- **Windows:** A CMake generator mismatch was resolved by preserving the old Visual Studio 2026 build cache separately and rebuilding with VS 2022. The next build identified a missing `atlstr.h`; installing C++ ATL for v143 (x86/x64) resolved it.
- **Android:** The first emulator install was rejected because build code `1` was lower than the installed `3`. Rebuilding with `--build-number 3` let the debug APK install in place without clearing app data.
- **Bridge:** [run-android-dev.ps1](gungchat/run-android-dev.ps1) and [adb_emulator_bridge_service.dart](gungchat/lib/features/chat/adb_emulator_bridge_service.dart) provide TCP forwarding from Windows `127.0.0.1:45455` to Android TCP `45454`; the emulator reaches the Windows host through `10.0.2.2`. The bridge does not carry UDP broadcast.
- **Result:** The emulator camera did not visibly decode the temporary QR fixture. In a subsequent connection attempt, Windows received the Android offer and produced an answer, but Android stayed at **Waiting for the answer** before the emulator went offline. No open secure channel, message exchange, or reconnect was verified. The temporary QR files were removed. This setup cannot by itself prove broadcast rediscovery after a physical LAN address change.

## 3. First Android Release and Signaling Support

- Built the signed Android `2.0.27` release APK (version code `27`) for attaching to a GitHub Release. This was a release build, not the debug APK installed in the emulator. No upload or publication was performed.
- Explained the warning **发送点对点消息前请先完成信令交换。** in English and Chinese. It means the peer handshake has not yet opened the secure channel. Tap **Connect (连接)**, wait for the connection to open, then send. The warning uses terminology from the old manual signaling flow; its wording was explained, not changed.

## 4. Compact Chat, Auto-scroll, Video Call, and Incoming Connect

Included together in the Android `2.0.28` build:

| Area | Technical change |
| --- | --- |
| Small-screen chat | Below `760` logical pixels in height, the chat uses smaller title/state controls, tighter padding, a denser two-line composer, and hides its redundant conversation label. The app shell uses a `60`-pixel navigation bar and only shows the selected label. |
| Message scrolling | `_maybeAutoScrollToLatest` in [chat_screen.dart](gungchat/lib/features/chat/chat_screen.dart) detects a new message in the active conversation and scrolls to the latest message without the old `200`-pixel proximity condition. It also scrolls when the user is reading older messages. |
| Video call | [video_call_overlay.dart](gungchat/lib/features/chat/video_call_overlay.dart) shrinks the Video Call pill to `11`, header name from `30` to `18`, and remote-stage name from `22` to `16`. The stage avatar shrinks from `132` to `96`. |
| Incoming Connect | [app_shell.dart](gungchat/lib/app/app_shell.dart) routes eligible incoming LAN connection offers to [IncomingConnectionController](gungchat/lib/features/chat/incoming_connection_controller.dart). The [incoming connection overlay](gungchat/lib/features/chat/incoming_connection_overlay.dart) shows the caller and **Accept / Decline**; a separate media-call overlay takes precedence. Manual pasted offers continue down the existing path. |

The incoming request buffers matching ICE candidates while ringing and while the offer is being accepted. **Accept** applies the offer and then drains the queued ICE; **Decline** and the default `45`-second timeout discard the request and stop ringing. No decline packet is sent to the caller. Blocked peers do not ring, and offers from the same peer bypass the ringing gate when already connected or dialing that peer. The player loops the shared ringtone bytes from [media_call_controller.dart](gungchat/lib/features/chat/media_call_controller.dart), with a system-alert fallback.

Added four `incomingConnection*` localization keys in English, Spanish, French, Simplified Chinese, and Traditional Chinese. [Controller tests](gungchat/test/features/chat/incoming_connection_controller_test.dart) cover acceptance with buffered ICE, decline, and timeout. Focused analysis was clean and 56 chat and contacts tests passed. A comparison on clean `HEAD` reproduced 13 pre-existing failures in [widget_test.dart](gungchat/test/widget_test.dart); this was not a full-suite pass.

## 5. Device Photo Picker

Included in the Android `2.0.29` build. The attachment menu's **Gallery** used to open [MediaGalleryScreen](gungchat/lib/media/media_gallery_screen.dart), which only lists media already exchanged in the conversation. An empty chat therefore showed an empty gallery instead of the device's photos.

In [chat_screen.dart](gungchat/lib/features/chat/chat_screen.dart), **Gallery** now calls `_pickFilesAndSend` with `FileType.image` and uses the existing multi-file attachment-send path. Picking to send requires an open secure channel and an unblocked conversation. The old in-app gallery remains available as **Shared media**, localized through `attachmentMenuSharedMedia` in all five locales. The existing `file_picker` dependency handles selection; no new Android storage permission was added for this change.

## 6. Manage Sheet and Persistent Contact Rename

Included in the Android `2.0.30` build. The old **Manage** button changed the selected contact, but the organization card appeared at the top of a long list, so there was no visible response in place. [ContactsScreen](gungchat/lib/features/contacts/contacts_screen.dart) now opens a scroll-controlled modal bottom sheet with a drag handle, an `85%` height cap, and keyboard insets. It contains the **Contact name** field, **Save name**, and the existing organization controls.

- [Contact](gungchat/lib/models/contact.dart) persists the `hasCustomName` flag in JSON and carries it through `copyWith`.
- [ContactBookController](gungchat/lib/features/contacts/contact_book_controller.dart) provides `rename(fingerprint, name)` and a shared `_commit` path. `addOrUpdate` retains the local custom alias across signal updates and returns the saved contact.
- [AppShell](gungchat/lib/app/app_shell.dart) passes the saved contact into the incoming-connection flow, so the prompt uses the local alias instead of reverting to the peer's advertised name.
- Added `contactNameLabel`, `saveNameAction`, and `contactRenamedLabel` in all five locales. Widget and storage tests cover opening the sheet, renaming, preserving the override on reconnect, and round-tripping `hasCustomName`. Scoped analysis was clean and 57 chat and contacts tests passed.

## 7. Trusted-Contact Details and Device Phone Book Import

Included in the Android `2.0.31` build. [Contact](gungchat/lib/models/contact.dart) now stores `phoneNumber`, `email`, and `postalAddress`; JSON serialization persists them locally. `withDetails` replaces all three fields, including clearing them, and `ContactBookController.updateDetails` commits the edits. Reconnecting with a peer does not overwrite these locally maintained fields.

- [device_contact_picker.dart](gungchat/lib/features/contacts/device_contact_picker.dart) uses `flutter_contacts ^2.1.0`, added in [pubspec.yaml](gungchat/pubspec.yaml) and [pubspec.lock](gungchat/pubspec.lock). It is exposed through `deviceContactPickerProvider` and uses the Android/iOS native picker with built-in search. The import action is not shown on desktop or web.
- The picker requests read access, handles denied/restricted states, and supports opening system settings. It prefers a primary phone number/email, otherwise the first available value. It uses the first postal address, preferring the formatted string and falling back to joined address fields.
- The Manage sheet supports manual entry and **Import from phone contacts**. The chosen name and details are saved to the trusted GungChat contact; importing does not place a phone call or replace the trusted fingerprint.
- Added `READ_CONTACTS` to the [Android manifest](gungchat/android/app/src/main/AndroidManifest.xml) and `NSContactsUsageDescription` to the [iOS property list](gungchat/ios/Runner/Info.plist). Added ten localized strings across the five locales. Scoped analysis was clean and 58 chat and contacts tests passed, including a picker-override widget test and contact-detail storage coverage.

## 8. Editable Own Display Name and Phone-Book Contacts

Included in the Android and Windows `2.0.32` builds. The old display-name field was hard-coded and unsaved, and both signaling dispatchers supplied the generated device name.

- [DisplayNameController](gungchat/lib/features/settings/display_name_preferences.dart) persists the trimmed name in SharedPreferences under `settings.localDisplayName`. The **Display name** field and **Save name** action are on the [Contacts screen](gungchat/lib/features/contacts/contacts_screen.dart). Both dispatchers in [providers.dart](gungchat/lib/app/providers.dart) use `localDisplayNameProvider`; the Connect QR uses the same value. Clearing the name falls back to the generated `GungChat XXXX` through `resolveDisplayName`. A remote user who has set their own local alias for you keeps that alias.
- [Contact](gungchat/lib/models/contact.dart) now persists `contactCount`, defaulting to `0` for older entries. [ContactBookController](gungchat/lib/features/contacts/contact_book_controller.dart) sorts by count descending, then name, on hydration and each commit. [AppShell](gungchat/lib/app/app_shell.dart) calls `recordContact` when a session transitions to `WebRtcSessionState.open`, using the actual peer fingerprint or the expected fingerprint. This updates `lastSeenAt` and increments once per opened session, not per message or failed attempt.
- Saved contacts are above the QR actions. An `ExpansionTile` shows an initial avatar, the contact name, a phone number when present (otherwise blocked status when applicable), and the compact connection button. Email, address, fingerprint, last-known route, last-seen date, and secondary actions are folded away. **Manage** opens the sheet with the details and organization controls; the old inline organization card was removed. **Your Connect QR** starts expanded only when the list is empty, with Scan QR below it.
- Added `displayNameHelp` and `displayNameSavedLabel` in all five locales and ran `flutter gen-l10n`. `flutter analyze lib test/features` was clean. The combined contacts/chat run passed 58 tests before the new widget case was added; the final contacts-only run passed 10 tests, including display-name persistence, ordering, folded Manage interactions, and storage round-trips. A temporary widget test at `360dp` with an expanded contact row showed no overflow; the temporary copy was removed.

## 9. Release Build Commands and Verified Artifacts

### Android

The source [pubspec.yaml](gungchat/pubspec.yaml) still declares `2.0.27`. Explicit build overrides were used for the later release names and codes; the first `2.0.28` attempt was rebuilt after its metadata still showed `2.0.27`. The Android Gradle release uses the local signing configuration. Build example from the repository root:

```powershell
Set-Location .\gungchat
rtk flutter build apk --release --build-name 2.0.32 --build-number 32
Copy-Item .\build\app\outputs\flutter-apk\app-release.apk `
  .\build\app\outputs\flutter-apk\gungchat-2.0.32-android.apk
```

All six local APKs were rechecked with `aapt dump badging` and `Get-FileHash -Algorithm SHA256`. Each reports package `com.example.gungchat`; the table gives the verified `versionName` and `versionCode`.

| Version / code | Local release APK | SHA-256 |
| --- | --- | --- |
| `2.0.27` / `27` | [gungchat-2.0.27-android.apk](gungchat/build/app/outputs/flutter-apk/gungchat-2.0.27-android.apk) | `1A4B0295E2118F6D5F038B11A52778BFE779442C8D49A6BB61585FBCCAFF2B71` |
| `2.0.28` / `28` | [gungchat-2.0.28-android.apk](gungchat/build/app/outputs/flutter-apk/gungchat-2.0.28-android.apk) | `EC34326EB36F3F67216A2C4F091EB786C736BFF9E432094C9823357E49E7267F` |
| `2.0.29` / `29` | [gungchat-2.0.29-android.apk](gungchat/build/app/outputs/flutter-apk/gungchat-2.0.29-android.apk) | `0DB72AC6E7F40DE40E1CFB4566F559E67F430B43EA60BAD4A47D6EC40CE34899` |
| `2.0.30` / `30` | [gungchat-2.0.30-android.apk](gungchat/build/app/outputs/flutter-apk/gungchat-2.0.30-android.apk) | `1BF50CBECA104D6B002416831D6FD62273C85D31080CE5B2C4FAD3CABA6795F7` |
| `2.0.31` / `31` | [gungchat-2.0.31-android.apk](gungchat/build/app/outputs/flutter-apk/gungchat-2.0.31-android.apk) | `3DA45A09314FFDA63232865A96C3E606C94FA07D550950BC142FF81BAB61F402` |
| `2.0.32` / `32` | [gungchat-2.0.32-android.apk](gungchat/build/app/outputs/flutter-apk/gungchat-2.0.32-android.apk) | `9DD7F7BC1502B57C3329C868296988D07171032949835088CC28F7FFF13B6C61` |

The latest APK is `117,191,943` bytes (111.8 MiB). APK metadata and digest checks do not substitute for installing the release and testing on a phone.

### Windows 10/11 x64

Updated [gungchat.iss](gungchat/installer/gungchat.iss) from `2.0.27` to `2.0.32`. Inno Setup packages the full `build\windows\x64\runner\Release` directory, not just the executable. It targets x64-compatible Windows, installs under Program Files, creates a Start menu shortcut and uninstaller, and offers optional desktop and post-install launch actions.

```powershell
Set-Location .\gungchat
rtk flutter build windows --release --build-name 2.0.32 --build-number 32
Set-Location .\installer
& "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe" /Q gungchat.iss
```

- Installer: [gungchat-setup-2.0.32.exe](gungchat/installer/output/gungchat-setup-2.0.32.exe), `35,024,324` bytes (33.4 MiB).
- SHA-256: `23192C06EBEEC4780584C4F9DB77E77BDCBE12B9D5CF25D3DEAEF57E0AF2058F`.
- Flutter printed `Nuget.exe not found, trying to download or use cached version`, but the build completed. The runner's product version was `2.0.32+32`. In a direct-launch smoke test, the release process remained alive for eight seconds and opened a window titled `gungchat`.
- `Get-AuthenticodeSignature` reported `NotSigned`; SmartScreen may warn. A fresh install, upgrade, and uninstall were not tested. No Windows 10 machine was tested separately.

## 10. Source History and Workspace Tooling

The active branch was `dev.30` at handoff. These application commits were in its first-parent history:

| Local time (EST) | Commit | Work captured |
| --- | --- | --- |
| 16:53 | `084645d` | Trusted reconnect, LAN discovery and routing, focused regressions, technical documentation. |
| 19:56 | `a67668f` | Compact chat/video UI, auto-scroll, incoming Connect, and photo picker changes. |
| 20:13 | `a3c7f60` | Contact rename and persistence, manual details, phone-book picker, platform permissions and tests. |
| 21:01 | `cfd4f2a` | Own display name, usage-sorted Contacts, folded rows, tests, and Windows installer version. |

An earlier workspace customization session also attempted a Copilot hook migration. The existing RTK hook was left unchanged because no target folder was reported, and VS Code could not record the migration outcome. No GungChat source changes came from that session.

## Remaining Checks

1. Pair two physical devices on the same LAN, let them sit or restart one app, then change one device's LAN address. Reconnect from the saved contact without rescanning, accept the prompt, and confirm the secure channel opens and a message arrives.
2. On physical Android hardware, verify the Moto G6 chat layout, the incoming ringtone and acceptance flow, and picking photos and contacts. Check contact import on iOS separately.
3. Test the Windows installer on clean Windows 10 and 11 systems, including upgrade and uninstall. Consider Authenticode signing before broader distribution.

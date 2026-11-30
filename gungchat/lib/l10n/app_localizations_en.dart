// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'GungChat';

  @override
  String get chatTab => 'Chats';

  @override
  String get contactsTab => 'Contacts';

  @override
  String get settingsTab => 'Settings';

  @override
  String get quickSearchTitle => 'Quick search';

  @override
  String get searchContactsLabel => 'Search contacts';

  @override
  String get searchContactsHint => 'Name or fingerprint';

  @override
  String get noContactsMatchSearch => 'No contacts match that search.';

  @override
  String get closeAction => 'Close';

  @override
  String get openedChatForLabel => 'Opened chat for';

  @override
  String get mutedAnnouncementLabel => 'Muted';

  @override
  String get unmutedAnnouncementLabel => 'Unmuted';

  @override
  String get themeChangedToLabel => 'Theme changed to';

  @override
  String get appLockedTitle => 'GungChat is locked';

  @override
  String get unlockPrompt => 'Unlock with your device credentials to continue.';

  @override
  String get unlockingAction => 'Unlocking...';

  @override
  String get unlockAction => 'Unlock';

  @override
  String get openAction => 'Open';

  @override
  String get discoveryTitle => 'Discovery';

  @override
  String get discoverySubtitle =>
      'Scan once to establish trust. After the first QR exchange, both devices can reconnect with one tap.';

  @override
  String get activeChatTargetLabel => 'Active chat target';

  @override
  String get yourConnectQrTitle => 'Your Connect QR';

  @override
  String get yourConnectQrHelp =>
      'Open this page on the other device and scan this QR code. GungChat will exchange identities and connect automatically over LAN.';

  @override
  String get displayNameLabel => 'Display name';

  @override
  String get displayNameHelp => 'Shown to your contacts when you connect.';

  @override
  String get displayNameSavedLabel => 'Display name saved';

  @override
  String get contactCardUnavailableLabel => 'Contact card unavailable';

  @override
  String get identityUnavailableLabel => 'Identity unavailable';

  @override
  String get fingerprintLabel => 'Fingerprint';

  @override
  String get noLanAddressesDetected => 'No LAN addresses detected yet.';

  @override
  String get lanAddressesLabel => 'LAN addresses';

  @override
  String get keepQrVisibleHint =>
      'Keep this QR visible until the other device finishes scanning and starts connecting.';

  @override
  String get scanPeerQrTitle => 'Scan Peer QR';

  @override
  String get scanPeerQrCameraHelp =>
      'Use this device camera to scan the other GungChat QR code. The first scan creates a trusted connection automatically.';

  @override
  String get scanPeerQrDesktopHelp =>
      'This device cannot scan QR codes. Use another GungChat device with a camera to scan this QR code and complete the first trust exchange.';

  @override
  String get scanQrAndConnectAction => 'Scan QR and Connect';

  @override
  String get scanOnAnotherDeviceAction => 'Scan on Another Device';

  @override
  String get savedContactsTitle => 'Saved Contacts';

  @override
  String get savedContactsEmpty =>
      'Trusted devices appear here after the first QR scan.';

  @override
  String get blockedContactsCannotStartSession =>
      'Blocked contacts cannot start a peer session.';

  @override
  String get scanQrNotAvailableOnWindows =>
      'QR scanning is not available on Windows. Use another GungChat device with a camera to scan this code.';

  @override
  String get scanDeviceBeforeConnect =>
      'Scan a GungChat QR code before trying to connect.';

  @override
  String get qrMissingLanAddress =>
      'This QR code does not include a usable LAN address yet. Open the QR page on the other device again and rescan it.';

  @override
  String get trustedConnectingLabel =>
      'Trusted. Connecting automatically over LAN:';

  @override
  String get connectingAutomaticallyLabel => 'Connecting automatically to';

  @override
  String get qrConnectionFailedLabel => 'QR connection failed';

  @override
  String get organizationTitle => 'Organization';

  @override
  String get organizationSubtitle =>
      'Manage labels, private notes, and notification state for this contact.';

  @override
  String get labelsTitle => 'Labels';

  @override
  String get noLabelsCreatedYet => 'No labels created yet.';

  @override
  String get newLabelLabel => 'New label';

  @override
  String get createLabelAction => 'Create label';

  @override
  String get privateNotesTitle => 'Private notes';

  @override
  String get noPrivateNotesYet => 'No private notes for this contact yet.';

  @override
  String get updatedLabel => 'Updated';

  @override
  String get deleteNoteTooltip => 'Delete note';

  @override
  String get addPrivateNoteLabel => 'Add private note';

  @override
  String get saveNoteAction => 'Save note';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get mutedUntilManualUnmute => 'Muted until you manually unmute it.';

  @override
  String get snoozedUntilLabel => 'Snoozed until';

  @override
  String get notificationsActiveForContact =>
      'Notifications are active for this contact.';

  @override
  String get muteAction => 'Mute';

  @override
  String get unmuteAction => 'Unmute';

  @override
  String get snooze1hAction => 'Snooze 1h';

  @override
  String get snooze8hAction => 'Snooze 8h';

  @override
  String get trustedChip => 'Trusted';

  @override
  String get blockedChip => 'Blocked';

  @override
  String get selectedChip => 'Selected';

  @override
  String get lanDiscoveredChip => 'LAN discovered';

  @override
  String get scanQrFirstChip => 'Scan QR first';

  @override
  String get manageAction => 'Manage';

  @override
  String get contactNameLabel => 'Contact name';

  @override
  String get saveNameAction => 'Save name';

  @override
  String get contactRenamedLabel => 'Contact renamed';

  @override
  String get contactDetailsTitle => 'Contact details';

  @override
  String get phoneNumberLabel => 'Phone number';

  @override
  String get emailLabel => 'Email';

  @override
  String get addressLabel => 'Address';

  @override
  String get saveDetailsAction => 'Save details';

  @override
  String get importFromPhoneContactsAction => 'Import from phone contacts';

  @override
  String get contactDetailsSavedLabel => 'Contact details saved';

  @override
  String get importedFromPhoneContactsLabel => 'Imported from phone contacts';

  @override
  String get contactsPermissionDeniedLabel =>
      'Contacts permission is needed to import';

  @override
  String get openSettingsAction => 'Open settings';

  @override
  String get openInChatAction => 'Open In Chat';

  @override
  String get connectAction => 'Connect';

  @override
  String get needsQrAction => 'Needs QR';

  @override
  String get unblockAction => 'Unblock';

  @override
  String get blockAction => 'Block';

  @override
  String get seenLabel => 'Seen';

  @override
  String get blockedLabel => 'Blocked';

  @override
  String get unblockedLabel => 'Unblocked';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get themeModeLabel => 'Theme mode';

  @override
  String get themeModeAuto => 'Auto';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeDark => 'Dark';

  @override
  String get keyboardShortcutThemeHint =>
      'Keyboard shortcut: Ctrl+Shift+D cycles between Auto, Light, and Dark.';

  @override
  String get languageLabel => 'Language';

  @override
  String get languageSystem => 'System default';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageChineseSimplified => 'Chinese (Simplified)';

  @override
  String get languageChineseTraditional => 'Chinese (Traditional)';

  @override
  String get languageSpanish => 'Spanish';

  @override
  String get languageFrench => 'French';

  @override
  String get languageChangeHelp =>
      'Applies immediately. Choose System default to follow your device language.';

  @override
  String get quickReplyTemplatesTitle => 'Quick reply templates';

  @override
  String get shortcodeLabel => 'Shortcode';

  @override
  String get templateTextLabel => 'Template text';

  @override
  String get saveTemplateAction => 'Save template';

  @override
  String get noQuickRepliesYet =>
      'No quick replies saved yet. Create one here, then type its shortcode in chat to insert it instantly.';

  @override
  String get usedLabel => 'Used';

  @override
  String get timeSingular => 'time';

  @override
  String get timePlural => 'times';

  @override
  String get deleteTemplateTooltip => 'Delete template';

  @override
  String get quickRepliesLoadFailedLabel => 'Could not load quick replies';

  @override
  String get quickReplySavedLabel => 'Quick reply saved';

  @override
  String get quickReplyDeletedLabel => 'Quick reply deleted';

  @override
  String get customStatusTitle => 'Custom status';

  @override
  String get statusTextLabel => 'Status text';

  @override
  String get statusTextHint =>
      'In a meeting, Do not disturb, Available later...';

  @override
  String get customStatusHelp =>
      'This text is shared directly with the active peer session alongside your presence status.';

  @override
  String get screenshotProtectionTitle => 'Screenshot protection';

  @override
  String get screenshotProtectionSubtitle =>
      'Android now enables secure windows. iOS and desktop recording detection still need platform-specific follow-up.';

  @override
  String get readReceiptsTitle => 'Read receipts';

  @override
  String get readReceiptsSubtitle =>
      'Opt in to send encrypted read confirmations when you open a conversation and view delivered messages.';

  @override
  String get linkPreviewsTitle => 'Link previews';

  @override
  String get linkPreviewsSubtitle =>
      'Off by default for privacy. Enabling previews lets your device fetch webpage metadata directly, which can reveal your IP address to those sites.';

  @override
  String get presenceStatusTitle => 'Presence status';

  @override
  String get sharedPresenceLabel => 'Shared presence';

  @override
  String get presenceOnline => 'Online';

  @override
  String get presenceAway => 'Away';

  @override
  String get presenceHidden => 'Hidden';

  @override
  String get sharedPresenceHelp =>
      'Online is shared while the app is in the foreground and automatically falls back to Away in the background. Hidden suppresses your presence updates.';

  @override
  String get notificationPreferencesTitle => 'Notification preferences';

  @override
  String get notificationMessages => 'Messages';

  @override
  String get notificationCalls => 'Calls';

  @override
  String get notificationPresenceChanges => 'Presence changes';

  @override
  String get notificationConnectionRequests => 'Connection requests';

  @override
  String get notificationReactions => 'Reactions';

  @override
  String get notificationSound => 'Sound';

  @override
  String get notificationVibrate => 'Vibrate';

  @override
  String get keyboardShortcutsTitle => 'Keyboard shortcuts';

  @override
  String get shortcutOpenQuickSearch => 'Open quick search';

  @override
  String get shortcutCycleThemeMode => 'Cycle theme mode';

  @override
  String get shortcutNextTab => 'Move to the next app tab';

  @override
  String get shortcutPreviousTab => 'Move to the previous app tab';

  @override
  String get shortcutFocusComposer => 'Focus the active chat composer';

  @override
  String get shortcutMuteConversation => 'Mute the selected conversation';

  @override
  String get appLockTitle => 'App lock';

  @override
  String get requireUnlockTitle => 'Require biometric or device unlock';

  @override
  String get requireUnlockSubtitle =>
      'When enabled, GungChat prompts for device authentication on launch and after returning from the background.';

  @override
  String get relockAfterLabel => 'Re-lock after';

  @override
  String get secondUnit => 'second';

  @override
  String get secondsUnit => 'seconds';

  @override
  String get minuteUnit => 'minute';

  @override
  String get minutesUnit => 'minutes';

  @override
  String get accessibilityTitle => 'Accessibility';

  @override
  String get reducedMotionLabel => 'Reduced motion';

  @override
  String get highContrastLabel => 'High contrast';

  @override
  String get onValue => 'On';

  @override
  String get offValue => 'Off';

  @override
  String get accessibilitySummary =>
      'This phase uses 48dp minimum touch targets, screen-reader announcements for key actions, and keyboard shortcut discovery surfaces.';

  @override
  String get burnAfterReadDefaultTitle => 'Burn after read default';

  @override
  String get burnAfterReadDefaultSubtitle =>
      'The chat bootstrap flow already assumes ephemeral-first messaging.';

  @override
  String get burnAfterReadDelayLabel => 'Delete delay after read';

  @override
  String get burnAfterReadDelayHelp =>
      'How long burn-after-read messages stay visible after they are marked as read.';

  @override
  String get burnAfterReadDelayImmediate => 'Immediately';

  @override
  String get burnAfterReadDelay5Seconds => '5 seconds';

  @override
  String get burnAfterReadDelay10Seconds => '10 seconds';

  @override
  String get burnAfterReadDelay30Seconds => '30 seconds';

  @override
  String get burnAfterReadDelay1Minute => '1 minute';

  @override
  String get burnAfterReadDelay5Minutes => '5 minutes';

  @override
  String get burnAfterReadDelay10Minutes => '10 minutes';

  @override
  String get antiSurveillanceGuardTitle => 'Anti-surveillance guard';

  @override
  String get antiSurveillanceGuardSubtitle =>
      'Transport is in place. Next platform work is expanding recording detection and privacy guard behavior beyond Android secure windows.';

  @override
  String get selectContactToStartVideoCall =>
      'Select a contact to start a video call';

  @override
  String get blockedContactsCannotBeCalled =>
      'Blocked contacts cannot be called';

  @override
  String get contactNeedsLanBeforeCall =>
      'This contact needs a LAN address before you can call them';

  @override
  String get startVideoCallTooltip => 'Start video call';

  @override
  String get videoCallAlreadyInProgress =>
      'A video call is already in progress';

  @override
  String get secureChannelOpen => 'Secure channel open';

  @override
  String get chooseContactFromContacts => 'Choose a contact from Contacts';

  @override
  String get isBlockedSuffix => 'is blocked';

  @override
  String get readyToConnect => 'Ready to connect';

  @override
  String get connectionDetailsTitle => 'Connection Details';

  @override
  String get connectionDetailsTooltip => 'Connection details';

  @override
  String get connectionStateOpen => 'Open';

  @override
  String get connectionStateConnecting => 'Connecting';

  @override
  String get connectionStateFailed => 'Failed';

  @override
  String get connectionStateOffline => 'Offline';

  @override
  String get connectionStateClosed => 'Closed';

  @override
  String get connectionStateIdle => 'Idle';

  @override
  String get connectionDetailsDeviceIdentityTitle => 'Device identity';

  @override
  String get connectionDetailsIdentityDescription =>
      'X25519 key material is generated once and persisted in secure storage.';

  @override
  String connectionDetailsIdentityBootstrapFailed(Object error) {
    return 'Identity bootstrap failed: $error';
  }

  @override
  String get connectionDetailsNetworkPolicyTitle => 'Network policy';

  @override
  String get connectionDetailsNetworkLanPreferred => 'LAN preferred';

  @override
  String get connectionDetailsNetworkMobileData => 'Mobile data';

  @override
  String get connectionDetailsNetworkConnected => 'Connected';

  @override
  String get connectionDetailsNetworkLanDescription =>
      'LAN routing is available and should be preferred for P2P sessions.';

  @override
  String get connectionDetailsNetworkFallbackDescription =>
      'Manual IP and TURN fallback can be layered on top of this monitor next.';

  @override
  String connectionDetailsNetworkMonitorFailed(Object error) {
    return 'Network monitor failed: $error';
  }

  @override
  String get manualPeerSessionTitle => 'Manual Peer Session';

  @override
  String get manualPeerSessionNoSelectionSubtitle =>
      'Select a contact or paste a remote offer to answer manually';

  @override
  String get manualPeerSessionInviteImportedSubtitle =>
      'Invite imported. Copy the reply bundle or continue exchanging raw answer and ICE payloads.';

  @override
  String get manualPeerSessionExchangePayloadsSubtitle =>
      'Exchange offer, answer, and ICE payloads';

  @override
  String manualPeerSessionSelectedBlockedSubtitle(Object name) {
    return 'Selected $name, but this contact is blocked.';
  }

  @override
  String manualPeerSessionSelectedReadySubtitle(Object name) {
    return 'Selected $name. Connect to generate an offer and a ready-to-send invite.';
  }

  @override
  String get manualPeerSessionBlockedContactChip => 'Blocked contact';

  @override
  String get manualPeerSessionRefreshOfferAction => 'Refresh Offer';

  @override
  String get manualPeerSessionCopyReplyAction => 'Copy Reply';

  @override
  String get manualPeerSessionCopyInviteAction => 'Copy Invite';

  @override
  String get manualPeerSessionCopyLinkAction => 'Copy Link';

  @override
  String manualPeerSessionTargetChip(Object name) {
    return 'Target $name';
  }

  @override
  String get manualPeerSessionOfferingChip => 'Offering';

  @override
  String get manualPeerSessionAnsweringChip => 'Answering';

  @override
  String manualPeerSessionQueuedIceChip(Object count) {
    return 'Queued ICE $count';
  }

  @override
  String get manualPeerSessionInputLabel =>
      'Paste invite, reply, offer, answer, or ICE payload';

  @override
  String get manualPeerSessionInputHelp =>
      'This field accepts full GungChat invite or reply text as well as raw signaling payloads.';

  @override
  String get manualPeerSessionStartOfferAction => 'Start Offer';

  @override
  String get manualPeerSessionNewOfferAction => 'New Offer';

  @override
  String get manualPeerSessionApplyInputAction => 'Apply Input';

  @override
  String get manualPeerSessionPasteInviteAction => 'Paste Invite';

  @override
  String get manualPeerSessionResetTooltip => 'Reset session';

  @override
  String manualPeerSessionExpectedFingerprint(Object fingerprint) {
    return 'Expected fingerprint: $fingerprint';
  }

  @override
  String manualPeerSessionSessionLabel(Object id) {
    return 'Session $id';
  }

  @override
  String get manualPeerSessionAdvancedSignalsTitle => 'Advanced signals';

  @override
  String get manualPeerSessionHandshakeTimelineTitle => 'Handshake timeline';

  @override
  String get manualPeerSessionCopySignalTooltip => 'Copy signal';

  @override
  String manualPeerSessionSignalCopied(Object label) {
    return '$label copied';
  }

  @override
  String get manualPeerSessionSignalOfferLabel => 'Offer';

  @override
  String get manualPeerSessionSignalAnswerLabel => 'Answer';

  @override
  String get manualPeerSessionSignalIceLabel => 'ICE';

  @override
  String get manualPeerSessionSignalCallOfferLabel => 'Call Offer';

  @override
  String get manualPeerSessionSignalCallAnswerLabel => 'Call Answer';

  @override
  String get manualPeerSessionSignalCallIceLabel => 'Call ICE';

  @override
  String get manualPeerSessionSignalCallDeclineLabel => 'Call Decline';

  @override
  String get manualPeerSessionSignalCallHangupLabel => 'Call Hangup';

  @override
  String get videoCallCouldNotStartLabel => 'Video call could not start';

  @override
  String get noMessagesYetBootstrap =>
      'No messages yet. Save a local bootstrap message or select a peer contact.';

  @override
  String get noMessagesYetPeer =>
      'No messages yet for this peer. Finish signaling to start the secure conversation.';

  @override
  String get messageLoadFailedLabel => 'Message load failed';

  @override
  String get conversationLabel => 'Conversation';

  @override
  String get localBootstrapCache => 'local bootstrap cache';

  @override
  String get waitingForSecureChannel => 'waiting for secure channel';

  @override
  String get peerCustomStatusLabel => 'Peer custom status';

  @override
  String get yourCustomStatusLabel => 'Your custom status';

  @override
  String get blockedContactWarning =>
      'This contact is blocked. Unblock them in Contacts before continuing peer messaging.';

  @override
  String get replyingToYourself => 'Replying to yourself';

  @override
  String get replyingToPeer => 'Replying to peer';

  @override
  String get cancelReplyTooltip => 'Cancel reply';

  @override
  String get composerSendAction => 'Send';

  @override
  String get composerSaveLocalAction => 'Save Local Message';

  @override
  String get composerWaitForSecureChannel => 'Wait For Secure Channel';

  @override
  String get composerSaveMessageEditAction => 'Save Message Edit';

  @override
  String get composerConnectAction => 'Connect';

  @override
  String get composerBurnAfterReadLabel => 'Burn after read';

  @override
  String get composerRecordVoiceTooltip => 'Record voice';

  @override
  String get composerStopAndSendVoiceTooltip => 'Stop and send voice';

  @override
  String get composerMoreActionsTooltip => 'More actions';

  @override
  String get composerBootstrapHint => 'Type a local encrypted message draft...';

  @override
  String get composerPeerHint =>
      'Type an encrypted message for the active peer session...';

  @override
  String get composerEditHint =>
      'Update your encrypted message for the active peer session...';

  @override
  String get composerHelpHint =>
      'Type /help for local commands, or complete the signal exchange to enable sending.';

  @override
  String get composerBlockedHint =>
      'This contact is blocked. Slash commands still run locally.';

  @override
  String get composerOpenSessionForStickers =>
      'Open a secure session before sending stickers.';

  @override
  String get composerFinishSignalExchangeWarning =>
      'Finish the signal exchange before sending peer messages.';

  @override
  String composerOpenSessionBeforeSend(Object name) {
    return 'Open or answer a session with $name before sending.';
  }

  @override
  String get composerRecordingHint =>
      'Recording voice message... tap Stop & Send when ready. Up to 2 minutes.';

  @override
  String get composerOpenChannelBeforeRecording =>
      'Open the secure channel before recording voice messages.';

  @override
  String get composerMicrophoneError =>
      'Could not access the microphone. Check app permissions and device microphone settings.';

  @override
  String get composerEditLabel => 'Edit secure message';

  @override
  String get composerSecureLabel => 'Secure peer message';

  @override
  String get composerBootstrapLabel => 'Bootstrap message';

  @override
  String get composerPeerLabel => 'Peer message';

  @override
  String composerTypingStatus(Object name) {
    return '$name is typing...';
  }

  @override
  String get attachmentMenuGallery => 'Gallery';

  @override
  String get attachmentMenuSharedMedia => 'Shared media';

  @override
  String get attachmentMenuFiles => 'Files';

  @override
  String get attachmentMenuLocation => 'Location';

  @override
  String get attachmentMenuContact => 'Contact';

  @override
  String get attachmentMenuSticker => 'Sticker';

  @override
  String get stickerPickerTitle => 'Stickers';

  @override
  String get stickerLabelSmile => 'Smile';

  @override
  String get stickerLabelHeart => 'Heart';

  @override
  String get stickerLabelThumbs => 'Thumbs up';

  @override
  String get stickerLabelParty => 'Party';

  @override
  String get stickerLabelFire => 'Fire';

  @override
  String get stickerLabelSad => 'Sad';

  @override
  String get stickerLabelOk => 'OK';

  @override
  String get stickerLabelClap => 'Clap';

  @override
  String get messageBubbleQuotedMessage => 'Quoted message';

  @override
  String get messageBubbleStarTooltip => 'Star message';

  @override
  String get messageBubbleRemoveStarTooltip => 'Remove star';

  @override
  String get messageBubbleActionsTooltip => 'Message actions';

  @override
  String get messageBubbleEditAction => 'Edit message';

  @override
  String get messageBubbleDeleteForEveryoneAction => 'Delete for everyone';

  @override
  String get messageBubbleErasePermanentlyAction => 'Erase permanently';

  @override
  String get messageBubbleAddReactionTooltip => 'Add reaction';

  @override
  String get messageBubbleMessageDeletedLabel => 'Message deleted';

  @override
  String get messageBubbleBurnAfterReadBadge => 'Burn-after-read';

  @override
  String get messageBubblePersistentBadge => 'Persistent';

  @override
  String get messageBubbleDeletedMarker => 'deleted';

  @override
  String get messageBubbleEditedMarker => 'edited';

  @override
  String get messageBubbleSpoilerLabel => 'Spoiler';

  @override
  String get messageBubbleSpoilerHint => 'Spoiler, tap to reveal';

  @override
  String get messageBubblePlayVoiceTooltip => 'Play voice message';

  @override
  String get messageBubbleStopVoiceTooltip => 'Stop voice message';

  @override
  String get messageBubbleVoiceMessageLabel => 'Voice message';

  @override
  String get messageBubbleSharedLocationLabel => 'Shared location';

  @override
  String get messageBubbleSharedContactLabel => 'Shared contact';

  @override
  String messageBubbleLatLngLabel(Object lat, Object lng) {
    return 'Lat $lat, Lng $lng';
  }

  @override
  String get messageBubbleLoadingLinkPreview => 'Loading link preview...';

  @override
  String get messageBubbleAttachmentSentAnnouncement => 'Attachment sent';

  @override
  String get messageBubbleQuickReplyInsertedAnnouncement =>
      'Quick reply inserted';

  @override
  String get messageBubbleDialogCancel => 'Cancel';

  @override
  String get messageBubbleDialogClose => 'Close';

  @override
  String get messageBubbleDeleteForEveryoneTitle =>
      'Delete message for everyone?';

  @override
  String get messageBubbleDeleteForEveryoneBody =>
      'This replaces the message with a deleted placeholder in the conversation.';

  @override
  String get messageBubbleErasePermanentlyTitle => 'Erase message permanently?';

  @override
  String get messageBubbleErasePermanentlyBody =>
      'This removes the message record instead of showing a deleted placeholder.';

  @override
  String get messageBubbleEraseLabel => 'Erase';

  @override
  String get messageBubbleDeleteLabel => 'Delete';

  @override
  String get messageBubbleOriginalMessageGone =>
      'The original message is no longer available.';

  @override
  String get incomingConnectionTitle => 'Incoming connection';

  @override
  String incomingConnectionMessage(Object name) {
    return '$name wants to connect with you';
  }

  @override
  String get incomingConnectionAccept => 'Accept';

  @override
  String get incomingConnectionDecline => 'Decline';

  @override
  String get sendFeedbackTitle => 'Send feedback';

  @override
  String sendFeedbackSubtitle(String email) {
    return 'Email your suggestions or bug reports to $email';
  }

  @override
  String sendFeedbackUnavailable(String email) {
    return 'No email app found. Please send feedback to $email';
  }

  @override
  String get supportTitle => 'Support GungChat';

  @override
  String get supportSubtitle =>
      'Enjoying GungChat? Help keep it free and private.';

  @override
  String get supportDialogBody =>
      'GungChat is built and maintained independently, with no ads and no tracking. A monthly PayPal subscription helps cover development. It is completely optional, every feature stays free, and you can cancel any time in PayPal. Payment is handled securely by PayPal inside the app.';

  @override
  String get supportNotNow => 'Not now';

  @override
  String get supportWithPayPal => 'Subscribe with PayPal';

  @override
  String get supportOpenFailed =>
      'Could not open PayPal. Please try again later.';

  @override
  String get supportOpenInBrowser => 'Open in browser';

  @override
  String get attachmentSave => 'Save to device';

  @override
  String get attachmentOpenWith => 'Open with another app';

  @override
  String attachmentSaved(String name) {
    return 'Saved $name';
  }

  @override
  String get attachmentSaveFailed => 'Could not save the file.';

  @override
  String get attachmentOpenFailed => 'Could not open the file.';

  @override
  String get attachmentFileMissing =>
      'This file is no longer available on this device.';

  @override
  String get supportNudgeLabel => 'Enjoying GungChat? Support it';

  @override
  String get supportAlreadySubscribed => 'I\'ve already subscribed';

  @override
  String get supportConfirmTitle => 'Did you subscribe?';

  @override
  String get supportConfirmBody =>
      'Did you complete your PayPal subscription? If so, GungChat will stop showing support prompts.';

  @override
  String get supportConfirmYes => 'Yes, I subscribed';

  @override
  String get supportConfirmNo => 'Not yet';

  @override
  String get supportThanksTitle => 'Thank you for supporting GungChat';

  @override
  String get supportThanksSubtitle =>
      'Your support keeps GungChat free and private.';

  @override
  String get supportManage => 'Manage in PayPal';

  @override
  String get supportShowAgain => 'Show support options again';
}

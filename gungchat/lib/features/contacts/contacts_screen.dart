import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../app/providers.dart';
import '../../l10n/l10n.dart';
import '../../models/contact.dart';
import '../../organization/label_service.dart';
import '../chat/peer_connect_intent.dart';
import 'contact_exchange_service.dart';
import 'contact_qr_scanner_screen.dart';
import 'device_contact_picker.dart';
import 'discovery_service.dart';

class ContactsScreen extends ConsumerStatefulWidget {
  const ContactsScreen({super.key});

  @override
  ConsumerState<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends ConsumerState<ContactsScreen> {
  late final TextEditingController _displayNameController =
      TextEditingController(text: ref.read(localDisplayNameProvider));

  bool get _supportsQrScanning {
    if (kIsWeb) {
      return false;
    }

    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    super.dispose();
  }

  Future<void> _scanContactPayload() async {
    final l10n = context.l10n;
    if (!_supportsQrScanning) {
      _showSnack(l10n.scanQrNotAvailableOnWindows);
      return;
    }

    final scannedValue = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (context) => const ContactQrScannerScreen(),
      ),
    );

    if (!mounted || scannedValue == null || scannedValue.isEmpty) {
      return;
    }

    await _connectFromPayload(scannedValue, trustImmediately: true);
  }

  Future<void> _connectFromPayload(
    String payload, {
    bool trustImmediately = false,
  }) async {
    final l10n = context.l10n;
    final normalizedPayload = payload.trim();
    if (normalizedPayload.isEmpty) {
      _showSnack(l10n.scanDeviceBeforeConnect);
      return;
    }

    try {
      final exchangeService = ref.read(contactExchangeServiceProvider);
      final contactCard =
          exchangeService.decodeContactCard(normalizedPayload);
      final contact = exchangeService.contactFromCard(
        contactCard,
        trustLevel: trustImmediately
            ? ContactTrustLevel.verified
            : ContactTrustLevel.unknown,
      );
      ref.read(contactBookProvider.notifier).addOrUpdate(contact);

      if (contact.lastKnownAddress == null) {
        _showSnack(l10n.qrMissingLanAddress);
        return;
      }

      _startConnectFlow(contact.fingerprint);
      _showSnack(
        trustImmediately
            ? '${l10n.trustedConnectingLabel} ${contactCard.displayName}'
            : '${l10n.connectingAutomaticallyLabel} ${contactCard.displayName}',
      );
    } catch (error) {
      _showSnack('${l10n.qrConnectionFailedLabel}: $error');
    }
  }

  void _openContactInChat(String fingerprint) {
    ref.read(selectedContactFingerprintProvider.notifier).state = fingerprint;
    ref.read(navigationIndexProvider.notifier).state = 0;
  }

  void _startConnectFlow(String fingerprint) {
    if (ref.read(blockedContactsProvider).contains(fingerprint)) {
      _showSnack(context.l10n.blockedContactsCannotStartSession);
      return;
    }

    ref.read(selectedContactFingerprintProvider.notifier).state = fingerprint;
    ref.read(pendingPeerConnectIntentProvider.notifier).state =
        PeerConnectIntent(fingerprint: fingerprint);
    ref.read(navigationIndexProvider.notifier).state = 0;
  }

  void _openManageSheet(Contact contact) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.85,
          ),
          child: SingleChildScrollView(
            child: _ContactOrganizationCard(contact: contact),
          ),
        ),
      ),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _saveDisplayName() {
    unawaited(
      ref
          .read(localDisplayNameProvider.notifier)
          .setName(_displayNameController.text),
    );
    FocusScope.of(context).unfocus();
    _showSnack(context.l10n.displayNameSavedLabel);
  }

  Future<void> _toggleBlocked(Contact contact) async {
    final l10n = context.l10n;
    final isBlocked =
        ref.read(blockedContactsProvider).contains(contact.fingerprint);
    if (isBlocked) {
      await ref
          .read(blockedContactsProvider.notifier)
          .unblockContact(contact.fingerprint);
      _showSnack('${l10n.unblockedLabel} ${contact.displayName}.');
      return;
    }

    await ref
        .read(blockedContactsProvider.notifier)
        .blockContact(contact.fingerprint);
    final peerSession = ref.read(peerSessionControllerProvider);
    if (peerSession.remoteFingerprint == contact.fingerprint ||
        peerSession.expectedRemoteFingerprint == contact.fingerprint) {
      await ref.read(peerSessionControllerProvider.notifier).resetSession();
    }
    _showSnack('${l10n.blockedLabel} ${contact.displayName}.');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final identityAsync = ref.watch(deviceIdentityProvider);
    final savedContacts = ref.watch(contactBookProvider);
    final blockedContacts = ref.watch(blockedContactsProvider);
    final selectedContact = ref.watch(selectedContactProvider);
    final savedDisplayName = ref.watch(localDisplayNameProvider);
    final exchangeService = ref.read(contactExchangeServiceProvider);
    final defaultName = identityAsync.maybeWhen(
      data: exchangeService.defaultDisplayName,
      orElse: () => null,
    );
    final theme = Theme.of(context);

    ref.listen<String>(localDisplayNameProvider, (previous, next) {
      final current = _displayNameController.text;
      if (current.trim().isEmpty || current == previous) {
        _displayNameController.text = next;
      }
    });

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Text(l10n.discoveryTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(l10n.discoverySubtitle, style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.displayNameLabel, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(l10n.displayNameHelp, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('my-display-name-field'),
                          controller: _displayNameController,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _saveDisplayName(),
                          decoration: InputDecoration(
                            isDense: true,
                            border: const OutlineInputBorder(),
                            labelText: l10n.displayNameLabel,
                            hintText: defaultName,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonal(
                        onPressed: _saveDisplayName,
                        child: Text(l10n.saveNameAction),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (selectedContact != null)
            Card(
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.chat_bubble_outline),
                title: Text(
                  '${l10n.activeChatTargetLabel}: ${selectedContact.displayName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: FilledButton.tonal(
                  onPressed: () =>
                      _openContactInChat(selectedContact.fingerprint),
                  child: Text(l10n.openAction),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              l10n.savedContactsTitle,
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 4),
          if (savedContacts.isEmpty)
            Padding(
              padding: const EdgeInsets.all(4),
              child: Text(l10n.savedContactsEmpty),
            )
          else
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final contact in savedContacts) ...[
                    _SavedContactTile(
                      contact: contact,
                      isBlocked: blockedContacts.contains(contact.fingerprint),
                      isSelected:
                          selectedContact?.fingerprint == contact.fingerprint,
                      onManage: () {
                        ref
                            .read(selectedContactFingerprintProvider.notifier)
                            .state = contact.fingerprint;
                        _openManageSheet(contact);
                      },
                      onOpenChat: () => _openContactInChat(contact.fingerprint),
                      onConnect: () => _startConnectFlow(contact.fingerprint),
                      onToggleBlocked: () => _toggleBlocked(contact),
                    ),
                    if (contact != savedContacts.last)
                      const Divider(height: 1, indent: 64),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              leading: const Icon(Icons.qr_code_2),
              title: Text(l10n.yourConnectQrTitle),
              subtitle: Text(
                l10n.yourConnectQrHelp,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              initiallyExpanded: savedContacts.isEmpty,
              shape: const Border(),
              collapsedShape: const Border(),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                identityAsync.when(
                  data: (identity) {
                    return FutureBuilder<ContactCard>(
                      future: exchangeService.buildLocalContactCard(
                        identity: identity,
                        displayName: exchangeService.resolveDisplayName(
                          identity: identity,
                          preferredDisplayName: savedDisplayName,
                        ),
                        port: DiscoveryService.discoveryPort,
                      ),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const LinearProgressIndicator();
                        }
                        if (snapshot.hasError || !snapshot.hasData) {
                          return Text(
                            '${l10n.contactCardUnavailableLabel}: ${snapshot.error}',
                          );
                        }

                        final card = snapshot.data!;
                        final payload =
                            exchangeService.buildQrReadyPayload(card);

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${l10n.displayNameLabel}: ${card.displayName}',
                              style: theme.textTheme.bodySmall,
                            ),
                            Text(
                              '${l10n.fingerprintLabel}: ${card.fingerprint}',
                              style: theme.textTheme.bodySmall,
                            ),
                            Text(
                              card.addresses.isEmpty
                                  ? l10n.noLanAddressesDetected
                                  : '${l10n.lanAddressesLabel}: ${card.addresses.join(', ')}',
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 12),
                            Center(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: QrImageView(
                                    data: payload,
                                    version: QrVersions.auto,
                                    size: 220,
                                    eyeStyle: const QrEyeStyle(
                                      color: Colors.black,
                                      eyeShape: QrEyeShape.square,
                                    ),
                                    dataModuleStyle: const QrDataModuleStyle(
                                      color: Colors.black,
                                      dataModuleShape: QrDataModuleShape.square,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              l10n.keepQrVisibleHint,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        );
                      },
                    );
                  },
                  loading: () => const LinearProgressIndicator(),
                  error: (error, stackTrace) =>
                      Text('${l10n.identityUnavailableLabel}: $error'),
                ),
              ],
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.scanPeerQrTitle,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _supportsQrScanning
                        ? l10n.scanPeerQrCameraHelp
                        : l10n.scanPeerQrDesktopHelp,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _supportsQrScanning ? _scanContactPayload : null,
                    icon: const Icon(Icons.qr_code_scanner),
                    label: Text(
                      _supportsQrScanning
                          ? l10n.scanQrAndConnectAction
                          : l10n.scanOnAnotherDeviceAction,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactOrganizationCard extends ConsumerStatefulWidget {
  const _ContactOrganizationCard({required this.contact});

  final Contact contact;

  @override
  ConsumerState<_ContactOrganizationCard> createState() =>
      _ContactOrganizationCardState();
}

class _ContactOrganizationCardState
    extends ConsumerState<_ContactOrganizationCard> {
  static const Map<String, String> _labelColors = <String, String>{
    'Forest': '#4A7C59',
    'Amber': '#C98218',
    'Sky': '#2F6FED',
    'Rose': '#B94A72',
    'Slate': '#5C677D',
  };

  final TextEditingController _labelController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  late final TextEditingController _nameController =
      TextEditingController(text: widget.contact.displayName);
  late final TextEditingController _phoneController =
      TextEditingController(text: widget.contact.phoneNumber);
  late final TextEditingController _emailController =
      TextEditingController(text: widget.contact.email);
  late final TextEditingController _addressController =
      TextEditingController(text: widget.contact.postalAddress);
  String _selectedColorHex = '#4A7C59';
  bool _savingLabel = false;
  bool _savingNote = false;
  bool _importing = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _labelController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final contactId = widget.contact.fingerprint;
    final allLabelsAsync = ref.watch(allConversationLabelsProvider);
    final selectedLabelsAsync = ref.watch(conversationLabelsProvider(contactId));
    final notesAsync = ref.watch(contactNotesProvider(contactId));
    final muteStateAsync = ref.watch(conversationMuteStateProvider(contactId));
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.organizationTitle,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(l10n.organizationSubtitle),
          const SizedBox(height: 16),
          Text(l10n.contactNameLabel, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _nameController,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _saveName(),
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    labelText: l10n.contactNameLabel,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.tonal(
                onPressed: _saveName,
                child: Text(l10n.saveNameAction),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(l10n.contactDetailsTitle, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          if (ref.watch(deviceContactPickerProvider).isSupported) ...[
            OutlinedButton.icon(
              key: const ValueKey('import-phone-contact'),
              onPressed: _importing ? null : _importFromPhoneContacts,
              icon: const Icon(Icons.contacts_outlined),
              label: Text(l10n.importFromPhoneContactsAction),
            ),
            const SizedBox(height: 8),
          ],
          TextField(
            key: const ValueKey('contact-phone-field'),
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              labelText: l10n.phoneNumberLabel,
              prefixIcon: const Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('contact-email-field'),
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              labelText: l10n.emailLabel,
              prefixIcon: const Icon(Icons.email_outlined),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('contact-address-field'),
            controller: _addressController,
            keyboardType: TextInputType.streetAddress,
            minLines: 1,
            maxLines: 3,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              labelText: l10n.addressLabel,
              prefixIcon: const Icon(Icons.home_outlined),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonal(
              onPressed: () => _saveDetails(),
              child: Text(l10n.saveDetailsAction),
            ),
          ),
          const SizedBox(height: 16),
          Text(l10n.labelsTitle, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          allLabelsAsync.when(
            data: (allLabels) {
              return selectedLabelsAsync.when(
                data: (selectedLabels) {
                  final selectedIds = selectedLabels
                      .map((label) => label.id)
                      .toSet();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (allLabels.isEmpty)
                        Text(l10n.noLabelsCreatedYet)
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final label in allLabels)
                              FilterChip(
                                selected: selectedIds.contains(label.id),
                                label: Text(label.name),
                                onSelected: (_) => unawaited(
                                  _toggleLabel(
                                    label: label,
                                    isSelected: selectedIds.contains(label.id),
                                  ),
                                ),
                                selectedColor: _colorFromHex(label.colorHex)
                                    .withValues(alpha: 0.22),
                                side: BorderSide(
                                  color: _colorFromHex(label.colorHex),
                                ),
                              ),
                          ],
                        ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _labelController,
                              decoration: InputDecoration(
                                border: const OutlineInputBorder(),
                                labelText: l10n.newLabelLabel,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          DropdownButton<String>(
                            value: _selectedColorHex,
                            items: _labelColors.entries
                                .map(
                                  (entry) => DropdownMenuItem<String>(
                                    value: entry.value,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 14,
                                          height: 14,
                                          decoration: BoxDecoration(
                                            color: _colorFromHex(entry.value),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(entry.key),
                                      ],
                                    ),
                                  ),
                                )
                                .toList(growable: false),
                            onChanged: (value) {
                              if (value == null) {
                                return;
                              }
                              setState(() {
                                _selectedColorHex = value;
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.tonalIcon(
                          onPressed: _savingLabel ? null : _createAndAssignLabel,
                          icon: _savingLabel
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.add),
                          label: Text(l10n.createLabelAction),
                        ),
                      ),
                    ],
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (error, _) => Text('${l10n.labelsTitle}: $error'),
              );
            },
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => Text('${l10n.labelsTitle}: $error'),
          ),
          const SizedBox(height: 16),
          Text(l10n.privateNotesTitle, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          notesAsync.when(
            data: (notes) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (notes.isEmpty)
                    Text(l10n.noPrivateNotesYet)
                  else
                    for (final note in notes)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(note.content),
                        subtitle: Text('${l10n.updatedLabel} ${note.updatedAt}'),
                        trailing: IconButton(
                          tooltip: l10n.deleteNoteTooltip,
                          onPressed: () => unawaited(_deleteNote(note.id)),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ),
                  TextField(
                    controller: _noteController,
                    minLines: 2,
                    maxLines: 4,
                    decoration: InputDecoration(
                      border: const OutlineInputBorder(),
                      labelText: l10n.addPrivateNoteLabel,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.tonalIcon(
                      onPressed: _savingNote ? null : _addNote,
                      icon: _savingNote
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.note_add_outlined),
                      label: Text(l10n.saveNoteAction),
                    ),
                  ),
                ],
              );
            },
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => Text('${l10n.privateNotesTitle}: $error'),
          ),
          const SizedBox(height: 16),
          Text(l10n.notificationsTitle, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          muteStateAsync.when(
            data: (settings) {
              final now = DateTime.now();
              final isSnoozed = settings.isSnoozedAt(now);
              final statusText = settings.muted
                  ? l10n.mutedUntilManualUnmute
                  : isSnoozed
                      ? '${l10n.snoozedUntilLabel} ${settings.snoozedUntil}.'
                      : l10n.notificationsActiveForContact;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(statusText),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: settings.muted ? null : _muteContact,
                        icon: const Icon(Icons.notifications_off_outlined),
                        label: Text(l10n.muteAction),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: _unmuteContact,
                        icon: const Icon(Icons.notifications_active_outlined),
                        label: Text(l10n.unmuteAction),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () => _snoozeContact(const Duration(hours: 1)),
                        icon: const Icon(Icons.snooze_outlined),
                        label: Text(l10n.snooze1hAction),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () => _snoozeContact(const Duration(hours: 8)),
                        icon: const Icon(Icons.bedtime_outlined),
                        label: Text(l10n.snooze8hAction),
                      ),
                    ],
                  ),
                ],
              );
            },
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => Text('${l10n.notificationsTitle}: $error'),
          ),
        ],
      ),
    );
  }

  void _saveName() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      return;
    }
    ref
        .read(contactBookProvider.notifier)
        .rename(widget.contact.fingerprint, name);
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${context.l10n.contactRenamedLabel}: $name')),
    );
  }

  void _saveDetails({bool announce = true}) {
    ref.read(contactBookProvider.notifier).updateDetails(
          widget.contact.fingerprint,
          phoneNumber: _phoneController.text,
          email: _emailController.text,
          postalAddress: _addressController.text,
        );
    FocusScope.of(context).unfocus();
    if (announce) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.contactDetailsSavedLabel)),
      );
    }
  }

  Future<void> _importFromPhoneContacts() async {
    final picker = ref.read(deviceContactPickerProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    setState(() => _importing = true);
    try {
      final picked = await picker.pick();
      if (!mounted || picked == null) {
        return;
      }
      _phoneController.text = picked.phoneNumber ?? _phoneController.text;
      _emailController.text = picked.email ?? _emailController.text;
      _addressController.text =
          picked.postalAddress ?? _addressController.text;
      _saveDetails(announce: false);
      if (picked.displayName.isNotEmpty) {
        _nameController.text = picked.displayName;
        ref
            .read(contactBookProvider.notifier)
            .rename(widget.contact.fingerprint, picked.displayName);
      }
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.importedFromPhoneContactsLabel)),
      );
    } on DeviceContactPermissionDenied catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.contactsPermissionDeniedLabel),
          action: error.permanently
              ? SnackBarAction(
                  label: l10n.openSettingsAction,
                  onPressed: () => unawaited(picker.openSettings()),
                )
              : null,
        ),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('${l10n.importFromPhoneContactsAction}: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _importing = false);
      }
    }
  }

  Future<void> _toggleLabel({
    required ConversationLabel label,
    required bool isSelected,
  }) async {
    final service = await ref.read(labelServiceProvider.future);
    final contactId = widget.contact.fingerprint;
    if (isSelected) {
      await service.removeLabelFromConversation(contactId, label.id);
    } else {
      await service.addLabelToConversation(contactId, label.id);
    }
    ref.invalidate(conversationLabelsProvider(contactId));
  }

  Future<void> _createAndAssignLabel() async {
    final name = _labelController.text.trim();
    if (name.isEmpty) {
      return;
    }

    setState(() {
      _savingLabel = true;
    });

    try {
      final service = await ref.read(labelServiceProvider.future);
      final label = await service.createLabel(name, _selectedColorHex);
      await service.addLabelToConversation(widget.contact.fingerprint, label.id);
      _labelController.clear();
      ref.invalidate(allConversationLabelsProvider);
      ref.invalidate(conversationLabelsProvider(widget.contact.fingerprint));
    } finally {
      if (mounted) {
        setState(() {
          _savingLabel = false;
        });
      }
    }
  }

  Future<void> _addNote() async {
    final noteText = _noteController.text.trim();
    if (noteText.isEmpty) {
      return;
    }

    setState(() {
      _savingNote = true;
    });

    try {
      final service = await ref.read(contactNotesServiceProvider.future);
      await service.addNote(widget.contact.fingerprint, noteText);
      _noteController.clear();
      ref.invalidate(contactNotesProvider(widget.contact.fingerprint));
    } finally {
      if (mounted) {
        setState(() {
          _savingNote = false;
        });
      }
    }
  }

  Future<void> _deleteNote(String noteId) async {
    final service = await ref.read(contactNotesServiceProvider.future);
    await service.deleteNote(noteId);
    ref.invalidate(contactNotesProvider(widget.contact.fingerprint));
  }

  Future<void> _muteContact() async {
    final service = await ref.read(conversationMuteServiceProvider.future);
    await service.mute(widget.contact.fingerprint);
    ref.invalidate(conversationMuteStateProvider(widget.contact.fingerprint));
  }

  Future<void> _unmuteContact() async {
    final service = await ref.read(conversationMuteServiceProvider.future);
    await service.unmute(widget.contact.fingerprint);
    ref.invalidate(conversationMuteStateProvider(widget.contact.fingerprint));
  }

  Future<void> _snoozeContact(Duration duration) async {
    final service = await ref.read(conversationMuteServiceProvider.future);
    await service.snoozeUntil(
      widget.contact.fingerprint,
      DateTime.now().add(duration),
    );
    ref.invalidate(conversationMuteStateProvider(widget.contact.fingerprint));
  }

  Color _colorFromHex(String hex) {
    final normalized = hex.replaceFirst('#', '');
    final buffer = StringBuffer();
    if (normalized.length == 6) {
      buffer.write('ff');
    }
    buffer.write(normalized);
    return Color(int.parse(buffer.toString(), radix: 16));
  }
}

class _SavedContactTile extends StatelessWidget {
  const _SavedContactTile({
    required this.contact,
    required this.isBlocked,
    required this.isSelected,
    required this.onManage,
    required this.onOpenChat,
    required this.onConnect,
    required this.onToggleBlocked,
  });

  final Contact contact;
  final bool isBlocked;
  final bool isSelected;
  final VoidCallback onManage;
  final VoidCallback onOpenChat;
  final VoidCallback onConnect;
  final VoidCallback onToggleBlocked;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isTrusted = contact.trustLevel == ContactTrustLevel.verified;
    final canConnect = !isBlocked && isTrusted;
    final name = contact.displayName.trim();
    final initial = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    final details = <String>[
      if (contact.email != null) contact.email!,
      if (contact.postalAddress != null) contact.postalAddress!,
      contact.fingerprint,
      if (contact.lastKnownAddress != null) contact.lastKnownAddress!,
      if (contact.lastSeenAt != null) '${l10n.seenLabel} ${contact.lastSeenAt}',
    ];

    // Folded by default: only the name and Connect show, like a phone book.
    return ExpansionTile(
      key: PageStorageKey<String>('contact-${contact.fingerprint}'),
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: const EdgeInsets.symmetric(horizontal: 12),
      childrenPadding: const EdgeInsets.fromLTRB(64, 0, 12, 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      leading: CircleAvatar(
        backgroundColor: isSelected
            ? theme.colorScheme.primary
            : theme.colorScheme.primaryContainer,
        foregroundColor: isSelected
            ? theme.colorScheme.onPrimary
            : theme.colorScheme.onPrimaryContainer,
        child: Text(initial),
      ),
      title: Text(
        contact.displayName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleSmall,
      ),
      subtitle: contact.phoneNumber != null
          ? Text(contact.phoneNumber!, maxLines: 1)
          : isBlocked
              ? Text(l10n.blockedChip)
              : null,
      trailing: FilledButton.icon(
        onPressed: canConnect ? onConnect : null,
        style: FilledButton.styleFrom(
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        icon: const Icon(Icons.call, size: 18),
        label: Text(
          isBlocked
              ? l10n.blockedChip
              : canConnect
                  ? l10n.connectAction
                  : l10n.needsQrAction,
        ),
      ),
      children: [
        for (final line in details)
          Text(line, style: theme.textTheme.bodySmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (isTrusted) Chip(label: Text(l10n.trustedChip)),
            if (contact.isLanDiscovered)
              Chip(label: Text(l10n.lanDiscoveredChip)),
            if (!isTrusted) Chip(label: Text(l10n.scanQrFirstChip)),
            FilledButton.tonalIcon(
              onPressed: onManage,
              icon: const Icon(Icons.edit_outlined),
              label: Text(l10n.manageAction),
            ),
            FilledButton.tonalIcon(
              onPressed: onOpenChat,
              icon: const Icon(Icons.chat_bubble_outline),
              label: Text(l10n.openInChatAction),
            ),
            FilledButton.tonalIcon(
              onPressed: onToggleBlocked,
              icon: Icon(isBlocked ? Icons.lock_open : Icons.block),
              label: Text(isBlocked ? l10n.unblockAction : l10n.blockAction),
            ),
          ],
        ),
      ],
    );
  }
}

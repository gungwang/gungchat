import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../l10n/l10n.dart';

/// Seconds of active chatting accumulated toward the next support nudge. Kept
/// in a provider so leaving and re-entering the chat screen does not reset it.
final supportNudgeSecondsProvider = StateProvider<int>((ref) => 0);

enum _SupportChoice { notNow, alreadySubscribed, subscribe }

/// Explains the optional support subscription and, on confirmation, opens it.
/// Afterwards it asks whether the user subscribed so the prompts can stop.
Future<void> showSupportDialog(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final choice = await showDialog<_SupportChoice>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.favorite),
      title: Text(l10n.supportTitle),
      content: Text(l10n.supportDialogBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(_SupportChoice.notNow),
          child: Text(l10n.supportNotNow),
        ),
        TextButton(
          onPressed: () =>
              Navigator.of(dialogContext).pop(_SupportChoice.alreadySubscribed),
          child: Text(l10n.supportAlreadySubscribed),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(_SupportChoice.subscribe),
          child: Text(l10n.supportWithPayPal),
        ),
      ],
    ),
  );
  if (!context.mounted) {
    return;
  }
  switch (choice) {
    case _SupportChoice.alreadySubscribed:
      await ref.read(isSupporterProvider.notifier).setSupporter(true);
    case _SupportChoice.subscribe:
      await ref.read(supportLauncherProvider).open(context);
      if (context.mounted) {
        await _confirmSubscribed(context, ref);
      }
    case _SupportChoice.notNow:
    case null:
      break;
  }
}

Future<void> _confirmSubscribed(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final subscribed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.supportConfirmTitle),
      content: Text(l10n.supportConfirmBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.supportConfirmNo),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.supportConfirmYes),
        ),
      ],
    ),
  );
  if (subscribed == true) {
    await ref.read(isSupporterProvider.notifier).setSupporter(true);
  }
}

/// Replaces the support card once the user has subscribed. Tapping it offers
/// PayPal's subscription management and a way to bring the prompts back.
class SupportThanksCard extends ConsumerWidget {
  const SupportThanksCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Card(
      child: ListTile(
        leading: Icon(Icons.favorite, color: Theme.of(context).colorScheme.primary),
        title: Text(l10n.supportThanksTitle),
        subtitle: Text(l10n.supportThanksSubtitle),
        onTap: () => showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            icon: const Icon(Icons.favorite),
            title: Text(l10n.supportThanksTitle),
            content: Text(l10n.supportThanksSubtitle),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  ref.read(isSupporterProvider.notifier).setSupporter(false);
                },
                child: Text(l10n.supportShowAgain),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  ref.read(supportLauncherProvider).openManageSubscription();
                },
                child: Text(l10n.supportManage),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small pill that appears briefly after each [interval] of active chatting
/// and hides itself after [visibleFor]. Place it inside a [Stack].
class SupportNudge extends ConsumerStatefulWidget {
  const SupportNudge({
    super.key,
    required this.isChatActive,
    this.interval = const Duration(hours: 1),
    this.visibleFor = const Duration(seconds: 20),
  });

  final bool isChatActive;
  final Duration interval;
  final Duration visibleFor;

  @override
  ConsumerState<SupportNudge> createState() => _SupportNudgeState();
}

class _SupportNudgeState extends ConsumerState<SupportNudge> {
  Timer? _tickTimer;
  Timer? _hideTimer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (_visible || !widget.isChatActive) {
      return;
    }
    final notifier = ref.read(supportNudgeSecondsProvider.notifier);
    notifier.state += 1;
    if (notifier.state >= widget.interval.inSeconds) {
      notifier.state = 0;
      setState(() => _visible = true);
      _hideTimer = Timer(widget.visibleFor, _hide);
    }
  }

  void _hide() {
    _hideTimer?.cancel();
    if (mounted) {
      setState(() => _visible = false);
    }
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.4),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: !_visible
          ? const SizedBox.shrink(key: ValueKey('support-nudge-hidden'))
          : Material(
              key: const ValueKey('support-nudge'),
              elevation: 4,
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () {
                  _hide();
                  showSupportDialog(context, ref);
                },
                child: Padding(
                  padding: const EdgeInsets.only(left: 12, right: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.favorite, size: 16, color: theme.colorScheme.primary),
                      const SizedBox(width: 6),
                      Text(l10n.supportNudgeLabel, style: theme.textTheme.labelLarge),
                      IconButton(
                        icon: const Icon(Icons.close, size: 16),
                        tooltip: l10n.supportNotNow,
                        visualDensity: VisualDensity.compact,
                        onPressed: _hide,
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

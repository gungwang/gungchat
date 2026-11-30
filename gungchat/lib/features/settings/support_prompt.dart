import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../l10n/l10n.dart';

/// Seconds of active chatting accumulated toward the next support nudge. Kept
/// in a provider so leaving and re-entering the chat screen does not reset it.
final supportNudgeSecondsProvider = StateProvider<int>((ref) => 0);

/// Explains the optional support subscription and, on confirmation, opens it.
Future<void> showSupportDialog(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.favorite),
      title: Text(l10n.supportTitle),
      content: Text(l10n.supportDialogBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.supportNotNow),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.supportWithPayPal),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) {
    return;
  }
  await ref.read(supportLauncherProvider).open(context);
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

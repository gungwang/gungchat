import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_view/photo_view.dart';
import 'package:video_player/video_player.dart';

import '../../app/providers.dart';
import '../../l10n/l10n.dart';
import '../../models/message.dart';

/// Full-screen viewer for a received image, video, audio clip, or file, with
/// actions to save it to the device or open it in another app.
class AttachmentViewerScreen extends ConsumerStatefulWidget {
  const AttachmentViewerScreen({super.key, required this.attachment});

  final Attachment attachment;

  @override
  ConsumerState<AttachmentViewerScreen> createState() =>
      _AttachmentViewerScreenState();
}

class _AttachmentViewerScreenState
    extends ConsumerState<AttachmentViewerScreen> {
  late final Future<bool> _available =
      ref.read(attachmentActionsProvider).isAvailable(widget.attachment);

  Future<void> _save() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result =
          await ref.read(attachmentActionsProvider).save(widget.attachment);
      if (result.cancelled) {
        return;
      }
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.attachmentSaved(widget.attachment.previewLabel))),
      );
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.attachmentSaveFailed)));
    }
  }

  Future<void> _openExternally() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final opened =
        await ref.read(attachmentActionsProvider).openExternally(widget.attachment);
    if (!opened) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.attachmentOpenFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final attachment = widget.attachment;

    return FutureBuilder<bool>(
      future: _available,
      builder: (context, snapshot) {
        final available = snapshot.data;
        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(attachment.previewLabel, overflow: TextOverflow.ellipsis),
            actions: [
              if (available == true) ...[
                IconButton(
                  icon: const Icon(Icons.open_in_new),
                  tooltip: l10n.attachmentOpenWith,
                  onPressed: _openExternally,
                ),
                IconButton(
                  icon: const Icon(Icons.download),
                  tooltip: l10n.attachmentSave,
                  onPressed: _save,
                ),
              ],
            ],
          ),
          body: switch (available) {
            null => const Center(child: CircularProgressIndicator()),
            false => Center(
                child: Text(
                  l10n.attachmentFileMissing,
                  style: const TextStyle(color: Colors.white70),
                  textAlign: TextAlign.center,
                ),
              ),
            true => _buildContent(attachment),
          },
        );
      },
    );
  }

  Widget _buildContent(Attachment attachment) {
    final path = attachment.filePath!;
    switch (attachment.type) {
      case AttachmentType.image:
        return PhotoView(
          imageProvider: FileImage(File(path)),
          backgroundDecoration: const BoxDecoration(color: Colors.black),
          minScale: PhotoViewComputedScale.contained,
          maxScale: PhotoViewComputedScale.covered * 4,
          errorBuilder: (_, __, ___) => _FileCard(
            attachment: attachment,
            onOpen: _openExternally,
            onSave: _save,
          ),
        );
      case AttachmentType.audio:
        return _AudioPlayerView(path: path, name: attachment.previewLabel);
      case AttachmentType.video:
        if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
          return _VideoPlayerView(path: path);
        }
        return _FileCard(
          attachment: attachment,
          onOpen: _openExternally,
          onSave: _save,
        );
      case AttachmentType.document:
      case AttachmentType.location:
      case AttachmentType.contactCard:
        return _FileCard(
          attachment: attachment,
          onOpen: _openExternally,
          onSave: _save,
        );
    }
  }
}

class _FileCard extends StatelessWidget {
  const _FileCard({
    required this.attachment,
    required this.onOpen,
    required this.onSave,
  });

  final Attachment attachment;
  final VoidCallback onOpen;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final details = [
      if (attachment.mimeType != null) attachment.mimeType!,
      if (attachment.sizeBytes != null) '${(attachment.sizeBytes! / 1024).ceil()} KB',
    ].join(' • ');

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.insert_drive_file_outlined, size: 72, color: Colors.white70),
            const SizedBox(height: 16),
            Text(
              attachment.previewLabel,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: Colors.white),
              textAlign: TextAlign.center,
            ),
            if (details.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(details, style: const TextStyle(color: Colors.white60)),
            ],
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: onSave,
                  icon: const Icon(Icons.download),
                  label: Text(l10n.attachmentSave),
                ),
                OutlinedButton.icon(
                  onPressed: onOpen,
                  icon: const Icon(Icons.open_in_new),
                  label: Text(l10n.attachmentOpenWith),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AudioPlayerView extends StatefulWidget {
  const _AudioPlayerView({required this.path, required this.name});

  final String path;
  final String name;

  @override
  State<_AudioPlayerView> createState() => _AudioPlayerViewState();
}

class _AudioPlayerViewState extends State<_AudioPlayerView> {
  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription<Object?>> _subscriptions = [];
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _subscriptions.addAll([
      _player.onPositionChanged.listen((value) => setState(() => _position = value)),
      _player.onDurationChanged.listen((value) => setState(() => _duration = value)),
      _player.onPlayerStateChanged.listen((state) {
        setState(() {
          _playing = state == PlayerState.playing;
          if (state == PlayerState.completed) {
            _position = Duration.zero;
          }
        });
      }),
    ]);
    _player.setSource(DeviceFileSource(widget.path));
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _player.dispose();
    super.dispose();
  }

  String _format(Duration value) {
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return value.inHours > 0 ? '${value.inHours}:$minutes:$seconds' : '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final maxMs = _duration.inMilliseconds <= 0 ? 1 : _duration.inMilliseconds;
    final valueMs = _position.inMilliseconds.clamp(0, maxMs).toDouble();

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.audio_file_outlined, size: 72, color: Colors.white70),
            const SizedBox(height: 12),
            Text(
              widget.name,
              style: const TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Slider(
              value: valueMs,
              max: maxMs.toDouble(),
              onChanged: (value) =>
                  _player.seek(Duration(milliseconds: value.round())),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_format(_position), style: const TextStyle(color: Colors.white70)),
                Text(_format(_duration), style: const TextStyle(color: Colors.white70)),
              ],
            ),
            const SizedBox(height: 8),
            IconButton.filled(
              iconSize: 40,
              icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
              onPressed: () => _playing ? _player.pause() : _player.resume(),
            ),
          ],
        ),
      ),
    );
  }
}

class _VideoPlayerView extends StatefulWidget {
  const _VideoPlayerView({required this.path});

  final String path;

  @override
  State<_VideoPlayerView> createState() => _VideoPlayerViewState();
}

class _VideoPlayerViewState extends State<_VideoPlayerView> {
  late final VideoPlayerController _controller =
      VideoPlayerController.file(File(widget.path));
  late final Future<void> _initialized = _controller.initialize().then((_) {
    _controller.play();
  });

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initialized,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              context.l10n.attachmentOpenFailed,
              style: const TextStyle(color: Colors.white70),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        return Column(
          children: [
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: _controller.value.aspectRatio,
                  child: VideoPlayer(_controller),
                ),
              ),
            ),
            VideoProgressIndicator(_controller, allowScrubbing: true),
            ValueListenableBuilder<VideoPlayerValue>(
              valueListenable: _controller,
              builder: (context, value, _) => IconButton(
                iconSize: 40,
                color: Colors.white,
                icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow),
                onPressed: () =>
                    value.isPlaying ? _controller.pause() : _controller.play(),
              ),
            ),
          ],
        );
      },
    );
  }
}

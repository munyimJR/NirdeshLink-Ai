import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';

import 'shared.dart';

class VoiceInput extends StatefulWidget {
  final ValueChanged<String> onTranscript;
  const VoiceInput({super.key, required this.onTranscript});
  @override
  State<VoiceInput> createState() => _VoiceInputState();
}

class _VoiceInputState extends State<VoiceInput> {
  final recorder = AudioRecorder();
  Timer? timer;
  StreamSubscription<Uint8List>? sub;
  BytesBuilder bytes = BytesBuilder();
  Completer<void>? streamDone;
  String phase = 'ready', error = '';
  int seconds = 0;
  bool closing = false;
  Future<void> start() async {
    final l = context.l;
    final consent = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.voiceAction),
        content: Text(l.micConsent),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.allow),
          ),
        ],
      ),
    );
    if (consent != true || !mounted) return;
    setState(() {
      phase = 'starting';
      error = '';
    });
    var permitted = false;
    try {
      permitted = await recorder.hasPermission();
      if (!permitted) throw StateError('permission');
      if (!mounted) return;
      bytes = BytesBuilder();
      streamDone = Completer<void>();
      seconds = 0;
      final stream = await recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );
      if (!mounted) return;
      sub = stream.listen(
        (chunk) {
          if (bytes.length + chunk.length <= 2000000) bytes.add(chunk);
        },
        onDone: () {
          if (!streamDone!.isCompleted) streamDone!.complete();
        },
        onError: (_) {
          if (mounted) finish(discard: true, failed: true);
        },
      );
      setState(() => phase = 'recording');
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => seconds++);
        if (seconds >= 60) finish();
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          error = permitted ? l.unavailable : l.denied;
          phase = 'ready';
        });
      }
    }
  }

  Future<void> finish({bool discard = false, bool failed = false}) async {
    if (closing || phase != 'recording') return;
    closing = true;
    error = '';
    timer?.cancel();
    final app = context.app, l = context.l;
    setState(() => phase = discard ? 'starting' : 'transcribing');
    try {
      await recorder.stop();
      await streamDone?.future.timeout(const Duration(seconds: 3));
      await sub?.cancel();
      if (!discard && mounted) {
        final transcript = await app.api.transcribe(
          bytes.takeBytes(),
          app.lang,
        );
        if (mounted && transcript.trim().isEmpty) {
          error = l.noSpeech;
        } else if (mounted) {
          widget.onTranscript(transcript);
        }
      }
      if (failed && mounted) error = l.unavailable;
    } catch (_) {
      if (mounted) error = l.unavailable;
    } finally {
      bytes.clear();
      closing = false;
      if (mounted) setState(() => phase = 'ready');
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    sub?.cancel();
    bytes.clear();
    recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final l = c.l;
    return Panel(
      Column(
        children: [
          if (c.app.voiceMode == "development") Text(l.speechTrial),
          if (c.app.voiceMode == "unconfigured" || c.app.offline)
            Text(l.voiceUnavailable),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xffc4f0da),
            ),
            child: Icon(
              phase == 'recording' ? Icons.graphic_eq : Icons.mic_none,
              color: teal,
              size: 48,
            ),
          ),
          Heading(l.speakTitle),
          if (!c.app.offline && c.app.voiceMode != 'unconfigured')
            Semantics(
              liveRegion: true,
              child: Text(
                error.isNotEmpty
                    ? error
                    : phase == 'recording'
                    ? '${l.recording} · ${seconds}s'
                    : phase == 'transcribing'
                    ? l.transcribing
                    : phase == 'starting'
                    ? l.loading
                    : l.ready,
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              FilledButton.icon(
                onPressed: phase == 'ready'
                    ? ((c.app.offline || c.app.voiceMode == 'unconfigured')
                          ? null
                          : start)
                    : phase == 'recording'
                    ? () => finish()
                    : null,
                icon: Icon(phase == 'recording' ? Icons.stop : Icons.mic),
                label: Text(phase == 'recording' ? l.stop : l.record),
              ),
              if (phase == 'recording')
                TextButton(
                  onPressed: () => finish(discard: true),
                  child: Text(l.cancel),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Citation markers such as [1] are for reading, not for speech.
String spokenText(String text) =>
    text.replaceAll(RegExp(r'\s*\[\d+\]'), '').trim();

class ReadAloud extends StatefulWidget {
  final String text, language;
  const ReadAloud(this.text, this.language, {super.key});
  @override
  State<ReadAloud> createState() => _ReadAloudState();
}

class _ReadAloudState extends State<ReadAloud> {
  AudioPlayer? player;
  StreamSubscription<PlayerState>? listen;
  PlayerState state = PlayerState.stopped;
  bool busy = false;
  Future<void> play() async {
    final c = context, l = c.l;
    setState(() => busy = true);
    try {
      player ??= AudioPlayer();
      listen ??= player!.onPlayerStateChanged.listen((s) {
        if (mounted) setState(() => state = s);
      });
      if (state == PlayerState.playing) {
        await player!.pause();
      } else if (state == PlayerState.paused) {
        await player!.resume();
      } else {
        final data = await c.app.api.speak(
          spokenText(widget.text),
          widget.language,
        );
        if (mounted) {
          await player!.play(BytesSource(data, mimeType: 'audio/mpeg'));
        }
      }
    } catch (_) {
      if (c.mounted) {
        ScaffoldMessenger.of(c)
            .showSnackBar(SnackBar(content: Text(l.unavailable)));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    listen?.cancel();
    player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Wrap(
    children: [
      TextButton.icon(
        onPressed: busy ? null : play,
        icon: Icon(
          state == PlayerState.playing ? Icons.pause : Icons.volume_up_outlined,
        ),
        label: Text(
          state == PlayerState.playing
              ? c.l.pause
              : state == PlayerState.paused
              ? c.l.resume
              : c.l.play,
        ),
      ),
      if (state == PlayerState.playing || state == PlayerState.paused)
        IconButton(
          tooltip: c.l.stop,
          onPressed: () => player?.stop(),
          icon: const Icon(Icons.stop),
        ),
    ],
  );
}

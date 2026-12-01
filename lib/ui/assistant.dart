import 'package:material_ui/material_ui.dart';

import '../data/catalogue.dart';
import 'shared.dart';
import 'voice.dart';

class AssistantPage extends StatefulWidget {
  final String? service;
  final bool voice;
  const AssistantPage({super.key, this.service, this.voice = false});
  @override
  State<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends State<AssistantPage> {
  final input = TextEditingController();
  late bool voice = widget.voice;
  bool busy = false;
  String error = '';
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final question = input.text.trim();
    if (question.isEmpty || busy) return;
    final app = context.app,
        l = context.l,
        key = widget.service ?? '',
        gen = app.chatGeneration;
    final items = app.conversations.putIfAbsent(key, () => []);
    final history = items
        .map(
          (e) => {
            'role': e['role'],
            'text': e['text'].toString().characters.take(2500).toString(),
          },
        )
        .toList();
    input.clear();
    setState(() {
      busy = true;
      error = '';
      items.add({'role': 'user', 'text': question});
    });
    try {
      final res = await app.api.post('ai/chat', {
        'question': question,
        'language': app.lang,
        'service': widget.service,
        'history': history.length <= 8
            ? history
            : history.sublist(history.length - 8),
      });
      if (gen == app.chatGeneration) items.add({'role': 'assistant', ...res});
    } catch (_) {
      if (gen == app.chatGeneration) {
        items.removeLast();
        if (mounted) {
          input.text = question;
          error = l.unavailable;
        }
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) {
    final l = c.l,
        a = c.app,
        service = a.find(widget.service),
        items = a.conversations[widget.service ?? ''] ?? <Json>[];
    return Body([
      Heading(
        'Nirdesh AI',
        subtitle: service == null
            ? l.answerNotice
            : '${l.context} · ${service.name(a.lang)}',
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: SegmentedButton<bool>(
          segments: [
            ButtonSegment(
              value: false,
              label: Text(l.text),
              icon: const Icon(Icons.chat_bubble_outline),
            ),
            ButtonSegment(
              value: true,
              label: Text(l.voice),
              icon: const Icon(Icons.mic_none),
            ),
          ],
          selected: {voice},
          onSelectionChanged: busy
              ? null
              : (v) => setState(() => voice = v.first),
        ),
      ),
      const SizedBox(height: 14),
      if (voice)
        VoiceInput(
          onTranscript: (v) {
            input.text = v;
            setState(() {});
          },
        )
      else if (items.isEmpty)
        Panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.forum_outlined, size: 34, color: teal),
              Heading(l.welcomeChat),
              ActionChip(
                label: Text(service == null ? l.suggestPassport : l.suggest),
                onPressed: () {
                  input.text = service == null ? l.suggestPassport : l.suggest;
                  send();
                },
              ),
            ],
          ),
          color: mint,
        ),
      for (final item in items)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['role'] == 'user' ? l.guest : 'Nirdesh AI',
                  style: const TextStyle(
                    color: teal,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SelectableText(item['text']),
                if (item['mode'] == 'development') Text(l.demo),
                for (final src in item['sources'] ?? [])
                  TextButton.icon(
                    onPressed: () => openLink(c, src['url']),
                    icon: const Icon(Icons.description_outlined),
                    label: Text(
                      "${src['authority']} · ${src['title']} · ${src['reviewed_at'].toString().split('T').first}",
                    ),
                  ),
                if (a.playback && item['role'] == 'assistant')
                  ReadAloud(item['text']),
              ],
            ),
            color: item['role'] == 'user'
                ? const Color(0xffeaf2fa)
                : Colors.white,
          ),
        ),
      const SizedBox(height: 14),
      TextField(
        controller: input,
        enabled: !busy,
        minLines: 2,
        maxLines: 5,
        maxLength: 2000,
        decoration: InputDecoration(
          labelText: voice ? l.transcript : l.question,
        ),
      ),
      if (error.isNotEmpty) Text(error),
      if (busy) Semantics(liveRegion: true, child: Text(l.thinking)),
      Align(
        alignment: Alignment.centerRight,
        child: ValueListenableBuilder(
          valueListenable: input,
          builder: (c, v, _) => FilledButton.icon(
            onPressed: busy || v.text.trim().isEmpty ? null : send,
            icon: const Icon(Icons.send_outlined),
            label: Text(l.send),
          ),
        ),
      ),
      Text(l.sensitive),
    ]);
  }
}

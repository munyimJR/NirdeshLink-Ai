import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../data/catalogue.dart';
import 'shared.dart';
import 'voice.dart';

/// Entry cards for the screenshot guides.
class WalkthroughList extends StatelessWidget {
  final List<Json> guides;
  const WalkthroughList(this.guides, {super.key});
  @override
  Widget build(BuildContext c) => Column(
    children: [
      for (final g in guides)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TapCard(
            onTap: () => c.push('/services/${g['service']}/guide/${g['id']}'),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    'assets/steps/${(g['steps'] as List).first['image']}.jpg',
                    width: 56,
                    height: 72,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    excludeFromSemantics: true,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        g['title_${c.app.lang}'],
                        style: const TextStyle(
                          color: forest,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${c.app.find(g['service'])?.name(c.app.lang)} · ${(g['steps'] as List).length} ${c.l.stepsCount}',
                        style: const TextStyle(fontSize: 12, color: muted),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: leaf),
              ],
            ),
          ),
        ),
    ],
  );
}

class WalkthroughPage extends StatefulWidget {
  final String id;
  const WalkthroughPage(this.id, {super.key});
  @override
  State<WalkthroughPage> createState() => _WalkthroughPageState();
}

class _WalkthroughPageState extends State<WalkthroughPage> {
  int index = 0;
  @override
  Widget build(BuildContext c) {
    final l = c.l, app = c.app;
    final guide = app.walkthroughs
        .where((g) => g['id'] == widget.id)
        .firstOrNull;
    final back = Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () => c.canPop() ? c.pop() : c.go('/services'),
        icon: const Icon(Icons.arrow_back),
        label: Text(l.back),
      ),
    );
    if (guide == null) return Body([back, Heading(l.noService)]);
    final steps = (guide['steps'] as List).cast<Json>();
    final step = steps[index];
    final text = step[app.lang] as String;
    return Body([
      back,
      Heading(guide['title_${app.lang}'], subtitle: l.zoomHint),
      Semantics(
        label: '${l.stepLabel} ${index + 1} / ${steps.length}',
        child: Row(
          children: [
            for (var i = 0; i < steps.length; i++)
              Expanded(
                child: Container(
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: i <= index ? forest : Colors.white70,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${l.stepLabel} ${index + 1} / ${steps.length}',
              style: const TextStyle(color: leaf, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(text, style: const TextStyle(fontSize: 16, height: 1.5)),
            if (app.playback && !app.offline)
              ReadAloud(text, app.lang, key: ValueKey('$index-${app.lang}')),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: index == 0 ? null : () => setState(() => index--),
              icon: const Icon(Icons.chevron_left),
              label: Text(l.previous),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton.icon(
              onPressed: index == steps.length - 1
                  ? null
                  : () => setState(() => index++),
              icon: const Icon(Icons.chevron_right),
              label: Text(l.next),
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Semantics(
            button: true,
            label: l.zoomHint,
            child: GestureDetector(
              onTap: () => showDialog<void>(
                context: c,
                builder: (d) => Dialog.fullscreen(
                  backgroundColor: Colors.black,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: InteractiveViewer(
                          maxScale: 5,
                          child: Center(child: Screenshot(step)),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: IconButton.filled(
                          tooltip: l.close,
                          onPressed: () => Navigator.pop(d),
                          icon: const Icon(Icons.close),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              child: Screenshot(step),
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),
      Panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${l.capturedOn} · ${guide['captured']}'),
            Text(l.screenshotNote),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => openLink(c, guide['url']),
              icon: const Icon(Icons.open_in_new),
              label: Text(l.openPage),
            ),
          ],
        ),
      ),
    ]);
  }
}

/// An official portal screenshot with the control to use outlined.
class Screenshot extends StatelessWidget {
  final Json step;
  const Screenshot(this.step, {super.key});
  @override
  Widget build(BuildContext c) {
    final box = (step['highlight'] as List?)?.cast<num>();
    return AspectRatio(
      aspectRatio: 618 / 1290,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: forest, width: 3),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: LayoutBuilder(
            builder: (c, b) => Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/steps/${step['image']}.jpg',
                    fit: BoxFit.fill,
                    semanticLabel: step[c.app.lang],
                  ),
                ),
                if (box != null)
                  Positioned(
                    left: box[0] * b.maxWidth - 4,
                    top: box[1] * b.maxHeight - 4,
                    width: box[2] * b.maxWidth + 8,
                    height: box[3] * b.maxHeight + 8,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: warning, width: 4),
                          color: warning.withValues(alpha: .14),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

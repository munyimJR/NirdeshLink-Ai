import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../data/catalogue.dart';
import 'shared.dart';
import 'discovery.dart';
import 'walkthrough.dart';

class ServiceDetail extends StatefulWidget {
  final String slug;
  const ServiceDetail(this.slug, {super.key});
  @override
  State<ServiceDetail> createState() => _ServiceDetailState();
}

class _ServiceDetailState extends State<ServiceDetail> {
  String section = 'overview';
  Future<dynamic>? guides;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    guides ??= context.app.api.get('services/${widget.slug}/guides');
  }

  List<Widget> guideText(BuildContext c, dynamic r) {
    final lang = c.app.lang, other = lang == 'bn' ? 'en' : 'bn';
    final body = r['body_$lang'] as String;
    return [
      SelectableText(
        body.isEmpty ? r['body_$other'] : body,
        style: const TextStyle(fontSize: 15.5, height: 1.6),
      ),
      const SizedBox(height: 10),
      Text(
        '${c.l.reviewed} · ${r['reviewed_at'].toString().split('T').first}',
        style: const TextStyle(fontSize: 12, color: muted),
      ),
      TextButton.icon(
        onPressed: () => openLink(c, r['url']),
        icon: const Icon(Icons.open_in_new),
        label: Text("${r['authority']} · ${r['title']}"),
      ),
    ];
  }

  @override
  Widget build(BuildContext c) {
    final l = c.l, app = c.app, s = app.find(widget.slug);
    if (s == null) {
      return Body([
        Heading(l.noService),
        TextButton(onPressed: () => c.go('/services'), child: Text(l.browse)),
      ]);
    }
    final labels = {
      'overview': l.overview,
      'steps': l.steps,
      'documents': l.documents,
      'fees': l.fees,
      'eligibility': l.eligibility,
      'collection': l.collection,
      'videos': l.videos,
      'faq': l.faq,
    };
    final walkthroughs = app.walkthroughs
        .where((g) => g['service'] == s.slug)
        .toList();
    final videos = app.videos.where((v) => v['service'] == s.slug).toList();
    return Body([
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => c.canPop() ? c.pop() : c.go('/services'),
          icon: const Icon(Icons.arrow_back),
          label: Text(l.services),
        ),
      ),
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [forest, leaf],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              serviceIcons[s.slug] ?? Icons.folder,
              color: Colors.white,
              size: 32,
            ),
            const SizedBox(height: 10),
            Text(
              s.name(app.lang),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              s.authority(app.lang),
              style: const TextStyle(color: Colors.white),
            ),
            // Review status comes from the server, so it is unknown offline.
            if (!app.offline) ...[
              const SizedBox(height: 8),
              Text(
                s.data['last_reviewed'] == null
                    ? l.preparing
                    : '${l.verified} · ${s.data['last_reviewed'].toString().split('T').first}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
      Heading(l.visualGuide),
      if (walkthroughs.isEmpty)
        Panel(Text(l.noVisual))
      else
        WalkthroughList(walkthroughs),
      Heading(l.guide),
      FutureBuilder<dynamic>(
        future: guides,
        builder: (c, snapshot) {
          // Only offer sections that have something to show.
          final present = snapshot.hasData
              ? {for (final r in snapshot.data as List) r['section']}
              : <dynamic>{};
          final shown = labels.entries.where(
            (e) =>
                e.key == 'overview' ||
                e.key == section ||
                present.contains(e.key) ||
                (e.key == 'videos' && videos.isNotEmpty),
          );
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in shown)
                ChoiceChip(
                  label: Text(e.value),
                  selected: section == e.key,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => section = e.key),
                ),
            ],
          );
        },
      ),
      const SizedBox(height: 12),
      LayoutBuilder(
        builder: (c, b) {
          final content = Panel(
            FutureBuilder<dynamic>(
              future: guides,
              builder: (c, snapshot) {
                if (section == 'videos') {
                  return VideoList(videos);
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator();
                }
                if (snapshot.hasError) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.offline),
                      TextButton(
                        onPressed: () => setState(
                          () =>
                              guides = app.api.get('services/${s.slug}/guides'),
                        ),
                        child: Text(l.retry),
                      ),
                    ],
                  );
                }
                final all = (snapshot.data as List).cast<Json>();
                final rows = all.where((r) => r['section'] == section).toList();
                if (section == 'overview' && all.isNotEmpty) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final r in rows) ...guideText(c, r),
                      Heading(l.latest, subtitle: s.authority(app.lang)),
                      for (final r in all)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(labels[r['section']] ?? l.guide),
                          subtitle: Text(
                            "${r['title']} · ${r['reviewed_at'].toString().split('T').first}",
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => setState(() => section = r['section']),
                        ),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Heading(labels[section]!),
                    if (rows.isEmpty) ...[
                      Text(
                        l.preparing,
                        style: const TextStyle(
                          color: teal,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(l.noEvidence),
                    ] else
                      for (final r in rows) ...guideText(c, r),
                  ],
                );
              },
            ),
          );
          final actions = Panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Heading(l.ask),
                FilledButton.icon(
                  onPressed: () => c.push('/ai?service=${s.slug}&voice=1'),
                  icon: const Icon(Icons.mic_none),
                  label: Text(l.voiceAction),
                ),
                OutlinedButton(
                  onPressed: () => c.push('/ai?service=${s.slug}'),
                  child: Text(l.ask),
                ),
                const Divider(),
                TextButton.icon(
                  onPressed: () => openLink(c, s.portal),
                  icon: const Icon(Icons.open_in_new),
                  label: Text(l.official),
                ),
                TextButton.icon(
                  onPressed: () => app.bookmark(s.slug),
                  icon: Icon(
                    app.saved.contains(s.slug)
                        ? Icons.bookmark
                        : Icons.bookmark_outline,
                  ),
                  label: Text(app.saved.contains(s.slug) ? l.remove : l.save),
                ),
              ],
            ),
          );
          return b.maxWidth > 740
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: content),
                    const SizedBox(width: 14),
                    Expanded(child: actions),
                  ],
                )
              : Column(
                  children: [content, const SizedBox(height: 12), actions],
                );
        },
      ),
    ]);
  }
}

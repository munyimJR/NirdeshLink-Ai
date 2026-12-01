import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../data/catalogue.dart';
import 'shared.dart';
import 'discovery.dart';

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
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [navy, blue]),
          borderRadius: BorderRadius.circular(20),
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
      const SizedBox(height: 12),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final e in labels.entries)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(e.value),
                  selected: section == e.key,
                  onSelected: (_) => setState(() => section = e.key),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      LayoutBuilder(
        builder: (c, b) {
          final content = Panel(
            FutureBuilder<dynamic>(
              future: guides,
              builder: (c, snapshot) {
                if (section == 'videos') {
                  return VideoList(
                    app.videos.where((v) => v['service'] == s.slug).toList(),
                  );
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
                if (section == 'overview' && rows.isEmpty && all.isNotEmpty) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                      for (final r in rows) ...[
                        SelectableText(
                          (r['body_${app.lang}'] as String).isEmpty
                              ? r['body_${app.lang == 'bn' ? 'en' : 'bn'}']
                              : r['body_${app.lang}'],
                        ),
                        Text(
                          '${l.reviewed} · ${r['reviewed_at'].toString().split('T').first}',
                        ),
                        TextButton.icon(
                          onPressed: () => openLink(c, r['url']),
                          icon: const Icon(Icons.open_in_new),
                          label: Text("${r['authority']} · ${r['title']}"),
                        ),
                      ],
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
            color: mint,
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

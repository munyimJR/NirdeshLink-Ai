import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../data/catalogue.dart';
import 'shared.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext c) {
    final l = c.l, app = c.app;
    final hero = Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [navy, blue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.explore_outlined, color: Colors.white70, size: 36),
          const SizedBox(height: 12),
          Text(
            l.tagline,
            style: const TextStyle(
              fontSize: 26,
              height: 1.3,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              FilledButton.tonal(
                onPressed: () => c.go('/services'),
                child: Text(l.browse),
              ),
              TextButton(
                onPressed: () => c.go('/ai'),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: Text(l.ask),
              ),
            ],
          ),
        ],
      ),
    );
    final voice = Panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.graphic_eq, color: teal, size: 32),
          Heading(l.voiceAction, subtitle: l.voiceIntro),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: teal),
            onPressed: () => c.go('/ai?voice=1'),
            icon: const Icon(Icons.mic_none),
            label: Text(l.voice),
          ),
        ],
      ),
      color: mint,
    );
    return Body([
      Heading(l.greeting),
      TextField(
        readOnly: true,
        onTap: () => c.go('/services?focus=1'),
        decoration: InputDecoration(
          hintText: l.search,
          prefixIcon: const Icon(Icons.search),
        ),
      ),
      const SizedBox(height: 16),
      LayoutBuilder(
        builder: (c, b) => b.maxWidth > 720
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: hero),
                  const SizedBox(width: 14),
                  Expanded(flex: 2, child: voice),
                ],
              )
            : Column(children: [hero, const SizedBox(height: 12), voice]),
      ),
      Heading(l.popular),
      ServiceGrid(app.services.take(6).toList()),
      Heading(l.learn),
      Panel(VideoList(app.videos.take(3).toList())),
      if (app.showUpdates) ...[Heading(l.updates), const UpdatesList()],
      if (app.offline || app.loading) const ConnectionStatus(),
    ]);
  }
}

class ConnectionStatus extends StatelessWidget {
  const ConnectionStatus({super.key});
  @override
  Widget build(BuildContext c) => c.app.loading
      ? const LinearProgressIndicator()
      : Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.l.offline),
                TextButton.icon(
                  onPressed: c.app.refresh,
                  icon: const Icon(Icons.refresh),
                  label: Text(c.l.retry),
                ),
              ],
            ),
          ),
        );
}

class UpdatesList extends StatelessWidget {
  const UpdatesList({super.key});
  @override
  Widget build(BuildContext c) => Panel(
    c.app.updates.isEmpty
        ? Text(c.l.noUpdates)
        : Column(
            children: [
              for (final u in c.app.updates)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    c.app.find(u['service'])?.name(c.app.lang) ?? u['title'],
                  ),
                  subtitle: Text(
                    '${u['title']} · ${u['reviewed_at'].toString().split('T').first}',
                  ),
                  onTap: () => c.push('/services/${u['service']}'),
                ),
            ],
          ),
  );
}

class VideoList extends StatelessWidget {
  final List<Json> videos;
  const VideoList(this.videos, {super.key});
  @override
  Widget build(BuildContext c) => videos.isEmpty
      ? Text(c.l.noVideos)
      : Column(
          children: [
            for (final v in videos)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.play_circle_outline, color: teal),
                title: Text(v['title']),
                subtitle: Text(
                  "${v['channel']} · ${v['classification'] == 'official' ? c.l.officialVideo : c.l.independentVideo} · ${v['language']}",
                ),
                onTap: () => openLink(
                  c,
                  'https://www.youtube.com/watch?v=${v['youtube_id']}',
                ),
                trailing: IconButton(
                  tooltip: c.app.saved.contains('video:${v['id']}')
                      ? c.l.remove
                      : c.l.saved,
                  onPressed: () => c.app.bookmark('video:${v['id']}'),
                  icon: Icon(
                    c.app.saved.contains('video:${v['id']}')
                        ? Icons.bookmark
                        : Icons.bookmark_outline,
                  ),
                ),
              ),
          ],
        );
}

class ServiceGrid extends StatelessWidget {
  final List<Service> items;
  final bool showStatus;
  const ServiceGrid(this.items, {super.key, this.showStatus = false});
  @override
  Widget build(BuildContext c) => LayoutBuilder(
    builder: (c, b) {
      final count = b.maxWidth > 900
          ? 6
          : b.maxWidth > 600
          ? 4
          : MediaQuery.textScalerOf(c).scale(14) > 19
          ? 2
          : b.maxWidth > 325
          ? 3
          : 2;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final s in items)
            SizedBox(
              width: (b.maxWidth - 8 * (count - 1)) / count - .01,
              child: Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: line),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => c.push('/services/${s.slug}'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 6,
                    ),
                    child: Column(
                      children: [
                        ServiceIcon(s.slug),
                        const SizedBox(height: 8),
                        Text(
                          s.name(c.app.lang),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: navy,
                          ),
                        ),
                        Text(
                          showStatus
                              ? (s.data['last_reviewed'] == null
                                    ? c.l.preparing
                                    : c.l.reviewed)
                              : s.category(c.app.lang),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xff526678),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class Directory extends StatefulWidget {
  final bool focus;
  const Directory({super.key, this.focus = false});
  @override
  State<Directory> createState() => _DirectoryState();
}

class _DirectoryState extends State<Directory> {
  String query = '', category = '';
  @override
  Widget build(BuildContext c) {
    final app = c.app, l = c.l;
    final results = app.services
        .where(
          (s) =>
              s.matches(query) &&
              (category.isEmpty || s.category('en') == category),
        )
        .toList();
    final cats = {
      for (final s in app.services) s.category('en'): s.category(app.lang),
    };
    return Body([
      Heading(l.services, subtitle: l.browseIntro),
      TextField(
        autofocus: widget.focus,
        onChanged: (v) => setState(() => query = v),
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: l.search,
        ),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        children: [
          for (final e in {'': l.all, ...cats}.entries)
            FilterChip(
              label: Text(e.value),
              selected: category == e.key,
              onSelected: (_) => setState(() => category = e.key),
            ),
        ],
      ),
      const SizedBox(height: 16),
      if (app.loading) const LinearProgressIndicator(),
      if (results.isEmpty)
        Panel(Text(l.noResults))
      else
        ServiceGrid(results, showStatus: true),
      if (app.offline && !app.loading) const ConnectionStatus(),
    ]);
  }
}

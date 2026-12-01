import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../data/catalogue.dart';
import 'shared.dart';
import 'walkthrough.dart';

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
          colors: [forest, leaf],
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
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: forest,
                ),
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
          const Icon(Icons.graphic_eq, color: forest, size: 32),
          Heading(l.voiceAction, subtitle: l.voiceIntro),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: forest),
            onPressed: () => c.go('/ai?voice=1'),
            icon: const Icon(Icons.mic_none),
            label: Text(l.voice),
          ),
        ],
      ),
    );
    return Body([
      Heading(l.greeting),
      if (app.offline || app.loading) const ConnectionStatus(),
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
      Heading(l.visualGuide),
      WalkthroughList(app.walkthroughs),
      Heading(l.learn),
      VideoList(app.videos.take(4).toList()),
      if (app.showUpdates) ...[Heading(l.updates), const UpdatesList()],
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
      ? Panel(Text(c.l.noVideos))
      : LayoutBuilder(
          builder: (c, b) {
            final count = b.maxWidth > 820
                ? 3
                : b.maxWidth > 540
                ? 2
                : 1;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final v in videos)
                  SizedBox(
                    width: (b.maxWidth - 12 * (count - 1)) / count - .01,
                    child: VideoCard(v),
                  ),
              ],
            );
          },
        );
}

class VideoCard extends StatelessWidget {
  final Json video;
  const VideoCard(this.video, {super.key});
  @override
  Widget build(BuildContext c) {
    final key = 'video:${video['id']}', saved = c.app.saved.contains(key);
    return TapCard(
      padding: EdgeInsets.zero,
      onTap: () =>
          openLink(c, 'https://www.youtube.com/watch?v=${video['youtube_id']}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(17)),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    'https://i.ytimg.com/vi/${video['youtube_id']}/mqdefault.jpg',
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => const ColoredBox(color: mint),
                  ),
                  const Center(
                    child: CircleAvatar(
                      radius: 26,
                      backgroundColor: Color(0xcc08402c),
                      child: Icon(
                        Icons.play_arrow,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        video['title'],
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: forest,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "${video['channel']} · ${video['classification'] == 'official' ? c.l.officialVideo : c.l.independentVideo}",
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: saved ? c.l.remove : c.l.saved,
                  onPressed: () => c.app.bookmark(key),
                  icon: Icon(
                    saved ? Icons.bookmark : Icons.bookmark_outline,
                    color: leaf,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ServiceGrid extends StatelessWidget {
  final List<Service> items;
  final bool showStatus;
  const ServiceGrid(this.items, {super.key, this.showStatus = false});
  @override
  Widget build(BuildContext c) => LayoutBuilder(
    builder: (c, b) {
      final large = MediaQuery.textScalerOf(c).scale(14) > 19;
      final count = b.maxWidth > 900
          ? 6
          : b.maxWidth > 600
          ? 4
          : large || b.maxWidth <= 325
          ? 2
          : 3;
      // Rows share one height so card edges line up.
      return Column(
        children: [
          for (var start = 0; start < items.length; start += count)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = start; i < start + count; i++) ...[
                      if (i > start) const SizedBox(width: 10),
                      Expanded(
                        child: i < items.length
                            ? tile(c, items[i])
                            : const SizedBox(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );

  Widget tile(BuildContext c, Service s) => TapCard(
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
    onTap: () => c.push('/services/${s.slug}'),
    child: Column(
      children: [
        ServiceIcon(s.slug),
        const SizedBox(height: 8),
        Text(
          s.name(c.app.lang),
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w600, color: forest),
        ),
        const SizedBox(height: 2),
        Text(
          showStatus
              ? (s.data['last_reviewed'] == null ? c.l.preparing : c.l.reviewed)
              : s.category(c.app.lang),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: muted),
        ),
      ],
    ),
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

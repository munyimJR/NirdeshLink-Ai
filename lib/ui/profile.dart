import 'package:material_ui/material_ui.dart';

import 'shared.dart';
import 'discovery.dart';

class SavedPage extends StatelessWidget {
  const SavedPage({super.key});
  @override
  Widget build(BuildContext c) {
    final app = c.app, keys = app.saved;
    return Body([
      Heading(c.l.saved, subtitle: c.l.guestLibrary),
      if (keys.isEmpty)
        Panel(Text(c.l.emptySaved))
      else ...[
        ServiceGrid(app.services.where((s) => keys.contains(s.slug)).toList()),
        if (app.videos.any((v) => keys.contains('video:${v['id']}')))
          Panel(
            VideoList(
              app.videos
                  .where((v) => keys.contains('video:${v['id']}'))
                  .toList(),
            ),
          ),
        for (final key in keys.where(
          (k) => k.startsWith('video:')
              ? !app.videos.any((v) => 'video:${v['id']}' == k)
              : app.find(k) == null,
        ))
          ListTile(
            title: Text(c.l.unavailable),
            trailing: TextButton(
              onPressed: () => app.bookmark(key),
              child: Text(c.l.remove),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () async {
              final clear = await showDialog<bool>(
                context: c,
                builder: (d) => AlertDialog(
                  content: Text(c.l.confirmClear),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(d, false),
                      child: Text(c.l.cancel),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(d, true),
                      child: Text(c.l.clearSaved),
                    ),
                  ],
                ),
              );
              if (clear == true) await app.clearSaved();
            },
            child: Text(c.l.clearSaved),
          ),
        ),
      ],
    ]);
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext c) {
    final l = c.l, a = c.app;
    return Body([
      Heading(l.profile, subtitle: l.guest),
      Panel(
        Column(
          children: [
            ListTile(title: Text(l.language), trailing: const LanguageToggle()),
            SwitchListTile(
              title: Text(l.largeText),
              value: a.large,
              onChanged: (v) => a.option('large', v),
            ),
            SwitchListTile(
              title: Text(l.playback),
              value: a.playback,
              onChanged: (v) => a.option('playback', v),
            ),
            SwitchListTile(
              title: Text(l.inAppUpdates),
              value: a.showUpdates,
              onChanged: (v) => a.option('updates', v),
            ),
            ListTile(
              title: Text(l.clearChat),
              leading: const Icon(Icons.delete_outline),
              onTap: () {
                a.clearChat();
                ScaffoldMessenger.of(c)
                    .showSnackBar(SnackBar(content: Text(l.chatCleared)));
              },
            ),
          ],
        ),
      ),
      Heading(l.about),
      Panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Brand(),
            Text('${l.version} 0.1.0'),
            ExpansionTile(
              title: Text(l.privacy),
              children: [Text(l.privacyInfo), Text(l.sensitive)],
            ),
            ExpansionTile(title: Text(l.terms), children: [Text(l.disclaimer)]),
          ],
        ),
      ),
    ]);
  }
}

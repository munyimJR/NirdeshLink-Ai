import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'shared.dart';
import 'discovery.dart';

class AppShell extends StatelessWidget {
  final Widget child;
  final String path;
  const AppShell(this.path, this.child, {super.key});
  @override
  Widget build(BuildContext c) {
    final l = c.l,
        wide = MediaQuery.sizeOf(c).width >= 720,
        full = MediaQuery.sizeOf(c).width >= 1050;
    final routes = ['/', '/services', '/ai', '/saved', '/profile'],
        labels = [l.home, l.services, 'Nirdesh AI', l.saved, l.profile];
    const icons = [
      Icons.home_outlined,
      Icons.grid_view_outlined,
      Icons.mic_none,
      Icons.bookmark_outline,
      Icons.person_outline,
    ];
    final index = routes
        .indexOf(path.startsWith('/services') ? '/services' : path)
        .clamp(0, 4);
    final main = Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          color: Colors.white,
          child: Row(
            children: [
              Expanded(
                child: wide
                    ? Text(
                        labels[index],
                        style: const TextStyle(
                          color: navy,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : const Brand(),
              ),
              const LanguageToggle(),
              IconButton(
                tooltip: l.updates,
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () => showModalBottomSheet(
                  context: c,
                  showDragHandle: true,
                  builder: (d) => SafeArea(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [Heading(l.updates), const UpdatesList()],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: line),
        Expanded(child: child),
      ],
    );
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            if (wide)
              Material(
                color: Colors.white,
                child: Container(
                  width: full ? 225 : 84,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 16,
                  ),
                  child: Column(
                    children: [
                      full
                          ? const Brand()
                          : const Icon(Icons.explore, color: blue, size: 32),
                      const SizedBox(height: 30),
                      for (int i = 0; i < 5; i++)
                        full
                            ? ListTile(
                                selected: index == i,
                                selectedTileColor: const Color(0xffeaf3fc),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                leading: Icon(icons[i]),
                                title: Text(labels[i]),
                                onTap: () => c.go(routes[i]),
                              )
                            : IconButton(
                                tooltip: labels[i],
                                onPressed: () => c.go(routes[i]),
                                icon: Icon(
                                  icons[i],
                                  color: i == index ? blue : ink,
                                ),
                              ),
                      const Spacer(),
                      if (full)
                        ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.person_outline),
                          ),
                          title: Text(l.guest),
                          onTap: () => c.go('/profile'),
                        ),
                    ],
                  ),
                ),
              ),
            Expanded(child: main),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (i) => c.go(routes[i]),
              destinations: [
                for (int i = 0; i < 5; i++)
                  NavigationDestination(
                    icon: i == 2
                        ? const CircleAvatar(
                            backgroundColor: teal,
                            child: Icon(Icons.mic_none, color: Colors.white),
                          )
                        : Icon(icons[i]),
                    label: labels[i],
                  ),
              ],
            ),
    );
  }
}

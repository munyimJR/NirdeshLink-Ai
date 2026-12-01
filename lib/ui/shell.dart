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
    final updates = IconButton(
      tooltip: l.updates,
      icon: const Icon(Icons.notifications_outlined, color: forest),
      onPressed: () => showModalBottomSheet(
        context: c,
        showDragHandle: true,
        backgroundColor: bg,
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
    );
    final main = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: wide
                      ? Text(
                          labels[index],
                          style: const TextStyle(
                            color: forest,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : DecoratedBox(
                          decoration: glass(radius: 30),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 9,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Brand(),
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                decoration: glass(radius: 30),
                child: Material(
                  type: MaterialType.transparency,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [const LanguageToggle(), updates],
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(child: child),
      ],
    );
    return Backdrop(
      Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: Row(
            children: [
              if (wide)
                Container(
                  width: full ? 228 : 80,
                  margin: const EdgeInsets.all(12),
                  decoration: glass(),
                  child: Material(
                    type: MaterialType.transparency,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 16,
                      ),
                      child: Column(
                        children: [
                          full
                              ? const Brand()
                              : const Icon(
                                  Icons.explore,
                                  color: leaf,
                                  size: 32,
                                ),
                          const SizedBox(height: 26),
                          for (int i = 0; i < 5; i++)
                            full
                                ? ListTile(
                                    selected: index == i,
                                    selectedColor: forest,
                                    selectedTileColor: mint,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    leading: Icon(icons[i]),
                                    title: Text(labels[i]),
                                    onTap: () => c.go(routes[i]),
                                  )
                                : IconButton(
                                    tooltip: labels[i],
                                    isSelected: i == index,
                                    onPressed: () => c.go(routes[i]),
                                    icon: Icon(
                                      icons[i],
                                      color: i == index ? leaf : ink,
                                    ),
                                  ),
                          const Spacer(),
                          if (full)
                            ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: mint,
                                child: Icon(Icons.person_outline),
                              ),
                              title: Text(l.guest),
                              onTap: () => c.go('/profile'),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              Expanded(child: main),
            ],
          ),
        ),
        bottomNavigationBar: wide
            ? null
            : SafeArea(
                minimum: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                child: Container(
                  decoration: glass(radius: 32, opacity: .82),
                  clipBehavior: Clip.antiAlias,
                  child: NavigationBar(
                    height: 72,
                    backgroundColor: Colors.transparent,
                    selectedIndex: index,
                    onDestinationSelected: (i) => c.go(routes[i]),
                    destinations: [
                      for (int i = 0; i < 5; i++)
                        NavigationDestination(
                          icon: i == 2
                              ? const CircleAvatar(
                                  radius: 17,
                                  backgroundColor: forest,
                                  child: Icon(
                                    Icons.mic_none,
                                    color: Colors.white,
                                  ),
                                )
                              : Icon(icons[i]),
                          label: labels[i],
                        ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

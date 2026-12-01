import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;

import 'data/catalogue.dart';
import 'data/session.dart';
import 'l10n/strings.dart';
import 'ui/assistant.dart';
import 'ui/detail.dart';
import 'ui/discovery.dart';
import 'ui/onboarding.dart';
import 'ui/profile.dart';
import 'ui/shared.dart';
import 'ui/shell.dart';
import 'ui/walkthrough.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const base = String.fromEnvironment('API_BASE_URL');
  final app = await Session.load(NavigatorApi(base, http.Client()));
  runApp(NirdeshApp(app));
  app.refresh();
}

class NirdeshApp extends StatefulWidget {
  final Session session;
  const NirdeshApp(this.session, {super.key});
  @override
  State<NirdeshApp> createState() => _NirdeshAppState();
}

class _NirdeshAppState extends State<NirdeshApp> {
  // Reload content when the user returns, so a server started later is found.
  late final lifecycle = AppLifecycleListener(onResume: widget.session.refresh);
  @override
  void initState() {
    super.initState();
    lifecycle;
  }

  // Screens are transparent over the backdrop, so they swap without sliding.
  Page<void> page(GoRouterState s, Widget child) =>
      NoTransitionPage(key: s.pageKey, child: child);

  late final router = GoRouter(
    refreshListenable: widget.session,
    redirect: (c, s) {
      if (!widget.session.onboarded && s.uri.path != '/welcome') {
        return Uri(
          path: '/welcome',
          queryParameters: {'next': s.uri.toString()},
        ).toString();
      }
      if (widget.session.onboarded && s.uri.path == '/welcome') {
        final next = s.uri.queryParameters['next'];
        return next != null && next.startsWith('/') && !next.startsWith('//')
            ? next
            : '/';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/welcome', builder: (_, _) => const Onboarding()),
      ShellRoute(
        builder: (c, s, child) => AppShell(s.uri.path, child),
        routes: [
          GoRoute(path: '/', pageBuilder: (_, s) => page(s, const HomePage())),
          GoRoute(
            path: '/services',
            pageBuilder: (_, s) => page(
              s,
              Directory(focus: s.uri.queryParameters['focus'] == '1'),
            ),
            routes: [
              GoRoute(
                path: ':slug',
                pageBuilder: (_, s) => page(
                  s,
                  ServiceDetail(
                    s.pathParameters['slug']!,
                    key: ValueKey(s.pathParameters['slug']),
                  ),
                ),
                routes: [
                  GoRoute(
                    path: 'guide/:id',
                    pageBuilder: (_, s) => page(
                      s,
                      WalkthroughPage(
                        s.pathParameters['id']!,
                        key: ValueKey(s.pathParameters['id']),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: '/ai',
            pageBuilder: (_, s) => page(
              s,
              AssistantPage(
                key: ValueKey(s.uri.toString()),
                service: s.uri.queryParameters['service'],
                voice: s.uri.queryParameters['voice'] == '1',
              ),
            ),
          ),
          GoRoute(
            path: '/saved',
            pageBuilder: (_, s) => page(s, const SavedPage()),
          ),
          GoRoute(
            path: '/profile',
            pageBuilder: (_, s) => page(s, const ProfilePage()),
          ),
        ],
      ),
    ],
  );
  @override
  void dispose() {
    lifecycle.dispose();
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Scope(
    session: widget.session,
    child: ListenableBuilder(
      listenable: widget.session,
      builder: (c, _) => MaterialApp.router(
        title: 'NirdeshLink AI',
        debugShowCheckedModeBanner: false,
        locale: Locale(widget.session.lang),
        supportedLocales: Strings.supportedLocales,
        localizationsDelegates: const [
          Strings.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        routerConfig: router,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: leaf,
            primary: leaf,
            surface: Colors.white,
          ),
          scaffoldBackgroundColor: bg,
          fontFamilyFallback: const ['Hind Siliguri'],
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xeaffffff),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: Colors.white),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: Colors.white),
            ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: forest,
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xffc9ddd2),
              minimumSize: const Size(64, 48),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: forest,
              backgroundColor: const Color(0x99ffffff),
              minimumSize: const Size(64, 48),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(foregroundColor: forest),
          ),
          chipTheme: ChipThemeData(
            backgroundColor: const Color(0xd9ffffff),
            selectedColor: const Color(0xffa5e6c4),
            checkmarkColor: forest,
            labelStyle: const TextStyle(
              color: forest,
              fontWeight: FontWeight.w600,
            ),
            side: const BorderSide(color: Colors.white),
            shape: const StadiumBorder(),
          ),
          segmentedButtonTheme: SegmentedButtonThemeData(
            style: SegmentedButton.styleFrom(
              backgroundColor: const Color(0xb3ffffff),
              selectedBackgroundColor: forest,
              selectedForegroundColor: Colors.white,
            ),
          ),
          navigationBarTheme: const NavigationBarThemeData(
            indicatorColor: Color(0xffc4f0da),
          ),
        ),
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(
            textScaler: widget.session.large
                ? TextScaler.linear(MediaQuery.textScalerOf(c).scale(1) * 1.18)
                : MediaQuery.textScalerOf(c),
          ),
          child: child!,
        ),
      ),
    ),
  );
}

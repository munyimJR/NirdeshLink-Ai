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
          GoRoute(path: '/', builder: (_, _) => const HomePage()),
          GoRoute(
            path: '/services',
            builder: (_, s) =>
                Directory(focus: s.uri.queryParameters['focus'] == '1'),
            routes: [
              GoRoute(
                path: ':slug',
                builder: (_, s) => ServiceDetail(
                  s.pathParameters['slug']!,
                  key: ValueKey(s.pathParameters['slug']),
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/ai',
            builder: (_, s) => AssistantPage(
              key: ValueKey(s.uri.toString()),
              service: s.uri.queryParameters['service'],
              voice: s.uri.queryParameters['voice'] == '1',
            ),
          ),
          GoRoute(path: '/saved', builder: (_, _) => const SavedPage()),
          GoRoute(path: '/profile', builder: (_, _) => const ProfilePage()),
        ],
      ),
    ],
  );
  @override
  void dispose() {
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
            seedColor: blue,
            primary: blue,
            surface: Colors.white,
          ),
          scaffoldBackgroundColor: bg,
          fontFamilyFallback: const ['Hind Siliguri'],
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: line),
            ),
          ),
          navigationBarTheme: const NavigationBarThemeData(
            backgroundColor: Colors.white,
            indicatorColor: Color(0xffe3effa),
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

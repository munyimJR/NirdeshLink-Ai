import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/strings.dart';
import '../data/session.dart';

const forest = Color(0xff08402c),
    leaf = Color(0xff0b7a4e),
    teal = Color(0xff087766),
    mint = Color(0xffe3f7ec),
    bg = Color(0xffeef8f2),
    ink = Color(0xff10261d),
    muted = Color(0xff415a4e),
    warning = Color(0xffe8710a),
    line = Color(0xffd7ebe0);

extension Ui on BuildContext {
  Strings get l => Strings.of(this);
  Session get app => Scope.of(this);
}

const serviceIcons = {
  'passport': Icons.public,
  'nid': Icons.badge_outlined,
  'birth': Icons.description_outlined,
  'driving': Icons.directions_car_outlined,
  'tax': Icons.calculate_outlined,
  'land': Icons.map_outlined,
};
const serviceColors = {
  'passport': Color(0xff1769c2),
  'nid': teal,
  'birth': Color(0xff95590d),
  'driving': Color(0xff6b46a3),
  'tax': Color(0xff076c85),
  'land': Color(0xff3f7a1f),
};

/// The green wash behind every screen.
class Backdrop extends StatelessWidget {
  final Widget child;
  const Backdrop(this.child, {super.key});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xff35c486),
          Color(0xff8fdcb8),
          Color(0xffcdeede),
          Color(0xfff4faf6),
        ],
        stops: [0, .28, .58, 1],
      ),
    ),
    child: child,
  );
}

/// Translucent surface shared by cards and the header pills.
BoxDecoration glass({double radius = 22, double opacity = .72}) =>
    BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: opacity + .16),
          Colors.white.withValues(alpha: opacity),
        ],
      ),
      border: Border.all(color: Colors.white, width: 1.2),
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1408402c),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    );

class TapCard extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  final EdgeInsets padding;
  const TapCard({
    super.key,
    required this.child,
    required this.onTap,
    this.padding = const EdgeInsets.all(14),
  });
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: glass(radius: 18),
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    ),
  );
}

class ServiceIcon extends StatelessWidget {
  final String slug;
  const ServiceIcon(this.slug, {super.key});
  @override
  Widget build(BuildContext context) {
    final color = serviceColors[slug] ?? leaf;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Icon(serviceIcons[slug] ?? Icons.folder_outlined, color: color),
      ),
    );
  }
}

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext c) => const Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 7,
    children: [
      Icon(Icons.explore, color: leaf, size: 29),
      Text.rich(
        TextSpan(
          text: 'Nirdesh',
          children: [
            TextSpan(
              text: 'Link',
              style: TextStyle(color: teal),
            ),
            TextSpan(text: ' AI', style: TextStyle(fontSize: 12)),
          ],
        ),
        style: TextStyle(
          color: forest,
          fontWeight: FontWeight.w800,
          fontSize: 21,
        ),
      ),
    ],
  );
}

class Panel extends StatelessWidget {
  final Widget child;
  final Color? color;
  final EdgeInsets padding;
  const Panel(
    this.child, {
    super.key,
    this.color,
    this.padding = const EdgeInsets.all(18),
  });
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: color == null
        ? glass()
        : glass().copyWith(gradient: null, color: color),
    child: Material(
      type: MaterialType.transparency,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class Heading extends StatelessWidget {
  final String title;
  final String? subtitle;
  const Heading(this.title, {super.key, this.subtitle});
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(c).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: forest,
            fontSize: 22,
          ),
        ),
        if (subtitle != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(subtitle!, style: const TextStyle(color: forest)),
          ),
      ],
    ),
  );
}

class Body extends StatelessWidget {
  final List<Widget> children;
  const Body(this.children, {super.key});
  @override
  Widget build(BuildContext c) => LayoutBuilder(
    builder: (c, b) {
      // Keep one aligned column on wide screens.
      final side = b.maxWidth > 1080
          ? (b.maxWidth - 1040) / 2
          : b.maxWidth < 650
          ? 16.0
          : 28.0;
      return RefreshIndicator(
        onRefresh: c.app.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(side, 4, side, 32),
          children: [
            for (final child in children)
              SizedBox(width: double.infinity, child: child),
          ],
        ),
      );
    },
  );
}

Future<void> openLink(BuildContext c, String url) async {
  final uri = Uri.tryParse(url);
  try {
    if (uri == null ||
        uri.scheme != 'https' ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw StateError('unavailable');
    }
  } catch (_) {
    if (c.mounted) {
      ScaffoldMessenger.of(c)
          .showSnackBar(SnackBar(content: Text(c.l.unavailable)));
    }
  }
}

class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key});
  @override
  Widget build(BuildContext c) => PopupMenuButton<String>(
    tooltip: c.l.language,
    onSelected: c.app.language,
    itemBuilder: (_) => const [
      PopupMenuItem(value: 'bn', child: Text('বাংলা')),
      PopupMenuItem(value: 'en', child: Text('English')),
    ],
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            c.app.lang == 'bn' ? 'বাংলা' : 'EN',
            style: const TextStyle(color: leaf, fontWeight: FontWeight.bold),
          ),
          const Icon(Icons.arrow_drop_down, color: leaf, size: 18),
        ],
      ),
    ),
  );
}

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/strings.dart';
import '../data/session.dart';

const navy = Color(0xff123b63),
    blue = Color(0xff1769c2),
    teal = Color(0xff087766),
    mint = Color(0xffeaf8f1),
    bg = Color(0xfff4f7fb),
    ink = Color(0xff172b40),
    line = Color(0xffe1e9f1);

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
  'passport': blue,
  'nid': teal,
  'birth': Color(0xffad6912),
  'driving': Color(0xff7752af),
  'tax': Color(0xff087792),
  'land': Color(0xffb45b61),
};

class ServiceIcon extends StatelessWidget {
  final String slug;
  const ServiceIcon(this.slug, {super.key});
  @override
  Widget build(BuildContext context) {
    final color = serviceColors[slug] ?? blue;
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
      Icon(Icons.explore, color: blue, size: 29),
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
          color: navy,
          fontWeight: FontWeight.w800,
          fontSize: 21,
        ),
      ),
    ],
  );
}

class Panel extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  const Panel(
    this.child, {
    super.key,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(20),
  });
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: line),
      borderRadius: BorderRadius.circular(18),
    ),
    child: child,
  );
}

class Heading extends StatelessWidget {
  final String title;
  final String? subtitle;
  const Heading(this.title, {super.key, this.subtitle});
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(c).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w700, color: navy),
        ),
        if (subtitle != null)
          Text(subtitle!, style: const TextStyle(color: Color(0xff475e72))),
      ],
    ),
  );
}

class Body extends StatelessWidget {
  final List<Widget> children;
  const Body(this.children, {super.key});
  @override
  Widget build(BuildContext c) => ListView(
    padding: EdgeInsets.fromLTRB(
      MediaQuery.sizeOf(c).width < 650 ? 16 : 32,
      12,
      MediaQuery.sizeOf(c).width < 650 ? 16 : 32,
      32,
    ),
    children: children,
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
            style: const TextStyle(color: blue, fontWeight: FontWeight.bold),
          ),
          const Icon(Icons.arrow_drop_down, color: blue, size: 18),
        ],
      ),
    ),
  );
}

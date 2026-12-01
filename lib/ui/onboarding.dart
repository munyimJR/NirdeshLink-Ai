import 'package:material_ui/material_ui.dart';

import 'shared.dart';

class Onboarding extends StatelessWidget {
  const Onboarding({super.key});
  @override
  Widget build(BuildContext c) => Backdrop(
    Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Panel(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Brand(),
                    const SizedBox(height: 32),
                    const Icon(Icons.explore_outlined, color: leaf, size: 54),
                    Heading(c.l.tagline, subtitle: c.l.intro),
                    const Divider(),
                    Text(c.l.selectLanguage),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'bn', label: Text('বাংলা')),
                        ButtonSegment(value: 'en', label: Text('English')),
                      ],
                      selected: {c.app.lang},
                      onSelectionChanged: (v) => c.app.language(v.first),
                    ),
                    const SizedBox(height: 20),
                    Text(c.l.disclaimer),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => c.app.option('onboarded', true),
                      icon: const Icon(Icons.arrow_forward),
                      label: Text(c.l.continueGuest),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

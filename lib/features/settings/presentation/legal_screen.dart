import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Shows one of the bundled legal documents (privacy policy, terms).
///
/// The text lives in `assets/legal/*.md`, the single source for both the app
/// and the store listings, and is read from the app bundle, so it works offline.
/// Only the few Markdown forms those files use are drawn: `#`, `##`, `- ` and
/// plain paragraphs.
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.title, required this.assetPath});

  final String title;
  final String assetPath;

  static const String privacyPolicyAsset = 'assets/legal/privacy_policy.md';
  static const String termsAsset = 'assets/legal/terms_of_service.md';

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return Scaffold(
      appBar: AppBar(title: Text(title), centerTitle: true),
      body: FutureBuilder<String>(
        future: rootBundle.loadString(assetPath),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('This document could not be loaded.'),
            );
          }
          final data = snapshot.data;
          if (data == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 28 + bottom),
            children: _blocks(context, data),
          );
        },
      ),
    );
  }

  static String _plain(String s) => s.replaceAll('**', '').replaceAll('`', '');

  static List<Widget> _blocks(BuildContext context, String markdown) {
    final text = Theme.of(context).textTheme;
    final out = <Widget>[];
    for (final raw in markdown.split('\n')) {
      final line = raw.trimRight();
      if (line.isEmpty) continue;
      if (line.startsWith('## ')) {
        out.add(
          Padding(
            padding: const EdgeInsets.only(top: 20, bottom: 6),
            child: Semantics(
              header: true,
              child: Text(
                _plain(line.substring(3)),
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        );
      } else if (line.startsWith('# ')) {
        out.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Semantics(
              header: true,
              child: Text(
                _plain(line.substring(2)),
                style: text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        );
      } else if (line.startsWith('- ')) {
        out.add(
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('\u2022  ', style: text.bodyMedium),
                Expanded(
                  child: SelectableText(
                    _plain(line.substring(2)),
                    style: text.bodyMedium?.copyWith(height: 1.45),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        out.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SelectableText(
              _plain(line),
              style: text.bodyMedium?.copyWith(height: 1.45),
            ),
          ),
        );
      }
    }
    return out;
  }
}

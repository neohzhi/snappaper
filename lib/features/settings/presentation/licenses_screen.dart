import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// The open-source licences of everything bundled in the app, as collected by
/// Flutter's [LicenseRegistry] (plugins, fonts, the engine). Shown in-app so the
/// notices that those licences require travel with the app.
class LicensesScreen extends StatefulWidget {
  const LicensesScreen({super.key});

  @override
  State<LicensesScreen> createState() => _LicensesScreenState();
}

class _LicensesScreenState extends State<LicensesScreen> {
  late final Future<Map<String, List<String>>> _licenses = _load();

  static Future<Map<String, List<String>>> _load() async {
    final byPackage = <String, List<String>>{};
    await for (final entry in LicenseRegistry.licenses) {
      final body = entry.paragraphs.map((p) => p.text).join('\n\n');
      for (final package in entry.packages) {
        byPackage.putIfAbsent(package, () => []).add(body);
      }
    }
    return byPackage;
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Open-source licences'),
        centerTitle: true,
      ),
      body: FutureBuilder<Map<String, List<String>>>(
        future: _licenses,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Licences could not be loaded.'));
          }
          final data = snapshot.data;
          if (data == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final names = data.keys.toList()..sort();
          return ListView.builder(
            padding: EdgeInsets.only(bottom: 16 + bottom),
            itemCount: names.length,
            itemBuilder: (context, i) {
              final name = names[i];
              final count = data[name]!.length;
              return ListTile(
                title: Text(name),
                subtitle: Text(count == 1 ? '1 licence' : '$count licences'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        _LicenseDetailScreen(name: name, texts: data[name]!),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _LicenseDetailScreen extends StatelessWidget {
  const _LicenseDetailScreen({required this.name, required this.texts});

  final String name;
  final List<String> texts;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final style = Theme.of(context).textTheme.bodySmall;
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottom),
        children: [
          for (var i = 0; i < texts.length; i++) ...[
            if (i > 0) const Divider(height: 32),
            SelectableText(texts[i], style: style),
          ],
        ],
      ),
    );
  }
}

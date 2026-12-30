import 'package:flutter/foundation.dart'
    show
        LicenseEntry,
        LicenseEntryWithLineBreaks,
        LicenseParagraph,
        LicenseRegistry,
        visibleForTesting,
        ErrorDescription,
        FlutterError,
        FlutterErrorDetails;
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/l10n/app_localizations.dart';

bool _fontLicensesRegistered = false;

/// Adds the bundled fonts to the licence list: they are assets, not packages,
/// so Flutter does not collect their notice itself. Safe to call repeatedly.
void registerBundledFontLicenses() {
  if (_fontLicensesRegistered) return;
  _fontLicensesRegistered = true;
  LicenseRegistry.addLicense(() async* {
    // A missing notice must not hide every other licence.
    try {
      final text = await rootBundle.loadString('assets/fonts/OFL.txt');
      yield LicenseEntryWithLineBreaks(const <String>[
        'Noto Sans',
        'Noto Sans SC',
      ], text);
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'snappaper',
          context: ErrorDescription('while loading the font licence'),
        ),
      );
    }
  });
}

final RegExp _licenseHeading = RegExp(
  r'^(apache license|version\s*\d|mit license|bsd\b|gnu\b|the (mit|bsd|apache)|'
  r'copyright|licen[sc]e\b|permission is)',
  caseSensitive: false,
);

/// Some bundled license files list lines of their own header ("Apache License",
/// "Version 2.0, January 2004", a URL, a markdown heading) or an empty line where
/// a package name should be. Those are not packages and must not become rows.
@visibleForTesting
bool isPlausiblePackageName(String name) {
  if (name.isEmpty || name.length > 64) return false;
  if (name.startsWith('#') || name.contains('://') || name.contains(',')) {
    return false;
  }
  return !_licenseHeading.hasMatch(name);
}

/// Licenses grouped by package, A to Z. An entry that names no real package is
/// kept under "other" so that no license text is ever dropped.
@visibleForTesting
class GroupedLicenses {
  const GroupedLicenses(this.byPackage, this.other);

  final Map<String, List<LicenseEntry>> byPackage;
  final List<LicenseEntry> other;
}

@visibleForTesting
GroupedLicenses groupLicenses(Iterable<LicenseEntry> entries) {
  final byPackage = <String, List<LicenseEntry>>{};
  final other = <LicenseEntry>[];

  for (final entry in entries) {
    final names = <String>{
      for (final p in entry.packages)
        if (isPlausiblePackageName(p.replaceAll(RegExp(r'\s+'), ' ').trim()))
          p.replaceAll(RegExp(r'\s+'), ' ').trim(),
    };
    if (names.isEmpty) {
      other.add(entry);
      continue;
    }
    for (final name in names) {
      (byPackage[name] ??= <LicenseEntry>[]).add(entry);
    }
  }

  final sorted = byPackage.keys.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return GroupedLicenses({for (final n in sorted) n: byPackage[n]!}, other);
}

/// Open-source notices. Lists every package in Flutter's [LicenseRegistry] and
/// shows its full license text on tap.
class LicensesScreen extends StatefulWidget {
  const LicensesScreen({super.key});

  @override
  State<LicensesScreen> createState() => _LicensesScreenState();
}

class _LicensesScreenState extends State<LicensesScreen> {
  late Future<GroupedLicenses> _future = _load();

  static Future<GroupedLicenses> _load() async {
    final entries = <LicenseEntry>[];
    await for (final entry in LicenseRegistry.licenses) {
      entries.add(entry);
    }
    return groupLicenses(entries);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.licensesTitle), centerTitle: true),
      body: SafeArea(
        child: FutureBuilder<GroupedLicenses>(
          future: _future,
          builder: (context, snapshot) {
            // A retry keeps the previous error until the new load ends, so
            // the connection state is checked first.
            if (snapshot.connectionState != ConnectionState.done) {
              return Center(
                child: Semantics(
                  liveRegion: true,
                  child: CircularProgressIndicator(
                    semanticsLabel: l10n.commonLoading,
                  ),
                ),
              );
            }
            final data = snapshot.data;
            if (snapshot.hasError ||
                data == null ||
                (data.byPackage.isEmpty && data.other.isEmpty)) {
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 44,
                        color: scheme.error,
                      ),
                      const SizedBox(height: 12),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          l10n.licensesLoadError,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => setState(() {
                          _future = _load();
                        }),
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(l10n.commonTryAgain),
                      ),
                    ],
                  ),
                ),
              );
            }
            final rows = <(String, List<LicenseEntry>)>[
              for (final e in data.byPackage.entries) (e.key, e.value),
              if (data.other.isNotEmpty) (l10n.licensesOtherGroup, data.other),
            ];
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
              itemCount: rows.length,
              separatorBuilder: (_, _) => Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: scheme.outlineVariant.withValues(alpha: 0.25),
              ),
              itemBuilder: (context, i) {
                final (title, entries) = rows[i];
                return ListTile(
                  title: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _LicenseDetailScreen(
                        package: title,
                        entries: entries,
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _LicenseDetailScreen extends StatelessWidget {
  const _LicenseDetailScreen({required this.package, required this.entries});

  final String package;
  final List<LicenseEntry> entries;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = TextStyle(
      fontSize: 12.5,
      height: 1.45,
      color: scheme.onSurfaceVariant,
    );

    final children = <Widget>[];
    for (var i = 0; i < entries.length; i++) {
      if (i > 0) {
        children.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Divider(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
        );
      }
      for (final LicenseParagraph p in entries[i].paragraphs) {
        final centered = p.indent == LicenseParagraph.centeredIndent;
        children.add(
          Padding(
            padding: EdgeInsetsDirectional.only(
              bottom: 8,
              start: centered ? 0 : p.indent * 12.0,
            ),
            child: Text(
              p.text,
              textAlign: centered ? TextAlign.center : TextAlign.start,
              style: centered
                  ? style.copyWith(fontWeight: FontWeight.w600)
                  : style,
            ),
          ),
        );
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          package,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: children,
        ),
      ),
    );
  }
}

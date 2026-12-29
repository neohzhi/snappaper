import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:snappaper/core/config/app_constants.dart';
import 'package:snappaper/core/utils/format.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/features/legal/legal_content.dart';
import 'package:snappaper/features/legal/legal_model.dart';
import 'package:snappaper/l10n/app_localizations.dart';

export 'package:snappaper/features/legal/legal_model.dart';

/// Reads one [LegalDocument]: headings are announced as headings, the text can
/// be selected, and the app bar can copy the whole document or write to support.
class LegalDocumentScreen extends StatelessWidget {
  const LegalDocumentScreen({super.key, required this.document});

  final LegalDocument document;

  Future<void> _copy(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final formattedDate = formatLegalDate(kLegalLastUpdatedDate, l10n: l10n);
    await Clipboard.setData(
      ClipboardData(
        text: document.toPlainText(
          lastUpdated: formattedDate,
          lastUpdatedLine: l10n.legalLastUpdated(formattedDate),
        ),
      ),
    );
    if (context.mounted) AppSnack.show(context, l10n.commonCopiedToClipboard);
  }

  /// Opens a new message in the person's mail app. Needs no permission: it hands
  /// a `mailto:` link to the system. With no mail app it copies the address.
  Future<void> _emailSupport(BuildContext context) async {
    final uri = Uri(
      scheme: 'mailto',
      path: kSupportEmail,
      query: 'subject=${Uri.encodeComponent(document.title)}',
    );

    var opened = false;
    try {
      opened = await launchUrl(uri);
    } catch (_) {
      opened = false;
    }

    if (!opened) {
      await Clipboard.setData(const ClipboardData(text: kSupportEmail));
      if (context.mounted) {
        AppSnack.show(
          context,
          AppLocalizations.of(context).legalNoEmailApp(kSupportEmail),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: l10n.legalCopyTooltip,
            icon: const Icon(Icons.copy_rounded),
            onPressed: () => _copy(context),
          ),
          IconButton(
            tooltip: l10n.legalEmailTooltip,
            icon: const Icon(Icons.mail_outline_rounded),
            onPressed: () => _emailSupport(context),
          ),
        ],
      ),
      body: SafeArea(
        child: SelectionArea(
          child: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 32),
            children: [
              Semantics(
                header: true,
                child: Text(
                  document.title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.legalLastUpdated(
                  formatLegalDate(kLegalLastUpdatedDate, l10n: l10n),
                ),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              _RichParagraph(
                text: document.intro,
                baseColor: scheme.onSurfaceVariant,
              ),
              const SizedBox(height: 20),
              for (final section in document.sections) ...[
                _LegalSectionCard(section: section, scheme: scheme),
                const SizedBox(height: 14),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LegalSectionCard extends StatelessWidget {
  const _LegalSectionCard({required this.section, required this.scheme});

  final LegalSection section;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: scheme.primary,
                  child: Text(
                    section.number,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: scheme.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Semantics(
                      header: true,
                      child: Text(
                        section.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final line in section.lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: line.startsWith('• ')
                    ? _BulletLine(
                        text: line.substring(2),
                        color: scheme.onSurfaceVariant,
                      )
                    : _RichParagraph(
                        text: line,
                        baseColor: scheme.onSurfaceVariant,
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BulletLine extends StatelessWidget {
  const _BulletLine({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(top: 6, end: 10),
          child: Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
        Expanded(
          child: _RichParagraph(text: text, baseColor: color),
        ),
      ],
    );
  }
}

/// Renders text where segments wrapped in **double asterisks** are shown bold.
class _RichParagraph extends StatelessWidget {
  const _RichParagraph({required this.text, required this.baseColor});

  final String text;
  final Color baseColor;

  @override
  Widget build(BuildContext context) {
    final baseStyle = TextStyle(fontSize: 14, height: 1.5, color: baseColor);
    final boldStyle = baseStyle.copyWith(
      fontWeight: FontWeight.w700,
      color: Theme.of(context).colorScheme.onSurface,
    );

    final parts = text.split('**');
    final spans = <TextSpan>[];
    for (var i = 0; i < parts.length; i++) {
      if (parts[i].isEmpty) continue;
      spans.add(
        TextSpan(text: parts[i], style: i.isOdd ? boldStyle : baseStyle),
      );
    }

    return Text.rich(TextSpan(children: spans, style: baseStyle));
  }
}

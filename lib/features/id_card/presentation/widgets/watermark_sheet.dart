import 'dart:io';

import 'package:snappaper/features/id_card/domain/id_card.dart';
import 'package:snappaper/features/id_card/presentation/widgets/watermark_band.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Bottom sheet to write the stamp text with a live preview of the result.
/// Returns the normalised text, or null if dismissed.
Future<String?> showWatermarkSheet(
  BuildContext context, {
  required String initial,
  required double cardAspect,
  String? previewImagePath,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _WatermarkSheet(
      initial: initial,
      cardAspect: cardAspect,
      previewImagePath: previewImagePath,
    ),
  );
}

class _WatermarkSheet extends StatefulWidget {
  const _WatermarkSheet({
    required this.initial,
    required this.cardAspect,
    this.previewImagePath,
  });

  final String initial;
  final double cardAspect;
  final String? previewImagePath;

  @override
  State<_WatermarkSheet> createState() => _WatermarkSheetState();
}

class _WatermarkSheetState extends State<_WatermarkSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  String get _text => IdWatermark.normalise(_controller.text);
  bool get _valid => _text.isNotEmpty;

  // English month codes on purpose: the stamp font only draws A-Z, so the
  // date must not follow the phone's language. Plain code also means no
  // `intl` locale data to initialise (that was the crash).
  static const _months = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];

  String get _dateSuffix {
    final d = DateTime.now();
    return ' - ${d.day} ${_months[d.month - 1]} ${d.year}';
  }

  bool get _hasDate => RegExp(r' - \d{1,2} [A-Z]{3} \d{4}$').hasMatch(_text);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _set(String value) {
    HapticFeedback.selectionClick();
    _controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    setState(() {});
  }

  void _addDate() {
    final base = _text;
    final next = '$base$_dateSuffix';
    if (next.length > IdWatermark.maxLength) return;
    _set(next);
  }

  void _apply() {
    if (!_valid) return;
    Navigator.pop(context, _text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final canAddDate =
        !_hasDate &&
        _valid &&
        _text.length + _dateSuffix.length <= IdWatermark.maxLength;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.watermarkSheetTitle,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.watermarkSheetDesc,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            _preview(scheme),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              autofocus: true,
              maxLength: IdWatermark.maxLength,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                // Only characters the stamp font can draw.
                FilteringTextInputFormatter.allow(
                  RegExp(r"[A-Za-z0-9 .,:;&'()/\-]"),
                ),
              ],
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _apply(),
              decoration: InputDecoration(
                labelText: l10n.watermarkFieldLabel,
                hintText: 'FOR VERIFICATION PURPOSE',
                border: const OutlineInputBorder(),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: l10n.commonClear,
                        icon: const Icon(Icons.cancel_rounded),
                        onPressed: () => _set(''),
                      ),
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in IdWatermark.suggestions)
                  ActionChip(label: Text(s), onPressed: () => _set(s)),
                ActionChip(
                  avatar: const Icon(Icons.event_outlined, size: 18),
                  label: Text(l10n.watermarkAddDate),
                  onPressed: canAddDate ? _addDate : null,
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(l10n.commonCancel, maxLines: 1),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _valid ? _apply : null,
                    icon: const Icon(Icons.check_rounded),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(l10n.watermarkApply, maxLines: 1),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// White "page" with one card on it and the stamp over the card, running a
  /// little past the edges, like the finished PDF.
  Widget _preview(ColorScheme scheme) {
    final path = widget.previewImagePath;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 230,
        color: Colors.white,
        alignment: Alignment.center,
        child: FractionallySizedBox(
          widthFactor: 0.55,
          child: AspectRatio(
            aspectRatio: widget.cardAspect,
            child: WatermarkOverlay(
              text: _text,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFFDCE6EF),
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: path == null
                    ? const SizedBox.expand()
                    : Image.file(
                        File(path),
                        fit: BoxFit.cover,
                        cacheWidth: 600,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

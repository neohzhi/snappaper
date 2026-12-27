import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/widgets/editor_components.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Full-screen "check the result" step shown before an edit is applied to a
/// page: the result at a size where mistakes are visible, pinch to zoom, and
/// Compare (hold) to flip to the page as it was. No captions: the icons say it.
///
/// ✓ applies, ✕ (or back) does not. Use [showEditReview].
class EditReviewScreen extends StatefulWidget {
  const EditReviewScreen({
    super.key,
    required this.title,
    required this.beforePath,
    required this.afterPath,
  });

  final String title;
  final String beforePath;
  final String afterPath;

  @override
  State<EditReviewScreen> createState() => _EditReviewScreenState();
}

class _EditReviewScreenState extends State<EditReviewScreen> {
  // Wide enough to read small print when zoomed, small enough for any phone.
  static ImageProvider _provider(String path) =>
      ResizeImage(FileImage(File(path)), width: 1800);

  late final ImageProvider _before = _provider(widget.beforePath);
  late final ImageProvider _after = _provider(widget.afterPath);
  bool _showBefore = false;

  @override
  Widget build(BuildContext context) {
    return EditorScaffold(
      title: widget.title,
      confirmLabel: AppLocalizations.of(context).commonApply,
      onConfirm: () => Navigator.pop(context, true),
      trailing: [
        EditorCompareButton(
          active: _showBefore,
          onChanged: (v) => setState(() => _showBefore = v),
        ),
      ],
      stage: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                12,
                8,
                12,
                4 + EditorScaffold.pillRowHeight,
              ),
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 6,
                child: Center(
                  child: Image(
                    image: _showBefore ? _before : _after,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      sheet: const [],
    );
  }
}

/// Shows [EditReviewScreen]; true only when the person applies the result.
Future<bool> showEditReview(
  BuildContext context, {
  required String title,
  required String beforePath,
  required String afterPath,
}) async {
  final applied = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => EditReviewScreen(
        title: title,
        beforePath: beforePath,
        afterPath: afterPath,
      ),
    ),
  );
  return applied == true;
}

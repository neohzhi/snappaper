import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:snappaper/app/theme/app_theme.dart';
import 'package:snappaper/features/scan/application/captured_shots.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// The pages taken so far: crop or delete (with Undo). Follows [shots], so a
/// page that finishes processing updates while the sheet is open.
class ShotReviewSheet extends StatefulWidget {
  const ShotReviewSheet({super.key, required this.shots, required this.onCrop});

  final CapturedShots shots;
  final ValueChanged<Shot> onCrop;

  @override
  State<ShotReviewSheet> createState() => _ShotReviewSheetState();
}

class _ShotReviewSheetState extends State<ShotReviewSheet> {
  (Shot, int)? _lastDeleted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shots = widget.shots;
    return ListenableBuilder(
      listenable: shots,
      builder: (context, _) {
        final maxH = MediaQuery.of(context).size.height * 0.72;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: 280,
              maxHeight: maxH < 320 ? 320 : maxH,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_lastDeleted != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
                    child: Material(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Semantics(
                                liveRegion: true,
                                child: Text(l10n.shotReviewPageRemoved),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                final (shot, index) = _lastDeleted!;
                                setState(() => _lastDeleted = null);
                                shots.restore(shot, index);
                              },
                              child: Text(l10n.commonUndo),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: shots.isEmpty
                      ? Center(child: Text(l10n.shotReviewEmpty))
                      : ListView.separated(
                          padding: const EdgeInsetsDirectional.all(16),
                          scrollDirection: Axis.horizontal,
                          itemCount: shots.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 12),
                          itemBuilder: (ctx, i) {
                            final s = shots.items[i];
                            final path = s.preview;
                            return SizedBox(
                              width: 196,
                              child: Column(
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(
                                        AppTheme.radiusSm,
                                      ),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          Image.file(
                                            File(path),
                                            fit: BoxFit.contain,
                                            cacheWidth: 600,
                                          ),
                                          if (s.processing)
                                            const Center(
                                              child:
                                                  CircularProgressIndicator(),
                                            ),
                                          if (!s.processing && !s.detected)
                                            PositionedDirectional(
                                              start: 6,
                                              end: 6,
                                              top: 6,
                                              child: Align(
                                                alignment: AlignmentDirectional
                                                    .topStart,
                                                child: Chip(
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                  label: Text(
                                                    l10n.shotReviewNotCropped,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  avatar: const Icon(
                                                    Icons.crop,
                                                    size: 16,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(l10n.commonPageNumber(i + 1)),
                                  Wrap(
                                    alignment: WrapAlignment.center,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      TextButton.icon(
                                        onPressed: s.processing
                                            ? null
                                            : () => widget.onCrop(s),
                                        icon: const Icon(Icons.crop),
                                        label: Text(l10n.commonCrop),
                                      ),
                                      IconButton(
                                        tooltip: l10n.shotReviewDeletePage(
                                          i + 1,
                                        ),
                                        onPressed: () {
                                          final index = shots.remove(s);
                                          setState(
                                            () => _lastDeleted = (s, index),
                                          );
                                        },
                                        icon: const Icon(Icons.delete_outline),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

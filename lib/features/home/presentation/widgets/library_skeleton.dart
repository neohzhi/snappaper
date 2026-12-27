import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/widgets/skeleton.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// The document list while it loads for the first time: the same cards, empty,
/// in the same layout (list or grid), so the real ones replace them in place.
class LibrarySkeleton extends StatelessWidget {
  const LibrarySkeleton({super.key, required this.grid});

  final bool grid;

  static const int _count = 6;

  @override
  Widget build(BuildContext context) {
    return SkeletonGroup(
      semanticsLabel: AppLocalizations.of(context).homeLoadingDocs,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
        child: grid ? const _Grid() : const _List(),
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < LibrarySkeleton._count; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          const _ListCard(),
        ],
      ],
    );
  }
}

/// Same box as the real list card: 10 px padding around a 62 x 82 thumbnail.
class _ListCard extends StatelessWidget {
  const _ListCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(10),
        child: Row(
          children: [
            SkeletonBox(width: 62, height: 82, radius: 12),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(height: 16, widthFactor: 0.62),
                  SizedBox(height: 10),
                  SkeletonBox(height: 12, widthFactor: 0.4),
                  SizedBox(height: 14),
                  Row(
                    children: [
                      SkeletonBox(width: 62, height: 22, radius: 11),
                      SizedBox(width: 6),
                      SkeletonBox(width: 40, height: 22, radius: 11),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid();

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      // The same grid as the real one.
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.74,
      ),
      itemCount: LibrarySkeleton._count,
      itemBuilder: (_, _) => const Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: SkeletonBox(radius: 0)),
            Padding(
              padding: EdgeInsets.all(10),
              child: SkeletonBox(height: 14, widthFactor: 0.7),
            ),
          ],
        ),
      ),
    );
  }
}

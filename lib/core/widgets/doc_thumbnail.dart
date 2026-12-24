import 'dart:io';

import 'package:material_ui/material_ui.dart';

/// Page thumbnail with a graceful placeholder when the file is missing.
class DocThumbnail extends StatelessWidget {
  const DocThumbnail({
    super.key,
    required this.path,
    this.cacheWidth = 400,
    this.fit = BoxFit.cover,
  });

  final String? path;
  final int cacheWidth;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.description_outlined,
          size: 32,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
    final p = path;
    if (p == null) return placeholder;
    // A quiet block while the picture is decoded, then the picture fades in;
    // a picture that is already in memory shows at once.
    return DecoratedBox(
      decoration: BoxDecoration(color: scheme.surfaceContainerHighest),
      child: Image.file(
        File(p),
        fit: fit,
        cacheWidth: cacheWidth,
        gaplessPlayback: true,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded) return child;
          return AnimatedOpacity(
            opacity: frame == null ? 0 : 1,
            duration: const Duration(milliseconds: 180),
            child: child,
          );
        },
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }
}

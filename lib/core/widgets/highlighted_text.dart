import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/utils/text_search.dart';

/// [text] with the given [ranges] emphasised (bold, primary colour, soft
/// background). Use it with `searchHighlightRanges` so a result always shows
/// why it matched. With no ranges it is a plain [Text].
class HighlightedText extends StatelessWidget {
  const HighlightedText(
    this.text, {
    super.key,
    this.ranges = const [],
    this.style,
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
  });

  final String text;
  final List<TextMatchRange> ranges;
  final TextStyle? style;
  final int maxLines;
  final TextOverflow overflow;

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    if (ranges.isEmpty) {
      return Text(text, maxLines: maxLines, overflow: overflow, style: base);
    }
    final scheme = Theme.of(context).colorScheme;
    final hit = base.copyWith(
      color: scheme.primary,
      fontWeight: FontWeight.w800,
      backgroundColor: scheme.primaryContainer.withValues(alpha: 0.6),
    );

    final spans = <TextSpan>[];
    var at = 0;
    for (final r in ranges) {
      final start = r.start.clamp(at, text.length);
      final end = r.end.clamp(start, text.length);
      if (start > at) spans.add(TextSpan(text: text.substring(at, start)));
      if (end > start) {
        spans.add(TextSpan(text: text.substring(start, end), style: hit));
      }
      at = end;
    }
    if (at < text.length) spans.add(TextSpan(text: text.substring(at)));

    return Text.rich(
      TextSpan(style: base, children: spans),
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}

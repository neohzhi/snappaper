import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/core/widgets/unlock_tap_counter.dart';

/// Hidden developer gesture: tap [label] seven times (each tap within two
/// seconds of the previous one).
///
/// A plain [GestureDetector] around a [Text]: no ripple, no highlight, no
/// animation, and hidden from screen readers, so nothing on the screen shows
/// that it is a control. From the 4th tap a short snack bar counts the taps
/// left.
class VersionTapUnlock extends StatefulWidget {
  const VersionTapUnlock({
    super.key,
    required this.label,
    required this.onUnlock,
    this.style,
  });

  final String label;
  final TextStyle? style;
  final VoidCallback onUnlock;

  @override
  State<VersionTapUnlock> createState() => _VersionTapUnlockState();
}

class _VersionTapUnlockState extends State<VersionTapUnlock> {
  final UnlockTapCounter _counter = UnlockTapCounter();

  void _handleTap() {
    final remaining = _counter.tap();
    if (remaining == 0) {
      widget.onUnlock();
      return;
    }
    if (_counter.shouldHint(remaining)) {
      AppSnack.show(
        context,
        remaining == 1
            ? 'One more tap to toggle developer options.'
            : '$remaining more taps to toggle developer options.',
        duration: const Duration(milliseconds: 700),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // Hidden gesture, not an action to expose to screen reader users.
      excludeFromSemantics: true,
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      child: Text(widget.label, style: widget.style),
    );
  }
}

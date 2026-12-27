import 'package:material_ui/material_ui.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// The rounded "search" field used on the library and on the document
/// pickers, so they look and behave the same: a search icon that takes the
/// accent colour while typing, a clear button once there is text, and the
/// keyboard closing when anything else is tapped.
class LibrarySearchField extends StatelessWidget {
  const LibrarySearchField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    this.hintText,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final String? hintText;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(28),
      borderSide: BorderSide(color: color, width: width),
    );

    // Rebuilds on typing and on focus changes only (not the screen).
    return ListenableBuilder(
      listenable: Listenable.merge([controller, focusNode]),
      builder: (context, _) {
        final focused = focusNode.hasFocus;
        final hasText = controller.text.isNotEmpty;
        return TextField(
          controller: controller,
          focusNode: focusNode,
          onChanged: onChanged,
          textInputAction: TextInputAction.search,
          // Titles are names and codes, so no auto-correct or auto-capitalise
          // getting in the way of what was typed.
          autocorrect: false,
          enableSuggestions: false,
          textCapitalization: TextCapitalization.none,
          onSubmitted: onSubmitted,
          // Tapping anything else (a card, a chip, a button, empty space) lets
          // the field go and hides the keyboard. Because focus is already
          // gone, it is not given back when a page or dialog opened by that
          // tap closes again.
          onTapOutside: (_) => focusNode.unfocus(),
          style: text.bodyLarge,
          decoration: InputDecoration(
            hintText: hintText ?? l10n.commonSearchHint,
            prefixIcon: Icon(
              Icons.search_rounded,
              color: focused ? scheme.primary : scheme.onSurfaceVariant,
            ),
            suffixIcon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 150),
              transitionBuilder: (child, anim) =>
                  FadeTransition(opacity: anim, child: child),
              child: hasText
                  ? IconButton(
                      key: const ValueKey('clear'),
                      icon: const Icon(Icons.close_rounded),
                      tooltip: l10n.commonClearSearch,
                      onPressed: onClear,
                    )
                  : const SizedBox.shrink(key: ValueKey('empty')),
            ),
            filled: true,
            fillColor: focused
                ? scheme.surfaceContainerHighest
                : scheme.surfaceContainerHigh,
            contentPadding: const EdgeInsets.symmetric(vertical: 0),
            border: border(Colors.transparent, 0),
            enabledBorder: border(Colors.transparent, 0),
            focusedBorder: border(scheme.primary, 1.5),
          ),
        );
      },
    );
  }
}

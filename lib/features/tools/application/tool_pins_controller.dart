import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/features/tools/domain/app_tool.dart';

/// Which tools sit on the library's shortcut row (More tools is always added
/// after them), in order. Remembered between launches.
final toolPinsProvider = NotifierProvider<ToolPinsController, List<ToolId>>(
  ToolPinsController.new,
);

class ToolPinsController extends Notifier<List<ToolId>> {
  static const _key = 'tool_pins_v1';

  @override
  List<ToolId> build() =>
      sanitize(ref.watch(sharedPreferencesProvider).getStringList(_key));

  /// Turns saved names into a valid list: unknown tools (removed or renamed
  /// in a newer version) and repeats are dropped and the row never exceeds
  /// [AppTools.maxPinned]. Nothing saved yet gives the default row; a saved
  /// empty list stays empty (the person removed them all).
  static List<ToolId> sanitize(List<String>? names) {
    if (names == null) return AppTools.defaultPinned;
    final byName = ToolId.values.asNameMap();
    final out = <ToolId>[];
    for (final name in names) {
      final id = byName[name];
      if (id == null || out.contains(id)) continue;
      out.add(id);
      if (out.length == AppTools.maxPinned) break;
    }
    return List.unmodifiable(out);
  }

  bool get isFull => state.length >= AppTools.maxPinned;
  bool get isDefault => listEquals(state, AppTools.defaultPinned);

  /// False when the tool is already there or the row is full.
  bool add(ToolId id) {
    if (state.contains(id) || isFull) return false;
    _set([...state, id]);
    return true;
  }

  void remove(ToolId id) {
    if (!state.contains(id)) return;
    _set([
      for (final s in state)
        if (s != id) s,
    ]);
  }

  /// Moves the shortcut at [oldIndex] so it ends up at [newIndex]. Follows
  /// `ReorderableListView.onReorderItem`: [newIndex] is already the final
  /// position (the removed item has been accounted for).
  void reorder(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= state.length) return;
    newIndex = newIndex.clamp(0, state.length - 1).toInt();
    if (newIndex == oldIndex) return;
    final next = [...state];
    next.insert(newIndex, next.removeAt(oldIndex));
    _set(next);
  }

  void reset() => _set(AppTools.defaultPinned);

  void _set(List<ToolId> value) {
    state = List.unmodifiable(value);
    ref.read(sharedPreferencesProvider).setStringList(_key, [
      for (final id in value) id.name,
    ]);
  }
}

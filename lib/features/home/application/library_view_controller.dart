import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/features/home/domain/library_sort.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How the library is shown. Grid/list and sort order survive restarts; the
/// search text and the favourites filter deliberately do not.
@immutable
class LibraryViewState {
  const LibraryViewState({
    this.grid = true,
    this.sort = LibrarySort.newest,
    this.favoritesOnly = false,
    this.query = '',
  });

  final bool grid;
  final LibrarySort sort;
  final bool favoritesOnly;
  final String query;

  LibraryViewState copyWith({
    bool? grid,
    LibrarySort? sort,
    bool? favoritesOnly,
    String? query,
  }) => LibraryViewState(
    grid: grid ?? this.grid,
    sort: sort ?? this.sort,
    favoritesOnly: favoritesOnly ?? this.favoritesOnly,
    query: query ?? this.query,
  );

  @override
  bool operator ==(Object other) =>
      other is LibraryViewState &&
      other.grid == grid &&
      other.sort == sort &&
      other.favoritesOnly == favoritesOnly &&
      other.query == query;

  @override
  int get hashCode => Object.hash(grid, sort, favoritesOnly, query);
}

final libraryViewProvider =
    NotifierProvider<LibraryViewController, LibraryViewState>(
      LibraryViewController.new,
    );

class LibraryViewController extends Notifier<LibraryViewState> {
  static const _gridKey = 'grid';
  static const _sortKey = 'sort';

  @override
  LibraryViewState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final sortIndex = (prefs.getInt(_sortKey) ?? 0).clamp(
      0,
      LibrarySort.values.length - 1,
    );
    return LibraryViewState(
      grid: prefs.getBool(_gridKey) ?? true,
      sort: LibrarySort.values[sortIndex],
    );
  }

  void toggleGrid() {
    state = state.copyWith(grid: !state.grid);
    _persist();
  }

  void setSort(LibrarySort sort) {
    state = state.copyWith(sort: sort);
    _persist();
  }

  void setFavoritesOnly(bool value) =>
      state = state.copyWith(favoritesOnly: value);

  void setQuery(String query) => state = state.copyWith(query: query);

  void _persist() {
    final prefs = ref.read(sharedPreferencesProvider);
    prefs.setBool(_gridKey, state.grid);
    prefs.setInt(_sortKey, state.sort.index);
  }
}

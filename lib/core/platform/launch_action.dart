import 'dart:async';

import 'package:flutter/services.dart';

/// What a home screen widget or launcher shortcut asked the app to do.
///
/// Names match the Android side (WidgetActions.dartName): the lower-case suffix
/// of the intent action, e.g. `IMPORT_FILE` -> `import_file`.
enum LaunchActionKind {
  scan,
  importFile,
  gallery,
  idCard,
  search,
  favorites,
  openDocument,
  library,
}

class LaunchAction {
  const LaunchAction(this.kind, {this.documentId});

  final LaunchActionKind kind;

  /// Only set for [LaunchActionKind.openDocument].
  final String? documentId;

  static const Map<String, LaunchActionKind> _byName = {
    'scan': LaunchActionKind.scan,
    'import_file': LaunchActionKind.importFile,
    'gallery': LaunchActionKind.gallery,
    'id_card': LaunchActionKind.idCard,
    'search': LaunchActionKind.search,
    'favorites': LaunchActionKind.favorites,
    'open_document': LaunchActionKind.openDocument,
    'library': LaunchActionKind.library,
  };

  /// Reads the map the platform sends. Anything unknown or malformed is
  /// ignored (null) rather than guessed at.
  static LaunchAction? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final name = raw['action'];
    if (name is! String) return null;
    final kind = _byName[name];
    if (kind == null) return null;
    if (kind == LaunchActionKind.openDocument) {
      final id = raw['docId'];
      if (id is! String || id.isEmpty) return null;
      return LaunchAction(kind, documentId: id);
    }
    return LaunchAction(kind);
  }

  @override
  String toString() => 'LaunchAction($kind${documentId == null ? '' : ', $documentId'})';
}

/// Receives widget / shortcut taps from Android.
///
/// A tap that started the app is held by the platform until [attach] is called
/// (so it is never lost on a cold start); later taps arrive on [actions].
/// On platforms without the channel (iOS, tests) everything is a quiet no-op.
class LaunchActionService {
  LaunchActionService({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'snappaper/widgets';

  final MethodChannel _channel;
  final StreamController<LaunchAction> _controller =
      StreamController<LaunchAction>.broadcast();

  Stream<LaunchAction> get actions => _controller.stream;

  /// Start listening and return the action that launched the app, if any.
  /// Subscribe to [actions] first so nothing arriving meanwhile is missed.
  Future<LaunchAction?> attach() async {
    _channel.setMethodCallHandler(_onCall);
    try {
      return LaunchAction.tryParse(await _channel.invokeMethod<Object?>('attach'));
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<Object?> _onCall(MethodCall call) async {
    if (call.method == 'launchAction') {
      final action = LaunchAction.tryParse(call.arguments);
      if (action != null && !_controller.isClosed) _controller.add(action);
    }
    return null;
  }

  void dispose() {
    _channel.setMethodCallHandler(null);
    _controller.close();
  }
}

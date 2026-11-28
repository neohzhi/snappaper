import 'package:snappaper/core/imaging/processing/page_adjust.dart';

const Object _unset = Object();

/// What has been done to one finished page on top of its filter, so the
/// Enhance screen can reopen with the same sliders and the app knows when a
/// crop or filter change would throw that work away.
class PageEdit {
  const PageEdit({this.adjust, this.signatures = 0, this.retouched = false});

  /// Settings from the Enhance screen (null = plain filter).
  final PageAdjust? adjust;

  /// How many signatures are burned into the page.
  final int signatures;

  /// The page was erased / cleaned of fingers by hand. Re-rendering the page
  /// from its original would bring the removed content back.
  final bool retouched;

  bool get isSigned => signatures > 0;

  /// True when rebuilding the page from its original would discard work.
  bool get losesOnRebuild => isSigned || retouched;

  PageEdit copyWith({
    Object? adjust = _unset,
    int? signatures,
    bool? retouched,
  }) => PageEdit(
    adjust: identical(adjust, _unset) ? this.adjust : adjust as PageAdjust?,
    signatures: signatures ?? this.signatures,
    retouched: retouched ?? this.retouched,
  );

  Map<String, dynamic> toJson() => {
    if (adjust != null) 'adjust': adjust!.toJson(),
    if (signatures > 0) 'signatures': signatures,
    if (retouched) 'retouched': true,
  };

  static PageEdit? fromJson(Object? json) {
    if (json is! Map) return null;
    final s = json['signatures'];
    return PageEdit(
      adjust: PageAdjust.fromJson(json['adjust']),
      signatures: s is int && s > 0 ? s : 0,
      retouched: json['retouched'] == true,
    );
  }
}

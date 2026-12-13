import 'scale_connection.dart';

/// The BOOKOO protocol has no stable flag, so stability is inferred: a reading
/// is stable once the weight stayed within [tolerance] grams for [window].
final class StableWeightDetector {
  final double tolerance;
  final Duration window;

  double? _anchor;
  DateTime? _anchorAt;

  StableWeightDetector({
    this.tolerance = 0.3,
    this.window = const Duration(seconds: 1),
  });

  ScaleReading add(double grams, DateTime at) {
    final anchor = _anchor;
    if (anchor == null || (grams - anchor).abs() > tolerance) {
      _anchor = grams;
      _anchorAt = at;
    }
    final stable = at.difference(_anchorAt!) >= window;
    return ScaleReading(grams: grams, isStable: stable);
  }

  void reset() {
    _anchor = null;
    _anchorAt = null;
  }
}

import 'dart:async';

import 'package:cat_calories/common/locator.dart';
import 'package:cat_calories_core/features/scale/domain/scale_connection.dart';
import 'package:flutter/foundation.dart';

/// What OK should do with the Weight field: save it as typed, save [grams]
/// from the scale, or not save when the scale did not settle. [fromScale]
/// tells whether the scale should be tared after the save.
final class ScaleSaveWeight {
  final bool settled;
  final double? grams;
  final bool fromScale;

  const ScaleSaveWeight.typed()
      : settled = true,
        grams = null,
        fromScale = false;
  const ScaleSaveWeight.scale({this.grams})
      : settled = true,
        fromScale = true;
  const ScaleSaveWeight.notSettled()
      : settled = false,
        grams = null,
        fromScale = false;
}

/// The scale rules shared by every sheet with a Weight field: the field takes
/// the absolute reading, keeps it when the reading returns to zero, stops
/// following on the first keypad press, and saves only a settled weight.
class ScaleWeightController extends ChangeNotifier {
  static const double _zeroBand = 0.1;
  static const String notSettledMessage = 'Weight has not settled';
  static const String notTaredMessage = 'Scale not tared';

  final ScaleConnectionInterface? _connection;
  final ValueChanged<double> _onWeight;
  final Duration settleTimeout;

  StreamSubscription<ScaleReading>? _readingsSub;
  StreamSubscription<ScaleStatus>? _statusSub;

  bool _following = true;
  bool _fieldFromScale = false;
  ScaleReading? _reading;
  String? _notice;
  bool _taring = false;

  /// [onWeight] receives each new weight for the field while following.
  ScaleWeightController({
    required ValueChanged<double> onWeight,
    ScaleConnectionInterface? connection,
    bool useLocator = true,
    this.settleTimeout = const Duration(seconds: 3),
  })  : _onWeight = onWeight,
        _connection = connection ??
            (useLocator && locator.isRegistered<ScaleConnectionInterface>()
                ? locator.get<ScaleConnectionInterface>()
                : null);

  /// Call once the sheet's fields exist: a reading already on the scale fills
  /// the field straight away, unless [takeCurrentReading] is false — an edit
  /// sheet must not overwrite the stored weight with whatever is on the scale.
  void attach({bool takeCurrentReading = true}) {
    final connection = _connection;
    if (connection == null) {
      return;
    }
    _statusSub = connection.statusChanges.listen((_) => notifyListeners());
    _readingsSub = connection.readings.listen(_onReading);
    final last = connection.lastReading;
    if (last != null) {
      if (takeCurrentReading) {
        _onReading(last);
      } else {
        _reading = last;
      }
    }
  }

  bool get isVisible {
    final connection = _connection;
    return connection != null && connection.status != ScaleStatus.notPaired;
  }

  ScaleStatus get status => _connection?.status ?? ScaleStatus.notPaired;
  bool get isConnected => status == ScaleStatus.connected;
  ScaleReading? get reading => isConnected ? _reading : null;
  bool get isFollowing => _following;
  bool get isTaring => _taring;
  String? get notice => _notice;

  /// Whether the Weight field currently holds a value that came from the scale.
  bool get fieldFromScale => _following && _fieldFromScale;

  void stopFollowing() {
    if (!_following) {
      return;
    }
    _following = false;
    notifyListeners();
  }

  static double toFieldWeight(double grams) => (grams.abs() * 10).round() / 10;

  void _onReading(ScaleReading reading) {
    _reading = reading;
    if (_following && reading.grams.abs() > _zeroBand) {
      _fieldFromScale = true;
      _notice = null;
      _onWeight(toFieldWeight(reading.grams));
    }
    notifyListeners();
  }

  Future<TareOutcome> tare() async {
    final connection = _connection;
    if (connection == null || _taring) {
      return TareOutcome.notConnected;
    }
    _taring = true;
    notifyListeners();
    try {
      return await connection.tare();
    } finally {
      _taring = false;
      if (hasListeners) {
        notifyListeners();
      }
    }
  }

  /// Resolves the weight OK should save, waiting up to [settleTimeout] for the
  /// reading to settle when the field follows the scale.
  Future<ScaleSaveWeight> weightForSave() async {
    final connection = _connection;
    if (!fieldFromScale || connection == null || !isConnected) {
      return const ScaleSaveWeight.typed();
    }
    final stable =
        await waitForStableReading(connection, timeout: settleTimeout);
    if (stable == null) {
      _notice = notSettledMessage;
      if (hasListeners) {
        notifyListeners();
      }
      return const ScaleSaveWeight.notSettled();
    }
    // Food lifted off after weighing leaves the scale at zero; the field still
    // holds the weighed value, and that is what the user means to save.
    if (stable.grams.abs() <= _zeroBand) {
      return const ScaleSaveWeight.scale();
    }
    final grams = toFieldWeight(stable.grams);
    _onWeight(grams);
    return ScaleSaveWeight.scale(grams: grams);
  }

  /// Tares after a save whose weight came from the scale. Returns false when
  /// the tare could not run, so the caller can say "Scale not tared".
  Future<bool> tareAfterSave() async {
    final connection = _connection;
    if (connection == null) {
      return true;
    }
    final outcome = await connection.tare(requireStable: true);
    return outcome == TareOutcome.done;
  }

  @override
  void dispose() {
    _readingsSub?.cancel();
    _statusSub?.cancel();
    super.dispose();
  }
}

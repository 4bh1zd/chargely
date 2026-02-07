class BatteryEstimator {
  int? _lastLevel;
  int? _lastTimestamp;

  int? estimatedCapacityMah;

  final List<int> _rateSamples = [];
  static const int _windowSize = 5;

  static const int defaultCapacityMah = 4500;

  int get capacityMah =>
      estimatedCapacityMah ?? defaultCapacityMah;

  /// Try estimating capacity from charge counter
  void tryEstimateCapacity({
    required int chargeCounterMicroAh,
    required int level,
  }) {
    if (estimatedCapacityMah != null) return;
    if (chargeCounterMicroAh <= 0 || level < 95) return;

    final remainingMah = chargeCounterMicroAh / 1000;
    estimatedCapacityMah =
        (remainingMah * 100 / level).round();
  }

  /// Estimate charging / discharging rate (mA)
  int? addSample({
    required int level,
    required int timestamp,
  }) {
    if (_lastLevel == null || _lastTimestamp == null) {
      _lastLevel = level;
      _lastTimestamp = timestamp;
      return null;
    }

    final levelDelta = level - _lastLevel!;
    final timeDeltaMs = timestamp - _lastTimestamp!;

    _lastLevel = level;
    _lastTimestamp = timestamp;

    // Ignore noise (<30s)
    if (timeDeltaMs < 30000) return null;

    final hours = timeDeltaMs / 3600000.0;
    final mahDelta = levelDelta * (capacityMah / 100.0);
    final rate = mahDelta / hours;

    _rateSamples.add(rate.round());
    if (_rateSamples.length > _windowSize) {
      _rateSamples.removeAt(0);
    }

    return _rateSamples.reduce((a, b) => a + b) ~/
        _rateSamples.length;
  }

  void reset() {
    _lastLevel = null;
    _lastTimestamp = null;
    _rateSamples.clear();
  }
}

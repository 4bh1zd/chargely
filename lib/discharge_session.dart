class DischargeSession {
  int? _lastLevel;
  String? _lastStatus;

  int screenOnDrain = 0;
  int screenOffDrain = 0;
  int totalDrain = 0;

  bool completed = false;

  void addSample({
    required int level,
    required String status,
    required bool screenOn,
  }) {
    if (_lastLevel == null) {
      _lastLevel = level;
      _lastStatus = status;
      return;
    }

    // Track only while discharging
    if (_lastStatus == "Discharging" && status == "Discharging") {
      final delta = _lastLevel! - level;
      if (delta > 0) {
        totalDrain += delta;
        if (screenOn) {
          screenOnDrain += delta;
        } else {
          screenOffDrain += delta;
        }
      }
    }

    // Session ends when charging starts
    if (_lastStatus == "Discharging" && status == "Charging") {
      completed = true;
    }

    _lastLevel = level;
    _lastStatus = status;
  }

  int get screenOnPercent =>
      totalDrain == 0 ? 0 : (screenOnDrain * 100 / totalDrain).round();

  int get screenOffPercent =>
      totalDrain == 0 ? 0 : (screenOffDrain * 100 / totalDrain).round();

  void reset() {
    _lastLevel = null;
    _lastStatus = null;
    screenOnDrain = 0;
    screenOffDrain = 0;
    totalDrain = 0;
    completed = false;
  }
}
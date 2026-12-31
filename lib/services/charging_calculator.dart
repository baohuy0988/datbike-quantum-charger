import '../models/app_settings.dart';

class ChargingEstimate {
  final int currentPercent;
  final int targetPercent;
  final int percentToCharge;
  final double minutesPerPercent;
  final double chargeMinutes;
  final double trickleMinutes;
  final double totalMinutes;
  final DateTime startTime;
  final DateTime estimatedTargetTime;
  final DateTime estimatedFullCompleteTime;
  final double estimatedEnergyKwh;
  final double estimatedCostVnd;
  final double currentRangeKm;
  final double targetRangeKm;

  const ChargingEstimate({
    required this.currentPercent,
    required this.targetPercent,
    required this.percentToCharge,
    required this.minutesPerPercent,
    required this.chargeMinutes,
    required this.trickleMinutes,
    required this.totalMinutes,
    required this.startTime,
    required this.estimatedTargetTime,
    required this.estimatedFullCompleteTime,
    required this.estimatedEnergyKwh,
    required this.estimatedCostVnd,
    required this.currentRangeKm,
    required this.targetRangeKm,
  });
}

class ChargingCalculator {
  /// Tính tốc độ sạc hiệu dụng (phút / 1%) dựa trên chế độ người dùng chọn.
  static double effectiveMinutesPerPercent(AppSettings settings) {
    switch (settings.speedMode) {
      case SpeedCalculationMode.onePercent:
        return settings.minutesPer1Percent.clamp(0.1, 60.0);
      case SpeedCalculationMode.tenPercent:
        return (settings.minutesPer10Percent / 10.0).clamp(0.1, 60.0);
      case SpeedCalculationMode.average:
        final fromOne = settings.minutesPer1Percent;
        final fromTen = settings.minutesPer10Percent / 10.0;
        return ((fromOne + fromTen) / 2.0).clamp(0.1, 60.0);
    }
  }

  /// Tính toàn bộ thông số sạc dự kiến.
  static ChargingEstimate calculate({
    required AppSettings settings,
    required int currentPercent,
    required int targetPercent,
    required bool includeTrickle,
    DateTime? now,
  }) {
    final start = now ?? DateTime.now();
    final clampedCurrent = currentPercent.clamp(0, 100);
    final clampedTarget = targetPercent.clamp(clampedCurrent, 100);
    final delta = (clampedTarget - clampedCurrent).clamp(0, 100);

    final minPerPct = effectiveMinutesPerPercent(settings);
    final chargeMin = delta * minPerPct;
    final trickleMin =
        (includeTrickle && clampedTarget == 100 && settings.trickleChargeHours > 0)
            ? settings.trickleChargeHours * 60.0
            : 0.0;
    final totalMin = chargeMin + trickleMin;

    final targetTime =
        start.add(Duration(seconds: (chargeMin * 60).round()));
    final fullTime =
        start.add(Duration(seconds: (totalMin * 60).round()));

    final energyKwh = (delta / 100.0) *
        settings.batteryCapacityKwh *
        settings.energyCalibrationFactor;
    final costVnd = energyKwh * settings.electricityPriceVnd;

    final currentRange = (clampedCurrent / 100.0) * settings.rangeAt100Km;
    final targetRange = (clampedTarget / 100.0) * settings.rangeAt100Km;

    return ChargingEstimate(
      currentPercent: clampedCurrent,
      targetPercent: clampedTarget,
      percentToCharge: delta,
      minutesPerPercent: minPerPct,
      chargeMinutes: chargeMin,
      trickleMinutes: trickleMin,
      totalMinutes: totalMin,
      startTime: start,
      estimatedTargetTime: targetTime,
      estimatedFullCompleteTime: fullTime,
      estimatedEnergyKwh: energyKwh,
      estimatedCostVnd: costVnd,
      currentRangeKm: currentRange,
      targetRangeKm: targetRange,
    );
  }

  /// Quy đổi từ số đo thực tế (% đầu -> % cuối trong X phút) ra phút/1% và phút/10%.
  static ({double per1Pct, double per10Pct}) calibrateSpeed({
    required int startPercent,
    required int endPercent,
    required double elapsedMinutes,
  }) {
    final delta = (endPercent - startPercent).clamp(1, 100);
    final per1 = elapsedMinutes / delta;
    return (per1Pct: per1, per10Pct: per1 * 10.0);
  }

  /// Tính hệ số hiệu chỉnh năng lượng từ số kWh đo thực tế ở công tơ điện.
  static double calibrateEnergyFactor({
    required double measuredMeterKwh,
    required int chargedPercent,
    required double batteryCapacityKwh,
  }) {
    if (chargedPercent <= 0 || batteryCapacityKwh <= 0) return 1.12;
    final theoreticalKwh = (chargedPercent / 100.0) * batteryCapacityKwh;
    if (theoreticalKwh <= 0) return 1.12;
    return (measuredMeterKwh / theoreticalKwh).clamp(0.5, 2.5);
  }

  /// Định dạng thời lượng phút thành chuỗi dễ đọc (vd: "2 giờ 15 phút").
  static String formatDurationMinutes(double totalMinutes) {
    final rounded = totalMinutes.round();
    if (rounded <= 0) return '0 phút';
    final hours = rounded ~/ 60;
    final mins = rounded % 60;
    if (hours == 0) return '$mins phút';
    if (mins == 0) return '$hours giờ';
    return '$hours giờ $mins phút';
  }

  /// Định dạng thời lượng giây thành HH:MM:SS.
  static String formatCountdown(int totalSeconds) {
    final clamped = totalSeconds < 0 ? 0 : totalSeconds;
    final h = clamped ~/ 3600;
    final m = (clamped % 3600) ~/ 60;
    final s = clamped % 60;
    return '${h.toString().padLeft(2, '0')}:'
        '${m.toString().padLeft(2, '0')}:'
        '${s.toString().padLeft(2, '0')}';
  }
}

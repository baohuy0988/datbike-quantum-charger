import 'package:flutter/material.dart';
import '../models/app_settings.dart';
import '../models/charging_session.dart';
import '../services/charging_calculator.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';

class AppController extends ChangeNotifier {
  final StorageService _storage = StorageService();

  AppSettings settings = const AppSettings();
  ActiveChargingSession? activeSession;
  List<ChargingRecord> history = [];
  bool isLoading = true;

  Future<void> init() async {
    settings = await _storage.loadSettings();
    activeSession = await _storage.loadActiveSession();
    history = await _storage.loadHistory();
    isLoading = false;
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings newSettings) async {
    settings = newSettings;
    await _storage.saveSettings(settings);
    notifyListeners();
  }

  Future<void> startCharging({
    required int currentPercent,
    required int targetPercent,
    required bool includeTrickle,
  }) async {
    await NotificationService.instance.requestPermissions();

    final estimate = ChargingCalculator.calculate(
      settings: settings,
      currentPercent: currentPercent,
      targetPercent: targetPercent,
      includeTrickle: includeTrickle,
    );

    final session = ActiveChargingSession(
      startTime: estimate.startTime,
      startPercent: estimate.currentPercent,
      targetPercent: estimate.targetPercent,
      chargeDurationSeconds: (estimate.chargeMinutes * 60).round(),
      trickleDurationSeconds: (estimate.trickleMinutes * 60).round(),
      estimatedKwh: estimate.estimatedEnergyKwh,
      includeTrickle: estimate.trickleMinutes > 0,
    );

    activeSession = session;
    await _storage.saveActiveSession(session);
    await NotificationService.instance.scheduleForSession(
      session: session,
      settings: settings,
    );
    notifyListeners();
  }

  Future<void> completeActiveSession({
    required int actualEndPercent,
    required bool completedTrickle,
  }) async {
    final session = activeSession;
    if (session == null) return;

    final now = DateTime.now();
    final elapsedMinutes =
        now.difference(session.startTime).inMinutes.clamp(1, 10000);
    final deltaPct = (actualEndPercent - session.startPercent).clamp(0, 100);
    final energyKwh = (deltaPct / 100.0) *
        settings.batteryCapacityKwh *
        settings.energyCalibrationFactor;
    final costVnd = energyKwh * settings.electricityPriceVnd;

    final record = ChargingRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      startTime: session.startTime,
      endTime: now,
      startPercent: session.startPercent,
      endPercent: actualEndPercent,
      durationMinutes: elapsedMinutes,
      trickleHours: completedTrickle && session.includeTrickle
          ? settings.trickleChargeHours
          : 0.0,
      energyKwh: energyKwh,
      costVnd: costVnd,
    );

    history = [record, ...history];
    activeSession = null;

    await _storage.saveHistory(history);
    await _storage.saveActiveSession(null);
    await NotificationService.instance.cancelAll();
    notifyListeners();
  }

  Future<void> cancelActiveSession() async {
    activeSession = null;
    await _storage.saveActiveSession(null);
    await NotificationService.instance.cancelAll();
    notifyListeners();
  }

  Future<void> addManualRecord({
    required int startPercent,
    required int endPercent,
    required int durationMinutes,
    required double trickleHours,
    DateTime? endTime,
    String? note,
  }) async {
    final end = endTime ?? DateTime.now();
    final start = end.subtract(Duration(minutes: durationMinutes));
    final deltaPct = (endPercent - startPercent).clamp(0, 100);
    final energyKwh = (deltaPct / 100.0) *
        settings.batteryCapacityKwh *
        settings.energyCalibrationFactor;
    final costVnd = energyKwh * settings.electricityPriceVnd;

    final record = ChargingRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      startTime: start,
      endTime: end,
      startPercent: startPercent,
      endPercent: endPercent,
      durationMinutes: durationMinutes,
      trickleHours: trickleHours,
      energyKwh: energyKwh,
      costVnd: costVnd,
      note: note,
    );

    history = [record, ...history]
      ..sort((a, b) => b.startTime.compareTo(a.startTime));
    await _storage.saveHistory(history);
    notifyListeners();
  }

  Future<void> deleteRecord(String id) async {
    history = history.where((r) => r.id != id).toList();
    await _storage.saveHistory(history);
    notifyListeners();
  }

  Future<void> clearHistory() async {
    history = [];
    await _storage.saveHistory(history);
    notifyListeners();
  }

  int get chargesSinceLastTrickle {
    int count = 0;
    for (final r in history) {
      if (r.trickleHours > 0) break;
      count++;
    }
    return count;
  }

  double get totalEnergyKwh =>
      history.fold(0.0, (sum, r) => sum + r.energyKwh);

  double get totalCostVnd => history.fold(0.0, (sum, r) => sum + r.costVnd);
}

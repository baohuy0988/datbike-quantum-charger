import 'package:flutter_test/flutter_test.dart';
import 'package:datbike_quantum_charger/models/app_settings.dart';
import 'package:datbike_quantum_charger/services/charging_calculator.dart';
import 'package:datbike_quantum_charger/services/update_service.dart';

void main() {
  group('ChargingCalculator', () {
    test('calculates estimate using 10% mode and trickle charge', () {
      const settings = AppSettings(
        minutesPer1Percent: 3.0,
        minutesPer10Percent: 25.0, // 2.5 min / 1%
        speedMode: SpeedCalculationMode.tenPercent,
        trickleChargeHours: 1.5,
        batteryCapacityKwh: 7.0,
        energyCalibrationFactor: 1.1,
        electricityPriceVnd: 2500,
      );

      final est = ChargingCalculator.calculate(
        settings: settings,
        currentPercent: 20,
        targetPercent: 100,
        includeTrickle: true,
        now: DateTime(2026, 12, 30, 14, 0),
      );

      expect(est.percentToCharge, 80);
      expect(est.minutesPerPercent, 2.5);
      expect(est.chargeMinutes, 200.0); // 80 * 2.5
      expect(est.trickleMinutes, 90.0); // 1.5 * 60
      expect(est.totalMinutes, 290.0);
      expect(est.estimatedEnergyKwh, closeTo(6.16, 0.001)); // 0.8 * 7.0 * 1.1
      expect(est.estimatedCostVnd, closeTo(15400.0, 1.0));
    });

    test('calibrates speed from real measurement', () {
      final res = ChargingCalculator.calibrateSpeed(
        startPercent: 20,
        endPercent: 40,
        elapsedMinutes: 50,
      );
      expect(res.per1Pct, closeTo(2.5, 0.001));
      expect(res.per10Pct, closeTo(25.0, 0.001));
    });

    test('calibrates energy factor from meter reading', () {
      final factor = ChargingCalculator.calibrateEnergyFactor(
        measuredMeterKwh: 3.85,
        chargedPercent: 50,
        batteryCapacityKwh: 7.0,
      );
      expect(factor, closeTo(1.10, 0.001));
    });

    test('compares semantic versions for GitHub updates', () {
      expect(UpdateService.isNewerVersion('v1.0.1', '1.0.0'), isTrue);
      expect(UpdateService.isNewerVersion('1.1.0', '1.0.9'), isTrue);
      expect(UpdateService.isNewerVersion('v1.0.0', '1.0.0'), isFalse);
      expect(UpdateService.isNewerVersion('0.9.9', '1.0.0'), isFalse);
    });
  });
}

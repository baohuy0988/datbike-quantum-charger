import 'dart:convert';

enum SpeedCalculationMode {
  tenPercent,
  onePercent,
  average,
}

class AppSettings {
  final String vehicleName;
  final String ownerName;
  final double minutesPer1Percent;
  final double minutesPer10Percent;
  final SpeedCalculationMode speedMode;
  final double trickleChargeHours;
  final List<int> preNotifyMinutes;
  final bool notifyAt100BeforeTrickle;
  final bool notifyOnFullComplete;
  final double batteryCapacityKwh;
  final double energyCalibrationFactor;
  final double electricityPriceVnd;
  final double rangeAt100Km;
  final bool darkMode;
  final String githubRepo;

  const AppSettings({
    this.vehicleName = 'DatBike Quantum',
    this.ownerName = 'Huỳnh Tấn Bảo Huy',
    this.minutesPer1Percent = 2.5,
    this.minutesPer10Percent = 25.0,
    this.speedMode = SpeedCalculationMode.tenPercent,
    this.trickleChargeHours = 1.0,
    this.preNotifyMinutes = const [30, 15, 5],
    this.notifyAt100BeforeTrickle = true,
    this.notifyOnFullComplete = true,
    this.batteryCapacityKwh = 7.0,
    this.energyCalibrationFactor = 1.12,
    this.electricityPriceVnd = 2500,
    this.rangeAt100Km = 270.0,
    this.darkMode = true,
    this.githubRepo = 'baohuy0988/datbike-quantum-charger',
  });

  AppSettings copyWith({
    String? vehicleName,
    String? ownerName,
    double? minutesPer1Percent,
    double? minutesPer10Percent,
    SpeedCalculationMode? speedMode,
    double? trickleChargeHours,
    List<int>? preNotifyMinutes,
    bool? notifyAt100BeforeTrickle,
    bool? notifyOnFullComplete,
    double? batteryCapacityKwh,
    double? energyCalibrationFactor,
    double? electricityPriceVnd,
    double? rangeAt100Km,
    bool? darkMode,
    String? githubRepo,
  }) {
    return AppSettings(
      vehicleName: vehicleName ?? this.vehicleName,
      ownerName: ownerName ?? this.ownerName,
      minutesPer1Percent: minutesPer1Percent ?? this.minutesPer1Percent,
      minutesPer10Percent: minutesPer10Percent ?? this.minutesPer10Percent,
      speedMode: speedMode ?? this.speedMode,
      trickleChargeHours: trickleChargeHours ?? this.trickleChargeHours,
      preNotifyMinutes: preNotifyMinutes ?? this.preNotifyMinutes,
      notifyAt100BeforeTrickle:
          notifyAt100BeforeTrickle ?? this.notifyAt100BeforeTrickle,
      notifyOnFullComplete: notifyOnFullComplete ?? this.notifyOnFullComplete,
      batteryCapacityKwh: batteryCapacityKwh ?? this.batteryCapacityKwh,
      energyCalibrationFactor:
          energyCalibrationFactor ?? this.energyCalibrationFactor,
      electricityPriceVnd: electricityPriceVnd ?? this.electricityPriceVnd,
      rangeAt100Km: rangeAt100Km ?? this.rangeAt100Km,
      darkMode: darkMode ?? this.darkMode,
      githubRepo: githubRepo ?? this.githubRepo,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'vehicleName': vehicleName,
      'ownerName': ownerName,
      'minutesPer1Percent': minutesPer1Percent,
      'minutesPer10Percent': minutesPer10Percent,
      'speedMode': speedMode.name,
      'trickleChargeHours': trickleChargeHours,
      'preNotifyMinutes': preNotifyMinutes,
      'notifyAt100BeforeTrickle': notifyAt100BeforeTrickle,
      'notifyOnFullComplete': notifyOnFullComplete,
      'batteryCapacityKwh': batteryCapacityKwh,
      'energyCalibrationFactor': energyCalibrationFactor,
      'electricityPriceVnd': electricityPriceVnd,
      'rangeAt100Km': rangeAt100Km,
      'darkMode': darkMode,
      'githubRepo': githubRepo,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final modeStr = json['speedMode'] as String? ?? 'tenPercent';
    final mode = SpeedCalculationMode.values.firstWhere(
      (e) => e.name == modeStr,
      orElse: () => SpeedCalculationMode.tenPercent,
    );
    final rawPreNotify = json['preNotifyMinutes'] as List<dynamic>?;
    return AppSettings(
      vehicleName: json['vehicleName'] as String? ?? 'DatBike Quantum',
      ownerName: json['ownerName'] as String? ?? 'Huỳnh Tấn Bảo Huy',
      minutesPer1Percent:
          (json['minutesPer1Percent'] as num?)?.toDouble() ?? 2.5,
      minutesPer10Percent:
          (json['minutesPer10Percent'] as num?)?.toDouble() ?? 25.0,
      speedMode: mode,
      trickleChargeHours:
          (json['trickleChargeHours'] as num?)?.toDouble() ?? 1.0,
      preNotifyMinutes: rawPreNotify != null
          ? rawPreNotify.map((e) => (e as num).toInt()).toList()
          : const [30, 15, 5],
      notifyAt100BeforeTrickle:
          json['notifyAt100BeforeTrickle'] as bool? ?? true,
      notifyOnFullComplete: json['notifyOnFullComplete'] as bool? ?? true,
      batteryCapacityKwh:
          (json['batteryCapacityKwh'] as num?)?.toDouble() ?? 7.0,
      energyCalibrationFactor:
          (json['energyCalibrationFactor'] as num?)?.toDouble() ?? 1.12,
      electricityPriceVnd:
          (json['electricityPriceVnd'] as num?)?.toDouble() ?? 2500,
      rangeAt100Km: (json['rangeAt100Km'] as num?)?.toDouble() ?? 270.0,
      darkMode: json['darkMode'] as bool? ?? true,
      githubRepo: json['githubRepo'] as String? ??
          'baohuy0988/datbike-quantum-charger',
    );
  }

  String encode() => jsonEncode(toJson());

  factory AppSettings.decode(String source) =>
      AppSettings.fromJson(jsonDecode(source) as Map<String, dynamic>);
}

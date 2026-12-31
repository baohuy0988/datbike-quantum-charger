import 'dart:convert';

class ActiveChargingSession {
  final DateTime startTime;
  final int startPercent;
  final int targetPercent;
  final int chargeDurationSeconds;
  final int trickleDurationSeconds;
  final double estimatedKwh;
  final bool includeTrickle;

  const ActiveChargingSession({
    required this.startTime,
    required this.startPercent,
    required this.targetPercent,
    required this.chargeDurationSeconds,
    required this.trickleDurationSeconds,
    required this.estimatedKwh,
    required this.includeTrickle,
  });

  DateTime get targetReachTime =>
      startTime.add(Duration(seconds: chargeDurationSeconds));

  DateTime get fullCompleteTime => startTime
      .add(Duration(seconds: chargeDurationSeconds + trickleDurationSeconds));

  int get totalDurationSeconds =>
      chargeDurationSeconds + trickleDurationSeconds;

  Map<String, dynamic> toJson() => {
        'startTime': startTime.toIso8601String(),
        'startPercent': startPercent,
        'targetPercent': targetPercent,
        'chargeDurationSeconds': chargeDurationSeconds,
        'trickleDurationSeconds': trickleDurationSeconds,
        'estimatedKwh': estimatedKwh,
        'includeTrickle': includeTrickle,
      };

  factory ActiveChargingSession.fromJson(Map<String, dynamic> json) {
    return ActiveChargingSession(
      startTime: DateTime.parse(json['startTime'] as String),
      startPercent: (json['startPercent'] as num).toInt(),
      targetPercent: (json['targetPercent'] as num).toInt(),
      chargeDurationSeconds: (json['chargeDurationSeconds'] as num).toInt(),
      trickleDurationSeconds: (json['trickleDurationSeconds'] as num).toInt(),
      estimatedKwh: (json['estimatedKwh'] as num).toDouble(),
      includeTrickle: json['includeTrickle'] as bool,
    );
  }

  String encode() => jsonEncode(toJson());

  factory ActiveChargingSession.decode(String source) =>
      ActiveChargingSession.fromJson(
          jsonDecode(source) as Map<String, dynamic>);
}

class ChargingRecord {
  final String id;
  final DateTime startTime;
  final DateTime endTime;
  final int startPercent;
  final int endPercent;
  final int durationMinutes;
  final double trickleHours;
  final double energyKwh;
  final double costVnd;
  final String? note;

  const ChargingRecord({
    required this.id,
    required this.startTime,
    required this.endTime,
    required this.startPercent,
    required this.endPercent,
    required this.durationMinutes,
    required this.trickleHours,
    required this.energyKwh,
    required this.costVnd,
    this.note,
  });

  int get percentCharged => (endPercent - startPercent).clamp(0, 100);

  Map<String, dynamic> toJson() => {
        'id': id,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime.toIso8601String(),
        'startPercent': startPercent,
        'endPercent': endPercent,
        'durationMinutes': durationMinutes,
        'trickleHours': trickleHours,
        'energyKwh': energyKwh,
        'costVnd': costVnd,
        'note': note,
      };

  factory ChargingRecord.fromJson(Map<String, dynamic> json) {
    return ChargingRecord(
      id: json['id'] as String,
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: DateTime.parse(json['endTime'] as String),
      startPercent: (json['startPercent'] as num).toInt(),
      endPercent: (json['endPercent'] as num).toInt(),
      durationMinutes: (json['durationMinutes'] as num).toInt(),
      trickleHours: (json['trickleHours'] as num).toDouble(),
      energyKwh: (json['energyKwh'] as num).toDouble(),
      costVnd: (json['costVnd'] as num).toDouble(),
      note: json['note'] as String?,
    );
  }
}

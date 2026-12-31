import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/app_settings.dart';
import '../models/charging_session.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const _channelId = 'datbike_quantum_charging';
  static const _channelName = 'Thông báo sạc DatBike Quantum';
  static const _channelDesc =
      'Thông báo mốc thời gian sạc và khi xe sạc đầy';

  Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);
    await _plugin.initialize(initSettings);
    _initialized = true;
  }

  Future<bool> requestPermissions() async {
    await init();
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl == null) return true;
    final granted = await androidImpl.requestNotificationsPermission();
    await androidImpl.requestExactAlarmsPermission();
    return granted ?? true;
  }

  NotificationDetails _buildDetails({bool highPriority = true}) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: highPriority ? Importance.max : Importance.high,
        priority: highPriority ? Priority.high : Priority.defaultPriority,
        enableVibration: true,
        playSound: true,
        styleInformation: const BigTextStyleInformation(''),
      ),
    );
  }

  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }

  Future<void> scheduleForSession({
    required ActiveChargingSession session,
    required AppSettings settings,
  }) async {
    await init();
    await cancelAll();

    final now = DateTime.now();
    final owner = settings.ownerName.trim().isEmpty
        ? 'Chủ xe'
        : settings.ownerName.trim();
    final vehicle = settings.vehicleName.trim().isEmpty
        ? 'DatBike Quantum'
        : settings.vehicleName.trim();

    int idCounter = 100;

    // 1. Lên lịch các mốc thông báo trước khi đạt % mục tiêu
    for (final minsBefore in settings.preNotifyMinutes) {
      if (minsBefore <= 0) continue;
      final notifyAt =
          session.targetReachTime.subtract(Duration(minutes: minsBefore));
      if (notifyAt.isAfter(now.add(const Duration(seconds: 5)))) {
        await _scheduleAt(
          id: idCounter++,
          when: notifyAt,
          title: '⚡ $vehicle sắp sạc xong!',
          body:
              '$owner ơi, chỉ còn khoảng $minsBefore phút nữa là xe $vehicle đạt ${session.targetPercent}% pin.',
        );
      }
    }

    // 2. Thông báo khi đạt mốc % mục tiêu (hoặc 100% trước khi sạc nhồi)
    if (session.includeTrickle && session.trickleDurationSeconds > 0) {
      if (settings.notifyAt100BeforeTrickle &&
          session.targetReachTime.isAfter(now.add(const Duration(seconds: 5)))) {
        final trickleHrsStr = settings.trickleChargeHours
            .toStringAsFixed(settings.trickleChargeHours % 1 == 0 ? 0 : 1);
        await _scheduleAt(
          id: idCounter++,
          when: session.targetReachTime,
          title: '🔋 $vehicle đã đạt ${session.targetPercent}%!',
          body:
              '$owner ơi, xe $vehicle đã đầy ${session.targetPercent}% và đang bước vào giai đoạn sạc nhồi cân bằng cell ($trickleHrsStr giờ).',
        );
      }

      // 3. Thông báo hoàn tất toàn bộ (bao gồm sạc nhồi)
      if (settings.notifyOnFullComplete &&
          session.fullCompleteTime.isAfter(now.add(const Duration(seconds: 5)))) {
        await _scheduleAt(
          id: idCounter++,
          when: session.fullCompleteTime,
          title: '✅ $vehicle đã sạc xong hoàn toàn!',
          body:
              'Chủ xe $owner ơi, xe $vehicle đã sạc đầy và hoàn tất sạc nhồi cân bằng pin. Bạn có thể rút sạc được rồi!',
        );
      }
    } else {
      // Không có sạc nhồi -> thông báo sạc xong tại targetReachTime
      if (settings.notifyOnFullComplete &&
          session.targetReachTime.isAfter(now.add(const Duration(seconds: 5)))) {
        await _scheduleAt(
          id: idCounter++,
          when: session.targetReachTime,
          title: '✅ $vehicle đã sạc xong!',
          body:
              'Chủ xe $owner ơi, xe $vehicle đã đạt ${session.targetPercent}% pin. Bạn có thể rút sạc được rồi!',
        );
      }
    }
  }

  Future<void> _scheduleAt({
    required int id,
    required DateTime when,
    required String title,
    required String body,
  }) async {
    try {
      final tzDate = tz.TZDateTime.from(when, tz.local);
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tzDate,
        _buildDetails(),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Failed to schedule notification: $e');
    }
  }

  Future<void> showTestNotification(AppSettings settings) async {
    await requestPermissions();
    final owner = settings.ownerName.trim().isEmpty
        ? 'Chủ xe'
        : settings.ownerName.trim();
    final vehicle = settings.vehicleName.trim().isEmpty
        ? 'DatBike Quantum'
        : settings.vehicleName.trim();

    await _plugin.show(
      999,
      '🔔 Thử nghiệm thông báo thành công',
      'Chào $owner! Thông báo cho xe $vehicle đã sẵn sàng hoạt động.',
      _buildDetails(),
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotifService {
  NotifService._();
  static final NotifService instance = NotifService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tz.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    } catch (_) {}

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(settings: initSettings);

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        'med_solid_channel',
        'Pengingat Obat Padat',
        description: 'Notifikasi jadwal minum tablet, kapsul, dan puyer',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      ),
    );
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        'med_liquid_channel',
        'Pengingat Obat Cair',
        description: 'Notifikasi jadwal minum sirup dan obat tetes',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      ),
    );
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        'general_reminder_channel',
        'Pengingat Umum & Stok',
        description: 'Peringatan stok obat menipis dan ringkasan harian',
        importance: Importance.high,
        playSound: true,
      ),
    );


  }

  /// Jadwalkan notifikasi pada waktu spesifik (DateTime)
  Future<void> scheduleAt({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDateTime,
    required bool isLiquid,
  }) async {
    final now = DateTime.now();
    if (scheduledDateTime.isBefore(now)) return;

    final tzTime = tz.TZDateTime.from(scheduledDateTime, tz.local);

    final androidDetails = AndroidNotificationDetails(
      isLiquid ? 'med_liquid_channel' : 'med_solid_channel',
      isLiquid ? 'Pengingat Obat Cair' : 'Pengingat Obat Padat',
      channelDescription: 'Notifikasi jadwal minum obat Medical Reminder',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    final details = NotificationDetails(android: androidDetails);

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzTime,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('Schedule error: $e');
    }
  }

  /// Jadwalkan seri dosis sesuai stok (bukan tanpa batas)
  Future<void> scheduleMedicationSeries({
    required int medicationId,
    required String name,
    required String doseSummary,
    required String timeStr, // "HH:mm"
    required String startDateStr, // "yyyy-MM-dd"
    required int totalDoses,
    required bool isLiquid,
  }) async {
    final timeParts = timeStr.split(':');
    final hour = int.tryParse(timeParts[0]) ?? 8;
    final minute = int.tryParse(timeParts[1]) ?? 0;
    final startParts = startDateStr.split('-');
    final startBase = DateTime(
      int.parse(startParts[0]),
      int.parse(startParts[1]),
      int.parse(startParts[2]),
      hour,
      minute,
    );

    final count = totalDoses > 0 ? totalDoses : 1;
    for (int i = 0; i < count; i++) {
      final target = startBase.add(Duration(days: i));
      final notifId = medicationId * 1000 + i;
      await scheduleAt(
        id: notifId,
        title: 'Waktunya Minum $name',
        body: doseSummary,
        scheduledDateTime: target,
        isLiquid: isLiquid,
      );
    }
  }

  Future<void> cancelSeries(int medicationId, {int maxDoses = 120}) async {
    for (int i = 0; i < maxDoses; i++) {
      await _plugin.cancel(id: medicationId * 1000 + i);
    }
  }
}
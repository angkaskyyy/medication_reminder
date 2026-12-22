import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../database/db_helper.dart';

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {
  // Process actions in background if necessary
}

class NotifService {
  NotifService._();
  static final NotifService instance = NotifService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init({String language = 'id'}) async {
    tz.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    } catch (_) {}

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(
      android: androidInit,
    );
    
    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (details) async {
        _handleNotificationAction(details, language);
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        'med_solid_channel_v3',
        'Pengingat Obat Padat',
        description: 'Notifikasi jadwal minum tablet, kapsul, dan puyer',
        importance: Importance.max,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('shake_solid'),
        enableVibration: true,
      ),
    );
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        'med_liquid_channel_v3',
        'Pengingat Obat Cair',
        description: 'Notifikasi jadwal minum sirup dan obat tetes',
        importance: Importance.max,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('shake_liquid'),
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

  Future<void> _handleNotificationAction(NotificationResponse details, String language) async {
    final payload = details.payload;
    final actionId = details.actionId;
    if (payload == null) return;
    final parts = payload.split('|');
    final medId = int.tryParse(parts[0]) ?? 0;
    final scheduleId = int.tryParse(parts[1]) ?? 0;
    final isLiquid = parts[2] == 'true';
    final name = parts[3];
    final doseSummary = parts[4];

    if (actionId == 'ACTION_TAKE') {
      final nowStr = DateFormat('HH:mm').format(DateTime.now());
      await DbHelper.instance.markAsTaken(
        scheduleId: scheduleId,
        medicationId: medId,
        takenAt: nowStr,
      );
    } else if (actionId == 'ACTION_SKIP') {
      await DbHelper.instance.markAsSkipped(
        scheduleId: scheduleId,
        medicationId: medId,
      );
    } else if (actionId == 'ACTION_SNOOZE') {
      await scheduleAt(
        id: scheduleId + 10000,
        name: name,
        doseSummary: doseSummary,
        timeStr: DateFormat('HH:mm').format(DateTime.now().add(const Duration(minutes: 10))),
        scheduledDateTime: DateTime.now().add(const Duration(minutes: 10)),
        isLiquid: isLiquid,
        language: language,
      );
    }
  }

  Future<void> scheduleAt({
    required int id,
    required String name,
    required String doseSummary,
    required String timeStr,
    required DateTime scheduledDateTime,
    required bool isLiquid,
    required String language,
  }) async {
    final now = DateTime.now();
    if (scheduledDateTime.isBefore(now)) return;

    final tzTime = tz.TZDateTime.from(scheduledDateTime, tz.local);
    final isEn = language == 'en';

    final androidDetails = AndroidNotificationDetails(
      isLiquid ? 'med_liquid_channel_v3' : 'med_solid_channel_v3',
      isLiquid ? 'Pengingat Obat Cair' : 'Pengingat Obat Padat',
      channelDescription: 'Notifikasi jadwal minum obat Medical Reminder',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: RawResourceAndroidNotificationSound(isLiquid ? 'shake_liquid' : 'shake_solid'),
      enableVibration: true,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction('ACTION_SKIP', isEn ? 'Skip' : 'Lewati', showsUserInterface: false, cancelNotification: true),
        AndroidNotificationAction('ACTION_SNOOZE', isEn ? 'Snooze' : 'Tunda', showsUserInterface: false, cancelNotification: true),
        AndroidNotificationAction('ACTION_TAKE', isEn ? 'Take' : 'Minum', showsUserInterface: false, cancelNotification: true),
      ],
    );

    final details = NotificationDetails(android: androidDetails);
    final fallbackDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        isLiquid ? 'med_liquid_channel_v3' : 'med_solid_channel_v3',
        isLiquid ? 'Pengingat Obat Cair' : 'Pengingat Obat Padat',
        importance: Importance.max,
        priority: Priority.high,
      ),
    );

    final title = isEn ? "Hi, it's time for your medication." : "Halo, waktunya minum obat.";
    final body = isEn 
        ? "Take your $timeStr med ($name • $doseSummary)" 
        : "Minum obat pukul $timeStr ($name • $doseSummary)";

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzTime,
        notificationDetails: details,
        payload: 'medId|id|$isLiquid|$name|$doseSummary',
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (e) {
      // Fallback
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzTime,
        notificationDetails: fallbackDetails,
        payload: 'medId|id|$isLiquid|$name|$doseSummary',
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  Future<void> showInstantTest({required bool isLiquid, required String language}) async {
    final androidDetails = AndroidNotificationDetails(
      isLiquid ? 'med_liquid_channel_v2' : 'med_solid_channel_v2',
      'Test',
      sound: RawResourceAndroidNotificationSound(isLiquid ? 'shake_liquid' : 'shake_solid'),
      playSound: true,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction('ACTION_SKIP', 'Skip/Lewati'),
        AndroidNotificationAction('ACTION_SNOOZE', 'Snooze/Tunda'),
        AndroidNotificationAction('ACTION_TAKE', 'Take/Minum'),
      ],
    );
    try {
      await _plugin.show(
        id: 999,
        title: 'Test Notification',
        body: 'Testing actions...',
        notificationDetails: NotificationDetails(android: androidDetails),
      );
    } catch (e) {
      // Fallback
      await _plugin.show(
        id: 999,
        title: 'Test Notification',
        body: 'Testing actions...',
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            isLiquid ? 'med_liquid_channel_v3' : 'med_solid_channel_v3',
            'Test',
          ),
        ),
      );
    }

    await scheduleAt(
      id: 888,
      name: 'Test Obat',
      doseSummary: '1 tablet',
      timeStr: 'Test',
      scheduledDateTime: DateTime.now().add(const Duration(seconds: 5)),
      isLiquid: isLiquid,
      language: language,
    );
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
        name: name,
        doseSummary: doseSummary,
        timeStr: timeStr,
        language: 'id', // Needs to pass language or context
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
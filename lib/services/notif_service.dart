import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';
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

  final AudioPlayer _audioPlayer = AudioPlayer();

  final Int64List _vibrationPattern = Int64List.fromList([0, 500, 250, 500]);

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
      AndroidNotificationChannel(
        'med_liquid_v7',
        'Pengingat Obat Cair',
        description: 'Notifikasi jadwal minum obat cair',
        importance: Importance.max,
        playSound: true,
        sound: const RawResourceAndroidNotificationSound('shake_liquid'),
        enableVibration: true,
        vibrationPattern: _vibrationPattern,
      ),
    );
    await androidPlugin?.createNotificationChannel(
      AndroidNotificationChannel(
        'med_solid_v7',
        'Pengingat Obat Padat',
        description: 'Notifikasi jadwal minum obat padat',
        importance: Importance.max,
        playSound: true,
        sound: const RawResourceAndroidNotificationSound('shake_solid'),
        enableVibration: true,
        vibrationPattern: _vibrationPattern,
      ),
    );
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        'general_reminder_channel',
        'Pengingat Umum & Stok',
        description: 'Peringatan stok obat menipis dan ringkasan harian',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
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
    // If target is in the past or within 5 seconds, bump it by 2 seconds so it doesn't get ignored by OS/tz
    DateTime adjustedTarget = scheduledDateTime;
    if (adjustedTarget.isBefore(now.add(const Duration(seconds: 3)))) {
      adjustedTarget = now.add(const Duration(seconds: 5));
    }

    final tzTime = tz.TZDateTime.from(adjustedTarget, tz.local);
    final isEn = language == 'en';

    final channelId = isLiquid ? 'med_liquid_v7' : 'med_solid_v7';
    final channelName = isLiquid ? 'Pengingat Obat Cair' : 'Pengingat Obat Padat';
    final soundName = isLiquid ? 'shake_liquid' : 'shake_solid';

    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: 'Notifikasi jadwal minum obat Medical Reminder',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: RawResourceAndroidNotificationSound(soundName),
      enableVibration: true,
      vibrationPattern: _vibrationPattern,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction('ACTION_SKIP', isEn ? 'Skip' : 'Lewati', showsUserInterface: false, cancelNotification: true),
        AndroidNotificationAction('ACTION_SNOOZE', isEn ? 'Snooze' : 'Tunda', showsUserInterface: false, cancelNotification: true),
        AndroidNotificationAction('ACTION_TAKE', isEn ? 'Take' : 'Minum', showsUserInterface: false, cancelNotification: true),
      ],
    );

    final details = NotificationDetails(android: androidDetails);
    final fallbackDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(soundName),
        enableVibration: true,
        vibrationPattern: _vibrationPattern,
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
        payload: '$id|$id|$isLiquid|$name|$doseSummary',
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
        payload: '$id|$id|$isLiquid|$name|$doseSummary',
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  Future<void> showInstantTest({required bool isLiquid, required String language}) async {
    final channelId = isLiquid ? 'med_liquid_v7' : 'med_solid_v7';
    final channelName = isLiquid ? 'Pengingat Obat Cair' : 'Pengingat Obat Padat';
    final soundName = isLiquid ? 'shake_liquid' : 'shake_solid';

    // 1. Play audio via AudioPlayer using asset path
    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(AssetSource('audio/$soundName.ogg'));
    } catch (_) {}

    // 2. Vibrate via Vibration package & HapticFeedback
    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator == true) {
        await Vibration.vibrate(pattern: [0, 500, 250, 500]);
      } else {
        HapticFeedback.vibrate();
      }
    } catch (_) {
      HapticFeedback.vibrate();
    }

    final isEn = language == 'en';
    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: RawResourceAndroidNotificationSound(soundName),
      enableVibration: true,
      vibrationPattern: _vibrationPattern,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction('ACTION_SKIP', isEn ? 'Skip' : 'Lewati', showsUserInterface: false, cancelNotification: true),
        AndroidNotificationAction('ACTION_SNOOZE', isEn ? 'Snooze' : 'Tunda', showsUserInterface: false, cancelNotification: true),
        AndroidNotificationAction('ACTION_TAKE', isEn ? 'Take' : 'Minum', showsUserInterface: false, cancelNotification: true),
      ],
    );
    try {
      await _plugin.show(
        id: 999,
        title: isEn ? 'Instant Test Notification' : 'Tes Notifikasi Langsung',
        body: isEn ? 'Testing sound and vibration...' : 'Menguji suara dan getar...',
        notificationDetails: NotificationDetails(android: androidDetails),
      );
    } catch (e) {
      // Fallback
      await _plugin.show(
        id: 999,
        title: isEn ? 'Instant Test Notification' : 'Tes Notifikasi Langsung',
        body: isEn ? 'Testing sound and vibration...' : 'Menguji suara dan getar...',
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            sound: RawResourceAndroidNotificationSound(soundName),
            enableVibration: true,
            vibrationPattern: _vibrationPattern,
          ),
        ),
      );
    }

    await scheduleAt(
      id: 888,
      name: isEn ? 'Test Medication' : 'Tes Obat',
      doseSummary: isLiquid ? '5 ml • Kocok dahulu' : '1 Tablet • Sesudah makan',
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
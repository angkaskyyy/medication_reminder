import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database/db_helper.dart';
import '../models/medication.dart';
import '../services/notif_service.dart';
import '../theme/app_theme.dart';
import '../widgets/add_med_sheet.dart';

class HomeTab extends StatelessWidget {
  final bool isDark;
  final String language;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  final List<DoseSchedule> schedules;
  final double adherenceRate;
  final String userName;
  final VoidCallback onEditName;
  final VoidCallback onRefresh;

  const HomeTab({
    super.key,
    required this.isDark,
    required this.language,
    required this.selectedDate,
    required this.onDateSelected,
    required this.schedules,
    required this.adherenceRate,
    required this.userName,
    required this.onEditName,
    required this.onRefresh,
  });

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  DateTime _startOfWeek(DateTime date) {
    final diff = date.weekday % 7; // Minggu = 0
    return DateTime(date.year, date.month, date.day - diff);
  }

  Future<void> _handleTake(BuildContext context, DoseSchedule item) async {
    if (item.id == null) return;
    final isEn = language == 'en';
    final now = DateTime.now();
    final parts = item.timeStr.split(':');
    final scheduledDt = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      int.tryParse(parts[0]) ?? 8,
      int.tryParse(parts[1]) ?? 0,
    );

    final diffMinutes = now.difference(scheduledDt).inMinutes.abs();
    final nowStr = DateFormat('HH:mm').format(now);

    // Jika selisih <= 30 menit: langsung simpan tanpa popup
    if (diffMinutes <= 30) {
      await DbHelper.instance.markAsTaken(
        scheduleId: item.id!,
        medicationId: item.medicationId,
        takenAt: nowStr,
      );
      onRefresh();
      return;
    }

    // Jika selisih > 30 menit: tampilkan pilihan waktu
    final chosenTime = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final textCol = isDark ? Colors.white : const Color(0xFF0F172A);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEn
                      ? 'When did you take your meds?'
                      : 'Kapan obat ini diminum?',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: textCol,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(
                    Icons.alarm_on_rounded,
                    color: Color(0xFF4FD1C5),
                  ),
                  title: Text(
                    isEn
                        ? 'On Time (${item.timeStr})'
                        : 'Sesuai Jadwal (${item.timeStr})',
                    style: TextStyle(
                      color: textCol,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () => Navigator.pop(ctx, item.timeStr),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.check_circle_outline_rounded,
                    color: Color(0xFF4FD1C5),
                  ),
                  title: Text(
                    isEn ? 'Now ($nowStr)' : 'Saat ini ($nowStr)',
                    style: TextStyle(
                      color: textCol,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () => Navigator.pop(ctx, nowStr),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.access_time_rounded,
                    color: Color(0xFFFF766C),
                  ),
                  title: Text(
                    isEn ? 'Specific time' : 'Jam spesifik',
                    style: TextStyle(
                      color: textCol,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: ctx,
                      initialTime: TimeOfDay.fromDateTime(now),
                    );
                    if (ctx.mounted && picked != null) {
                      final fmt =
                          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                      Navigator.pop(ctx, fmt);
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );

    if (chosenTime != null) {
      await DbHelper.instance.markAsTaken(
        scheduleId: item.id!,
        medicationId: item.medicationId,
        takenAt: chosenTime,
      );
      onRefresh();
    }
  }

  Future<void> _handleSkip(DoseSchedule item) async {
    if (item.id == null) return;
    await DbHelper.instance.markAsSkipped(
      scheduleId: item.id!,
      medicationId: item.medicationId,
    );
    onRefresh();
  }

  void _handleEdit(BuildContext context, DoseSchedule item) {
    final med = item.medication;
    if (med == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddMedSheet(
        isDark: isDark,
        language: language,
        existingMedication: med,
        onSaved: onRefresh,
      ),
    );
  }

  Future<void> _handleDeleteOptions(
    BuildContext context,
    DoseSchedule item,
  ) async {
    final isEn = language == 'en';
    final textCol = isDark ? Colors.white : const Color(0xFF0F172A);

    await showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEn ? 'Delete Dose Options' : 'Opsi Hapus Jadwal',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: textCol,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(
                  Icons.today_rounded,
                  color: Color(0xFF4FD1C5),
                ),
                title: Text(
                  isEn ? 'Only this date\'s dose' : 'Hanya dosis tanggal ini',
                  style: TextStyle(color: textCol, fontWeight: FontWeight.w600),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  if (item.id != null) {
                    await DbHelper.instance.deleteSingleSchedule(item.id!);
                    onRefresh();
                  }
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.upcoming_rounded,
                  color: Colors.amber,
                ),
                title: Text(
                  isEn
                      ? 'All upcoming doses (from this date)'
                      : 'Semua dosis ke depan (mulai tanggal ini)',
                  style: TextStyle(color: textCol, fontWeight: FontWeight.w600),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  await DbHelper.instance.deleteFutureSchedules(
                    item.medicationId,
                    item.dateStr,
                  );
                  onRefresh();
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_forever_rounded,
                  color: Colors.redAccent,
                ),
                title: Text(
                  isEn
                      ? 'Delete permanently (all history)'
                      : 'Hapus permanen semua riwayat',
                  style: const TextStyle(
                    color: Colors.redAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  await NotifService.instance.cancelSeries(item.medicationId);
                  await DbHelper.instance.deleteMedicationPermanently(
                    item.medicationId,
                  );
                  onRefresh();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEn = language == 'en';
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
    final today = DateTime.now();
    final weekStart = _startOfWeek(selectedDate);
    final dayNames = isEn
        ? ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
        : ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];

    final dateLabel = _isSameDay(selectedDate, today)
        ? (isEn
              ? 'Today, ${DateFormat('d MMM').format(selectedDate)}'
              : 'Hari ini, ${DateFormat('d MMM').format(selectedDate)}')
        : DateFormat('EEEE, d MMMM yyyy').format(selectedDate);

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.only(top: 12.0),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 110),
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/icon/logo.png',
                    width: 28,
                    height: 28,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.medical_services_rounded, size: 28),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Medication Reminder',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // 1. Header Profil & Kepatuhan
            LiquidGlassCard(
              isDark: isDark,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: const Color(0xFF4FD1C5),
                    child: Text(
                      userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: onEditName,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  userName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: textColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.edit_rounded,
                                size: 15,
                                color: Color(0xFF4FD1C5),
                              ),
                            ],
                          ),
                          Text(
                            isEn ? 'Offline Profile' : 'Profil Offline',
                            style: TextStyle(fontSize: 12, color: subColor),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4FD1C5).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFF4FD1C5).withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      isEn
                          ? 'Adherence: ${adherenceRate.round()}%'
                          : 'Kepatuhan: ${adherenceRate.round()}%',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF4FD1C5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 2. Strip Kalender Mingguan
            LiquidGlassCard(
              isDark: isDark,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => onDateSelected(
                      selectedDate.subtract(const Duration(days: 7)),
                    ),
                    icon: Icon(Icons.chevron_left_rounded, color: textColor),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 28,
                      minHeight: 36,
                    ),
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: List.generate(7, (idx) {
                        final day = weekStart.add(Duration(days: idx));
                        final isSelected = _isSameDay(day, selectedDate);
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => onDateSelected(day),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFF4FD1C5)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    dayNames[idx],
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: isSelected
                                          ? const Color(0xFF0F172A)
                                          : subColor,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${day.day}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: isSelected
                                          ? const Color(0xFF0F172A)
                                          : textColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  IconButton(
                    onPressed: () => onDateSelected(
                      selectedDate.add(const Duration(days: 7)),
                    ),
                    icon: Icon(Icons.chevron_right_rounded, color: textColor),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 28,
                      minHeight: 36,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 3. Subjudul Tanggal & Tombol Hari Ini
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  dateLabel,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                if (!_isSameDay(selectedDate, today))
                  TextButton(
                    onPressed: () => onDateSelected(today),
                    child: Text(
                      isEn ? '« Today' : '« Hari ini',
                      style: const TextStyle(
                        color: Color(0xFF4FD1C5),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),

            // 4. Daftar Kartu Jadwal Obat
            if (schedules.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: Text(
                    isEn
                        ? 'No medication scheduled for this date.'
                        : 'Tidak ada jadwal obat untuk tanggal ini.',
                    style: TextStyle(color: subColor, fontSize: 14),
                  ),
                ),
              )
            else
              ...schedules.map((item) {
                final med = item.medication;
                if (med == null) return const SizedBox.shrink();
                final doseText = med.dose % 1 == 0
                    ? med.dose.toInt().toString()
                    : med.dose.toString();

                Color badgeBg;
                Color badgeText;
                if (item.status == 'TAKEN') {
                  badgeBg = const Color(0xFF10B981).withValues(alpha: 0.18);
                  badgeText = const Color(0xFF10B981);
                } else if (item.status == 'SKIPPED') {
                  badgeBg = Colors.amber.withValues(alpha: 0.18);
                  badgeText = Colors.amber;
                } else {
                  badgeBg = const Color(0xFF4FD1C5).withValues(alpha: 0.18);
                  badgeText = const Color(0xFF4FD1C5);
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: LiquidGlassCard(
                    isDark: isDark,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF4FD1C5)
                                    .withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                med.isLiquid
                                    ? Icons.water_drop_rounded
                                    : Icons.medication_rounded,
                                color: const Color(0xFF4FD1C5),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    med.name,
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: textColor,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${item.timeStr} • $doseText ${med.unit} • ${med.instruction}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: subColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: badgeBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                item.status,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: badgeText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (item.status == 'TAKEN' && item.takenAt != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            isEn
                                ? 'Taken at ${item.takenAt}'
                                : 'Diminum pukul ${item.takenAt}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF4FD1C5),
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isEn
                                  ? 'Remaining Stock: ${med.stock} ${med.unit}'
                                  : 'Sisa Stok: ${med.stock} ${med.unit}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF4FD1C5),
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  _handleDeleteOptions(context, item),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: Color(0xFFFF766C),
                              ),
                              tooltip: isEn ? 'Delete' : 'Hapus',
                            ),
                          ],
                        ),
                        const Divider(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: item.status == 'TAKEN'
                                    ? () async {
                                        await DbHelper.instance.unmarkTaken(
                                          scheduleId: item.id!,
                                          medicationId: item.medicationId,
                                        );
                                        onRefresh();
                                      }
                                    : () => _handleTake(context, item),
                                icon: Icon(
                                  item.status == 'TAKEN'
                                      ? Icons.undo_rounded
                                      : Icons.check_rounded,
                                  size: 15,
                                ),
                                label: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    item.status == 'TAKEN'
                                        ? (isEn ? 'Undo' : 'Batalkan')
                                        : (isEn ? 'Take' : 'Minum'),
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: item.status == 'TAKEN'
                                      ? const Color(0xFFFF766C)
                                      : const Color(0xFF10B981),
                                  side: BorderSide(
                                    color: item.status == 'TAKEN'
                                        ? const Color(0xFFFF766C)
                                        : const Color(0xFF10B981),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: item.status != 'TAKEN'
                                    ? () => _handleSkip(item)
                                    : null,
                                icon: const Icon(Icons.close_rounded, size: 15),
                                label: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(isEn ? 'Skip' : 'Lewati'),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.amber,
                                  side: const BorderSide(color: Colors.amber),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _handleEdit(context, item),
                                icon: const Icon(
                                  Icons.access_time_rounded,
                                  size: 15,
                                ),
                                label: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(isEn ? 'Edit' : 'Ubah'),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF4FD1C5),
                                  side: const BorderSide(
                                    color: Color(0xFF4FD1C5),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

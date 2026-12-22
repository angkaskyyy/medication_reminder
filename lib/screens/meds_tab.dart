import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../models/medication.dart';
import '../widgets/add_med_sheet.dart';

class MedsTab extends StatefulWidget {
  final bool isDark;
  final String language;
  final VoidCallback onRefresh;

  const MedsTab({
    super.key,
    required this.isDark,
    required this.language,
    required this.onRefresh,
  });

  @override
  MedsTabState createState() => MedsTabState();
}

class MedsTabState extends State<MedsTab> {
  List<Medication> _medications = [];

  @override
  void initState() {
    super.initState();
    loadMeds();
  }

  Future<void> loadMeds() async {
    final list = await DbHelper.instance.getAllMedications();
    if (mounted) {
      setState(() {
        _medications = list;
      });
    }
  }

  Future<void> reload() async {
    await loadMeds();
  }

  Future<void> _deleteMed(Medication med) async {
    if (med.id == null) return;
    final isEn = widget.language == 'en';
    final textColor = widget.isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = widget.isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: widget.isDark ? const Color(0xFF1E293B) : Colors.white,
        title: Text(
          isEn ? 'Delete Medication History?' : 'Hapus Riwayat Obat?',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
        content: Text(
          isEn
              ? 'Are you sure you want to delete "${med.name}"? This action will permanently remove all schedules and intake history for this medication and cannot be undone.'
              : 'Apakah Anda yakin ingin menghapus "${med.name}"? Tindakan ini akan menghapus seluruh jadwal serta riwayat konsumsi obat ini secara permanen dan tidak dapat dibatalkan.',
          style: TextStyle(
            color: subColor,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              isEn ? 'Cancel' : 'Batal',
              style: TextStyle(color: subColor),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF766C),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isEn ? 'Delete' : 'Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await DbHelper.instance.deleteMedicationPermanently(med.id!);
      await loadMeds();
      widget.onRefresh();
    }
  }

  void _openAddSheet(Medication? med) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddMedSheet(
        isDark: widget.isDark,
        language: widget.language,
        onSaved: () {
          loadMeds();
          widget.onRefresh();
        },
        existingMedication: med,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEn = widget.language == 'en';
    final textPrimary = widget.isDark ? Colors.white : const Color(0xFF1E293B);

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.only(top: 12.0, left: 16, right: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isEn ? 'Medication History' : 'Riwayat Pengobatan',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: _medications.length,
                itemBuilder: (context, index) {
                  final med = _medications[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      title: Text(med.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${med.dose} ${med.unit} - ${med.form}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () => _openAddSheet(med),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Color(0xFFFF766C)),
                            onPressed: () => _deleteMed(med),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}


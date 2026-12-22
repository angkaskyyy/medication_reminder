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

  void reload() {
    loadMeds();
  }

  Future<void> _deleteMed(int id) async {
    await DbHelper.instance.deleteMedicationPermanently(id);
    await loadMeds();
    widget.onRefresh();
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
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deleteMed(med.id!),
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

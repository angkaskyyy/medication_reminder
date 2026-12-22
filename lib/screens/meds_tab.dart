import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../models/medication.dart';
import '../services/notif_service.dart';
import '../theme/app_theme.dart';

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
  State<MedsTab> createState() => MedsTabState();
}

class MedsTabState extends State<MedsTab> {
  List<Medication> _meds = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    final list = await DbHelper.instance.getAllMedications();
    if (mounted) {
      setState(() {
        _meds = list;
        _loading = false;
      });
    }
  }

  Future<void> _showRefillDialog(Medication med) async {
    final isEn = widget.language == 'en';
    final controller = TextEditingController(text: '10');
    final added = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEn ? 'Refill Stock' : 'Tambah Stok Obat'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            labelText: isEn
                ? 'Amount to add (${med.unit})'
                : 'Jumlah tambahan (${med.unit})',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isEn ? 'Cancel' : 'Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final val = int.tryParse(controller.text.trim()) ?? 0;
              Navigator.pop(ctx, val);
            },
            child: Text(isEn ? 'Add' : 'Simpan'),
          ),
        ],
      ),
    );

    if (added != null && added > 0 && med.id != null) {
      await DbHelper.instance.refillStock(med.id!, added);
      await reload();
      widget.onRefresh();
    }
  }

  Future<void> _confirmDelete(Medication med) async {
    final isEn = widget.language == 'en';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEn ? 'Delete Permanently?' : 'Hapus Permanen?'),
        content: Text(
          isEn
              ? 'Delete ${med.name} and all its history?'
              : 'Hapus ${med.name} beserta seluruh riwayat jadwalnya?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isEn ? 'Cancel' : 'Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isEn ? 'Delete' : 'Hapus',
                style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (ok == true && med.id != null) {
      await NotifService.instance.cancelSeries(med.id!);
      await DbHelper.instance.deleteMedicationPermanently(med.id!);
      await reload();
      widget.onRefresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEn = widget.language == 'en';
    final textColor = widget.isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = widget.isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.only(top: 12.0),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  isEn ? 'Medication History' : 'Riwayat Pengobatan',
                  style: TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800, color: textColor),
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _meds.isEmpty
                      ? Center(
                          child: Text(
                            isEn
                                ? 'No medications saved yet.'
                                : 'Belum ada daftar obat tersimpan.',
                            style: TextStyle(color: subColor, fontSize: 15),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
                          itemCount: _meds.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 14),
                          itemBuilder: (context, index) {
                            final med = _meds[index];
                            final doseText = med.dose % 1 == 0
                                ? med.dose.toInt().toString()
                                : med.dose.toString();
// Hapus baris 161
// Hapus baris 211 (dead code sudah tidak ada dalam potongan yang terbaca)

                            return LiquidGlassCard(
                              isDark: widget.isDark,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF4FD1C5).withValues(alpha: 0.16),
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                        child: Icon(
                                          med.isLiquid ? Icons.water_drop_rounded : Icons.medication_rounded,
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
                                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: textColor),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${med.timeStr} • $doseText ${med.unit} • ${med.instruction}',
                                              style: TextStyle(fontSize: 13, color: subColor),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );

    return SafeArea(
      bottom: false,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _meds.isEmpty
              ? Center(
                  child: Text(
                    isEn
                        ? 'No medications saved yet.'
                        : 'Belum ada daftar obat tersimpan.',
                    style: TextStyle(color: subColor, fontSize: 15),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
                  itemCount: _meds.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    final med = _meds[index];
                    final doseText = med.dose % 1 == 0
                        ? med.dose.toInt().toString()
                        : med.dose.toString();
                    final outOfStock = med.stock <= 0;

                    return LiquidGlassCard(
                      isDark: widget.isDark,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF4FD1C5)
                                      .withValues(alpha: 0.16),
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
                                      '${med.timeStr} • $doseText ${med.unit} • ${med.instruction}',
                                      style: TextStyle(
                                          fontSize: 13, color: subColor),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            outOfStock
                                ? (isEn
                                    ? 'Out of stock / Completed'
                                    : 'Stok habis / Selesai')
                                : (isEn
                                    ? 'Remaining stock: ${med.stock} ${med.unit}'
                                    : 'Sisa stok: ${med.stock} ${med.unit}'),
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: outOfStock
                                  ? const Color(0xFFFF766C)
                                  : const Color(0xFF4FD1C5),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _showRefillDialog(med),
                                  icon: const Icon(Icons.add_circle_outline,
                                      size: 18),
                                  label: Text(
                                      isEn ? 'Refill (+Stock)' : 'Isi Ulang'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF4FD1C5),
                                    side: const BorderSide(
                                        color: Color(0xFF4FD1C5)),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _confirmDelete(med),
                                  icon: const Icon(Icons.delete_outline_rounded,
                                      size: 18),
                                  label: Text(isEn ? 'Delete' : 'Hapus'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFFFF766C),
                                    side: const BorderSide(
                                        color: Color(0xFFFF766C)),
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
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
                },
              ),
    );
  }
}

            ),
          ],
        ),
      ),
    );

                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/db_helper.dart';
import '../models/medication.dart';
import '../services/notif_service.dart';

class AddMedSheet extends StatefulWidget {
  final bool isDark;
  final String language;
  final Medication? existingMedication;
  final VoidCallback onSaved;

  const AddMedSheet({
    super.key,
    required this.isDark,
    required this.language,
    this.existingMedication,
    required this.onSaved,
  });

  @override
  State<AddMedSheet> createState() => _AddMedSheetState();
}

class _AddMedSheetState extends State<AddMedSheet> {
  final _nameController = TextEditingController();
  final _doseController = TextEditingController(text: '1');
  final _stockController = TextEditingController(text: '10');
  final _customInstructionController = TextEditingController();

  String _selectedForm = 'Tablet';
  String _selectedInstruction = 'Sesudah makan';
  TimeOfDay _selectedTime = const TimeOfDay(hour: 8, minute: 0);
  bool _isSaving = false;

  final List<String> _forms = [
    'Tablet',
    'Kapsul',
    'Sirup',
    'Tetes',
    'Puyer / Sachet',
  ];

  List<String> get _translatedForms => widget.language == 'en'
      ? ['Tablet', 'Capsule', 'Syrup', 'Drops', 'Powder / Sachet']
      : _forms;

  final List<String> _instructions = [
    'Sesudah makan',
    'Sebelum makan',
    'Saat makan',
    'Sebelum tidur',
    'Kocok dahulu',
    'Kustom',
  ];

  List<String> get _translatedInstructions => widget.language == 'en'
      ? ['After meal', 'Before meal', 'With meal', 'Before sleep', 'Shake well', 'Custom']
      : _instructions;

  String get _unitForForm {
    switch (_selectedForm) {
      case 'Kapsul':
        return 'kapsul';
      case 'Sirup':
        return 'ml';
      case 'Tetes':
        return 'tetes';
      case 'Puyer / Sachet':
        return 'sachet';
      default:
        return 'tablet';
    }
  }

  @override
  void initState() {
    super.initState();
    final med = widget.existingMedication;
    if (med != null) {
      _nameController.text = med.name;
      _selectedForm = _forms.contains(med.form) ? med.form : 'Tablet';
      _doseController.text =
          med.dose % 1 == 0 ? med.dose.toInt().toString() : med.dose.toString();
      _stockController.text = med.stock.toString();
      if (_instructions.contains(med.instruction)) {
        _selectedInstruction = med.instruction;
      } else {
        _selectedInstruction = 'Kustom';
        _customInstructionController.text = med.instruction;
      }
      final parts = med.timeStr.split(':');
      _selectedTime = TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 8,
        minute: int.tryParse(parts[1]) ?? 0,
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _doseController.dispose();
    _stockController.dispose();
    _customInstructionController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.language == 'en'
                ? 'Please enter medication name'
                : 'Nama obat wajib diisi',
          ),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final dose = double.tryParse(_doseController.text.replaceAll(',', '.')) ?? 1.0;
      final stock = int.tryParse(_stockController.text.trim()) ?? 10;
      final instruction = (_selectedInstruction == 'Kustom' || _selectedInstruction == 'Custom')
          ? (_customInstructionController.text.trim().isEmpty
              ? 'Sesudah makan'
              : _customInstructionController.text.trim())
          : _selectedInstruction;
      final timeStr =
          '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}';

      final existing = widget.existingMedication;
      if (existing != null && existing.id != null) {
        final updated = Medication(
          id: existing.id,
          name: name,
          form: _selectedForm,
          dose: dose,
          unit: _unitForForm,
          stock: stock,
          instruction: instruction,
          timeStr: timeStr,
          startDate: existing.startDate,
          totalDoses: stock > 0 ? stock : existing.totalDoses,
        );
        await DbHelper.instance.updateMedication(updated);
        await NotifService.instance.cancelSeries(existing.id!);
        
        widget.onSaved();
        if (mounted) Navigator.pop(context);

        await NotifService.instance.scheduleMedicationSeries(
          medicationId: existing.id!,
          name: updated.name,
          doseSummary: '${updated.dose} ${updated.unit} • ${updated.instruction}',
          timeStr: updated.timeStr,
          startDateStr: updated.startDate,
          totalDoses: updated.totalDoses,
          isLiquid: updated.isLiquid,
        );
      } else {
        final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
        final newMed = Medication(
          name: name,
          form: _selectedForm,
          dose: dose,
          unit: _unitForForm,
          stock: stock,
          instruction: instruction,
          timeStr: timeStr,
          startDate: todayStr,
          totalDoses: stock > 0 ? stock : 1,
        );
        final medId =
            await DbHelper.instance.insertMedicationWithSchedules(newMed);
        
        widget.onSaved();
        if (mounted) Navigator.pop(context);

        await NotifService.instance.scheduleMedicationSeries(
          medicationId: medId,
          name: newMed.name,
          doseSummary: '${newMed.dose} ${newMed.unit} • ${newMed.instruction}',
          timeStr: newMed.timeStr,
          startDateStr: newMed.startDate,
          totalDoses: newMed.totalDoses,
          isLiquid: newMed.isLiquid,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEn = widget.language == 'en';
    final isEdit = widget.existingMedication != null;
    final bgColor = widget.isDark ? const Color(0xFF0F172A) : Colors.white;
    final textColor = widget.isDark ? Colors.white : const Color(0xFF0F172A);
    final fieldFill =
        widget.isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);
    final borderCol =
        widget.isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1);

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        32,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isEdit
                      ? (isEn ? 'Edit Medication' : 'Ubah Pengingat Obat')
                      : (isEn ? 'Add Medication' : 'Tambah Pengingat Obat'),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, color: textColor),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              isEn ? 'Dosage Form' : 'Pilih Bentuk Sediaan',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _translatedForms.map((form) {
                final selected = _selectedForm == form;
                return ChoiceChip(
                  label: Text(form),
                  selected: selected,
                  selectedColor: const Color(0xFF4FD1C5),
                  backgroundColor: fieldFill,
                  labelStyle: TextStyle(
                    color: selected ? const Color(0xFF0F172A) : textColor,
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide(
                    color: selected ? const Color(0xFF4FD1C5) : borderCol,
                  ),
                  onSelected: (_) => setState(() => _selectedForm = form),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Text(
              isEn ? 'Medication Name' : 'Nama Obat',
              style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _nameController,
              style: TextStyle(color: textColor),
              decoration: InputDecoration(
                hintText: isEn ? 'e.g. Paracetamol 500mg' : 'Contoh: Paracetamol 500mg',
                hintStyle: TextStyle(color: textColor.withValues(alpha: 0.45)),
                filled: true,
                fillColor: fieldFill,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: borderCol),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: borderCol),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEn ? 'Dose ($_unitForForm)' : 'Dosis ($_unitForForm)',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, color: textColor),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _doseController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        style: TextStyle(color: textColor),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: fieldFill,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: borderCol),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: borderCol),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEn ? 'Initial Stock' : 'Jumlah Stok / Dosis',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, color: textColor),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _stockController,
                        keyboardType: TextInputType.number,
                        style: TextStyle(color: textColor),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: fieldFill,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: borderCol),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: borderCol),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              isEn ? 'Instructions' : 'Aturan Pakai',
              style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _translatedInstructions.map((inst) {
                final selected = _selectedInstruction == inst;
                return ChoiceChip(
                  label: Text(inst),
                  selected: selected,
                  selectedColor: const Color(0xFF4FD1C5),
                  backgroundColor: fieldFill,
                  labelStyle: TextStyle(
                    color: selected ? const Color(0xFF0F172A) : textColor,
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide(
                    color: selected ? const Color(0xFF4FD1C5) : borderCol,
                  ),
                  onSelected: (_) =>
                      setState(() => _selectedInstruction = inst),
                );
              }).toList(),
            ),
            if (_selectedInstruction == 'Custom' || _selectedInstruction == 'Kustom') ...[
              const SizedBox(height: 8),
              TextField(
                controller: _customInstructionController,
                style: TextStyle(color: textColor),
                decoration: InputDecoration(
                  hintText: isEn
                      ? 'Enter custom instructions...'
                      : 'Tulis aturan pakai kustom...',
                  hintStyle:
                      TextStyle(color: textColor.withValues(alpha: 0.45)),
                  filled: true,
                  fillColor: fieldFill,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: borderCol),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: borderCol),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              isEn ? 'Reminder Time' : 'Jam Pengingat',
              style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: _pickTime,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: fieldFill,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderCol),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    const Icon(Icons.access_time_rounded,
                        color: Color(0xFF4FD1C5)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF766C),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        isEdit
                            ? (isEn ? 'Save Changes' : 'Simpan Perubahan')
                            : (isEn ? 'Save Schedule' : 'Simpan Pengingat'),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
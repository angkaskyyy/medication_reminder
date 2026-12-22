import 'about_screen.dart';

import 'package:flutter/material.dart';
import '../services/notif_service.dart';
import '../theme/app_theme.dart';

class SettingsTab extends StatelessWidget {
  final bool isDark;
  final ValueChanged<bool> onThemeChanged;
  final String language;
  final ValueChanged<String> onLanguageChanged;

  const SettingsTab({
    super.key,
    required this.isDark,
    required this.onThemeChanged,
    required this.language,
    required this.onLanguageChanged,
  });

  Future<void> _testNotification(
    BuildContext context, {
    required int id,
    required String title,
    required String body,
    required bool isLiquid,
  }) async {
    final target = DateTime.now().add(const Duration(seconds: 5));
    await NotifService.instance.scheduleAt(
      id: id,
      name: title,
      doseSummary: body,
      timeStr: 'Test',
      scheduledDateTime: target,
      isLiquid: isLiquid,
      language: language,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            language == 'en'
                ? 'Test "$title" will appear in 5 seconds'
                : 'Notifikasi "$title" akan muncul dalam 5 detik',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEn = language == 'en';
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final inactiveBg =
        isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
        children: [
          LiquidGlassCard(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEn ? 'Appearance Theme' : 'Tema Tampilan',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: textColor),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _choiceBtn(
                        label: isEn ? 'Dark' : 'Gelap',
                        selected: isDark,
                        inactiveBg: inactiveBg,
                        textColor: textColor,
                        onTap: () => onThemeChanged(true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _choiceBtn(
                        label: isEn ? 'Light' : 'Terang',
                        selected: !isDark,
                        inactiveBg: inactiveBg,
                        textColor: textColor,
                        onTap: () => onThemeChanged(false),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          LiquidGlassCard(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bahasa / Language',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: textColor),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _choiceBtn(
                        label: 'Indonesia',
                        selected: !isEn,
                        inactiveBg: inactiveBg,
                        textColor: textColor,
                        onTap: () => onLanguageChanged('id'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _choiceBtn(
                        label: 'English',
                        selected: isEn,
                        inactiveBg: inactiveBg,
                        textColor: textColor,
                        onTap: () => onLanguageChanged('en'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          LiquidGlassCard(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEn ? 'Testing & System' : 'Pengujian & Sistem',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: textColor),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _testNotification(
                          context,
                          id: 9991,
                          title: isEn ? 'Liquid Test' : 'Tes Obat Cair',
                          body: '5 ml • Kocok dahulu',
                          isLiquid: true,
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF4FD1C5),
                          side: const BorderSide(color: Color(0xFF4FD1C5)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text(isEn ? 'Test Liquid' : 'Tes Cair'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _testNotification(
                          context,
                          id: 9992,
                          title: isEn ? 'Solid Test' : 'Tes Obat Padat',
                          body: '1 Tablet • Sesudah makan',
                          isLiquid: false,
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF4FD1C5),
                          side: const BorderSide(color: Color(0xFF4FD1C5)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text(isEn ? 'Test Solid' : 'Tes Padat'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _choiceBtn({
    required String label,
    required bool selected,
    required Color inactiveBg,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF3B82F6) : inactiveBg,
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : textColor,
          ),
        ),
      ),
    );
  }
}
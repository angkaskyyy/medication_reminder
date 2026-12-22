import 'package:flutter/material.dart';
import 'about_screen.dart';
import '../services/notif_service.dart';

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

  void _showLanguageBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: const Text('Indonesia'),
            onTap: () {
              onLanguageChanged('id');
              Navigator.pop(context);
            },
          ),
          ListTile(
            title: const Text('English'),
            onTap: () {
              onLanguageChanged('en');
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  void _showThemeBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(language == 'en' ? 'Light' : 'Terang'),
            onTap: () {
              onThemeChanged(false);
              Navigator.pop(context);
            },
          ),
          ListTile(
            title: Text(language == 'en' ? 'Dark' : 'Gelap'),
            onTap: () {
              onThemeChanged(true);
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  void _showTestNotificationBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(language == 'en' ? 'Liquid Test' : 'Tes Cair'),
            onTap: () {
              _testNotification(context, id: 9991, title: language == 'en' ? 'Liquid Test' : 'Tes Obat Cair', body: '5 ml • Kocok dahulu', isLiquid: true);
              Navigator.pop(context);
            },
          ),
          ListTile(
            title: Text(language == 'en' ? 'Solid Test' : 'Tes Padat'),
            onTap: () {
              _testNotification(context, id: 9992, title: language == 'en' ? 'Solid Test' : 'Tes Obat Padat', body: '1 Tablet • Sesudah makan', isLiquid: false);
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEn = language == 'en';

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
                  isEn ? 'Settings' : 'Pengaturan',
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _buildMenuCard(
                    context,
                    icon: Icons.dark_mode_rounded,
                    title: isEn ? 'Appearance Theme' : 'Tema Tampilan',
                    subtitle: isDark ? (isEn ? 'Dark' : 'Gelap') : (isEn ? 'Light' : 'Terang'),
                    onTap: () => _showThemeBottomSheet(context),
                  ),
                  _buildMenuCard(
                    context,
                    icon: Icons.language_rounded,
                    title: isEn ? 'Language' : 'Bahasa',
                    subtitle: isEn ? 'English' : 'Indonesia',
                    onTap: () => _showLanguageBottomSheet(context),
                  ),
                  _buildMenuCard(
                    context,
                    icon: Icons.notifications_active_rounded,
                    title: isEn ? 'Notification Test' : 'Tes Notifikasi',
                    subtitle: isEn ? 'Test liquid/solid' : 'Tes cair/padat',
                    onTap: () => _showTestNotificationBottomSheet(context),
                  ),
                  _buildMenuCard(
                    context,
                    icon: Icons.info_outline_rounded,
                    title: isEn ? 'About App' : 'Tentang Aplikasi',
                    subtitle: 'v0.1.beta1',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => AboutScreen(isDark: isDark, language: language)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuCard(BuildContext context, {required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}

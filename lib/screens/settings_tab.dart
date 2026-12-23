import 'package:flutter/material.dart';
import 'about_screen.dart';
import '../services/notif_service.dart';
import '../services/drive_backup_service.dart';

class SettingsTab extends StatefulWidget {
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

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  @override
  void initState() {
    super.initState();
    DriveBackupService.instance.signInSilently();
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
              widget.onLanguageChanged('id');
              Navigator.pop(context);
            },
          ),
          ListTile(
            title: const Text('English'),
            onTap: () {
              widget.onLanguageChanged('en');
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
            title: Text(widget.language == 'en' ? 'Light' : 'Terang'),
            onTap: () {
              widget.onThemeChanged(false);
              Navigator.pop(context);
            },
          ),
          ListTile(
            title: Text(widget.language == 'en' ? 'Dark' : 'Gelap'),
            onTap: () {
              widget.onThemeChanged(true);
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
            title: Text(widget.language == 'en' ? 'Liquid Test' : 'Tes Cair'),
            onTap: () async {
              Navigator.pop(context);
              await NotifService.instance.showInstantTest(
                isLiquid: true,
                language: widget.language,
              );
            },
          ),
          ListTile(
            title: Text(widget.language == 'en' ? 'Solid Test' : 'Tes Padat'),
            onTap: () async {
              Navigator.pop(context);
              await NotifService.instance.showInstantTest(
                isLiquid: false,
                language: widget.language,
              );
            },
          ),
        ],
      ),
    );
  }
  void _showDriveBackupBottomSheet(BuildContext context) {
    final isEn = widget.language == 'en';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => AnimatedBuilder(
        animation: DriveBackupService.instance,
        builder: (context, _) {
          final driveService = DriveBackupService.instance;
          final user = driveService.currentUser;
          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isEn ? 'Google Drive Backup' : 'Cadangan Google Drive',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (user != null) ...[
                  Text(isEn ? 'Signed in as: ${user.email}' : 'Masuk sebagai: ${user.email}'),
                  if (driveService.lastBackupTime != null)
                    Text('${isEn ? 'Last backup' : 'Cadangan terakhir'}: ${driveService.lastBackupTime}'),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: driveService.isLoading
                        ? null
                        : () async {
                            try {
                              await driveService.backupData();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isEn
                                          ? 'Backup successful!'
                                          : 'Cadangan berhasil!',
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isEn
                                          ? 'Backup failed: $e'
                                          : 'Gagal mencadangkan: $e',
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                    icon: const Icon(Icons.cloud_upload_rounded),
                    label: Text(isEn ? 'Backup Now' : 'Cadangkan Sekarang'),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: driveService.isLoading
                        ? null
                        : () async {
                            try {
                              await driveService.restoreData();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isEn
                                          ? 'Restore successful!'
                                          : 'Pemulihan berhasil!',
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isEn
                                          ? 'Restore failed: $e'
                                          : 'Gagal memulihkan: $e',
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                    icon: const Icon(Icons.cloud_download_rounded),
                    label: Text(isEn ? 'Restore Data' : 'Pulihkan Data'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: driveService.isLoading ? null : () => driveService.signOut(),
                    child: Text(isEn ? 'Sign Out' : 'Keluar'),
                  ),
                ] else ...[
                  Text(isEn ? 'Not connected to Google Drive' : 'Belum terhubung ke Google Drive'),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: driveService.isLoading
                        ? null
                        : () async {
                            try {
                              await driveService.signIn();
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Sign in failed: $e')),
                                );
                              }
                            }
                          },
                    icon: const Icon(Icons.login_rounded),
                    label: Text(isEn ? 'Sign in with Google' : 'Masuk dengan Google'),
                  ),
                ],
                if (driveService.isLoading) ...[
                  const SizedBox(height: 16),
                  const Center(child: CircularProgressIndicator()),
                ],
              ],
            ),
          );
        },
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final isEn = widget.language == 'en';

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
                    subtitle: widget.isDark
                        ? (isEn ? 'Dark' : 'Gelap')
                        : (isEn ? 'Light' : 'Terang'),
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
                    icon: Icons.cloud_sync_rounded,
                    title: isEn ? 'Cloud Backup (Drive)' : 'Cadangan Cloud (Drive)',
                    subtitle: isEn ? 'Backup and restore data' : 'Cadangkan dan pulihkan data',
                    onTap: () => _showDriveBackupBottomSheet(context),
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
                      MaterialPageRoute(
                        builder: (_) => AboutScreen(
                          isDark: widget.isDark,
                          language: widget.language,
                        ),
                      ),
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

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutScreen extends StatelessWidget {
  final bool isDark;
  final String language;

  const AboutScreen({
    super.key,
    required this.isDark,
    required this.language,
  });

  @override
  Widget build(BuildContext context) {
    final isEn = language == 'en';
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final secondaryColor = isDark ? Colors.grey[400] : Colors.grey[600];

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF020617) : Colors.white,
      appBar: AppBar(
        title: Text(isEn ? 'About Medication Reminder' : 'Tentang Medication Reminder'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.asset('assets/icon/logo.png', width: 96, height: 96),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              "Medication Reminder",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
            const SizedBox(height: 8),
            Text("Version 0.1.beta1", style: TextStyle(color: secondaryColor)),
            Text("Build 1", style: TextStyle(color: secondaryColor)),
            const SizedBox(height: 16),
            Text(
              "2026 Will Be Sky Project by Atma Anantara",
              style: TextStyle(color: secondaryColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.update_rounded),
              title: Text(isEn ? 'Check for updates' : 'Periksa pembaruan'),
              trailing: const Icon(Icons.open_in_new_rounded),
              onTap: () async {
                final url = Uri.parse('https://github.com/angkaskyyy/medical_reminder/releases');
                if (await canLaunchUrl(url)) {
                  await launchUrl(url, mode: LaunchMode.externalApplication);
                }
              },
            ),
            const Divider(),
          ],
        ),
      ),
    );
  }
}

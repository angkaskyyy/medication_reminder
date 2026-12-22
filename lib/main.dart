import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'services/notif_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppController.load();
  await NotifService.instance.init();
  runApp(const MedicalReminderApp());
}

class MedicalReminderApp extends StatelessWidget {
  const MedicalReminderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppController.isDark,
      builder: (context, isDark, _) {
        return MaterialApp(
          title: 'Medication Reminder',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            brightness: isDark ? Brightness.dark : Brightness.light,
            useMaterial3: true,
          ),
          home: const HomeScreen(),
        );
      },
    );
  }
}
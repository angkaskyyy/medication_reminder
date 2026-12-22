import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../models/medication.dart';
import '../theme/app_theme.dart';
import '../widgets/add_med_sheet.dart';
import 'home_tab.dart';
import 'meds_tab.dart';
import 'settings_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  DateTime _selectedDate = DateTime.now();
  List<DoseSchedule> _schedules = [];
  double _adherenceRate = 100.0;
  final GlobalKey<MedsTabState> _medsKey = GlobalKey<MedsTabState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    final list = await DbHelper.instance.getSchedulesByDate(_selectedDate);
    final rate = await DbHelper.instance.getAdherenceRate();
    _medsKey.currentState?.reload();
    if (mounted) {
      setState(() {
        _schedules = list;
        _adherenceRate = rate;
      });
    }
  }

  Future<void> _editUserName(bool isDark, String language) async {
    final controller =
        TextEditingController(text: AppController.userName.value);
    final isEn = language == 'en';
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEn ? 'Edit Profile Name' : 'Ubah Nama Profil'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: isEn ? 'Enter your name' : 'Masukkan nama Anda',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isEn ? 'Cancel' : 'Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: Text(isEn ? 'Save' : 'Simpan'),
          ),
        ],
      ),
    );
    if (newName != null) {
      await AppController.setUserName(newName);
    }
  }

  void _openAddSheet(bool isDark, String language) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddMedSheet(
        isDark: isDark,
        language: language,
        onSaved: _loadData,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppController.isDark,
      builder: (context, isDark, _) {
        return ValueListenableBuilder<String>(
          valueListenable: AppController.language,
          builder: (context, language, _) {
            return ValueListenableBuilder<String>(
              valueListenable: AppController.userName,
              builder: (context, userName, _) {
                final bgGradient = isDark
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF090E1A), Color(0xFF111C33)],
                      )
                    : const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFF1F5F9), Color(0xFFE2E8F0)],
                      );

                return Scaffold(
                  body: Container(
                    decoration: BoxDecoration(gradient: bgGradient),
                    child: Stack(
                      children: [
                        IndexedStack(
                          index: _currentIndex,
                          children: [
                            HomeTab(
                              isDark: isDark,
                              language: language,
                              selectedDate: _selectedDate,
                              onDateSelected: (d) {
                                setState(() => _selectedDate = d);
                                _loadData();
                              },
                              schedules: _schedules,
                              adherenceRate: _adherenceRate,
                              userName: userName,
                              onEditName: () => _editUserName(isDark, language),
                              onRefresh: _loadData,
                            ),
                            MedsTab(
                              key: _medsKey,
                              isDark: isDark,
                              language: language,
                              onRefresh: _loadData,
                            ),
                            SettingsTab(
                              isDark: isDark,
                              onThemeChanged: (val) =>
                                  AppController.setDark(val),
                              language: language,
                              onLanguageChanged: (val) =>
                                  AppController.setLanguage(val),
                            ),
                          ],
                        ),

                        // Floating Pill Bottom Navigation Bar
                        Positioned(
                          left: 20,
                          right: 20,
                          bottom: 16,
                          child: LiquidGlassCard(
                            isDark: isDark,
                            borderRadius: 40,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                IconButton(
                                  onPressed: () =>
                                      setState(() => _currentIndex = 0),
                                  icon: Icon(
                                    Icons.home_rounded,
                                    size: 28,
                                    color: _currentIndex == 0
                                        ? const Color(0xFF4FD1C5)
                                        : (isDark
                                            ? Colors.white54
                                            : Colors.black54),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => _openAddSheet(isDark, language),
                                  child: Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFF766C),
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFFFF766C)
                                              .withValues(alpha: 0.4),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(Icons.add_rounded,
                                        color: Colors.white, size: 30),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () {
                                    _medsKey.currentState?.reload();
                                    setState(() => _currentIndex = 1);
                                  },
                                  icon: Icon(
                                    Icons.medication_rounded,
                                    size: 28,
                                    color: _currentIndex == 1
                                        ? const Color(0xFF4FD1C5)
                                        : (isDark
                                            ? Colors.white54
                                            : Colors.black54),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () =>
                                      setState(() => _currentIndex = 2),
                                  icon: Icon(
                                    Icons.settings_rounded,
                                    size: 28,
                                    color: _currentIndex == 2
                                        ? const Color(0xFF4FD1C5)
                                        : (isDark
                                            ? Colors.white54
                                            : Colors.black54),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
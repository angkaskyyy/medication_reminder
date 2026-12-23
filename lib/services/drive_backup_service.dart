import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import '../database/db_helper.dart';
import '../services/notif_service.dart';

class DriveUser {
  final String email;
  DriveUser({required this.email});
}

class DriveBackupService extends ChangeNotifier {
  DriveBackupService._();
  static final DriveBackupService instance = DriveBackupService._();

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['https://www.googleapis.com/auth/drive.appdata'],
  );

  DriveUser? _currentUser;
  DriveUser? get currentUser => _currentUser;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _lastBackupTime;
  String? get lastBackupTime => _lastBackupTime;

  Future<void> signInSilently() async {
    _isLoading = true;
    notifyListeners();
    try {
      final account = await _googleSignIn.signInSilently();
      if (account != null) {
        _currentUser = DriveUser(email: account.email);
      } else {
        _currentUser = null;
      }
    } catch (e) {
      debugPrint('Error in signInSilently: $e');
      _currentUser = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signIn() async {
    _isLoading = true;
    notifyListeners();
    try {
      GoogleSignInAccount? account = await _googleSignIn.signIn();
      if (account == null) {
        _isLoading = false;
        notifyListeners();
        return false;
      }



      _currentUser = DriveUser(email: account.email);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error in signIn: $e');
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _googleSignIn.signOut();
      _currentUser = null;
      _lastBackupTime = null;
    } catch (e) {
      debugPrint('Error in signOut: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<drive.DriveApi> _getDriveApi() async {
    final httpClient = await _googleSignIn.authenticatedClient();
    if (httpClient == null) {
      throw Exception('Failed to obtain authenticated HTTP client from Google Sign-In.');
    }
    return drive.DriveApi(httpClient);
  }
  Future<void> backupData() async {
    _isLoading = true;
    notifyListeners();
    try {
      final db = await DbHelper.instance.database;
      final medicationsRows = await db.query('medications');
      final schedulesRows = await db.query('schedules');

      final backupMap = {
        'version': 1,
        'timestamp': DateTime.now().toIso8601String(),
        'medications': medicationsRows,
        'schedules': schedulesRows,
      };

      final jsonString = jsonEncode(backupMap);
      final bytes = utf8.encode(jsonString);

      final driveApi = await _getDriveApi();

      final fileList = await driveApi.files.list(
        spaces: 'appDataFolder',
        q: "name = 'medication_backup.json' and trashed = false",
        $fields: 'files(id, name)',
      );

      final media = drive.Media(Stream.value(bytes), bytes.length);

      if (fileList.files != null && fileList.files!.isNotEmpty) {
        final fileId = fileList.files!.first.id!;
        final updateFile = drive.File();
        updateFile.name = 'medication_backup.json';
        await driveApi.files.update(updateFile, fileId, uploadMedia: media);
      } else {
        final newFile = drive.File();
        newFile.name = 'medication_backup.json';
        newFile.parents = ['appDataFolder'];
        await driveApi.files.create(newFile, uploadMedia: media);
      }

      _lastBackupTime = DateTime.now().toString();
    } catch (e) {
      debugPrint('Error in backupData: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> restoreData() async {
    _isLoading = true;
    notifyListeners();
    try {
      final driveApi = await _getDriveApi();

      final fileList = await driveApi.files.list(
        spaces: 'appDataFolder',
        q: "name = 'medication_backup.json' and trashed = false",
        $fields: 'files(id, name)',
      );

      if (fileList.files == null || fileList.files!.isEmpty) {
        throw Exception('Backup file (medication_backup.json) not found in Google Drive appDataFolder.');
      }

      final fileId = fileList.files!.first.id!;

      final media = await driveApi.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;

      final dataStream = media.stream;
      final bytes = await dataStream.fold<List<int>>([], (buffer, chunk) => buffer..addAll(chunk));
      final jsonString = utf8.decode(bytes);
      final backupDataMap = jsonDecode(jsonString) as Map<String, dynamic>;

      final medicationsList = backupDataMap['medications'] as List<dynamic>? ?? [];
      final schedulesList = backupDataMap['schedules'] as List<dynamic>? ?? [];

      final db = await DbHelper.instance.database;
      await db.transaction((txn) async {
        await txn.delete('schedules');
        await txn.delete('medications');

        for (final medMap in medicationsList) {
          final map = Map<String, dynamic>.from(medMap as Map);
          await txn.insert('medications', map);
        }

        for (final schMap in schedulesList) {
          final map = Map<String, dynamic>.from(schMap as Map);
          await txn.insert('schedules', map);
        }
      });

      final allMeds = await DbHelper.instance.getAllMedications();
      for (final med in allMeds) {
        if (med.id != null) {
          await NotifService.instance.cancelSeries(med.id!);
          await NotifService.instance.scheduleMedicationSeries(
            medicationId: med.id!,
            name: med.name,
            doseSummary: '${med.dose} ${med.unit} • ${med.instruction}',
            timeStr: med.timeStr,
            startDateStr: med.startDate,
            totalDoses: med.totalDoses,
            isLiquid: med.isLiquid,
          );
        }
      }

      _lastBackupTime = DateTime.now().toString();
    } catch (e) {
      debugPrint('Error in restoreData: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}




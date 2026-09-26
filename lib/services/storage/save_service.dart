import 'dart:convert';
import 'package:flutter/foundation.dart' show ValueNotifier, kIsWeb;
import 'package:latlong2/latlong.dart';
import 'package:path/path.dart' show join;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class SaveService {
  static const String _savedJourneysKey = 'saved_journeys';
  static const String _databaseName = 'thirty_more_meters.db';
  static const String _tableName = 'journeys';
  static const String _settingsTableName = 'settings';
  static Database? _database;

  /// Bumps whenever journeys are saved, updated or deleted so screens can
  /// reload their data.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static void _bumpRevision() => revision.value++;

  static Future<Database> _getDatabase() async {
    if (_database != null) {
      final version = await _database!.getVersion();
      if (version == 6) return _database!;
      await _database!.close();
      _database = null;
    }

    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, _databaseName);

    _database = await openDatabase(
      path,
      version: 6,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            timestamp TEXT NOT NULL,
            durationSeconds INTEGER NOT NULL,
            distanceMeters REAL NOT NULL DEFAULT 0,
            pathPoints TEXT NOT NULL,
            rawPath TEXT NOT NULL,
            markers TEXT NOT NULL,
            achievements TEXT NOT NULL DEFAULT '[]'
          )
        ''');
        await _createSettingsTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 3) {
          await _ensureAchievementsColumn(db);
        }
        if (oldVersion < 4) {
          await _ensureRawPathColumn(db);
        }
        if (oldVersion < 5) {
          await _ensureDistanceMetersColumn(db);
        }
        if (oldVersion < 6) {
          await _createSettingsTable(db);
        }
      },
    );
    return _database!;
  }

  static Future<void> _createSettingsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_settingsTableName (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _ensureAchievementsColumn(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info($_tableName)');
    final hasAchievements = columns.any((column) {
      return column['name'] == 'achievements';
    });

    if (!hasAchievements) {
      await db.execute(
        "ALTER TABLE $_tableName ADD COLUMN achievements TEXT NOT NULL DEFAULT '[]'",
      );
    }
  }

  static Future<void> _ensureRawPathColumn(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info($_tableName)');
    final hasRawPath = columns.any((column) {
      return column['name'] == 'rawPath';
    });

    if (!hasRawPath) {
      await db.execute(
        "ALTER TABLE $_tableName ADD COLUMN rawPath TEXT NOT NULL DEFAULT '[]'",
      );
    }
  }

  static Future<void> _ensureDistanceMetersColumn(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info($_tableName)');
    final hasDistance = columns.any((column) {
      return column['name'] == 'distanceMeters';
    });

    if (!hasDistance) {
      await db.execute(
        "ALTER TABLE $_tableName ADD COLUMN distanceMeters REAL NOT NULL DEFAULT 0",
      );
    }
  }

  static Future<bool> saveJourney({
    required List<LatLng> pathPoints,
    List<LatLng> rawPath = const [],
    required Duration duration,
    double distanceMeters = 0,
    List<MarkerData> markers = const [],
    List<String> achievements = const <String>[],
  }) async {
    final journey = {
      'timestamp': DateTime.now().toIso8601String(),
      'durationSeconds': duration.inSeconds,
      'distanceMeters': distanceMeters,
      'pathPoints': pathPoints
          .map((p) => {'lat': p.latitude, 'lng': p.longitude})
          .toList(),
      'rawPath': rawPath
          .map((p) => {'lat': p.latitude, 'lng': p.longitude})
          .toList(),
      'markers': markers
          .map(
            (m) => {
              'lat': m.point.latitude,
              'lng': m.point.longitude,
              'label': m.label,
            },
          )
          .toList(),
      'achievements': achievements.toList(),
    };

    if (kIsWeb) {
      journey['id'] = DateTime.now().millisecondsSinceEpoch;
      final saved = await _saveJourneyWeb(journey);
      if (saved) _bumpRevision();
      return saved;
    }

    final db = await _getDatabase();
    final id = await db.insert(_tableName, {
      'timestamp': journey['timestamp'],
      'durationSeconds': journey['durationSeconds'],
      'distanceMeters': journey['distanceMeters'],
      'pathPoints': jsonEncode(journey['pathPoints']),
      'rawPath': jsonEncode(journey['rawPath']),
      'markers': jsonEncode(journey['markers']),
      'achievements': jsonEncode(journey['achievements']),
    });
    if (id > 0) _bumpRevision();
    return id > 0;
  }

  static Future<bool> _saveJourneyWeb(Map<String, dynamic> journey) async {
    final prefs = await SharedPreferences.getInstance();
    final journeys = prefs.getStringList(_savedJourneysKey) ?? [];
    journeys.add(jsonEncode(journey));
    return await prefs.setStringList(_savedJourneysKey, journeys);
  }

  static Future<List<Map<String, dynamic>>> loadJourneys() async {
    if (kIsWeb) {
      return _loadJourneysWeb();
    }

    final db = await _getDatabase();
    final rows = await db.query(_tableName, orderBy: 'id DESC');

    return rows.map((row) {
      return {
        'id': row['id'] as int,
        'timestamp': row['timestamp'] as String,
        'durationSeconds': row['durationSeconds'] as int,
        'distanceMeters': row['distanceMeters'] as double? ?? 0,
        'pathPoints': jsonDecode(row['pathPoints'] as String),
        'rawPath': jsonDecode(row['rawPath'] as String? ?? '[]'),
        'markers': jsonDecode(row['markers'] as String),
        'achievements': jsonDecode(row['achievements'] as String? ?? '[]'),
      };
    }).toList();
  }

  static Future<List<Map<String, dynamic>>> _loadJourneysWeb() async {
    final prefs = await SharedPreferences.getInstance();
    final journeys = prefs.getStringList(_savedJourneysKey) ?? [];
    return journeys.map((j) => jsonDecode(j) as Map<String, dynamic>).toList();
  }

  static Future<bool> updateJourney(
    int id, {
    required String timestamp,
    required List<LatLng> pathPoints,
    List<LatLng> rawPath = const [],
    required Duration duration,
    double distanceMeters = 0,
    List<MarkerData> markers = const [],
    List<String> achievements = const <String>[],
  }) async {
    final journey = {
      'timestamp': timestamp,
      'durationSeconds': duration.inSeconds,
      'distanceMeters': distanceMeters,
      'pathPoints': pathPoints
          .map((p) => {'lat': p.latitude, 'lng': p.longitude})
          .toList(),
      'rawPath': rawPath
          .map((p) => {'lat': p.latitude, 'lng': p.longitude})
          .toList(),
      'markers': markers
          .map(
            (m) => {
              'lat': m.point.latitude,
              'lng': m.point.longitude,
              'label': m.label,
            },
          )
          .toList(),
      'achievements': achievements.toList(),
    };

    if (kIsWeb) {
      final updated = await _updateJourneyWeb(id, journey);
      if (updated) _bumpRevision();
      return updated;
    }

    final db = await _getDatabase();
    final count = await db.update(
      _tableName,
      {
        'timestamp': journey['timestamp'],
        'durationSeconds': journey['durationSeconds'],
        'distanceMeters': journey['distanceMeters'],
        'pathPoints': jsonEncode(journey['pathPoints']),
        'rawPath': jsonEncode(journey['rawPath']),
        'markers': jsonEncode(journey['markers']),
        'achievements': jsonEncode(journey['achievements']),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    if (count > 0) _bumpRevision();
    return count > 0;
  }

  static Future<bool> _updateJourneyWeb(
    int id,
    Map<String, dynamic> journey,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final journeys = prefs.getStringList(_savedJourneysKey) ?? [];
    var found = false;
    final updated = journeys.map((j) {
      final decoded = jsonDecode(j) as Map<String, dynamic>;
      if (decoded['id'] == id) {
        found = true;
        decoded['timestamp'] = journey['timestamp'];
        decoded['durationSeconds'] = journey['durationSeconds'];
        decoded['distanceMeters'] = journey['distanceMeters'];
        decoded['pathPoints'] = journey['pathPoints'];
        decoded['rawPath'] = journey['rawPath'];
        decoded['markers'] = journey['markers'];
        decoded['achievements'] = journey['achievements'];
        return jsonEncode(decoded);
      }
      return j;
    }).toList();
    if (!found) return false;
    return await prefs.setStringList(_savedJourneysKey, updated);
  }

  static Future<void> deleteJourney(int id) async {
    final prefs = await SharedPreferences.getInstance();
    final journeys = prefs.getStringList(_savedJourneysKey) ?? [];
    if (kIsWeb) {
      journeys.removeWhere((j) {
        final decoded = jsonDecode(j) as Map<String, dynamic>;
        return decoded['id'] == id;
      });
      await prefs.setStringList(_savedJourneysKey, journeys);
      _bumpRevision();
      return;
    }

    final db = await _getDatabase();
    await db.delete(_tableName, where: 'id = ?', whereArgs: [id]);
    _bumpRevision();
  }

  /// Reads a single settings value from the DB (SharedPreferences on web).
  static Future<String?> getSetting(String key) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('db_setting_$key');
    }
    final db = await _getDatabase();
    final rows = await db.query(
      _settingsTableName,
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  static Future<void> setSetting(String key, String value) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('db_setting_$key', value);
      return;
    }
    final db = await _getDatabase();
    await db.insert(_settingsTableName, {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}

class MarkerData {
  final LatLng point;
  final String label;

  const MarkerData({required this.point, required this.label});
}

import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:latlong2/latlong.dart';
import 'package:path/path.dart' show join;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class SaveService {
  static const String _savedJourneysKey = 'saved_journeys';
  static const String _databaseName = 'thirty_more_meters.db';
  static const String _tableName = 'journeys';
  static Database? _database;

  static Future<Database> _getDatabase() async {
    if (_database != null) return _database!;

    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, _databaseName);

    _database = await openDatabase(
      path,
      version: 3,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            timestamp TEXT NOT NULL,
            durationSeconds INTEGER NOT NULL,
            pathPoints TEXT NOT NULL,
            markers TEXT NOT NULL,
            achievements TEXT NOT NULL DEFAULT '[]'
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 3) {
          await _ensureAchievementsColumn(db);
        }
      },
    );
    return _database!;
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

  static Future<bool> saveJourney({
    required List<LatLng> pathPoints,
    required Duration duration,
    List<MarkerData> markers = const [],
    Set<String> achievements = const <String>{},
  }) async {
    final journey = {
      'timestamp': DateTime.now().toIso8601String(),
      'durationSeconds': duration.inSeconds,
      'pathPoints': pathPoints
          .map((p) => {'lat': p.latitude, 'lng': p.longitude})
          .toList(),
      'markers': markers
          .map((m) => {'lat': m.point.latitude, 'lng': m.point.longitude, 'label': m.label})
          .toList(),
      'achievements': achievements.toList(),
    };

    if (kIsWeb) {
      return _saveJourneyWeb(journey);
    }

    final db = await _getDatabase();
    final id = await db.insert(
      _tableName,
      {
        'timestamp': journey['timestamp'],
        'durationSeconds': journey['durationSeconds'],
        'pathPoints': jsonEncode(journey['pathPoints']),
        'markers': jsonEncode(journey['markers']),
        'achievements': jsonEncode(journey['achievements']),
      },
    );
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
    final rows = await db.query(
      _tableName,
      orderBy: 'id DESC',
    );

    return rows.map((row) {
      return {
        'id': row['id'] as int,
        'timestamp': row['timestamp'] as String,
        'durationSeconds': row['durationSeconds'] as int,
        'pathPoints': jsonDecode(row['pathPoints'] as String),
        'markers': jsonDecode(row['markers'] as String),
        'achievements': jsonDecode(row['achievements'] as String? ?? '[]'),
      };
    }).toList();
  }

  static Future<List<Map<String, dynamic>>> _loadJourneysWeb() async {
    final prefs = await SharedPreferences.getInstance();
    final journeys = prefs.getStringList(_savedJourneysKey) ?? [];
    return journeys
        .map((j) => jsonDecode(j) as Map<String, dynamic>)
        .toList();
  }

  static Future<void> deleteJourney(int id) async {
    if (kIsWeb) {
      // Web journeys are not keyed by id; this is a no-op for now.
      return;
    }

    final db = await _getDatabase();
    await db.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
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

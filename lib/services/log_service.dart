import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// File-backed app logger for mobile + a SharedPreferences-backed fallback
/// for web. Also mirrors everything to [debugPrint] so `adb logcat -s flutter`
/// still works when a device is connected.
class LogService {
  static const String _fileName = 'app_log.txt';
  static const String _webKey = 'app_log_web_v1';
  static const int _maxFileBytes = 500 * 1024;
  static const int _maxWebLines = 500;

  static File? _file;
  static Future<void> _queue = Future.value();
  static final List<String> _webBuffer = [];

  /// Initializes the file target on mobile. Safe to call multiple times.
  static Future<void> init() async {
    if (kIsWeb) return;
    _queue = _queue.then((_) async {
      try {
        final dir = await getApplicationDocumentsDirectory();
        _file = File('${dir.path}/$_fileName');
        if (await _file!.exists() && await _file!.length() > _maxFileBytes) {
          await _trim();
        }
      } catch (e) {
        debugPrint('LogService init failed: $e');
      }
    });
    await _queue;
  }

  /// Appends [message] to the log. Never throws.
  static void log(String message) {
    final line = '[${_formatTime(DateTime.now())}] $message';
    debugPrint(line);

    if (kIsWeb) {
      _webBuffer.add(line);
      if (_webBuffer.length > _maxWebLines) {
        _webBuffer.removeRange(0, _webBuffer.length - _maxWebLines);
      }
      _queue = _queue.then((_) async {
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setStringList(_webKey, _webBuffer);
        } catch (_) {}
      });
      return;
    }

    if (_file == null) {
      _queue = _queue.then((_) => init());
    }
    _queue = _queue.then((_) async {
      try {
        await _file!.writeAsString('$line\n', mode: FileMode.append);
      } catch (e) {
        debugPrint('LogService write failed: $e');
      }
    });
  }

  /// Returns the log contents. On web returns the in-memory/persisted buffer.
  static Future<String> readLogs() async {
    await _queue;
    if (kIsWeb) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final lines = prefs.getStringList(_webKey);
        if (lines != null && lines.isNotEmpty) return lines.join('\n');
      } catch (_) {}
      return _webBuffer.join('\n');
    }

    if (_file == null || !await _file!.exists()) return '';
    try {
      return await _file!.readAsString();
    } catch (e) {
      return 'LogService read failed: $e';
    }
  }

  /// Clears the log.
  static Future<void> clear() async {
    if (kIsWeb) {
      _webBuffer.clear();
      _queue = _queue.then((_) async {
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove(_webKey);
        } catch (_) {}
      });
      return _queue;
    }

    _queue = _queue.then((_) async {
      try {
        if (await _file?.exists() ?? false) await _file!.delete();
      } catch (e) {
        debugPrint('LogService clear failed: $e');
      }
    });
    return _queue;
  }

  /// Absolute path to the log file, or `null` on web / if not initialized.
  static Future<String?> filePath() async {
    await _queue;
    if (kIsWeb || _file == null) return null;
    return _file!.path;
  }

  static Future<void> _trim() async {
    try {
      final lines = await _file!.readAsLines();
      final keep = lines.length > _maxWebLines * 4
          ? lines.sublist(lines.length - _maxWebLines * 4)
          : lines;
      await _file!.writeAsString('${keep.join('\n')}\n');
    } catch (e) {
      debugPrint('LogService trim failed: $e');
    }
  }

  static String _formatTime(DateTime time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    final s = time.second.toString().padLeft(2, '0');
    final ms = time.millisecond.toString().padLeft(3, '0');
    return '$h:$m:$s.$ms';
  }
}

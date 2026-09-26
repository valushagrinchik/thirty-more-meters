import 'dart:io' show Directory;

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cache/flutter_map_cache.dart';
import 'package:http_cache_file_store/http_cache_file_store.dart';
import 'package:path_provider/path_provider.dart';

TileProvider? _tileProvider;

TileProvider get mapTileProvider => _tileProvider ?? NetworkTileProvider();

Future<void> initMapTileCache() async {
  if (kIsWeb) return;
  try {
    final dir = await getTemporaryDirectory();
    final cacheDir = Directory('${dir.path}/map_tiles');
    await cacheDir.create(recursive: true);
    _tileProvider = CachedTileProvider(
      store: FileCacheStore(cacheDir.path),
      maxStale: const Duration(days: 30),
    );
  } catch (e, st) {
    debugPrint('Failed to initialize map tile cache: $e\n$st');
    _tileProvider = null;
  }
}

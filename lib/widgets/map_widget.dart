import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:thirty_more_meters/services/map/building_service.dart';
import 'package:thirty_more_meters/services/map/map_tile_provider.dart';

class PathSegment {
  final List<LatLng> points;
  final Color color;
  final double strokeWidth;

  const PathSegment({
    required this.points,
    required this.color,
    this.strokeWidth = 2.5,
  });
}

class MapWidget extends StatelessWidget {
  final MapController mapController;
  final LatLng? currentLocation;
  final List<LatLng> pathPoints;
  final List<LatLng> rawPath;
  final List<PathSegment> pathSegments;
  final List<PathSegment> rawSegments;
  final List<Marker> customMarkers;
  final List<BuildingPolygon> buildings;
  final VoidCallback? onCenterLocation;
  final VoidCallback? onMapReady;
  final void Function(LatLng point)? onMapTap;
  final void Function(LatLng point)? onMapLongPress;
  final int? interactiveFlags;
  final bool showBaseMap;
  final CameraFit? initialCameraFit;

  const MapWidget({
    super.key,
    required this.mapController,
    required this.currentLocation,
    this.pathPoints = const [],
    this.rawPath = const [],
    this.pathSegments = const [],
    this.rawSegments = const [],
    required this.customMarkers,
    this.buildings = const [],
    this.onCenterLocation,
    this.onMapReady,
    this.onMapTap,
    this.onMapLongPress,
    this.interactiveFlags,
    this.showBaseMap = true,
    this.initialCameraFit,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        FlutterMap(
          mapController: mapController,
          options: MapOptions(
            initialCenter: currentLocation ?? const LatLng(37.7749, -122.4194),
            initialZoom: 15.0,
            initialCameraFit: initialCameraFit,
            onMapReady: () => onMapReady?.call(),
            onTap: (tapPosition, point) {
              onMapTap?.call(point);
            },
            onLongPress: (tapPosition, point) {
              onMapLongPress?.call(point);
            },
            interactionOptions: interactiveFlags != null
                ? InteractionOptions(flags: interactiveFlags!)
                : const InteractionOptions(),
          ),
          children: [
            if (showBaseMap)
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.thirty_more_meters',
                tileProvider: mapTileProvider,
                additionalOptions: {
                  'User-Agent': 'ThirtyMoreMeters/1.0 (Flutter Map App)',
                },
              ),
            if (buildings.isNotEmpty)
              PolygonLayer(
                polygonCulling: true,
                polygons: buildings.map((b) {
                  return Polygon(
                    points: b.points,
                    color: Theme.of(
                      context,
                    ).colorScheme.secondary.withAlpha(0x22),
                    borderColor: Theme.of(context).colorScheme.secondary,
                    borderStrokeWidth: 1.0,
                  );
                }).toList(),
              ),
            if (currentLocation != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: currentLocation!,
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.location_on,
                      color: Theme.of(context).colorScheme.primary,
                      size: 40,
                    ),
                  ),
                ],
              ),
            PolylineLayer(
              polylines: [
                for (final segment in rawSegments)
                  if (segment.points.isNotEmpty)
                    Polyline(
                      points: segment.points,
                      strokeWidth: 1.0,
                      color: segment.color,
                    ),
                for (final segment in pathSegments)
                  if (segment.points.isNotEmpty)
                    Polyline(
                      points: segment.points,
                      strokeWidth: segment.strokeWidth,
                      color: segment.color,
                    ),
                if (rawPath.isNotEmpty)
                  Polyline(
                    points: rawPath,
                    strokeWidth: 1.0,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                if (pathPoints.isNotEmpty)
                  Polyline(
                    points: pathPoints,
                    strokeWidth: 2.0,
                    color: Theme.of(context).colorScheme.primary,
                  ),
              ],
            ),
            if (customMarkers.isNotEmpty) MarkerLayer(markers: customMarkers),
          ],
        ),
        // Achievement badge - moved to safe area
        // if (achievementService?.achievements.isNotEmpty ?? false)
        //   Positioned(
        //     right: 16,
        //     top: MediaQuery.of(context).padding.top + 16,
        //     child: Container(
        //       padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        //       decoration: BoxDecoration(
        //         color: Colors.amber,
        //         borderRadius: BorderRadius.circular(20),
        //         boxShadow: [
        //           BoxShadow(
        //             color: Colors.amber.withOpacity(0.5),
        //             spreadRadius: 2,
        //             blurRadius: 8,
        //           ),
        //         ],
        //       ),
        //       child: Row(
        //         mainAxisSize: MainAxisSize.min,
        //         children: [
        //           const Icon(Icons.emoji_events, color: Colors.white, size: 20),
        //           const SizedBox(width: 4),
        //           Text(
        //             '${achievementService?.achievements.length}',
        //             style: const TextStyle(
        //               color: Colors.white,
        //               fontWeight: FontWeight.bold,
        //             ),
        //           ),
        //         ],
        //       ),
        //     ),
        //   ),
        // Center button on map - sits above the bottom panel.
        if (onCenterLocation != null)
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton(
              heroTag: null,
              mini: true,
              onPressed: onCenterLocation,
              backgroundColor: Colors.blue,
              child: const Icon(
                Icons.my_location,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
      ],
    );
  }
}

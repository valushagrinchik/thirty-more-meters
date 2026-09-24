import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:thirty_more_meters/services/building_service.dart';

class MapWidget extends StatelessWidget {
  final MapController mapController;
  final LatLng? currentLocation;
  final List<LatLng> pathPoints;
  final List<LatLng> rawPath;
  final List<Marker> customMarkers;
  final List<BuildingPolygon> buildings;
  final VoidCallback? onCenterLocation;
  final void Function(LatLng point)? onMapTap;
  final void Function(LatLng point)? onMapLongPress;
  final int? interactiveFlags;

  const MapWidget({
    super.key,
    required this.mapController,
    required this.currentLocation,
    required this.pathPoints,
    this.rawPath = const [],
    required this.customMarkers,
    this.buildings = const [],
    this.onCenterLocation,
    this.onMapTap,
    this.onMapLongPress,
    this.interactiveFlags,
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
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.thirty_more_meters',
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
                    color: Colors.orange.withAlpha(0x22),
                    borderColor: Colors.orange,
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
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.red,
                      size: 40,
                    ),
                  ),
                ],
              ),
            PolylineLayer(
              polylines: [
                if (rawPath.isNotEmpty)
                  Polyline(
                    points: rawPath,
                    strokeWidth: 2.0,
                    color: Colors.grey,
                  ),
                if (pathPoints.isNotEmpty)
                  Polyline(
                    points: pathPoints,
                    strokeWidth: 4.0,
                    color: Colors.blue,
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

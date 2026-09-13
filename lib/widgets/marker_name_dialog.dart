import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

void showMarkerNameDialog(
  BuildContext context, {
  required LatLng? currentLocation,
  required void Function(LatLng, String) onAddMarker,
}) {
  final controller = TextEditingController();

  showDialog(
    context: context,
    barrierColor: Colors.black.withOpacity(0.5),
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              spreadRadius: 5,
              blurRadius: 15,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Add Marker',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'You\'ve been stationary for 30+ seconds. Would you like to add a marker here?',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Marker label',
                hintText: 'e.g., Rest stop, Interesting place',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text('Skip'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (controller.text.isNotEmpty && currentLocation != null) {
                      onAddMarker(currentLocation, controller.text);
                    }
                    Navigator.of(context).pop();
                  },
                  child: const Text('Add Marker'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

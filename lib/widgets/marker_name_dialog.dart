import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:thirty_more_meters/l10n/app_strings.dart';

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
            Text(
              S.tr('addMarker'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(S.tr('markerPrompt'), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: S.tr('markerLabel'),
                hintText: S.tr('markerHint'),
                border: const OutlineInputBorder(),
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
                  child: Text(S.tr('skip')),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (controller.text.isNotEmpty && currentLocation != null) {
                      onAddMarker(currentLocation, controller.text);
                    }
                    Navigator.of(context).pop();
                  },
                  child: Text(S.tr('addMarker')),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

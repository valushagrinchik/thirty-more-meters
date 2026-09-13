import 'package:flutter/material.dart';

class PermissionPlate extends StatelessWidget {
  final VoidCallback onPressed;

  const PermissionPlate({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.location_disabled, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text(
            'Location permission required',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text('Please grant location permission to use tracking'),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onPressed,
            child: const Text('Grant Permission'),
          ),
        ],
      ),
    );
  }
}

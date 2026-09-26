import 'package:flutter/material.dart';
import 'package:thirty_more_meters/l10n/app_strings.dart';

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
          Text(
            S.tr('locationRequired'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(S.tr('grantPermissionMsg')),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onPressed,
            child: Text(S.tr('grantPermission')),
          ),
        ],
      ),
    );
  }
}

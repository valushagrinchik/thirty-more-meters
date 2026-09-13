import 'package:flutter/material.dart';

class JourneysLink extends StatelessWidget {
  final VoidCallback onPressed;

  const JourneysLink({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 16,
      right: 16,
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(8),
        color: Colors.white,
        child: IconButton(
          icon: const Icon(Icons.list, color: Colors.blue),
          tooltip: 'Saved Journeys',
          onPressed: onPressed,
        ),
      ),
    );
  }
}

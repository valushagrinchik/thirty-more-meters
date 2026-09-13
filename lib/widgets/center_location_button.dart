import 'package:flutter/material.dart';

class CenterLocationButton extends StatelessWidget {
  final VoidCallback onPressed;

  const CenterLocationButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 72,
      right: 16,
      child: FloatingActionButton(
        mini: true,
        onPressed: onPressed,
        backgroundColor: Colors.blue,
        child: const Icon(Icons.my_location, color: Colors.white, size: 20),
      ),
    );
  }
}

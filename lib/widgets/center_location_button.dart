import 'package:flutter/material.dart';

class CenterLocationButton extends StatelessWidget {
  final VoidCallback onPressed;

  const CenterLocationButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: MediaQuery.of(context).padding.bottom + 16,
      right: 16,
      child: FloatingActionButton(
        heroTag: null,
        mini: true,
        onPressed: onPressed,
        backgroundColor: Theme.of(context).colorScheme.secondary,
        child: Icon(
          Icons.my_location,
          color: Theme.of(context).colorScheme.onSecondary,
          size: 20,
        ),
      ),
    );
  }
}

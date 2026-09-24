import 'package:flutter/material.dart';
import 'package:thirty_more_meters/pages/log_viewer_page.dart';

class LogsButton extends StatelessWidget {
  const LogsButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 128,
      right: 16,
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(8),
        color: Colors.white,
        child: IconButton(
          icon: const Icon(Icons.description_outlined, color: Colors.blue),
          tooltip: 'Logs',
          onPressed: () {
            Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const LogViewerPage()));
          },
        ),
      ),
    );
  }
}

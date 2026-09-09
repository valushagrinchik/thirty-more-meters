import 'package:flutter/material.dart';
import 'package:thirty_more_meters/services/save_service.dart';
import 'journey_detail_page.dart';

class JourneysListPage extends StatelessWidget {
  const JourneysListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved Journeys')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: SaveService.loadJourneys(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final journeys = snapshot.data ?? [];
          if (journeys.isEmpty) {
            return const Center(child: Text('No saved journeys yet'));
          }

          return ListView.builder(
            itemCount: journeys.length,
            itemBuilder: (context, index) {
              final journey = journeys[index];
              final dateTime = _formatDateTime(journey['timestamp'] as String? ?? '');
              final duration = Duration(seconds: journey['durationSeconds'] as int? ?? 0);
              final points = (journey['pathPoints'] as List<dynamic>? ?? []).length;
              final achievements = (journey['achievements'] as List<dynamic>? ?? []).length;

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  leading: const Icon(Icons.map, color: Colors.blue),
                  title: Text(dateTime),
                  subtitle: Text(
                    '${_formatDuration(duration)} · $points points · $achievements achievements',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => JourneyDetailPage(journey: journey),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _formatDateTime(String iso) {
    if (iso.isEmpty) return 'Unknown date';
    final dt = DateTime.parse(iso).toLocal();
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final year = dt.year;
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day.$month.$year $hour:$minute';
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (duration.inHours > 0) {
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }
}

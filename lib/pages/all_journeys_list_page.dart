import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:thirty_more_meters/l10n/app_strings.dart';
import 'package:thirty_more_meters/pages/edit_journey_page.dart';
import 'package:thirty_more_meters/services/storage/save_service.dart';
import 'journey_detail_page.dart';

class AllJourneysListPage extends StatefulWidget {
  const AllJourneysListPage({super.key});

  @override
  State<AllJourneysListPage> createState() => _AllJourneysListPageState();
}

class _AllJourneysListPageState extends State<AllJourneysListPage> {
  late Future<List<Map<String, dynamic>>> _journeysFuture;

  @override
  void initState() {
    super.initState();
    _journeysFuture = SaveService.loadJourneys();
  }

  void _reload() {
    setState(() {
      _journeysFuture = SaveService.loadJourneys();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.tr('allJourneys'))),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _journeysFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final journeys = snapshot.data ?? [];
          if (journeys.isEmpty) {
            return Center(child: Text(S.tr('noJourneys')));
          }

          return ListView.builder(
            itemCount: journeys.length,
            itemBuilder: (context, index) {
              final journey = journeys[index];
              final dateTime = _formatDateTime(
                journey['timestamp'] as String? ?? '',
              );
              final duration = Duration(
                seconds: journey['durationSeconds'] as int? ?? 0,
              );
              final points =
                  (journey['pathPoints'] as List<dynamic>? ?? []).length;
              final id = journey['id'];

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  leading: const Icon(Icons.map, color: Colors.blue),
                  title: Text(dateTime),
                  subtitle: Text(
                    '${_formatDuration(duration)} · $points ${S.pluralPoints(points)}',
                  ),
                  trailing: id != null
                      ? PopupMenuButton<String>(
                          onSelected: (value) =>
                              _onMenuSelected(context, value, journey),
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text(S.tr('edit')),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(S.tr('delete')),
                            ),
                          ],
                        )
                      : const Icon(Icons.chevron_right),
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

  Future<void> _onMenuSelected(
    BuildContext context,
    String value,
    Map<String, dynamic> journey,
  ) async {
    final id = journey['id'] as int?;
    if (id == null) return;

    if (value == 'edit') {
      final updated = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => EditJourneyPage(
            journeyId: id,
            timestamp: journey['timestamp'] as String?,
            pathPoints: _decodePoints(journey['pathPoints']),
            rawPath: _decodePoints(journey['rawPath']),
            markers: _decodeMarkers(journey['markers']),
            achievements: _decodeStrings(journey['achievements']),
            duration: Duration(
              seconds: journey['durationSeconds'] as int? ?? 0,
            ),
          ),
        ),
      );
      if (updated == true) _reload();
    } else if (value == 'delete') {
      await SaveService.deleteJourney(id);
      _reload();
    }
  }

  List<LatLng> _decodePoints(dynamic data) {
    final points = data as List<dynamic>? ?? [];
    return points.map((p) {
      final point = p as Map<String, dynamic>;
      return LatLng(point['lat'] as double, point['lng'] as double);
    }).toList();
  }

  List<MarkerData> _decodeMarkers(dynamic data) {
    final markers = data as List<dynamic>? ?? [];
    return markers.map((m) {
      final marker = m as Map<String, dynamic>;
      return MarkerData(
        point: LatLng(marker['lat'] as double, marker['lng'] as double),
        label: marker['label'] as String? ?? '',
      );
    }).toList();
  }

  List<String> _decodeStrings(dynamic data) {
    final list = data as List<dynamic>? ?? [];
    return list.cast<String>();
  }

  String _formatDateTime(String iso) {
    if (iso.isEmpty) return S.tr('unknownDate');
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

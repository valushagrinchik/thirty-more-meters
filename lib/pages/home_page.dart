import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:latlong2/latlong.dart';
import 'package:thirty_more_meters/l10n/app_strings.dart';
import 'package:thirty_more_meters/pages/today_routes_page.dart';
import 'package:thirty_more_meters/services/storage/profile_service.dart';
import 'package:thirty_more_meters/services/storage/save_service.dart';
import 'package:thirty_more_meters/services/storage/settings_service.dart';
import 'package:thirty_more_meters/utils/path_metrics.dart';

class HomePage extends StatefulWidget {
  final VoidCallback? onShowJourneys;
  final VoidCallback? onStartWalk;
  final VoidCallback? onOpenSettings;

  const HomePage({
    super.key,
    this.onShowJourneys,
    this.onStartWalk,
    this.onOpenSettings,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<List<Map<String, dynamic>>> _journeysFuture;
  final _journeyDays = <DateTime>{};

  @override
  void initState() {
    super.initState();
    _journeysFuture = _loadJourneys();
    SaveService.revision.addListener(_reload);
  }

  Future<List<Map<String, dynamic>>> _loadJourneys() async {
    final journeys = await SaveService.loadJourneys();
    _journeyDays
      ..clear()
      ..addAll(
        journeys.map((j) {
          final dt =
              DateTime.tryParse(j['timestamp'] as String? ?? '')?.toLocal() ??
              DateTime(1970);
          return DateTime(dt.year, dt.month, dt.day);
        }),
      );
    return journeys;
  }

  void _reload() {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase != SchedulerPhase.idle) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _reload());
      return;
    }
    setState(() {
      _journeysFuture = _loadJourneys();
    });
  }

  @override
  void dispose() {
    SaveService.revision.removeListener(_reload);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _journeysFuture,
          builder: (context, snapshot) {
            final journeys = snapshot.data ?? [];
            final todayJourneys = _todayJourneys(journeys);
            final totalSeconds = todayJourneys.fold<int>(
              0,
              (sum, j) => sum + ((j['durationSeconds'] as num?)?.toInt() ?? 0),
            );
            final totalMeters = todayJourneys.fold<double>(
              0,
              (sum, j) => sum + _journeyDistance(j),
            );

            return ValueListenableBuilder<int>(
              valueListenable: SettingsService().dailyGoalMinutes,
              builder: (context, goalMinutes, _) {
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildHeader(context),
                    const SizedBox(height: 12),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: _buildProfileCard(context)),
                          const SizedBox(width: 12),
                          Expanded(child: _buildStartCard(context)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildTodayCard(context, todayJourneys.length, totalMeters),
                    const SizedBox(height: 12),
                    _buildWalkingCard(context, totalSeconds, goalMinutes),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  DateTime _selectedDate = DateTime.now();

  List<Map<String, dynamic>> _todayJourneys(
    List<Map<String, dynamic>> journeys,
  ) {
    final day = _selectedDate;
    return journeys.where((j) {
      final dt = DateTime.tryParse(j['timestamp'] as String? ?? '')?.toLocal();
      if (dt == null) return false;
      return dt.year == day.year && dt.month == day.month && dt.day == day.day;
    }).toList();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    var initial = _selectedDate.isAfter(now) ? now : _selectedDate;
    bool Function(DateTime)? predicate;
    if (_journeyDays.isNotEmpty) {
      predicate = (d) =>
          _journeyDays.contains(DateTime(d.year, d.month, d.day));
      if (!predicate(initial)) {
        initial = _journeyDays.reduce((a, b) => a.isAfter(b) ? a : b);
      }
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: now,
      selectableDayPredicate: predicate,
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  double _journeyDistance(Map<String, dynamic> journey) {
    final stored = (journey['distanceMeters'] as num?)?.toDouble() ?? 0;
    if (stored > 0) return stored;
    return PathMetrics.totalDistance(_decodePoints(journey['pathPoints']));
  }

  List<LatLng> _decodePoints(dynamic data) {
    final points = data as List<dynamic>? ?? [];
    return points.map((p) {
      final point = p as Map<String, dynamic>;
      return LatLng(
        (point['lat'] as num).toDouble(),
        (point['lng'] as num).toDouble(),
      );
    }).toList();
  }

  Widget _card({required Widget child}) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.secondaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }

  Widget _buildTodayCard(BuildContext context, int walks, double totalMeters) {
    final day = _selectedDate;
    final date =
        '${day.day.toString().padLeft(2, '0')}.'
        '${day.month.toString().padLeft(2, '0')}.${day.year}';
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  S.tr('exploring'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.map_outlined),
                tooltip: S.tr('routesFor', {'date': date}),
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TodayRoutesPage(date: _selectedDate),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 4),
          InkWell(
            onTap: _pickDate,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(date, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(width: 4),
                Icon(
                  Icons.calendar_month_outlined,
                  size: 14,
                  color: Theme.of(context).colorScheme.outline,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '$walks ${S.pluralWalks(walks)} · ${S.formatDistance(totalMeters)}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset('assets/icon.png', width: 72, height: 72),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Thirty more meters',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontFamily: 'CormorantGaramond',
                  fontWeight: FontWeight.bold,
                  color: scheme.primary,
                ),
              ),
              Text('More walks', style: Theme.of(context).textTheme.bodyMedium),
              Text(
                'More moments',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProfileCard(BuildContext context) {
    final profile = ProfileService();
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ValueListenableBuilder<String>(
                      valueListenable: profile.petName,
                      builder: (context, name, _) {
                        return Text(
                          name.isEmpty ? S.tr('personalInfo') : name,
                          style: Theme.of(context).textTheme.titleLarge,
                        );
                      },
                    ),
                  ],
                ),
              ),
              if (widget.onOpenSettings != null)
                Transform.translate(
                  offset: const Offset(6, 0),
                  child: IconButton(
                    icon: const Icon(Icons.settings_outlined),
                    tooltip: S.tr('settingsTitle'),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: widget.onOpenSettings,
                  ),
                ),
            ],
          ),
          ValueListenableBuilder<DateTime?>(
            valueListenable: profile.birthDate,
            builder: (context, birth, _) {
              return Text(
                birth == null ? S.tr('notSet') : _formatAge(birth),
                style: Theme.of(context).textTheme.bodySmall,
              );
            },
          ),
        ],
      ),
    );
  }

  String _formatAge(DateTime birth) {
    final now = DateTime.now();
    var years = now.year - birth.year;
    var months = now.month - birth.month;
    if (months < 0 || (months == 0 && now.day < birth.day)) {
      years--;
      months += 12;
    }
    if (now.day < birth.day && months > 0) months--;
    if (years < 0) return S.tr('notSet');
    if (years == 0) return '$months ${S.tr('monthsAbbr')}';
    if (months == 0) return '$years ${S.tr('yearsAbbr')}';
    return '$years ${S.tr('yearsAbbr')} $months ${S.tr('monthsAbbr')}';
  }

  Widget _buildStartCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _card(
      child: Center(
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: widget.onStartWalk,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(Icons.pets, size: 80, color: scheme.primary),
              Padding(
                padding: const EdgeInsets.only(top: 36),
                child: Text(
                  S.tr('start'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: scheme.onPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWalkingCard(
    BuildContext context,
    int walkedSeconds,
    int goalMinutes,
  ) {
    final goalSeconds = goalMinutes * 60;
    final progress = goalSeconds > 0 ? walkedSeconds / goalSeconds : 0.0;
    final scheme = Theme.of(context).colorScheme;
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  S.tr('walking'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (widget.onShowJourneys != null)
                IconButton(
                  icon: const Icon(Icons.map_outlined),
                  tooltip: S.tr('routesMap'),
                  visualDensity: VisualDensity.compact,
                  onPressed: widget.onShowJourneys,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _formatDuration(Duration(seconds: walkedSeconds)),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            '${S.tr('goal')}: ${S.formatGoal(goalMinutes)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          _buildProgressSlider(progress, scheme),
        ],
      ),
    );
  }

  Widget _buildProgressSlider(double progress, ColorScheme scheme) {
    const handleWidth = 40.0;
    const handleSize = 24.0;
    final clamped = progress.clamp(0.0, 1.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final trackWidth = constraints.maxWidth;
        final x = (trackWidth * clamped - handleWidth / 2).clamp(
          0.0,
          trackWidth - handleWidth,
        );
        return SizedBox(
          height: 64,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 40,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: 8,
                    child: Stack(
                      children: [
                        Container(color: scheme.surfaceContainerHighest),
                        FractionallySizedBox(
                          widthFactor: clamped,
                          child: Container(color: scheme.primary),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: x,
                top: -3,
                width: handleWidth,
                height: 40,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Icon(
                    Icons.pets,
                    size: handleSize,
                    color: scheme.primary,
                  ),
                ),
              ),
              Positioned(
                left: x,
                top: 51,
                width: handleWidth,
                child: Text(
                  '${(progress * 100).round()}%',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    height: 1.0,
                    color: scheme.primary,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    if (duration.inHours > 0) {
      return '$hours:$minutes';
    }
    return '$minutes ${S.tr('unitMinAbbr')}';
  }
}

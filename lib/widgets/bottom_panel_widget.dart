import 'package:flutter/material.dart';
import 'package:thirty_more_meters/services/auth_service.dart';
import 'package:thirty_more_meters/services/achievement_service.dart';
import 'package:thirty_more_meters/models/achievement_model.dart';

class _BottomPanelConstants {
  static const double cornerRadius = 20.0;
  static const double panelHeightPercentage = 0.35;
  static const double padding = 10.0;
  static const double trackingStatusPadding = 8.0;
  static const double buttonSize = 40.0;
  static const double buttonSpacing = 8.0;
  static const double rowSpacing = 12.0;
  static const double achievementCardWidth = 100.0;
  static const double achievementCardHeight = 80.0;
  static const double achievementCardPadding = 8.0;
  static const double achievementIconSize = 32.0;
  
  static const Color backgroundColor = Colors.white;
  static const Color trackingColor = Colors.red;
  static const Color stoppedColor = Colors.green;
  static const Color shadowColor = Colors.black;
  static const double shadowOpacity = 0.1;
  static const double shadowSpreadRadius = 1.0;
  static const double shadowBlurRadius = 5.0;
}

class BottomPanelWidget extends StatelessWidget {
  final bool isTracking;
  final Duration trackingDuration;
  final VoidCallback onStartStopTracking;
  final String userName;
  final Set<String> achievements;

  const BottomPanelWidget({
    super.key,
    required this.isTracking,
    required this.trackingDuration,
    required this.onStartStopTracking,
    required this.userName,
    required this.achievements,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(_BottomPanelConstants.cornerRadius),
      ),
      child: Container(
        constraints: BoxConstraints(
          minHeight: MediaQuery.of(context).size.height * _BottomPanelConstants.panelHeightPercentage,
        ),
        decoration: BoxDecoration(
          color: _BottomPanelConstants.backgroundColor,
          boxShadow: [
            BoxShadow(
              color: _BottomPanelConstants.shadowColor.withOpacity(_BottomPanelConstants.shadowOpacity),
              spreadRadius: _BottomPanelConstants.shadowSpreadRadius,
              blurRadius: _BottomPanelConstants.shadowBlurRadius,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(_BottomPanelConstants.padding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Welcome, $userName!',
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.left,
                    ),
                  ),
                  if (isTracking)
                    _TrackingStatusWidget(
                      icon: Icons.location_searching,
                      duration: _formatDuration(trackingDuration),
                      color: _BottomPanelConstants.trackingColor,
                    ),
                  if (!isTracking && trackingDuration.inSeconds > 0)
                    _TrackingStatusWidget(
                      icon: Icons.check_circle,
                      duration: _formatDuration(trackingDuration),
                      color: _BottomPanelConstants.stoppedColor,
                    ),
                  const SizedBox(width: _BottomPanelConstants.buttonSpacing),
                  SizedBox(
                    width: _BottomPanelConstants.buttonSize,
                    height: _BottomPanelConstants.buttonSize,
                    child: ElevatedButton(
                      onPressed: onStartStopTracking,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isTracking ? _BottomPanelConstants.trackingColor : _BottomPanelConstants.stoppedColor,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Icon(
                        isTracking ? Icons.stop : Icons.play_arrow,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: _BottomPanelConstants.rowSpacing),
              _buildAchievementItems(),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    String hours = twoDigits(duration.inHours);
    String minutes = twoDigits(duration.inMinutes.remainder(60));
    String seconds = twoDigits(duration.inSeconds.remainder(60));
    if (duration.inHours > 0) {
      return '$hours:$minutes:$seconds';
    } else {
      return '$minutes:$seconds';
    }
  }

  Widget _buildAchievementItems() {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.amber),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.emoji_events, color: Colors.amber, size: 20),
              const SizedBox(width: 8),
              const Text('Achievements', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              Text(
                '${achievements.length}',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.amber),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (achievements.isNotEmpty)
            SizedBox(
              height: _BottomPanelConstants.achievementCardHeight,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: achievements.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _buildAchievementItem(achievements.elementAt(index)),
                  );
                },
              ),
            )
          else
            Container(
              height: 50,
              decoration: BoxDecoration(
                color: Colors.amber.shade100,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Center(
                child: Text(
                  'No achievements yet',
                  style: TextStyle(color: Colors.amber.shade700, fontStyle: FontStyle.italic),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAchievementItem(String achievementId) {
    final achievement = AchievementModel.getById(achievementId);
    if (achievement == null) {
      return const SizedBox.shrink();
    }
    return _AchievementCard(
      icon: achievement.icon,
      title: achievement.title,
      subtitle: achievement.subtitle,
      color: achievement.color,
    );
  }
}

class _TrackingStatusWidget extends StatelessWidget {
  final IconData icon;
  final String duration;
  final Color color;

  const _TrackingStatusWidget({
    required this.icon,
    required this.duration,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: _BottomPanelConstants.trackingStatusPadding, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: Colors.white,
            size: 14,
          ),
          const SizedBox(width: 4),
          Text(
            duration,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  const _AchievementCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _BottomPanelConstants.achievementCardWidth,
      padding: const EdgeInsets.all(_BottomPanelConstants.achievementCardPadding),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: _BottomPanelConstants.achievementIconSize),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
          Text(subtitle, style: const TextStyle(fontSize: 8)),
        ],
      ),
    );
  }
}

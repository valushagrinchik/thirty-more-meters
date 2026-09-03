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
  static const double buttonSpacing = 10.0;
  static const double rowSpacing = 10.0;
  static const double achievementCardWidth = 80.0;
  static const double achievementCardHeight = 74.0;
  static const double achievementCardPadding = 4.0;
  static const double achievementIconSize = 24.0;
  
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
  final VoidCallback? onSave;
  final bool canSave;
  final String userName;
  final Set<String> achievements;

  const BottomPanelWidget({
    super.key,
    required this.isTracking,
    required this.trackingDuration,
    required this.onStartStopTracking,
    this.onSave,
    this.canSave = false,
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
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _TrackingStatusWidget(
                    icon: isTracking ? Icons.location_searching : Icons.check_circle,
                    duration: _formatDuration(trackingDuration),
                    color: isTracking ? _BottomPanelConstants.trackingColor : _BottomPanelConstants.stoppedColor,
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
                  if (onSave != null) ...[
                    const SizedBox(width: _BottomPanelConstants.buttonSpacing),
                    SizedBox(
                      width: _BottomPanelConstants.buttonSize,
                      height: _BottomPanelConstants.buttonSize,
                      child: ElevatedButton(
                        onPressed: (!isTracking && canSave) ? onSave : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.grey.shade300,
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Icon(
                          Icons.save,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: _BottomPanelConstants.buttonSpacing),
              Center(
                child: Text(
                  'Welcome, $userName!',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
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
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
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
              const Icon(Icons.emoji_events, color: Colors.amber, size: 18),
              const SizedBox(width: 10),
              const Text('Achievements', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              const SizedBox(width: 10),
              Text(
                '${achievements.length}',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.amber, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (achievements.isNotEmpty)
            SizedBox(
              height: _BottomPanelConstants.achievementCardHeight,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: achievements.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: _buildAchievementItem(achievements.elementAt(index)),
                  );
                },
              ),
            )
          else
            Container(
              height: _BottomPanelConstants.achievementCardHeight,
              alignment: Alignment.bottomCenter,
              padding: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.amber.shade100,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'No achievements yet',
                style: TextStyle(color: Colors.amber.shade700, fontStyle: FontStyle.italic),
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
      height: _BottomPanelConstants.buttonSize,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: _BottomPanelConstants.trackingStatusPadding, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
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
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: _BottomPanelConstants.achievementIconSize),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 8),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

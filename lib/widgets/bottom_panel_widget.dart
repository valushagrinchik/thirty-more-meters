import 'package:flutter/material.dart';
import 'package:thirty_more_meters/l10n/app_strings.dart';
import 'package:thirty_more_meters/models/achievement_model.dart';

class _BottomPanelConstants {
  static const double cornerRadius = 20.0;
  static const double padding = 10.0;
  static const double rowSpacing = 4.0;
  static const double trackingStatusPadding = 8.0;
  static const double buttonHeight = 40.0;
  static const double buttonSpacing = 10.0;
  static const double achievementCardWidth = 64.0;
  static const double achievementCardHeight = 50.0;
  static const double achievementCardPadding = 4.0;
  static const double achievementIconSize = 18.0;

  static const Color backgroundColor = Colors.white;
  static const Color trackingColor = Colors.red;
  static const Color stoppedColor = Colors.green;
  static const Color pausedColor = Colors.amber;
  static const Color shadowColor = Colors.black;
  static const double shadowOpacity = 0.1;
  static const double shadowSpreadRadius = 1.0;
  static const double shadowBlurRadius = 5.0;
}

class BottomPanelWidget extends StatelessWidget {
  static const double cornerRadius = _BottomPanelConstants.cornerRadius;
  static const double panelHeight = 280.0;

  final bool isTracking;
  final bool isPaused;
  final ValueNotifier<Duration> trackingDurationNotifier;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onContinue;
  final VoidCallback onStop;
  final VoidCallback onSave;
  final VoidCallback onReset;
  final bool canSave;
  final String userName;
  final List<String> achievements;
  final bool snapToRoads;
  final ValueChanged<bool>? onSnapToRoadsChanged;

  const BottomPanelWidget({
    super.key,
    required this.isTracking,
    required this.isPaused,
    required this.trackingDurationNotifier,
    required this.onStart,
    required this.onPause,
    required this.onContinue,
    required this.onStop,
    required this.onSave,
    required this.onReset,
    required this.canSave,
    required this.userName,
    this.achievements = const <String>[],
    this.snapToRoads = false,
    this.onSnapToRoadsChanged,
  });

  @override
  Widget build(BuildContext context) {
    final Color statusColor;
    final IconData statusIcon;
    if (isTracking) {
      statusColor = _BottomPanelConstants.stoppedColor;
      statusIcon = Icons.location_searching;
    } else if (isPaused) {
      statusColor = _BottomPanelConstants.pausedColor;
      statusIcon = Icons.pause_circle;
    } else {
      statusColor = _BottomPanelConstants.trackingColor;
      statusIcon = Icons.check_circle;
    }

    return ValueListenableBuilder<Duration>(
      valueListenable: trackingDurationNotifier,
      builder: (context, trackingDuration, _) {
        return Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(_BottomPanelConstants.cornerRadius),
            ),
            child: Container(
              constraints: const BoxConstraints.tightFor(height: panelHeight),
              decoration: BoxDecoration(
                color: _BottomPanelConstants.backgroundColor,
                boxShadow: [
                  BoxShadow(
                    color: _BottomPanelConstants.shadowColor.withOpacity(
                      _BottomPanelConstants.shadowOpacity,
                    ),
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _TrackingStatusWidget(
                          icon: statusIcon,
                          duration: _formatDuration(trackingDuration),
                          color: statusColor,
                        ),
                        Flexible(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: _buildControlButtons(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: _BottomPanelConstants.buttonSpacing),
                    Center(
                      child: Text(
                        S.tr('welcomeUser', {'name': userName}),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    if (onSnapToRoadsChanged != null)
                      SwitchListTile(
                        title: Text(S.tr('snapToRoads')),
                        subtitle: Text(S.tr('snapToRoadsSub')),
                        value: snapToRoads,
                        onChanged: onSnapToRoadsChanged,
                        activeThumbColor: Colors.white,
                        activeTrackColor: Colors.blue,
                        contentPadding: EdgeInsets.zero,
                      ),
                    const SizedBox(height: _BottomPanelConstants.rowSpacing),
                    // _buildAchievementItems(),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildControlButtons() {
    final buttons = <Widget>[];

    if (!isTracking && !isPaused) {
      if (canSave) {
        buttons.add(
          _ControlButton(
            onPressed: onSave,
            label: S.tr('editSave'),
            icon: Icons.save,
            color: Colors.blue,
          ),
        );
        buttons.add(const SizedBox(width: 8));
        buttons.add(
          _ControlButton(
            onPressed: onReset,
            label: S.tr('reset'),
            icon: Icons.delete,
            color: _BottomPanelConstants.trackingColor,
          ),
        );
      } else {
        buttons.add(
          _ControlButton(
            onPressed: onStart,
            label: S.tr('start'),
            icon: Icons.play_arrow,
            color: _BottomPanelConstants.stoppedColor,
          ),
        );
      }
    } else if (isTracking) {
      buttons.add(
        _ControlButton(
          onPressed: onPause,
          label: S.tr('pause'),
          icon: Icons.pause,
          color: _BottomPanelConstants.pausedColor,
        ),
      );
      buttons.add(const SizedBox(width: 8));
      buttons.add(
        _ControlButton(
          onPressed: onStop,
          label: S.tr('stop'),
          icon: Icons.stop,
          color: _BottomPanelConstants.trackingColor,
        ),
      );
    } else if (isPaused) {
      buttons.add(
        _ControlButton(
          onPressed: onContinue,
          label: S.tr('continueBtn'),
          icon: Icons.play_arrow,
          color: _BottomPanelConstants.stoppedColor,
        ),
      );
      buttons.add(const SizedBox(width: 8));
      buttons.add(
        _ControlButton(
          onPressed: onStop,
          label: S.tr('stop'),
          icon: Icons.stop,
          color: _BottomPanelConstants.trackingColor,
        ),
      );
    }

    return buttons;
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

  // ignore: unused_element
  Widget _buildAchievementItems() {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.all(6),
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
              Text(
                S.tr('achievements'),
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10),
              ),
              const SizedBox(width: 10),
              Text(
                '${achievements.length}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.amber,
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: _BottomPanelConstants.rowSpacing),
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
                S.tr('noAchievements'),
                style: TextStyle(
                  color: Colors.amber.shade700,
                  fontStyle: FontStyle.italic,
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

class _ControlButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String label;
  final IconData icon;
  final Color color;

  const _ControlButton({
    required this.onPressed,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, _BottomPanelConstants.buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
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
      height: _BottomPanelConstants.buttonHeight,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(
        horizontal: _BottomPanelConstants.trackingStatusPadding,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 14),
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
      padding: const EdgeInsets.all(
        _BottomPanelConstants.achievementCardPadding,
      ),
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
          Icon(
            icon,
            color: color,
            size: _BottomPanelConstants.achievementIconSize,
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 7),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

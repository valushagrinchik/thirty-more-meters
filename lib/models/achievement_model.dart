import 'package:flutter/material.dart';

class AchievementModel {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;

  const AchievementModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  static const Map<String, AchievementModel> achievements = {
    'loop_master': AchievementModel(
      id: 'loop_master',
      title: 'Loop Master',
      subtitle: 'Path crossed!',
      icon: Icons.military_tech,
      color: Colors.amber,
    ),
    'patient_walker': AchievementModel(
      id: 'patient_walker',
      title: 'Patient Walker',
      subtitle: 'Waited 30+ sec',
      icon: Icons.hourglass_empty,
      color: Colors.green,
    ),
    'first_steps': AchievementModel(
      id: 'first_steps',
      title: 'First Steps',
      subtitle: 'Started tracking',
      icon: Icons.directions_walk,
      color: Colors.blue,
    ),
    'journey_end': AchievementModel(
      id: 'journey_end',
      title: 'Journey End',
      subtitle: 'Stopped tracking',
      icon: Icons.flag,
      color: Colors.purple,
    ),
  };

  static AchievementModel? getById(String id) {
    return achievements[id];
  }
}

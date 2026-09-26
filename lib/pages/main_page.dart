import 'package:flutter/material.dart';
import 'package:thirty_more_meters/pages/home_page.dart';
import 'package:thirty_more_meters/pages/journey_tracking_page.dart';
import 'package:thirty_more_meters/pages/journeys_list_page.dart';
import 'package:thirty_more_meters/pages/settings_page.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _selectedIndex = 0;
  final _startTrackingSignal = ValueNotifier<int>(0);

  late final List<Widget> _pages = [
    HomePage(
      onShowJourneys: () => _onItemTapped(2),
      onStartWalk: () {
        _onItemTapped(1);
        _startTrackingSignal.value++;
      },
      onOpenSettings: () => _onItemTapped(3),
    ),
    JourneyTrackingPage(
      startSignal: _startTrackingSignal,
      onBack: () => _onItemTapped(0),
    ),
    JourneysListPage(onBack: () => _onItemTapped(0)),
    SettingsPage(onBack: () => _onItemTapped(0)),
  ];

  @override
  void dispose() {
    _startTrackingSignal.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
    );
  }
}

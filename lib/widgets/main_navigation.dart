//file for switching between 4 screens
//monitor, heatmap, AI and settings

//sharing alarm threshold between monitor and settings

import 'package:flutter/material.dart';

import '../screens/monitor/monitor_screen.dart';
//import '../screens/ai/ai_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/heatmap/heatmap_screen.dart';

//stateful - smth can change while app is running
//this case: selectedIndex and alarmThreshold
class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int selectedIndexTab = 0;
  //shared threshold, stored in parent widget
  double maximumAllowedTemperature = 85.0;

  //update alarm threshold used by monitor and settings
  void updateMaximumAllowedTemperature(double newValue) {
    setState(() {
      maximumAllowedTemperature = newValue;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      MonitorScreen(temperatureMaximumLimit: maximumAllowedTemperature,),
      const HeatmapScreen(),
      const AiScreenPlaceholder(),
      SettingsScreen(alarmThreshold: maximumAllowedTemperature,
        onThresholdChanged: updateMaximumAllowedTemperature,),
    ];

    return Scaffold(
      body: IndexedStack(
        index: selectedIndexTab,
        children: screens,
      ),

      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndexTab,
        onDestinationSelected: (index) {
          setState(() {
            selectedIndexTab = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.monitor_heart_outlined),
            label: 'Monitor',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_on),
            label: 'Heatmap',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome),
            label: 'AI',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class HeatmapPlaceholder extends StatelessWidget {
  const HeatmapPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Thermal analysis')),
      body: const Center(
        child: Text('Heatmap coming soon'),
      ),
    );
  }
}

class AiScreenPlaceholder extends StatelessWidget {
  const AiScreenPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI analysis')),
      body: const Center(
        child: Text('AI coming soon'),
      ),
    );
  }
}
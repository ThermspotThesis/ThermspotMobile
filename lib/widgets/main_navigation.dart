//file for switching between 4 screens
//monitor, heatmap, AI and settings

import 'package:flutter/material.dart';

import '../screens/monitor/monitor_screen.dart';
//import '../screens/ai/ai_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/heatmap/heatmap_screen.dart';
import '../services/esp32_ble_service.dart';
//import '../services/mock_thermal_service.dart';
//import '../services/esp32_ble_service.dart';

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
  //1 BLE connection shared by Monitor and Heatmap.
  final Esp32BleService bleService = Esp32BleService();
  // Shared Bluetooth connection status.
  //final ValueNotifier<bool> _connected = ValueNotifier(false);

  //update alarm threshold used by monitor and settings
  void updateMaximumAllowedTemperature(double newValue) {
    setState(() {
      maximumAllowedTemperature = newValue;
    });
  }

  @override
  void dispose(){
    bleService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      MonitorScreen(
        temperatureMaximumLimit: maximumAllowedTemperature,
        bleService: bleService,
        //connected: _connected
      ),
      HeatmapScreen(
        temperatures: bleService.temperatures,
        //connected: _connected,
      ),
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
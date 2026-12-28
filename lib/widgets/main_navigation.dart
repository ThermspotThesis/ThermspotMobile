//file for switching between 4 screens
//monitor, heatmap, AI and settings

import 'package:flutter/material.dart';

import '../screens/monitor/monitor_screen.dart';
//import '../screens/ai/ai_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/heatmap/heatmap_screen.dart';
import '../services/esp32_ble_service.dart';
//import '../services/esp32_ble_service.dart';
import '../services/recording_service.dart';
import '../services/recording_storage_service.dart';
import '../screens/recording/recordings_screen.dart';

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

  late final RecordingService recordingService;
  final RecordingStorageService storageService = RecordingStorageService();

  //update alarm threshold used by monitor and settings
  void updateMaximumAllowedTemperature(double newValue) {
    setState(() {
      maximumAllowedTemperature = newValue;
    });
  }

  @override
  void dispose(){
    recordingService.dispose();
    bleService.dispose();
    super.dispose();
  }

  @override
  void initState(){
    super.initState();

    recordingService = RecordingService(bleService.temperatures);
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      MonitorScreen(
        temperatureMaximumLimit: maximumAllowedTemperature,
        bleService: bleService,
      ),
      HeatmapScreen(
        temperatures: bleService.temperatures,
        isConnectedToBluetooth: bleService.isConnected,
      ),

      RecordingsScreen(
          recordingService: recordingService,
          storageService: storageService,
          bleService: bleService
      ),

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
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Recordings',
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
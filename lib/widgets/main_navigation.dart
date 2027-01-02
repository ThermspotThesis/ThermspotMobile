

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../screens/monitor/monitor_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/heatmap/heatmap_screen.dart';
import '../services/esp32_ble_service.dart';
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

  //local app settings
  final SharedPreferencesAsync _thresholdPreferences = SharedPreferencesAsync();
  bool _isThresholdStillLoading = true;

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
    _loadAlarmThreshold();
  }

  //save previous alarm treshold
  //setDouble from package shared_preferences with 2 arguments
  Future<void> _saveAlarmThreshold(double treshold) async{
    try{
      await _thresholdPreferences.setDouble('alarmThreshold', treshold);
    }catch(error){
      debugPrint('Cannot save alarm threshold: $error');
    }
  }

  //read saved threshold
  Future<void> _loadAlarmThreshold() async{
    try{
      final double? savedThreshold =
      await _thresholdPreferences.getDouble('alarmThreshold');

      if(!mounted || savedThreshold == null){
        return;
      }

      if(savedThreshold >= 0 && savedThreshold <= 300){
        setState((){
          maximumAllowedTemperature = savedThreshold;
        });
      }
    }
    catch(error){
      debugPrint('Could not load alarm threshold: $error');
    }
    finally{
      if(mounted){
        setState((){
          _isThresholdStillLoading = false;
        });
      }
    }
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
        onThresholdChanged: updateMaximumAllowedTemperature,
      bleService: bleService, thresholdChangeEnd: _saveAlarmThreshold,
      isThresholdLoading: _isThresholdStillLoading,),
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
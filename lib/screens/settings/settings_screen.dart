import 'package:flutter/material.dart';

import '../../services/esp32_ble_service.dart';
import '../../services/recording_service.dart';
import '../../services/recording_storage_service.dart';

class SettingsScreen extends StatelessWidget {
  //temp limit received from parent
  final double alarmThreshold;
  final ValueChanged<double> onThresholdChanged;
  final Esp32BleService bleService;
  final ValueChanged<double> thresholdChangeEnd;
  final bool isThresholdLoading;

  const SettingsScreen({super.key,
  required this.alarmThreshold, required this.onThresholdChanged,
    required this.bleService, required this.thresholdChangeEnd,
    required this.isThresholdLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Measurement',
            style: TextStyle(
              color: Colors.cyan,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 12),

          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.thermostat),
                  title: const Text('Temperature unit'),
                  trailing: const Text('Celsius °C'),
                ),
                const Divider(height: 1),

                Column(
                  children: [
                    //slider
                    ListTile(
                      leading: const Icon(Icons.warning_amber),
                      title: const Text('Alarm threshold'),
                      trailing: Text(
                        '${alarmThreshold.toStringAsFixed(0)} °C',
                      ),
                    ),
                    Slider(
                      value: alarmThreshold,
                      min: 0,
                      max: 300,
                      divisions: 300,
                      onChanged: isThresholdLoading ? null : onThresholdChanged,
                      onChangeEnd: isThresholdLoading ? null : thresholdChangeEnd,
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          const Text(
            'Connection',
            style: TextStyle(
              color: Colors.cyan,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 12),

          Card(
            child: ValueListenableBuilder<bool>(valueListenable: bleService.isConnected,
              builder: (context, isConnected, child) {
                return ListTile(
                  leading: Icon(
                    isConnected ? Icons.bluetooth_connected : Icons.bluetooth_disabled,
                  ),
                  title: const Text('Bluetooth status'),
                  trailing: Text(
                    isConnected ? 'Connected' : 'Disconnected',
                    style: TextStyle(
                      color: isConnected ? Colors.green : Colors.grey,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          const Text('Connect or disconnect Thermspot device from Monitor screen'),

          const SizedBox(height: 28),

          const Text(
            'Recordings',
            style: TextStyle(
              color: Colors.cyan,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 12),

          Card(
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.timer_outlined),
                  title: Text('Maximum recording duration'),
                  trailing: Text( '${RecordingService.maximumRecordingHours}h'),
                ),
                const Divider(height: 1),

                const ListTile(
                  leading: Icon(Icons.folder_outlined),
                  title: Text('Maximum saved recordings'),
                  trailing: Text( '${RecordingStorageService.maximumRecordingsInApp}'),
                ),
                const Divider(height: 1),

                const ListTile(
                  leading: Icon(Icons.insert_drive_file_outlined),
                  title: Text('Export format'),
                  trailing: Text( 'JSON'),
                ),
                const Divider(height: 1),

                const ListTile(
                  leading: Icon(Icons.storage),
                  title: Text('Data storage'),
                  trailing: Text( 'Local'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          const Text(
            'About',
            style: TextStyle(
              color: Colors.cyan,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 12),

          Card(
            child: Column(
            children: [
              const ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('Thermspot Mobile'),
                subtitle: Text('Thermal monitoring and analysis'),
              ),
              const Divider(height: 1),

              const ListTile(
                leading: Icon(Icons.grid_on),
                title: Text('Temperature sensors'),
                trailing: Text('128'),
              ),
              const Divider(height: 1),

              const ListTile(
                leading: Icon(Icons.bluetooth),
                title: Text('Communication'),
                trailing: Text('BLE'),
              ),
            ])
          ),
        ],
      ),
    );
  }
}
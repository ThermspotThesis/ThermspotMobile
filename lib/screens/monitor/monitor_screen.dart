//monitor/graph tab

import 'dart:async'; //StreamSubscription to listen to measurements
import 'dart:math'; // use max() to find highest temperature & graph drawing

import 'package:flutter/material.dart'; //provides flutter widgets
import '../../services/esp32_ble_service.dart'; // BLE scanning

class MonitorScreen extends StatefulWidget {
  final double temperatureMaximumLimit;

  // Bluetooth service shared through MainNavigation.
  //final Esp32BleService bleService;

  // Shared Bluetooth connection status.
  //final ValueNotifier<bool> connected;

  const MonitorScreen({
    super.key,
    required this.temperatureMaximumLimit,
    //required this.bleService,
    //required this.connected,
  });

  @override
  State<MonitorScreen> createState() => _MonitorScreenState();
}

class _MonitorScreenState extends State<MonitorScreen> {

  // Access the shared Bluetooth service.
  //Esp32BleService get _bleService => widget.bleService;
  // Bluetooth service owned by MonitorScreen.
  final Esp32BleService _bleService = Esp32BleService();

  StreamSubscription<List<double>>? _bleSubscription;

  // Latest complete frame containing 128 sensor temperatures.
  List<double>? _currentMeasurement;

  // Recent maximum temperatures used for the graph.
  final List<double> _historyOfRecentTemperatures = [];

  static const _maxHistoryLength = 20;

  bool _usingBluetooth = false;
  bool _connectingToBluetooth = false;

  // Update the monitor when a complete BLE frame arrives.
  void _updateCurrentTemperatureMeasurement(
      List<double> measurement) {

    if (!mounted || measurement.length != 128) return;

    setState(() {
      _currentMeasurement = measurement;

      // Store the maximum temperature for the graph.
      _historyOfRecentTemperatures.add(
        measurement.reduce(max),
      );

      if (_historyOfRecentTemperatures.length >
          _maxHistoryLength) {
        _historyOfRecentTemperatures.removeAt(0);
      }
    });
  }

  // Scan and connect to the ESP32 via Bluetooth.
  Future<void> _connectToEsp32ViaBluetooth() async {
    if (_connectingToBluetooth) return;

    setState(() {
      _connectingToBluetooth = true;
    });

    try {
      await _bleService.scanForThermspotDevice();

      _historyOfRecentTemperatures.clear();

      // Subscribe to decoded temperature frames.
      _bleSubscription = _bleService.temperatures.listen(
        _updateCurrentTemperatureMeasurement,
      );

      await _bleService.connectToThermspotDevice();

      if (!mounted) return;

      setState(() {
        _usingBluetooth = true;

        // Notify Heatmap about the connection.
        //widget.connected.value = true;
      });

    } catch (error) {
      debugPrint('Bluetooth error: $error');

      await _bleSubscription?.cancel();
      _bleSubscription = null;

      await _bleService.disconnectFromThermspotDevice();

      if (mounted) {
        setState(() {
          _usingBluetooth = false;
          _currentMeasurement = null;
          //widget.connected.value = false;
        });
      }

    } finally {
      if (mounted) {
        setState(() {
          _connectingToBluetooth = false;
        });
      }
    }
  }

  // Disconnect from ESP32 and clear measurements.
  Future<void> _disconnectEsp32FromBluetooth() async {
    await _bleSubscription?.cancel();
    _bleSubscription = null;

    await _bleService.disconnectFromThermspotDevice();

    if (!mounted) return;

    setState(() {
      _usingBluetooth = false;
      //widget.connected.value = false;
      _historyOfRecentTemperatures.clear();
      _currentMeasurement = null;
    });
  }

  @override
  void dispose() {
    //stop listen to income temperature frames
    _bleSubscription?.cancel();

    //dispose bluetooth resources
    //_bleService.dispose();
    //mainNavigation disposes the shared Bluetooth service
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final measurement = _currentMeasurement;

    final bluetoothSwitch = _connectingToBluetooth
        ? null
        : (_usingBluetooth
        ? _disconnectEsp32FromBluetooth
        : _connectToEsp32ViaBluetooth);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Live monitoring',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _usingBluetooth
                  ? Icons.bluetooth_connected
                  : Icons.bluetooth,
            ),
            onPressed: bluetoothSwitch,
          ),
        ],
      ),

      body: measurement == null
          ? Center(
        child: Text(
          _connectingToBluetooth
              ? 'Connecting to Thermspot...'
              : 'Connect via Bluetooth to receive temperatures.',
        ),
      )
          : ListView(
        padding: const EdgeInsets.all(20),
        children: [

          // Connection status card.
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.circle,
                    color: _usingBluetooth
                        ? Colors.blue
                        : Colors.green,
                    size: 10,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _usingBluetooth
                        ? 'Connected (Bluetooth)'
                        : 'Connecting (Bluetooth)',
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Temperature statistics.
          Row(
            children: [
              Expanded(
                child: _temperatureCard(
                  'Average',
                  measurement.reduce((a, b) => a + b) /
                      measurement.length,
                ),
              ),
              Expanded(
                child: _temperatureCard(
                  'Max',
                  measurement.reduce(max),
                ),
              ),
              Expanded(
                child: _temperatureCard(
                  'Internal',
                  null,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Temperature history graph.
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Temperature history',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 6),

                  const Text(
                    'Live data from ESP32',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),

                  const SizedBox(height: 20),

                  SizedBox(
                    height: 200,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: ThermalGraphPainter(
                        temperatureValues: List.of(
                          _historyOfRecentTemperatures,
                        ),
                        threshold:
                        widget.temperatureMaximumLimit,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Temperature threshold warning.
          if (measurement.reduce(max) >
              widget.temperatureMaximumLimit)
            Card(
              color: const Color(0xFFFFEEEE),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber,
                      color: Colors.red,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Temperature threshold exceeded',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Max: ${measurement.reduce(max).toStringAsFixed(1)} °C',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Colors.green,
                    ),
                    SizedBox(width: 12),
                    Text('Temperature within limit'),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _temperatureCard(String title, double? value) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 6,
          vertical: 18,
        ),
        child: Column(
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value == null
                    ? 'N/A'
                    : '${value.toStringAsFixed(1)} °C',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: title == 'Max'
                      ? Colors.orange
                      : Colors.black,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ThermalGraphPainter extends CustomPainter {
  final List<double> temperatureValues;
  final double threshold;

  ThermalGraphPainter({
    required this.temperatureValues,
    required this.threshold,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (temperatureValues.isEmpty) return;

    const minTemp = 0.0;
    const maxTemp = 400.0;

    // Convert temperature into a vertical canvas coordinate.
    double getY(double temperature) {
      return size.height -
          ((temperature - minTemp) / (maxTemp - minTemp)) *
              size.height;
    }

    final graphPaint = Paint()
      ..color = Colors.cyan
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final alarmPaint = Paint()
      ..color = Colors.red
      ..strokeWidth = 1;

    // Draw the alarm threshold line.
    final alarmY = getY(threshold);

    for (double x = 0; x < size.width; x += 12) {
      canvas.drawLine(
        Offset(x, alarmY),
        Offset(min(x + 6, size.width), alarmY),
        alarmPaint,
      );
    }

    // Draw the temperature history line.
    final path = Path();

    for (int i = 0; i < temperatureValues.length; i++) {
      final x = temperatureValues.length == 1
          ? 0.0
          : i * size.width /
          (temperatureValues.length - 1);

      final y = getY(temperatureValues[i]);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, graphPaint);
  }

  @override
  bool shouldRepaint(
      covariant ThermalGraphPainter oldDelegate) {
    return true;
  }
}

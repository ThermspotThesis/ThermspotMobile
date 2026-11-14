//monitor/graph tab

import 'dart:async'; //StreamSubscription to listen to measurements
import 'dart:math'; // use max() to find highest temperature & graph drawing

import 'package:flutter/material.dart'; //provides flutter widgets
import '../../services/mock_thermal_service.dart'; //simulated measurements
import '../../services/esp32_ble_service.dart'; // BLE scanning

//stateful - widget that manages changing state and rebuild when it changes
class MonitorScreen extends StatefulWidget {
  final double temperatureMaximumLimit; //passed from MainNavigation

  const MonitorScreen({
    super.key,
    required this.temperatureMaximumLimit,
  });

  @override
  State<MonitorScreen> createState() => _MonitorScreenState();
}

class _MonitorScreenState extends State<MonitorScreen> {

  //simulates temperatures
  final MockThermalService _mockService = MockThermalService();
  // data coming from ESP32
  final Esp32BleService _bleService = Esp32BleService();

  //delivers data over a time
  StreamSubscription<ThermalMeasurement>? _mockThermalSubscription;
  StreamSubscription<List<double>>? _bleSubscription;

  // holds the latest measurement, incl average, max and internal temp
  ThermalMeasurement? _currentMeasurement;
  // temporarily stored values used to draw the graph
  final List<double> _historyOfRecentTemperatures = [];

  static const _maxHistoryLength = 20;

  // bluetooth flags
  bool _usingBluetooth = false;
  bool _connectingToBluetooth = false;

  //initState - flutter lifecycle method
  @override
  void initState() {
    super.initState();

    //use simulated data when bluetooth is not chosen
    _mockThermalSubscription = _mockService.measurements.listen((temperatureMeasurement) {
      if (!_usingBluetooth) {
        _updateCurrentTemperatureMeasurement(temperatureMeasurement);
      }
    });
    _mockService.start();
  }

  void _updateCurrentTemperatureMeasurement(ThermalMeasurement measurement) {
    if (!mounted) return;

    // when widget needs to rebuild
    setState(() {
      _currentMeasurement = measurement;
      _historyOfRecentTemperatures.add(measurement.maximum);

      if (_historyOfRecentTemperatures.length > _maxHistoryLength) {
        _historyOfRecentTemperatures.removeAt(0);
      }
    });
  }

  // future - operation that will finish later
  Future<void> _connectToEsp32ViaBluetooth() async {
    if (_connectingToBluetooth) return;

    setState(() {
      _connectingToBluetooth = true;
    });

    try {
      await _bleService.scanForThermspotDevice();

      _bleSubscription = _bleService.temperatures.listen((temperatures) {
        if (temperatures.isEmpty) return;

        // reduce - add all values together
        final temperatureAverage =
            temperatures.reduce((a, b) => a + b) / temperatures.length;
        final temperatureMaximum = temperatures.reduce(max); //find the highest

        _updateCurrentTemperatureMeasurement(
          ThermalMeasurement(
            average: temperatureAverage,
            maximum: temperatureMaximum,
            //internal temp is not available from bluetooth
            internal: 0.0,
            timestamp: DateTime.now(),
          ),
        );
      });

      await _bleService.connectToThermspotDevice();

      if (!mounted) return; //checks if monitor still exists

      setState(() {
        _usingBluetooth = true;
        //clear simulated values before bluetooth measurements
        _historyOfRecentTemperatures.clear();
      });

    } catch (error) {
      debugPrint('Bluetooth error: $error');

      await _bleSubscription?.cancel();
      _bleSubscription = null;
      await _bleService.disconnectFromThermspotDevice();

    } finally {
      if (mounted) {
        setState(() {
          //allow another connection attempt
          _connectingToBluetooth = false;
        });
      }
    }
  }

  // Disconnect and return to simulation
  Future<void> _disconnectEsp32FromBluetooth() async {
    await _bleSubscription?.cancel();
    _bleSubscription = null; //ready to hold new connection

    await _bleService.disconnectFromThermspotDevice();

    if (!mounted) return;

    setState(() {
      _usingBluetooth = false;
      _historyOfRecentTemperatures.clear();
      _currentMeasurement = null;
    });
  }

  //flutter lifecycle method, like initState()
  @override
  void dispose() {
    _mockThermalSubscription?.cancel();
    _bleSubscription?.cancel();

    _mockService.dispose();
    _bleService.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final measurement = _currentMeasurement;
    final bluetoothSwitch = _connectingToBluetooth
        ? null
        : (_usingBluetooth ? _disconnectEsp32FromBluetooth : _connectToEsp32ViaBluetooth);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Live monitoring',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _usingBluetooth ? Icons.bluetooth_connected : Icons.bluetooth,
            ),
            onPressed: bluetoothSwitch,
          ),
        ],
      ),

      body: measurement == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Connection status card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.circle,
                    color: _usingBluetooth ? Colors.blue : Colors.green,
                    size: 10,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _usingBluetooth ? 'Connected (Bluetooth)' : 'Simulation mode',
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Temperature cards
          Row(
            children: [
              Expanded( //expanded - take up available space inside a row
                child: _temperatureCard(
                  'Average',
                  measurement.average,
                ),
              ),
              Expanded(
                child: _temperatureCard(
                  'Max',
                  measurement.maximum,
                ),
              ),
              Expanded(
                child: _temperatureCard(
                  'Internal',
                  _usingBluetooth ? null : measurement.internal,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Temperature history graph
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Temperature history',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    _usingBluetooth
                        ? 'Live data from ESP32'
                        : 'Simulated data - updates every 2 seconds',
                    style: const TextStyle(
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
                        temperatureValues: List.of(_historyOfRecentTemperatures),
                        threshold: widget.temperatureMaximumLimit,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Temperature warning
          if (measurement.maximum > widget.temperatureMaximumLimit)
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Temperature threshold exceeded',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Max: ${measurement.maximum.toStringAsFixed(1)} °C',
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
                value == null ? 'N/A' : '${value.toStringAsFixed(1)} °C',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: title == 'Max' ? Colors.orange : Colors.black,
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

    double getY(double temperature) {
      return size.height -
          ((temperature - minTemp) / (maxTemp - minTemp)) *
              size.height;
    }

    final graphPaint = Paint();
      graphPaint.color = Colors.cyan;
      graphPaint.strokeWidth = 3;
      graphPaint.style = PaintingStyle.stroke;

    final alarmPaint = Paint()
      ..color = Colors.red
      ..strokeWidth = 1;

    // drawing Alarm threshold line
    final alarmY = getY(threshold);

    for (double x = 0; x < size.width; x += 12) {
      canvas.drawLine(
        Offset(x, alarmY),
        Offset(min(x + 6, size.width), alarmY),
        alarmPaint,
      );
    }

    //drawing the temperature history line
    //path - sequence of connected drawing commands
    final path = Path();

    //spread measurements across available graph width
    for (int i = 0; i < temperatureValues.length; i++) {
      final x = temperatureValues.length == 1 ? 0.0 : i*size.width / (temperatureValues.length - 1);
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
  bool shouldRepaint(covariant ThermalGraphPainter oldDelegate) {
    return true;
  }
}
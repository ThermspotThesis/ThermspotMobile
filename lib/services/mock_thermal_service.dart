
// import 'dart:async';
// import 'dart:math';
//
// class ThermalMeasurement {
//   final double average;
//   final double maximum;
//   final double internal;
//   final DateTime timestamp;
//
//   //individ sensors temp for heatmap
//   final List<double> sensorValues;
//
//   ThermalMeasurement({
//     required this.average,
//     required this.maximum,
//     required this.internal,
//     required this.timestamp,
//     this.sensorValues = const[],
//   });
// }
//
// class MockThermalService {
//   final Random _random = Random();
//   Timer? _timer;
//
//   final StreamController<ThermalMeasurement> _controller =
//   StreamController<ThermalMeasurement>.broadcast();
//
//   Stream<ThermalMeasurement> get measurements =>
//       _controller.stream;
//
//   void start() {
//     if (_timer != null) return;
//
//     _generateMeasurement();
//
//     _timer = Timer.periodic(
//       const Duration(seconds: 2),
//           (_) => _generateMeasurement(),
//     );
//   }
//
//   void _generateMeasurement() {
//     if (_controller.isClosed) return;
//
//     // Generate simulated temperatures for all 128 sensors.
//     final List<double> sensorValues = List.generate(
//       128,
//           (index) => 2.0 * index + 100.0 + _random.nextDouble() * 5,
//     );
//
//     final double sum = sensorValues.reduce((a, b) => a + b);
//     final double average = sum / sensorValues.length;
//
//     final double maximum = sensorValues.reduce((a, b) => max(a, b));
//
//     final double internal = 22 + _random.nextDouble() * 3;
//
//     final measurement = ThermalMeasurement(
//       average: average,
//       maximum: maximum,
//       internal: internal,
//       timestamp: DateTime.now(),
//       sensorValues: sensorValues,
//     );
//
//     _controller.add(measurement);
//   }
//
//   void dispose() {
//     _timer?.cancel();
//     _timer = null;
//     _controller.close();
//   }
// }

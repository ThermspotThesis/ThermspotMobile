/*
while a Measurement Snapshot represents a single measurement, a Thermal
recording represents an entire test—from the moment "Start" is
pressed until "Stop" is pressed
* */

import 'measurement_snapshot.dart';

//complete temp recording
class ThermalRecording {

  final String name;
  final String deviceName;
  final DateTime startedAt;
  final int intervalInSeconds;
  final List<MeasurementSnapshot> measurements;

  ThermalRecording({
    required this.name,
    required this.deviceName,
    required this.startedAt,
    required this.intervalInSeconds,
    required this.measurements,
  });

  //prepare recodring for saving
  Map<String, dynamic> convertToJson(){
    return{
      //save name and device
      "name": name,
      "deviceName": deviceName,
      //convert startedAt to string
      "startedAt": startedAt.toUtc().toIso8601String(),
      //save sampling interval
      "intervalInSeconds": intervalInSeconds,
      //convert all measurement to JSON
      "measurements": measurements.map((measurement) => measurement.convertToJson()).toList(),
    };
  }

  //reconstruct from saved json
  factory ThermalRecording.fromSavedJson(
      Map<String, dynamic> json,
      ) {
    return ThermalRecording(
      // read
      name: json['name'] as String,
      deviceName: json['deviceName'] as String,
      // convert
      startedAt: DateTime.parse(json['startedAt'] as String),
      // read
      intervalInSeconds: (json['intervalInSeconds'] as num).toInt(),
      //list of measurements
      measurements: (json['measurements'] as List).map((value) =>
      MeasurementSnapshot.fromSavedJson(value as Map<String, dynamic>)).toList(),
    );
  }
}
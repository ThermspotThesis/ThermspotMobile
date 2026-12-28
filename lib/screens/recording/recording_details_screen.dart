import 'package:flutter/material.dart';
import '../../models/thermal_recording.dart';
import '../heatmap/heatmap_screen.dart';

class RecordingDetailsScreen extends StatefulWidget{

  final ThermalRecording recording;

  const RecordingDetailsScreen({
    super.key,
    required this.recording,
  });

  @override
  State<RecordingDetailsScreen> createState() =>
      _RecordingDetailsScreenState();
}

class _RecordingDetailsScreenState
    extends State<RecordingDetailsScreen>{

  //index of currently selected measurement
  int _selectedMeasurementIndex = 0;

  @override
  Widget build(BuildContext context){

    final recording = widget.recording;
    final measurements = recording.measurements;

    //check if recording contains measurements
    if(measurements.isEmpty){
      return Scaffold(
        appBar: AppBar(
          title: Text(recording.name),
        ),
        body: const Center(
          child: Text('No measurements available'),
        ),
      );
    }

    //get selected measurement
    final selectedMeasurement =
    measurements[_selectedMeasurementIndex];

    final temperatures = selectedMeasurement.temperatures;

    return Scaffold(
      appBar: AppBar(
        title: Text(recording.name),
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [

          Text('Device: ${recording.deviceName}'),

          Text(
            'Sampling interval: ${recording.intervalInSeconds} seconds',
          ),

          const SizedBox(height: 20),

          const Text('Recording timeline'),

          Text(
            'Measurement: ${_selectedMeasurementIndex + 1} / ${measurements.length}',
          ),

          Text(
            'Passed time: ${selectedMeasurement.pastSeconds.toStringAsFixed(2)} s',
          ),

          //slider to navigate between saved measurements
          Slider(
            min: 0,
            max: measurements.length > 1 ?
            (measurements.length - 1).toDouble() : 1.0,

            divisions: measurements.length > 1 ?
            measurements.length - 1 : null,

            value: _selectedMeasurementIndex.toDouble(),

            onChanged: measurements.length > 1 ?
                (value){
              setState(() {
                _selectedMeasurementIndex = value.round();
              });
            } : null,
          ),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${measurements.first.pastSeconds.toStringAsFixed(1)} s',
              ),
              Text(
                '${measurements.last.pastSeconds.toStringAsFixed(1)} s',
              ),
            ],
          ),

          const SizedBox(height: 20),

          //display heatmap using saved temperatures
          if(temperatures.length == 128 &&
              temperatures.every((value) => value.isFinite))
            ThermalHeatmap(
              sensorTemperatures: temperatures,
              isRecordedData: true,
            )
          else
            const Text('Invalid temperature measurement'),

        ],
      ),
    );
  }
}
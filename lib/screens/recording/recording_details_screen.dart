import 'package:flutter/material.dart';
import '../../models/thermal_recording.dart';
import '../heatmap/heatmap_screen.dart';

class RecordingDetailsScreen extends StatefulWidget{

  final ThermalRecording recording;

  const RecordingDetailsScreen({
    super.key,
    required this.recording
  });

  @override
  State<RecordingDetailsScreen> createState() =>
      _RecordingDetailsScreenState();
}

class _RecordingDetailsScreenState
    extends State<RecordingDetailsScreen>{

  //selected measurement
  int _selectedMeasurementIndex = 0;

  @override
  Widget build(BuildContext context){
    //get saved measurements
    final savedMeasurements = widget.recording.measurements;

    //recording contains measurements?
    if(savedMeasurements.isEmpty){
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.recording.name),
        ),
        body: const Center(
          child: Text('No available measurements'),
        )
      );
    }

    //get selected
    final selectedMeasurement = savedMeasurements[_selectedMeasurementIndex];

    final double? internalTemperature = selectedMeasurement.internalTemperature;

    //show recording info and heatmap
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.recording.name),
      ),
      body: ListView(
          padding: const EdgeInsets.all(16),
        children:[
          Text('Device name: ${widget.recording.deviceName}'),
          Text('Chosen interval: ${widget.recording.intervalInSeconds}'),
          Text('Number of measurements: ${savedMeasurements.length}'),
          Text('Measurement: ${_selectedMeasurementIndex + 1} / ${savedMeasurements.length}'),
          Text('Past time: ${selectedMeasurement.pastSeconds.toStringAsFixed(2)} s'),
          Text(
            internalTemperature == null
                ? 'Internal temperature: N/A'
                : 'Internal temperature: ${internalTemperature.toStringAsFixed(1)} °C',
          ),

          //select saved measurement
          if(savedMeasurements.length > 1)
            Slider(
              value: _selectedMeasurementIndex.toDouble(),
              min: 0.0,
              max: (savedMeasurements.length - 1).toDouble(),
              divisions: savedMeasurements.length - 1,
              label: '${selectedMeasurement.pastSeconds.toStringAsFixed(2)} s',
              onChanged: (value){
                setState((){
                  _selectedMeasurementIndex = value.round();
                });
              },
            ),

          //show first and last measurement time
          if(savedMeasurements.length > 1)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
               children: [
                Text('${savedMeasurements.first.pastSeconds.toStringAsFixed(2)} s'),
                Text('${savedMeasurements.last.pastSeconds.toStringAsFixed(2)} s'),
              ],
            ),

          const SizedBox(height: 20),


          //check if measurement contains valid temperatures
          if(selectedMeasurement.temperatures.length == 128 &&
              selectedMeasurement.temperatures.every((temperature) => temperature.isFinite))
            ThermalHeatmap(
              sensorTemperatures: selectedMeasurement.temperatures,
              isDataRecorded: true,
             )
          else
            const Text('Invalid temperature measurement'),

        ]
      )
    );
  }
}
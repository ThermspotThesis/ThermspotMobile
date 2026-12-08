import 'package:flutter/material.dart';
import 'practise_service.dart';

void main() {
  runApp(const MaterialApp(
    home: PracticeScreen(),
  ));
}

class TemperatureStorage {
  double temperature = 100.0;
}

class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key});

  @override
  State<PracticeScreen> createState() =>
      _PracticeScreenState();
}

class Monitor extends StatelessWidget {
  final TemperatureService service;

  const Monitor({
    super.key,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    // TODO: Return a StreamBuilder.
    return StreamBuilder<double>(
      stream: service.temperatures,
      builder: (context, snapshot) {
        if(!snapshot.hasData){
          return const Text('Waiting for data');
        }

        return Text('Monitor : ${snapshot.data})');
      },
    );
  }
}

class Heatmap extends StatelessWidget{
  final TemperatureService service;

  const Heatmap({
    super.key,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<double>(
      stream: service.temperatures,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Text('Heatmap: Waiting for data');
        }

        return Text('Heatmap: ${snapshot.data}°C');
      },
    );
  }
}

class _PracticeScreenState extends State<PracticeScreen> {

  // TODO: Create one shared TemperatureStorage instance.
  //final TemperatureStorage storage = TemperatureStorage();
  final TemperatureService temperatureService = TemperatureService();

  // Current value used for generating practice measurements.
  double currentTemperature = 100.0;

  @override
  void initState(){
    super.initState();
    debugPrint('Screen initialised');
  }

  @override
  void dispose() {
    debugPrint('Screen disposed');

    // Release the shared service.
    temperatureService.dispose();

    super.dispose();
  }

  void increaseTemperature() {
    currentTemperature += 10.0;

    // Publish a new measurement.
    temperatureService.updateTemperatures(
      currentTemperature,
    );

    debugPrint('Temperature increased');
  }

  void resetTemperature() {
    currentTemperature = 100.0;

    // Publish the reset value.
    temperatureService.updateTemperatures(
      currentTemperature,
    );
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('Practise screen rebuilt');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Practice'),
      ),
      body: Column(
        children: [
          // TODO: Add MonitorWidget.
          Monitor(service: temperatureService),
          // TODO: Add HeatmapWidget.
          Heatmap(service: temperatureService),
          ElevatedButton(
            onPressed: increaseTemperature,
            child: const Text ('Increase temperature'),
          ),
          ElevatedButton(
            onPressed: resetTemperature,
            child: const Text ('Reset temperature'),
          ),
        ],
      ),
    );
  }
}
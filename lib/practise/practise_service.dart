import 'dart:async';

class TemperatureService {
  // TODO 1: Create a private broadcast controller.
  final StreamController<double> _controller = StreamController<double>.broadcast();

  // TODO 2: Create a public stream getter.
  Stream<double> get temperatures => _controller.stream;

  // TODO 3: Create a method to publish temperatures.
  void updateTemperatures(double temperature){
    _controller.add(temperature);
  }

  // TODO 4: Create a method to dispose of the service.
  Future<void> dispose() async {
    await _controller.close();
  }
}

void main() async {
  // TODO 5: Create one TemperatureService instance.
  final TemperatureService temperatureService = TemperatureService();

  // TODO 6: Create a Monitor subscription.
  final monitorSubscription =
  temperatureService.temperatures.listen((temperature) {
    print('Monitor: $temperature°C');
  });

  // TODO 7: Create a Heatmap subscription.
  final heatmapSubscription =
  temperatureService.temperatures.listen((temperature) {
    print('Heatmap: $temperature°C');
  });

  // TODO 8: Publish three temperatures through the service.
  temperatureService.updateTemperatures(100.0);
  temperatureService.updateTemperatures(150.0);
  temperatureService.updateTemperatures(200.0);

  // TODO 9: Dispose of the service.
  await temperatureService.dispose();
}
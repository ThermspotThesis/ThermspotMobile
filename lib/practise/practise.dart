class TemperatureStorage{
  double temperature = 100.0;
}

class Monitor{
  final TemperatureStorage storage;
   Monitor({required this.storage});

   double get temperature => storage.temperature;
}

class Heatmap{
  final TemperatureStorage storage;
  Heatmap({required this.storage});

  double get temperature => storage.temperature;
}

void main() {
  final storage = TemperatureStorage();

  final monitorStorage = Monitor(storage : storage);
  final heatmapStorage = Heatmap(storage : storage);

  heatmapStorage.storage.temperature = 50;

  print(heatmapStorage.temperature);
  print(monitorStorage.temperature);
}


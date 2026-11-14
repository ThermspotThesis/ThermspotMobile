
class ThermalDecoder {
  static const int sensorCount = 128;

  //receives 128 elements, each initially set to 0.0
  final List<double> _decodedSensorTemperatures = List.filled(sensorCount, 0.0);
  final List<bool> _alreadyReceivedSensors = List.filled(sensorCount, false);

  int? _currentSequence;
  bool _frameCompleted = false;

  List<double>? decodeTemperaturePacket(List<int> bytes) {
    // Check that the packet contain 6 byte header
    if (bytes.length < 6) {
      return null;
    }

    // Read frame information
    int sequence = bytes[2] | (bytes[3] << 8);
    int startIndex = bytes[4];
    int count = bytes[5];

    // Check packet size and sensor range
    if (count == 0 ||
        startIndex + count > sensorCount ||
        bytes.length < 6 + count * 2) {
      return null;
    }

    //start new frame when sequence number changes
    if (_currentSequence != sequence) {
      _currentSequence = sequence;

      _alreadyReceivedSensors.fillRange(0, sensorCount, false);
      _frameCompleted = false;
    }
    //ignore completed packets
    if (_frameCompleted) {
      return null;
    }

    // Decode each temperature from 2 byte
    for (int i = 0; i < count; i++) {
      int index = 6 + i * 2;

      int value = bytes[index] | (bytes[index + 1] << 8);

      // Convert to signed 16-bit value
      if (value >= 32768) {
        value -= 65536;
      }

      int sensorIndex = startIndex + i;

      //store temp in celcius and mark sensor received
      _decodedSensorTemperatures[sensorIndex] = value / 10.0;
      _alreadyReceivedSensors[sensorIndex] = true;
    }

    // Return data only when all 128 sensors are received
    if (_alreadyReceivedSensors.every((received) => received)) {
      _frameCompleted = true;
      return List<double>.from(_decodedSensorTemperatures);
    }

    return null;
  }

  //reset decoder before new bluetooth connection
  void reset(){
    _currentSequence = null;
    _frameCompleted = false;
    _alreadyReceivedSensors.fillRange(0, sensorCount, false);
  }
}
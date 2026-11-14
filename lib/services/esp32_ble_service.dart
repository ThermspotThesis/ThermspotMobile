
import 'dart:async'; //stream
import 'package:flutter/cupertino.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'thermal_decoder.dart'; //decoder for esp32 packets

class Esp32BleService {
  BluetoothDevice? _thermspotDevice;
  BluetoothCharacteristic? _temperatureCharacteristic;
  //listeners for raw temperatures packets from esp32
  StreamSubscription<List<int>>? _temperaturePacketSubscription;

  static const String _temperatureCharacteristicUuid = 'b7d40002-6f3e-4a1c-9b52-7468726d7370';

  final ThermalDecoder _decoder = ThermalDecoder();

  //multiple listeners can subscribe, like heatmap and monitor screen
  final StreamController<List<double>> _temperatureController =
  StreamController<List<double>>.broadcast();

  Stream<List<double>> get temperatures => _temperatureController.stream;

  Future<void> scanForThermspotDevice() async {
    _thermspotDevice = null;

    // Listen for scan results
    final subscription = FlutterBluePlus.onScanResults.listen((results) {
      for (final result in results) {
        if (result.device.platformName == 'Thermspot-Demo') {
          _thermspotDevice = result.device;
          debugPrint('Thermspot found!');
        }
      }
    });

    try {
      // Start scanning
      await FlutterBluePlus.startScan(
        withNames: ['Thermspot-Demo'],
        timeout: const Duration(seconds: 15),
      );

      // Wait until scanning stops
      await FlutterBluePlus.isScanning
          .where((val) => val == false)
          .first;

      if (_thermspotDevice == null) {
        throw Exception('Thermspot not found');
      }
    } finally {
      await subscription.cancel();
    }
  }

  Future<void> connectToThermspotDevice() async {
    if (_thermspotDevice == null) {
      throw StateError('thermspot device not found');
    }

    // Connect to ESP32
    await _thermspotDevice!.connect(license: License.nonprofit);
    debugPrint('Connected to Thermspot');

    // Discover services and listen for temperatures
    await discoverThermspotServices();

    //clear data from previous connections
    _decoder.reset();
    await listenToTemperatures();
  }

  Future<void> discoverThermspotServices() async {
    if (_thermspotDevice == null) {
      debugPrint('Device not found');
      return;
    }

    // Discover available Bluetooth services
    List<BluetoothService> services =
    await _thermspotDevice!.discoverServices();

    for (final service in services) {
      debugPrint('Service: ${service.uuid}');

      for (final characteristic in service.characteristics) {
        debugPrint('Characteristic: ${characteristic.uuid}');

        if (characteristic.uuid.toString().toLowerCase() ==
            _temperatureCharacteristicUuid) {
          _temperatureCharacteristic = characteristic;
          debugPrint('Temperature characteristic found!');
        }
      }
    }
    if(_temperatureCharacteristic == null){
      throw StateError('Temperature characteristic not found');
    }
  }

  Future<void> listenToTemperatures() async {
    if (_temperatureCharacteristic == null) {
      throw StateError('Temperature characteristic not found');
    }

    // Listen for incoming Bluetooth packets
    _temperaturePacketSubscription =
        _temperatureCharacteristic!.onValueReceived.listen((bytes) {

          // Decode and assemble the 128 sensor temperatures
          List<double>? temperatures =
          _decoder.decodeTemperaturePacket(bytes);

          // Only print when a complete frame is received
          if (temperatures != null) {
            debugPrint('Complete frame received: ${temperatures.length} sensors');

            //stream controller
            if (!_temperatureController.isClosed) {
              _temperatureController.add(temperatures);
            }
          }
        });

    // Enable notifications from ESP32
    await _temperatureCharacteristic!.setNotifyValue(true);
  }


  Future<void> disconnectFromThermspotDevice() async {
    await _temperaturePacketSubscription?.cancel();
    _temperaturePacketSubscription = null;

    //disconnecting bluetooth device
    if (_thermspotDevice != null) {
      await _thermspotDevice!.disconnect();
      debugPrint('Disconnected from Thermspot');
    }

    _temperatureCharacteristic = null;
  }

  //cleanup
  Future<void> dispose() async {
    try{
      await disconnectFromThermspotDevice();
    } finally{
      await _temperatureController.close();
    }
  }
}
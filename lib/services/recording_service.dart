/*
class for current temp retrieval via BLE service
recording with Start and Stop buttons
every 2 seconds save (default) or configure
track passed time
stop record after 24h!
creates thermal recording object
*
 */

import 'dart:async';
import 'package:flutter/foundation.dart';

import 'package:thermspot_mobile/models/measurement_snapshot.dart';
import '../models/thermal_recording.dart';

class RecordingService extends ChangeNotifier{
  //recording state
  Timer? _recordingTimer;
  Timer? _limitTimer;
  static const int maximumRecordingHours = 24;
  bool _isRecordingActive = false;
  DateTime? _startedAt; //recording start time
  int _recordingInterval = 2; //default: 2 sec

  //recording information
  String? _recordingName;
  String? _deviceName;

  //collected measurements during the recording
  final List<MeasurementSnapshot> _savedMeasurements = [];

  //latest temperatures from BLE
  List<double>? _latestReceivedTemperatures;
  StreamSubscription<List<double>>? _temperatureSubscription;

  //not to save same data multiple times
  bool _hasNewMeasurementArrived = false;

  //tracks the actual past recording time
  final Stopwatch _recordingStopwatch = Stopwatch();

  //get recording status
  bool get isRecordingActive => _isRecordingActive;
  //get measurements count
  int get measurementCount => _savedMeasurements.length;
  //get recording interval
  int get recordingInterval => _recordingInterval;

  //methods

  //subscribe to BLE stream
  RecordingService(Stream<List<double>> temperatures){
    _temperatureSubscription = temperatures.listen(_updateLatestTemperatures);
  }

  void _updateLatestTemperatures(List<double> temperatures){
    if(temperatures.length != 128){
      return;
    }
    //reject invalid values
    if(temperatures.any((value)=> !value.isFinite)) { return; }
    //store cope
    _latestReceivedTemperatures = List<double>.of(temperatures);
    //new measurement arrived
    _hasNewMeasurementArrived = true;
  }

  //update interval
  void updateRecordingInterval(int seconds){
    //no changes during active recording
    if(_isRecordingActive) { return; }

    //reject the wrong seconds range
    if(seconds < 1 ) { return; }

    //update the interval
    _recordingInterval = seconds;

    notifyListeners();
  }

  //start new temp recording
  void startRecording(String name, String deviceName, VoidCallback stopAndSaveRecording){
    //dont start another recording if one is active
    if(_isRecordingActive == true){ return;}

    //clear measurements
    _savedMeasurements.clear();

    _recordingName = name;
    _deviceName = deviceName;

    //current date and time
    _startedAt = DateTime.now();

    // reset and start watch
    _recordingStopwatch.reset();
    _recordingStopwatch.start();

    //update the state
    _isRecordingActive = true;
    _hasNewMeasurementArrived = false;

    //start periodic recording timer
    _recordingTimer = Timer.periodic(
    Duration(seconds: _recordingInterval), (timer) {_saveTheMeasurementAtEveryInterval();
      },
    );

    //start maximum recording timer (24h)
    _limitTimer = Timer(
      //Duration(seconds: 10), //for testing the limit
      Duration(hours: maximumRecordingHours),
        (){
          stopAndSaveRecording();
        },
    );

    //notify UI, method from ChangeNotifier
    notifyListeners();
  }

  void _saveTheMeasurementAtEveryInterval(){
    //if recording is active
    if(!_isRecordingActive) {
      return;
    }

    //is new temp data available?
    if(_latestReceivedTemperatures == null || !_hasNewMeasurementArrived){
    return;
    }

    //calculated passed time in seconds, the built in method from stop watch
    //divide by 1000 to get seconds with coma
    final double pastSeconds = _recordingStopwatch.elapsedMilliseconds/1000;
    //dont save after 24h
    if(pastSeconds>= maximumRecordingHours *60*60){ return; }

    final measurement = MeasurementSnapshot(pastSeconds: pastSeconds,
        temperatures: List<double>.of(_latestReceivedTemperatures!),
    );

    _savedMeasurements.add(measurement);
    _hasNewMeasurementArrived = false;

    notifyListeners();
  }

  //stop recording
  ThermalRecording? stopRecording(){
    if(!_isRecordingActive) { return null; }

    //stop timer
    _recordingTimer?.cancel();
    _recordingTimer = null;

    //stop limit timer
    _limitTimer?.cancel();
    _limitTimer = null;

    //stop watch
    _recordingStopwatch.stop();

    //update the state
    _isRecordingActive = false;
    _hasNewMeasurementArrived = false;

    //any measurements collected?
    if(_savedMeasurements.isEmpty)
      {
        notifyListeners();
        return null;
      }

    //create the object
    final recording = ThermalRecording(
        name: _recordingName!,
        deviceName: _deviceName!,
        startedAt: _startedAt!,
        intervalInSeconds: _recordingInterval,
        measurements: List<MeasurementSnapshot>.of(_savedMeasurements),
    );

    notifyListeners();

    return recording;
  }

  //release resources after service destroyal
  @override
  void dispose(){
    _recordingTimer?.cancel();
    _temperatureSubscription?.cancel();
    _recordingStopwatch.stop();
    _recordingStopwatch.stop(); //cancel 24h limit timer

    super.dispose();
  }
}
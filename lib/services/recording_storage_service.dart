import 'dart:io'; //work with files abd folders
import 'dart:convert'; //json encoding and decoding
import 'package:flutter/services.dart'; //to read files from assets

import 'package:path_provider/path_provider.dart'; //path to application memory
import '../models/thermal_recording.dart';

/*
* local storage for saved recordings
* */
class RecordingStorageService {

  static const int maximumRecordingsInApp = 100;

  //return directory for saved recordings
  Future<Directory> _getRecordingsDirectory() async {
    //get application documents directory, from package path_provider
    final applicationDirectory = await getApplicationDocumentsDirectory();

    //directory object for recordings subdirectory, builtin property
    final recordingsDirectory = Directory('${applicationDirectory.path}/recordings');

    //directory exists? no? create. builtin method
    await recordingsDirectory.create(recursive: true);

    return recordingsDirectory;
  }

  //save a local json file
  Future<File> saveRecording(ThermalRecording recording) async{
    if(!await canSaveRecording()){
      throw StateError('Maximum number of recordings is ${maximumRecordingsInApp}');
    }
    //get directory
    final directory = await _getRecordingsDirectory();

    //have unique file name, in milliseconds to differentiate namings with same name
    final fileName = 'recording_${recording.startedAt.millisecondsSinceEpoch}.json';

    //create file, built in class
    final file = File('${directory.path}/$fileName');

    //convert to json string
    final jsonData = jsonEncode(recording.convertToJson());

    //write json into file, built in asynchronious method
    await file.writeAsString(jsonData, flush: true);

    return file;
  }

  //read a saved file
  Future<ThermalRecording> readSavedRecording(File file) async{
    //read file contents, built in method
    final jsonString = await file.readAsString();

    //decode json string
    final jsonData = jsonDecode(jsonString) as Map<String, dynamic>;

    ///from factory constructor in model
    return ThermalRecording.fromSavedJson(jsonData);
  }

  //show all saved recording files
  Future<List<File>> getSavedRecordingsFiles() async{
    //get recording directory
    final directory = await _getRecordingsDirectory();

    //its contents, built int method from Directory
    final contentsOfDirectory = await directory.list().toList();

    //keep onl json files
    final files = contentsOfDirectory.whereType<File>()
                                      .where((file) => file.path.endsWith('.json'))
                                      .toList();

    //newest files first
    files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    return files;
  }

  //check if recording can be saved
  Future<bool> canSaveRecording() async{
    final files = await getSavedRecordingsFiles();
    return files.length < maximumRecordingsInApp;
  }

  //delete saved recording, built in methods from File class
  Future<void> deleteSavedRecording(File file) async{
    if(await file.exists()) {
      await file.delete();
    }
  }

//rename saved recording
  Future<void> renameTheSavedRecording(File file, String newRecordingName) async{
    //read saved recording
    final oldRecording = await readSavedRecording(file);
    String cleanRecordingName = newRecordingName.trim();

    if(cleanRecordingName.toLowerCase().endsWith('.json')){
      cleanRecordingName = cleanRecordingName.substring(
          0, cleanRecordingName.length - 5
      ).trim();
    }

    if(cleanRecordingName.isEmpty){
      throw ArgumentError('Recording name cannot be empty');
    }

    //if contains invalid symbols
    if(cleanRecordingName.contains(RegExp(r'[<>:"/\\|?*\x00-\x1F]'))){
      throw ArgumentError('Recording name contains invalid symbols');
    }

    //new object
    final ThermalRecording recording = ThermalRecording(
      name: cleanRecordingName,
      deviceName: oldRecording.deviceName,
      startedAt: oldRecording.startedAt,
      intervalInSeconds: oldRecording.intervalInSeconds,
      measurements: oldRecording.measurements,
    );

    //convert new record to json
    final record = recording.convertToJson();
    final jsonData = jsonEncode(record);

    //update saved file
    await file.writeAsString(jsonData, flush: true);
  }

  //json file for export
  Future<File> prepareJsonForExport(File file) async{
    //read saved recording
    final recording = await readSavedRecording(file);

    //get temporary directory
    final temporaryDirectory = await getTemporaryDirectory();

    //no invalid symbols
    final cleanName = recording.name.replaceAll(
        RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_'
    );

    //prepare file name and path
    final fileName = '$cleanName.json';
    final newFilePath = '${temporaryDirectory.path}/$fileName';

    //copy file to temporary directory
    final exportedFile = await file.copy(newFilePath);
    return exportedFile;
  }

  //import real experimental data from assets
  Future<void> importExperimentalRecording() async{
    final String experimentalJson = await rootBundle.loadString(
        'assets/DTI_matrix_test_with_internal.json'
    );

    final Directory recordingsDirectory = await _getRecordingsDirectory();

    final File experimentalFile = File(
        '${recordingsDirectory.path}/DTI_matrix_test_with_internal.json'
    );

    if(await experimentalFile.exists()){
      return;
    }

    if(!await canSaveRecording()){
      throw Exception('Maximum number of recordings reached');
    }

    await experimentalFile.writeAsString(experimentalJson, flush: true);
  }
}
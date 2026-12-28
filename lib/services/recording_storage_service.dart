import 'dart:io'; //work with files abd folders
import 'dart:convert'; //json encoding and decoding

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

  //change the name of a saved recording
  Future<void> renameSavedRecording(File file, String newName) async{
    final name = newName.trim();

    if(name.isEmpty){
      throw ArgumentError('Recording name cannot be empty');
    }

    //read existing recording
    final recording = await readSavedRecording(file);

    //create recording with new name and keep all other data
    final updatedRecording = ThermalRecording(
      name: name,
      deviceName: recording.deviceName,
      startedAt: recording.startedAt,
      intervalInSeconds: recording.intervalInSeconds,
      measurements: recording.measurements,
    );

    //update contents of the existing json file
    final jsonData = jsonEncode(updatedRecording.convertToJson());

    await file.writeAsString(jsonData, flush: true);
  }

  //create a valid file name for export
  String _getSafeFileName(String name){
    final safeName = name.trim().replaceAll(
      RegExp(r'[<>:"/\\|?*\x00-\x1F]'),
      '_',
    );

    if(safeName.isEmpty || safeName == '.' || safeName == '..'){
      return 'recording.json';
    }

    if(safeName.toLowerCase().endsWith('.json')){
      return safeName;
    }

    return '$safeName.json';
  }

//prepare a copy of the recording for export
  Future<File> prepareRecordingForExport(File file) async{

    final recording = await readSavedRecording(file);

    final temporaryDirectory = await getTemporaryDirectory();

    final exportDirectory = await temporaryDirectory.createTemp(
      'thermspot_export_',
    );

    final fileName = _getSafeFileName(recording.name);

    final exportedFile = await file.copy(
      '${exportDirectory.path}/$fileName',
    );

    return exportedFile;
  }
}
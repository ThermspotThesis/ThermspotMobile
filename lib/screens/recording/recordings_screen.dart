import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/thermal_recording.dart';
import '../../services/recording_service.dart';
import '../../services/recording_storage_service.dart';
import '../../services/esp32_ble_service.dart';
import 'recording_details_screen.dart';

//info displayed in the saved recordings list
class SavedRecordingInfo {
  final File file;
  final String name;
  final DateTime? startedAt;
  final int? measurementCount;

  SavedRecordingInfo({
    required this.file,
    required this.name,
    this.startedAt,
    this.measurementCount,
  });
}

class RecordingsScreen extends StatefulWidget {
  final RecordingService recordingService; //to start, stop, interval
  final RecordingStorageService storageService; //to save and open file
  final Esp32BleService bleService; //ble connection check

  const RecordingsScreen({
    super.key,
    required this.recordingService,
    required this.storageService,
    required this.bleService,
  });

  @override
  State<RecordingsScreen> createState() => _RecordingsScreenState();
}

class _RecordingsScreenState extends State<RecordingsScreen> {

  final TextEditingController _changeNameOfRecordingController =
  TextEditingController(text: "Temperature test");

  final TextEditingController _changeIntervalOfRecordingController =
  TextEditingController(text: '2');

  List<SavedRecordingInfo> _savedRecordings = [];

  bool _isFileLoading = true;
  bool _isFileSaving = false;

  ThermalRecording? _pendingThermalRecording;

  @override
  void initState(){
    super.initState();
    _loadLocallySavedRecordings();
  }

  @override
  void dispose(){
    _changeNameOfRecordingController.dispose();
    _changeIntervalOfRecordingController.dispose();
    super.dispose();
  }

  //display message to user, built in flutter widgets
  void _showMessage(String message){
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  //load saved recordings and their info
  Future<void> _loadLocallySavedRecordings() async{
    try{
      //get files from local storage
      final files = await widget.storageService.getSavedRecordingsFiles();

      final List<SavedRecordingInfo> recordings = [];

      //read each file to get its name, date and number of measurements
      for(final file in files){
        try{
          final recording = await widget.storageService.readSavedRecording(file);

          recordings.add(SavedRecordingInfo(
            file: file,
            name: recording.name,
            startedAt: recording.startedAt,
            measurementCount: recording.measurements.length,
          ));

        } catch(error){
          //keep old or unreadable files in the list to be able to delete them
          recordings.add(SavedRecordingInfo(
            file: file,
            name: file.uri.pathSegments.last,
          ));

          debugPrint('Could not read recording: $error');
        }
      }

      //newest recordings first, unknown dates at the end
      final unknownDate = DateTime.fromMillisecondsSinceEpoch(0);

      recordings.sort((a, b) => (b.startedAt ?? unknownDate)
          .compareTo(a.startedAt ?? unknownDate));

      if(!mounted) return;

      //update the list
      setState(() {
        _savedRecordings = recordings;
        _isFileLoading = false;
      });

    } catch(error){
      if(!mounted) return;

      setState(() {
        _isFileLoading = false;
      });

      debugPrint('Could not load recordings: $error');
      _showMessage('Could not load saved recordings');
    }
  }

  //check input and start recording
  Future<void> _startRecording() async{

    //check current state
    if(_isFileLoading || _isFileSaving || _pendingThermalRecording != null ||
        widget.recordingService.isRecordingActive){
      return;
    }

    //bluetooth connected?
    if(!widget.bleService.isConnected.value){
      _showMessage('Connect to Thermspot first');
      return;
    }

    //get the name of recording
    final recordingName = _changeNameOfRecordingController.text.trim();

    if(recordingName.isEmpty){
      _showMessage('Name the recording');
      return;
    }

    //get interval in seconds, tryParse returns null if input is not valid
    final seconds = int.tryParse(
      _changeIntervalOfRecordingController.text.trim(),
    );

    if(seconds == null || seconds < 1){
      _showMessage('Enter a positive number');
      return;
    }

    //check if there is space for another recording
    try{
      final canSave = await widget.storageService.canSaveRecording();

      if(!mounted) return;

      if(!canSave){
        _showMessage('Recording limit is reached. Delete one recording first');
        return;
      }

    } catch(error){
      if(!mounted) return;

      _showMessage('Cannot check recording storage');
      return;
    }

    //check state again after async operation
    if(!mounted || _isFileSaving || _pendingThermalRecording != null ||
        widget.recordingService.isRecordingActive){
      return;
    }

    if(!widget.bleService.isConnected.value){
      _showMessage('Bluetooth disconnected');
      return;
    }

    //set interval and start recording
    widget.recordingService.updateRecordingInterval(seconds);
    widget.recordingService.startRecording(recordingName, 'Thermspot-Demo');
  }

  //stop recording and save collected measurements
  Future<void> _stopRecording() async{
    if(!widget.recordingService.isRecordingActive || _isFileSaving){
      return;
    }

    final recording = widget.recordingService.stopRecording();

    //nothing to save if no measurements were collected
    if(recording == null){
      _showMessage('No measurements were recorded');
      return;
    }

    //keep recording until it is successfully saved
    setState(() {
      _pendingThermalRecording = recording;
    });

    await _savePendingRecording();
  }

  //save completed recording to local storage
  Future<void> _savePendingRecording() async{
    final recording = _pendingThermalRecording;

    if(recording == null || _isFileSaving){
      return;
    }

    setState(() {
      _isFileSaving = true;
    });

    try{
      await widget.storageService.saveRecording(recording);

      if(!mounted) return;

      //recording is saved, no need to keep it pending
      setState(() {
        _pendingThermalRecording = null;
      });

      //update saved recordings list
      await _loadLocallySavedRecordings();

      if(!mounted) return;

      _showMessage('Recording saved successfully');

    } catch(error){
      debugPrint('Could not save recording: $error');

      if(!mounted) return;

      //pending recording is kept to be able to save it again
      _showMessage('Could not save recording. Please try again');

    } finally{
      if(mounted){
        setState(() {
          _isFileSaving = false;
        });
      }
    }
  }

  //delete saved recording after user confirmation
  Future<void> _deleteRecording(SavedRecordingInfo recording) async{

    //showDialog returns true if user confirms deletion
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete recording?'),
        content: Text(
          'Delete "${recording.name}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if(!mounted || confirmed != true || _isFileSaving) return;

    try{
      //delete actual file from local storage
      await widget.storageService.deleteSavedRecording(recording.file);

      if(!mounted) return;

      //remove recording from the displayed list
      setState(() {
        _savedRecordings.removeWhere(
              (item) => item.file.path == recording.file.path,
        );
      });

      _showMessage('Recording deleted');

    } catch(error){
      if(!mounted) return;

      debugPrint('Could not delete recording: $error');
      _showMessage('Could not delete recording');
    }
  }

  //change the name of a saved recording
  Future<void> _renameRecording(SavedRecordingInfo recording) async{

    String newName = recording.name;

    //ask user for a new name
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename recording'),
        content: TextFormField(
          initialValue: recording.name,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Recording name',
          ),
          onChanged: (value){
            newName = value;
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if(!mounted || confirmed != true) return;

    //check new name
    newName = newName.trim();

    if(newName.isEmpty){
      _showMessage('Recording name cannot be empty');
      return;
    }

    if(newName == recording.name) return;

    setState(() {
      _isFileSaving = true;
    });

    try{
      //update name in json file
      await widget.storageService.renameSavedRecording(
        recording.file, newName,
      );

      if(!mounted) return;

      //update saved recordings list
      await _loadLocallySavedRecordings();

      if(!mounted) return;

      _showMessage('Recording renamed');

    } catch(error){
      if(!mounted) return;

      debugPrint('Could not rename recording: $error');
      _showMessage('Could not rename recording');

    } finally{
      if(mounted){
        setState(() {
          _isFileSaving = false;
        });
      }
    }
  }

  //export saved recording as a json file
  Future<void> _exportRecording(SavedRecordingInfo recording) async{

    if(_isFileSaving) return;

    setState(() {
      _isFileSaving = true;
    });

    try{

      //prepare file with user defined name
      final file = await widget.storageService
          .prepareRecordingForExport(recording.file);

      if(!mounted) return;

      //get position for the share menu
      final renderBox = context.findRenderObject() as RenderBox;

      //open native sharing menu
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          sharePositionOrigin:
          renderBox.localToGlobal(Offset.zero) & renderBox.size,
        ),
      );

    } catch(error){
      if(!mounted) return;

      debugPrint('Could not export recording: $error');
      _showMessage('Could not export recording');

    } finally{
      if(mounted){
        setState(() {
          _isFileSaving = false;
        });
      }
    }
  }

  //open saved recording
  Future<void> _openRecording(SavedRecordingInfo recording) async{

    try{

      //read data from saved json file
      final savedRecording =
      await widget.storageService.readSavedRecording(recording.file);

      if(!mounted) return;

      //open recording details screen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => RecordingDetailsScreen(
            recording: savedRecording,
          ),
        ),
      );

    }catch(error){

      if(!mounted) return;

      debugPrint('Could not open recording: $error');
      _showMessage('Could not open recording');
    }
  }

  //display one saved recording
  Widget _buildRecordingTile(SavedRecordingInfo recording){

    //convert date to local time of the phone
    final date = recording.startedAt?.toLocal();

    //built in flutter methods to format date and time
    final localizations = MaterialLocalizations.of(context);

    final dateText = date == null
        ? 'Unknown date'
        : '${localizations.formatShortDate(date)} '
        '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(date))}';

    return ListTile(

      onTap: _isFileSaving || _isFileLoading ?
      null : () => _openRecording(recording),

      leading: const Icon(Icons.insert_drive_file_outlined),
      title: Text(recording.name),
      subtitle: Text(
        date == null
            ? 'Unreadable or incompatible recording'
            : '$dateText\n${recording.measurementCount} measurements',
      ),
      isThreeLine: date != null,

      //menu with actions for each recording
      //menu with actions for each recording
      trailing: PopupMenuButton<String>(
        enabled: !_isFileSaving && !_isFileLoading &&
            !widget.recordingService.isRecordingActive,

        onSelected: (action){
          if(action == 'rename'){
            _renameRecording(recording);
          }
          else if(action == 'export'){
            _exportRecording(recording);
          }
          else if(action == 'delete'){
            _deleteRecording(recording);
          }
        },

        itemBuilder: (context) => [
          PopupMenuItem(
            value: 'rename',
            enabled: recording.startedAt != null,
            child: const Text('Rename'),
          ),
          PopupMenuItem(
            value: 'export',
            enabled: recording.startedAt != null,
            child: const Text('Export JSON'),
          ),
          const PopupMenuItem(
            value: 'delete',
            child: Text('Delete'),
          ),
        ],
      ),
    );
  }

  //display saved recordings and their number
  Widget _buildSavedRecordings(){
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Saved recordings',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              '${_savedRecordings.length} / '
                  '${RecordingStorageService.maximumRecordingsInApp}',
            ),
          ],
        ),

        const SizedBox(height: 12),

        //show loading indicator, empty list or saved recordings
        if(_isFileLoading)
          const Center(child: CircularProgressIndicator())
        else if(_savedRecordings.isEmpty)
          const Text('No saved recordings yet')
        else
          for(final recording in _savedRecordings)
            _buildRecordingTile(recording),
      ],
    );
  }

  //input fields and buttons for a new recording
  Widget _buildRecordingControls(bool isConnected){

    final isRecording = widget.recordingService.isRecordingActive;

    //conditions to start a new recording
    final canStartRecording = isConnected &&
        !_isFileLoading &&
        !_isFileSaving &&
        _pendingThermalRecording == null &&
        _savedRecordings.length < RecordingStorageService.maximumRecordingsInApp;

    //disable input fields while recording or saving
    final canEdit = !isRecording && !_isFileSaving &&
        _pendingThermalRecording == null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'New recording',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 16),

            //name of recording
            TextField(
              controller: _changeNameOfRecordingController,
              enabled: canEdit,
              decoration: const InputDecoration(
                labelText: 'Recording name',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 12),

            //interval between measurements
            TextField(
              controller: _changeIntervalOfRecordingController,
              enabled: canEdit,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Sampling interval',
                suffixText: 'seconds',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 16),

            //number of collected measurements
            Text(
              'Measurements: '
                  '${isRecording ? widget.recordingService.measurementCount : 0}',
            ),

            const Text('Sensors: 128'),

            const SizedBox(height: 16),

            //change button depending on recording state
            if(isRecording)
              FilledButton.icon(
                onPressed: _stopRecording,
                icon: const Icon(Icons.stop),
                label: const Text('Stop recording'),
              )

            else if(_isFileSaving)
              const Center(child: CircularProgressIndicator())

            //if saving failed, user can try again
            else if(_pendingThermalRecording != null)
                FilledButton.icon(
                  onPressed: _savePendingRecording,
                  icon: const Icon(Icons.save),
                  label: const Text('Retry saving'),
                )

              else
                FilledButton.icon(
                  onPressed: canStartRecording ? _startRecording : null,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Start recording'),
                ),

            //inform user if maximum number of recordings is reached
            if(!isRecording &&
                _savedRecordings.length >= RecordingStorageService.maximumRecordingsInApp)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Recording limit reached. Delete a recording first.'),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context){
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recordings'),
      ),

      //update screen when bluetooth connection changes
      body: ValueListenableBuilder<bool>(
        valueListenable: widget.bleService.isConnected,
        builder: (context, isConnected, child){

          //update screen when recording state or measurements change
          return ListenableBuilder(
            listenable: widget.recordingService,
            builder: (context, child){
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [

                  //bluetooth connection status
                  Row(
                    children: [
                      Icon(
                        Icons.bluetooth,
                        color: isConnected ? Colors.green : Colors.grey,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isConnected
                            ? 'Bluetooth connected'
                            : 'Bluetooth disconnected',
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  _buildRecordingControls(isConnected),

                  const SizedBox(height: 24),

                  _buildSavedRecordings(),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
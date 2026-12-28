//represents 1 saved temperature measurement (all 128 sensors)

class MeasurementSnapshot {

  final double pastSeconds; //2.0 seconds, for example

  final List<double> temperatures; //[160.2, 160.1], for example

  MeasurementSnapshot({
  required this.pastSeconds,
  required this.temperatures,
  });


  //prepares the measurement for saving
  Map<String, dynamic> convertToJson() {
    return {
      "pastSeconds": pastSeconds,
      "temperatures": temperatures,
    };
  }

  //reconstructs the measurement from the read data
  //as num - declaring that this is a number
  //factory allows to create object based on further data
  factory MeasurementSnapshot.fromSavedJson(
      Map<String, dynamic> json,
      ) {
    return MeasurementSnapshot(
      pastSeconds: (json['pastSeconds'] as num).toDouble(),
      temperatures: (json['temperatures'] as List).
      map((value) => (value as num).toDouble()).toList(),
    );
  }
}
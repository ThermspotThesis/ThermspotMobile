import 'dart:math' as math; //for min, max and sensor rotation
import 'package:flutter/material.dart'; // for scaffold, text, column,
// row, container, appbar
import 'package:flutter/foundation.dart'; //comparing

class HeatmapScreen extends StatelessWidget {
  //complete temperature frames
  final Stream<List<double>> temperatures;

  const HeatmapScreen({super.key,
  required this.temperatures});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thermal analysis'),
      ),

      // Listen to incoming thermal measurement frames.
      body: StreamBuilder<List<double>>(
        stream: temperatures,
        builder: (context, snapshot) {

          //retrieve the latest received temperature frame
          final sensorTemperatures = snapshot.data;

          //wait until a complete frame is available
          if (sensorTemperatures == null ||
              sensorTemperatures.length != 128) {
            return const Center(
              child: Text('Waiting for thermal measurements'),
            );
          }

          //display the heatmap using the received temperatures
          return buildHeatmap(sensorTemperatures);
        },
      ),
    );
  }

  // Build the heatmap using the latest temperature frame.
  Widget buildHeatmap(List<double> sensorTemperatures) {

    // Calculate temperature statistics.
    final double minimumTemperature =
    sensorTemperatures.reduce(math.min);

    final double maximumTemperature =
    sensorTemperatures.reduce(math.max);

    final double averageTemperature =
        sensorTemperatures.reduce((a, b) => a + b) /
            sensorTemperatures.length;


    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Sensor heatmap'),

        const SizedBox(height: 20),

        const Text('128 sensors · Bluetooth data'),

        const SizedBox(height: 20),

        // Draw the sensor matrix.
        AspectRatio(
          aspectRatio: 1.0,
          child: CustomPaint(
            painter: HeatmapPainter(
              sensorTemperatures,
              //minimumTemperature,
              //scaleMaximum,
            ),
          ),
        ),

        // Temperature colour legend.
        Container(
          height: 15,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: HeatmapPainter.temperatureColors,
            ),
          ),
        ),

        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('0°C'),
            Text('400°C'),
          ],
        ),

        const SizedBox(height: 25),

        const Text('Temp statistics'),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _stat('Minimum', minimumTemperature),
            _stat('Maximum', maximumTemperature),
            _stat('Average', averageTemperature),
          ],
        ),
      ],
    );
  }

  // Display an individual temperature statistic.
  Widget _stat(String label, double value) {
    return Column(
      children: [
        Text(label),
        Text('${value.toStringAsFixed(1)}°C'),
      ],
    );
  }
}

class HeatmapPainter extends CustomPainter {
  // Temperature values for all 128 sensors.
  final List<double> sensorTemperatures;

  HeatmapPainter(this.sensorTemperatures);

  // Lower and upper boundaries of the colour scale.
  static const double minScaleTemperature = 0.0;
  static const double maxScaleTemperature = 400.0;

  //9 colours of heatmap temperatures, 8 intervals
  static const List<Color> temperatureColors = [
    Color.fromARGB(255, 49, 54, 149),
    Color.fromARGB(255, 69, 117, 180),
    Color.fromARGB(255, 116, 173, 209),
    Color.fromARGB(255, 171, 217, 233),
    Color.fromARGB(255, 254, 224, 144),
    Color.fromARGB(255, 253, 174, 97),
    Color.fromARGB(255, 244, 109, 67),
    Color.fromARGB(255, 215, 48, 39),
    Color.fromARGB(255, 165, 0, 38),
  ];

  //physical dimensions of thermspot sensor layout
  static const double halfCasingSize = 165.0;
  static const double viewSize = 2 * halfCasingSize + 10;

  //distance between sensors centers and size of each
  static const double sensorCenterSpacing = 15.0;
  static const double sensorSize = 12.0;
  @override
  void paint(Canvas canvas, Size size) {
    final sensorPaint = Paint();
    int sensorIndex = 0;
    // sensorPaint..color = getTemperatureColor(100);

    //calc scale factor based on avaliable canvas dimenstions
    final double scale = (math.min(size.width, size.height) / viewSize);

    //save original canvas coordinate system
    canvas.save();
    //move coordinates to centre
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);

    //centers of 4 CORNER sensor groups, temporary
    const cornerGroupCenters = [
      Offset(-134.5, -134.5), //top-left
      Offset(134.5, -134.5), //top-right
      Offset(-134.5, 134.5), //bottom-left
      Offset(134.5, 134.5), //bottom-right
    ];

    //draw all corner groups of centers: 4 groups * 16 sensors = 64 sensors -
    //half of all sensors (128)
    for (int group = 0; group < cornerGroupCenters.length; group++) {
      final groupCenter = cornerGroupCenters[group];
      final groupCenterX = groupCenter.dx;
      final groupCenterY = groupCenter.dy;

      //subtracting 1.5 centers the 4 rows and columns
      //instead of starting in the corner
      for (int row = 0; row < 4; row++) {
        for (int column = 0; column < 4; column++) {
          final sensorCenterX = groupCenterX +
              (column - 1.5) * sensorCenterSpacing;
          final sensorCenterY = groupCenterY +
              (row - 1.5) * sensorCenterSpacing;

          //retrive temp of current sensor
          final double temperature = sensorTemperatures[sensorIndex];
          //convert temp into corresponding colour
          sensorPaint.color = getTemperatureColor(temperature);

          //half the sensor size centers rectangle at
          // calculated sensor coordinates
          canvas.drawRect(Rect.fromLTWH(
              sensorCenterX - sensorSize / 2, sensorCenterY - sensorSize / 2,
              sensorSize, sensorSize),
              sensorPaint);

          //move to next sensor
          sensorIndex++;
        }
      }
    }

    // Rotate each central 4x4 sensor group around its own center.
    //save and restore the canvas to prevent transformations
    // from affecting other groups.
    const centralGroupCenters = [
      Offset(0, -55), //top
      Offset(0, 55), //bottom
      Offset(-55, 0), //left
      Offset(55, 0), //right
    ];

    // draw sensors centered
    for(int group = 0; group < centralGroupCenters.length; group++){
      final groupCenter = centralGroupCenters[group];

      //save original coordinate system of each group
      canvas.save();

      //move origin to current group's center
      canvas.translate(groupCenter.dx, groupCenter.dy);

      //rotate group's coordinate by 45 degrees
      canvas.rotate(math.pi / 4);

      for(int row = 0; row < 4; row++){
        for(int column = 0; column < 4; column++){
          final sensorCenterX = (column - 1.5) * sensorCenterSpacing;
          final sensorCenterY = (row - 1.5) * sensorCenterSpacing;

          //retrive temp of current sensor
          final double temperature = sensorTemperatures[sensorIndex];
          //convert temp into corresponding colour
          sensorPaint.color = getTemperatureColor(temperature);

          canvas.drawRect(
              Rect.fromLTWH(sensorCenterX - sensorSize /2, sensorCenterY - sensorSize/2, sensorSize, sensorSize),
              sensorPaint);

          sensorIndex++;
        }
      }
      //restore individual group transformation
      canvas.restore();
    }
    //restore original canvas coord system
    canvas.restore();
  }

  //lower and upper limist of heatmap colour scale (celcius)

  //normalisation function (from actual temperature o to 400) to (relative 0 to 1);
  // clamp - temperatures does not go outside the range

  //subtract minimum to know distance from beginning of temp range
  //divide by total range to find relative position
  double normaliseTemperature(double temperature){
    return((temperature - minScaleTemperature) /
        (maxScaleTemperature - minScaleTemperature)).clamp(0.0, 1.0);
  }

  /*convert sencor temp into heatmap colour
  using linear interpolation between neighbouring colours*/
  
  Color getTemperatureColor(double temperature){
    //convert temp into value 0 to 1
    double normalisedTemperature = normaliseTemperature(temperature);
    //calculate position in palette
    //ex: 0.425*8=3.4 (9 colours, 9 intervals)
    double palettePosition = normalisedTemperature * (temperatureColors.length -1);

    //find lower color index; -2 is neighb colours
    //floor() - round up
    final lowerIndex = math.min(temperatureColors.length - 2, palettePosition.floor());
    //calculate how far palette position is between 2 colours
    double interpolationFraction = palettePosition - lowerIndex;
    //interpolate between 2 neighb. colours
    return Color.lerp(temperatureColors[lowerIndex], temperatureColors[lowerIndex+ 1], interpolationFraction)!;
  }

  @override
  bool shouldRepaint(covariant HeatmapPainter oldDelegate) {
    //compare previous and new sensor temp values
    //repaint heatmap only when at least one temp changes
    return !listEquals(oldDelegate.sensorTemperatures, sensorTemperatures);
  }
}
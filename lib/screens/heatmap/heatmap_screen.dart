import 'dart:math' as math; //for min, max and sensor rotation
import 'package:flutter/material.dart'; // for scaffold, text, column,
// row, container, appbar
import 'package:flutter/foundation.dart'; //comparing

class HeatmapScreen extends StatelessWidget {
  //complete temperature frames
  final Stream<List<double>> temperatures;
  //bluetooth connection state
  final ValueListenable<bool> isConnectedToBluetooth;

  const HeatmapScreen({super.key,
  required this.temperatures,
    required
  this.isConnectedToBluetooth}
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thermal analysis'),
      ),

      //listen to changes in BLE connection
      // body: ValueListenableBuilder<bool>(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ValueListenableBuilder<bool>(
          valueListenable: isConnectedToBluetooth,
          builder: (context, connected, child){
        //when disconnected
            if(!connected){
          //return buildHeatmap(null);
              return const ThermalHeatmap(sensorTemperatures: null);
    }
      // Listen to incoming thermal measurement frames.
      return StreamBuilder<List<double>>(
        stream: temperatures,
        builder: (context, snapshot) {
          //retrieve the latest received temperature frame
          final sensorTemperatures = snapshot.data;

          //wait until a complete frame is available
          if (sensorTemperatures == null ||
              sensorTemperatures.length != 128) {
            //return buildHeatmap(null);
            return const ThermalHeatmap(sensorTemperatures: null);
          }

          //display the heatmap using the received temperatures
          //return buildHeatmap(sensorTemperatures);
          return ThermalHeatmap(sensorTemperatures: sensorTemperatures);
            },
          );
        },
      ),
        ),
    );
  }

  //build the heatmap using the latest temperature frame
  //Widget buildHeatmap(List<double>? sensorTemperatures) {
}

//shared heatmap for live and saved measurements
class ThermalHeatmap extends StatefulWidget {

  final List<double>? sensorTemperatures;
  final bool isRecordedData;

  const ThermalHeatmap({
    super.key,
    required this.sensorTemperatures,
    this.isRecordedData = false,
  });

  @override
  State<ThermalHeatmap> createState() =>
      _ThermalHeatmapState();
}

class _ThermalHeatmapState extends State<ThermalHeatmap>{

  //temperature scale settings
  bool _automaticScale = true;

  //default manual temperature range
  RangeValues _manualTemperatureRange =
  const RangeValues(20, 200);

  // Build the heatmap using the latest temperature frame
  @override
  Widget build(BuildContext context) {

    final sensorTemperatures = widget.sensorTemperatures;
    final isRecordedData = widget.isRecordedData;

    // 1) temperature statistics:
    final double? minimumTemperature =
    sensorTemperatures?.reduce(math.min);

    final double? maximumTemperature =
    sensorTemperatures?.reduce(math.max);

    /*
    thermspot does not need an average
    * */
    // final double? averageTemperature = sensorTemperatures == null ? null :
    //     sensorTemperatures.reduce((a, b) => a + b) /
    //         sensorTemperatures.length;

    // 2) hotspot and temperature difference
    final int? hottestSensorIndex = maximumTemperature == null ? null :sensorTemperatures?.indexOf(maximumTemperature);
    final double? temperatureDifference = maximumTemperature == null
    || minimumTemperature == null ? null : maximumTemperature - minimumTemperature;

    // 3) automatic colour scale
    //minimum scale range of 0.5 degree
    //protect from 0-division and small range
    final double automaticScaleMinimum = minimumTemperature ?? 0.0;
    final double automaticScaleMaximum = maximumTemperature == null ? 300 :
    math.max(
      maximumTemperature,
      automaticScaleMinimum + 0.5,
    );

//choose automatic or manual colour scale
    final double scaleMinimum = _automaticScale ?
    automaticScaleMinimum : _manualTemperatureRange.start;

    final double scaleMaximum = _automaticScale ?
    automaticScaleMaximum : _manualTemperatureRange.end;

    //heatmap user interface
    // return ListView(
    //   padding: const EdgeInsets.all(16),
    //   children: [
    //     const Text('Sensor heatmap'),

    //heatmap user interface
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Sensor heatmap'),

        const SizedBox(height: 20),

        Text(
          sensorTemperatures == null ? 'Connect via Bluetooth' :
              isRecordedData ? '128 sensors · Recorded data' :
            '128 sensors · Bluetooth data',
        ),

        const SizedBox(height: 20),

        //choose temperature scale
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Automatic temperature scale'),
          value: _automaticScale,
          onChanged: (value){
            setState(() {
              _automaticScale = value;
            });
          },
        ),

//manual temperature range
        if(!_automaticScale)...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Min: ${_manualTemperatureRange.start.toStringAsFixed(0)}°C',
              ),
              Text(
                'Max: ${_manualTemperatureRange.end.toStringAsFixed(0)}°C',
              ),
            ],
          ),

          RangeSlider(
            min: 0,
            max: 300,
            divisions: 300,
            values: _manualTemperatureRange,

            labels: RangeLabels(
              '${_manualTemperatureRange.start.toStringAsFixed(0)}°C',
              '${_manualTemperatureRange.end.toStringAsFixed(0)}°C',
            ),

            onChanged: (values){

              //protect from 0-division
              if(values.end - values.start < 1) return;

              setState(() {
                _manualTemperatureRange = values;
              });
            },
          ),

          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('0°C'),
              Text('300°C'),
            ],
          ),
        ],

        const SizedBox(height: 12),

        // Draw the sensor matrix.
        AspectRatio(
          aspectRatio: 1.0,
          child: CustomPaint(
            painter: HeatmapPainter(
              sensorTemperatures: sensorTemperatures,
              minScaleTemperature: scaleMinimum,
              maxScaleTemperature: scaleMaximum,
              hottestSensorIndex: hottestSensorIndex,
            ),
          ),
        ),

        //temperature colour legend
        Container(
          height: 15,
          decoration: BoxDecoration(
            color: Colors.grey.shade300,
            gradient: sensorTemperatures == null ? null :LinearGradient(
              colors: HeatmapPainter.temperatureColors,
            ),
          ),
        ),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('${scaleMinimum.toStringAsFixed(1)}°C'),
            Text('${scaleMaximum.toStringAsFixed(1)}°C'),
          ],
        ),

        const SizedBox(height: 25),

        const Text('Temp statistics'),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _stat('Minimum', minimumTemperature),
            _stat('Maximum', maximumTemperature),
            //_stat('Average', averageTemperature),
          ],
        ),

        const SizedBox(height: 20),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _stat('Temperature difference', temperatureDifference),

            Column(
              children: [
                const Text('Hottest spot'),
                Text(
                  hottestSensorIndex == null ? '-' :
                    '#${hottestSensorIndex + 1}'),
                Text(
                  maximumTemperature == null ? '-' :
                    '${maximumTemperature.toStringAsFixed(1)}°C'),
              ],
            ),
          ],
        ),
      ],
    );
  }

  //display an individual temperature statisti
  Widget _stat(String label, double? value) {
    return Column(
      children: [
        Text(label),
        Text(value == null ? '-' :'${value.toStringAsFixed(1)}°C'),
      ],
    );
  }
}

class HeatmapPainter extends CustomPainter {
  // 1) input data

  //temperature values for all 128 sensors
  //null to be able to see heatmap without ble connection
  final List<double>? sensorTemperatures;

  // Lower and upper boundaries of the colour scale.
  final double minScaleTemperature;
  final double maxScaleTemperature;

  //
  final int? hottestSensorIndex;

  // constructor
  HeatmapPainter({
  required this.sensorTemperatures,
  required this.minScaleTemperature,
  required this.maxScaleTemperature,
  required this.hottestSensorIndex});

  // 2) colour palette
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

  // 3) physical dimensions
  //physical dimensions of thermspot sensor layout
  static const double halfCasingSize = 165.0;
  static const double viewSize = 2 * halfCasingSize + 10;

  //distance between sensors centers and size of each
  static const double sensorCenterSpacing = 15.0;
  static const double sensorSize = 12.0;

  //number f sensors in one group
  static const int sensorsPerGroup = 16;
  //number of sensor per row
  static const int sensorsPerRow = 4;

  // 4) sensor layout
  //centers of 4 CORNER sensor groups
  /*
    in flutter: positive Y point down, negative Y to the top;
    positive X to the right, negative X to the left
    * */
  static const List<Offset> cornerGroupCenters = [
    Offset(-134.5, 134.5), // group 1: bottom left
    Offset(134.5, 134.5), // group 2: bottom-right
    Offset(-134.5, -134.5), // group 3: top-left
    Offset(134.5, -134.5), //group 4: top-right
  ];

  //physical centers of 4 rotated sensor groups
  static const List<Offset> centralGroupCenters = [
    Offset(0, -55), //top
    Offset(0, 55), //bottom
    Offset(-55, 0), //left
    Offset(55, 0), //right
  ];

  //sensor numbering in corner group
  static const List<List<int>> cornerSensorPattern = [
    [12, 11,10, 9], //first row
    [16, 15, 14, 13], //second
    [4, 3, 2, 1], //third
    [8, 7, 6, 5] //fourth
  ];

  //sensor numbering inside central group

  //5) colour calculation

  //normalisation function of relative to current colour scale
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
    //ex: 0.425*8=3.4 (9 colours, 8 intervals)
    double palettePosition = normalisedTemperature * (temperatureColors.length -1);

    //find lower color index; -2 is neighb colours
    //floor() - round down
    final lowerIndex = math.min(temperatureColors.length - 2, palettePosition.floor());
    //calculate how far palette position is between 2 colours
    double interpolationFraction = palettePosition - lowerIndex;
    //interpolate between 2 neighb. colours
    return Color.lerp(temperatureColors[lowerIndex], temperatureColors[lowerIndex+ 1], interpolationFraction)!;
  }

  //sensor label
  void drawSensorNumber(
      Canvas canvas,
      int sensorID,
      double centerX,
      double centerY,
      ) {

    //paint for sensor number outline
    final outlinePaint = Paint();
    outlinePaint.color = Colors.white;
    outlinePaint.style = PaintingStyle.stroke;
    outlinePaint.strokeWidth = 2.0;

    final outlineTextPainter = TextPainter(
      text: TextSpan(
        text: sensorID.toString(),
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 5,

          //connect outlinePaint to TextStyle
          foreground: outlinePaint,

        ),
      ),
      textDirection: TextDirection.ltr,
    );

    //normal text painter
    final textPainter = TextPainter(
      text: TextSpan(
        text: sensorID.toString(),
        style: const TextStyle(
          color: Colors.black,
          fontSize: 5,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    //layout both text painters
    textPainter.layout();
    outlineTextPainter.layout();

    //calculaye centered text position
    final textPosition = Offset(
      //x position
      centerX - textPainter.width / 2,
      //y position
      centerY - textPainter.height / 2,
    );

    //draw sensor number

    //outline
    outlineTextPainter.paint(canvas, textPosition);
    //normal text
    textPainter.paint(canvas, textPosition);

    //release resources
    outlineTextPainter.dispose();
    textPainter.dispose();
  }

  //6) canvas rendering
  @override
  void paint(Canvas canvas, Size size) {
    final sensorPaint = Paint();

    //highlighting the hottest sensor
    final hotspotPaint = Paint();
    hotspotPaint.color = Colors.black;
    hotspotPaint.style = PaintingStyle.stroke;
    hotspotPaint.strokeWidth = 2.0;

    //calc scale factor based on avaliable canvas dimenstions
    final double scale = (math.min(size.width, size.height) / viewSize);

    //save original canvas coordinate system
    canvas.save();
    //move coordinates to centre
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);

    //draw all corner groups of centers: 4 groups * 16 sensors = 64 sensors -
    //half of all sensors (128)
    for (int group = 0; group < cornerGroupCenters.length; group++) {
      final groupCenter = cornerGroupCenters[group];
      final groupCenterX = groupCenter.dx;
      final groupCenterY = groupCenter.dy;

      //subtracting 1.5 centers the 4 rows and columns
      //instead of starting in the corner
      for (int row = 0; row < sensorsPerRow; row++) {
        for (int column = 0; column < sensorsPerRow; column++) {

          final sensorCenterX = groupCenterX +
              (column - 1.5) * sensorCenterSpacing;
          final sensorCenterY = groupCenterY +
              (row - 1.5) * sensorCenterSpacing;

          //calculate physical sensor ID
          final int sensorID = group * sensorsPerGroup + cornerSensorPattern[row][column];
          //convert sensor id to a list index
          final int sensorIndex = sensorID - 1;

          if(sensorTemperatures == null){
            sensorPaint.color = Colors.grey.shade400;
          } else{
            //retrieve temp of current sensor
            final double temperature = sensorTemperatures![sensorIndex];

            //convert temp into corresponding colour
            sensorPaint.color = getTemperatureColor(temperature);
          }

          final Rect sensorRectangle = Rect.fromLTWH(
            //half the sensor size centers rectangle at
            // calculated sensor coordinates
              sensorCenterX - sensorSize / 2, sensorCenterY - sensorSize / 2,
              sensorSize, sensorSize
          );
          //draw every sensor
          canvas.drawRect(sensorRectangle, sensorPaint);
          //highlight the hottest sensor
          if(hottestSensorIndex == sensorIndex){
              canvas.drawRect(sensorRectangle, hotspotPaint);
          }

          // sensor numeration
          drawSensorNumber(
            canvas,
            sensorID,
            sensorCenterX,
            sensorCenterY,
          );
        }
      }
    }

    // draw sensors centered
    for(int group = 0; group < centralGroupCenters.length; group++){
      final groupCenter = centralGroupCenters[group];

      //save original coordinate system of each group
      canvas.save();

      //move origin to current group's center
      canvas.translate(groupCenter.dx, groupCenter.dy);

      //rotate group's coordinate by 45 degrees
      canvas.rotate(math.pi / 4);

      for(int row = 0; row < sensorsPerRow; row++){
        for(int column = 0; column < sensorsPerRow; column++){

          final sensorCenterX = (column - 1.5) * sensorCenterSpacing;
          final sensorCenterY = (row - 1.5) * sensorCenterSpacing;

          //calculate physical sensorId
          final int sensorID = 65 + group * sensorsPerGroup + row + sensorsPerRow * column;

          //convert physical id to list index
          final int sensorIndex = sensorID - 1;

          if(sensorTemperatures == null){
            sensorPaint.color = Colors.grey.shade400;
          } else{
            //retrive temp of current sensor
            final double temperature = sensorTemperatures![sensorIndex];
            //convert temp into corresponding colour
            sensorPaint.color = getTemperatureColor(temperature);
          }

          final Rect sensorRectangle = Rect.fromLTWH(
              sensorCenterX - sensorSize /2, sensorCenterY - sensorSize/2, sensorSize, sensorSize,
          );
          //draw every sensor
          canvas.drawRect(sensorRectangle, sensorPaint);
          //highlight the hottest sensor
          if(hottestSensorIndex == sensorIndex){
            canvas.drawRect(sensorRectangle, hotspotPaint);
          }

          //draw sensor number
          canvas.save();
          canvas.translate(sensorCenterX, sensorCenterY);
          canvas.rotate(-(math.pi / 4));

          // sensor numeration
          drawSensorNumber(
            canvas,
            sensorID,
            0.0,
            0.0,
          );

          canvas.restore();
        }
      }
      //restore individual group transformation
      canvas.restore();
    }
    //restore original canvas coord system
    canvas.restore();
  }

  // 7) repaint conditions
  @override
  bool shouldRepaint(covariant HeatmapPainter oldDelegate) {
    //compare previous and new sensor temp values
    //repaint heatmap when temp of colour scale boundaries change
    return !listEquals(oldDelegate.sensorTemperatures, sensorTemperatures)
    || oldDelegate.minScaleTemperature != minScaleTemperature ||
    oldDelegate.maxScaleTemperature != maxScaleTemperature ||
    oldDelegate.hottestSensorIndex != hottestSensorIndex;
  }
}
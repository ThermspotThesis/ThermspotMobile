import 'dart:math' as math; //for min, max and sensor rotation
import 'package:flutter/material.dart'; // for scaffold, text, column,
// row, container, appbar

class HeatmapScreen extends StatelessWidget{
  const HeatmapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thermal analysis'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            Text('Sensor heatmap'),
            SizedBox(height: 20),

            Text('128 sensors'),
            SizedBox(height: 20),

            SizedBox(
              width: 300,
              height: 300,
              child: CustomPaint(
                painter: HeatmapPainter(),
              ),
            ),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const[
                Text('150°C'),
                Text('200°C'),
              ],
            ),

            SizedBox(height: 25),
            Text('Temp statistics'),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Minimum'),
                Text('Maximum'),
                Text('Average'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class HeatmapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sensorPaint = Paint();
    sensorPaint..color = Colors.red;

    //distance between sensors centers and size of each
    double sensorCenterSpacing = 15.0;
    double sensorSize = 12.0;

    //centers of 4 CORNER sensor groups, temporary
    const cornerGroupCenters = [
      Offset(60, 60),
      Offset(240, 60),
      Offset(60, 240),
      Offset(240, 240),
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

          //half the sensor size centers rectangle at
          // calculated sensor coordinates
          canvas.drawRect(Rect.fromLTWH(
              sensorCenterX - sensorSize / 2, sensorCenterY - sensorSize / 2,
              sensorSize, sensorSize),
              sensorPaint);
        }
      }
    }

    // Rotate each central 4x4 sensor group around its own center.
    //save and restore the canvas to prevent transformations
    // from affecting other groups.
    const centralGroupCenters = [
      Offset(150, 95),
      Offset(150, 205),
      Offset(95, 150),
      Offset(205, 150),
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
          canvas.drawRect(
              Rect.fromLTWH(sensorCenterX - sensorSize /2, sensorCenterY - sensorSize/2, sensorSize, sensorSize),
              sensorPaint);
        }
      }
      //restore original canvas transformation
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant HeatmapPainter oldDelegate) {
    //repainting will be needed when sensor temp change
    return false;
  }
}
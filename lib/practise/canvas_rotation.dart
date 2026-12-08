import 'dart:math' as math;
import 'package:flutter/material.dart';

void main() {
  runApp(
    const MaterialApp(
      home: RotationExercise(),
    ),
  );
}

class RotationExercise extends StatelessWidget {
  const RotationExercise({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rotation Exercise'),
      ),
      body: Center(
        child: SizedBox(
          width: 250,
          height: 250,
          child: CustomPaint(
            painter: RotationPainter(),
          ),
        ),
      ),
    );
  }
}

class RotationPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rectanglePaint = Paint()
      ..color = Colors.blue;

    canvas.save();

    // Move the origin to the centre.
    canvas.translate(
      size.width / 2,
      size.height / 2,
    );

    // TODO 1: Rotate the canvas by 45 degrees.
    canvas.rotate(math.pi / 4);


    // Draw the rectangle.
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset.zero,
        width: 100,
        height: 100,
      ),
      rectanglePaint,
    );

    // TODO 2: Cancel the rotation before
    canvas.rotate(-(math.pi / 4));
    // drawing the text.


    final textPainter = TextPainter(
      text: const TextSpan(
        text: '69',
        style: TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    textPainter.paint(
      canvas,
      Offset(
        -textPainter.width / 2,
        -textPainter.height / 2,
      ),
    );

    // TODO 3: Restore the original
    // coordinate system.
    canvas.restore();

  }

  @override
  bool shouldRepaint(
      covariant RotationPainter oldDelegate,
      ) {
    return false;
  }
}
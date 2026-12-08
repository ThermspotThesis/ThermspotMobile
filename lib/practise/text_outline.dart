import 'package:flutter/material.dart';

void main() {
  runApp(
    const MaterialApp(
      home: TextOutlineExercise(),
    ),
  );
}

class TextOutlineExercise extends StatelessWidget {
  const TextOutlineExercise({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Text Outline Exercise'),
      ),
      body: Center(
        child: SizedBox(
          width: 200,
          height: 200,
          child: CustomPaint(
            painter: TextOutlinePainter(),
          ),
        ),
      ),
    );
  }
}

class TextOutlinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final backgroundPaint = Paint()
      ..color = Colors.indigo;

    // Draw the sensor background.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      backgroundPaint,
    );

    // 1. Create paint for the text outline.
    final outlinePaint = Paint();

    // TODO 1: Set the outline colour to white.
    outlinePaint.color = Colors.white;

    // TODO 2: Set the painting style to stroke.
    outlinePaint.style = PaintingStyle.stroke;

    // TODO 3: Set the stroke width to 3.0.
    outlinePaint.strokeWidth = 3.0;


    // 2. Create the outline text painter.
    final outlineTextPainter = TextPainter(
      text: TextSpan(
        text: '128',
        style: TextStyle(
          fontSize: 40,
          fontWeight: FontWeight.bold,

          // TODO 4: Use outlinePaint as foreground.
          foreground: outlinePaint,

        ),
      ),
      textDirection: TextDirection.ltr,
    );

    // 3. Create the normal text painter.
    final fillTextPainter = TextPainter(
      text: const TextSpan(
        text: '128',
        style: TextStyle(
          fontSize: 40,
          fontWeight: FontWeight.bold,
          color: Colors.black,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    // Calculate text dimensions.
    outlineTextPainter.layout();
    fillTextPainter.layout();

    // Calculate the centred text position.
    final textPosition = Offset(
      (size.width - fillTextPainter.width) / 2,
      (size.height - fillTextPainter.height) / 2,
    );

    // TODO 5: Draw both text painters
    // at textPosition in the correct order.
    outlineTextPainter.paint(canvas, textPosition);
    fillTextPainter.paint(canvas, textPosition);
  }

  @override
  bool shouldRepaint(
      covariant TextOutlinePainter oldDelegate,
      ) {
    return false;
  }
}
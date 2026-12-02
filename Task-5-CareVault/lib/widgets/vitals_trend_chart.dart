import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../models/carevault_models.dart';

/// Custom-painted systolic/diastolic blood pressure trend graph.
class VitalsTrendChart extends StatelessWidget {
  const VitalsTrendChart({
    super.key,
    required this.readings,
  });

  final List<VitalReading> readings;

  @override
  Widget build(BuildContext context) {
    if (readings.isEmpty) {
      return const SizedBox(
        height: 110,
        child: Center(
          child: Text(
            'Add Blood Pressure readings to plot your clinical trend.',
            style: TextStyle(color: CareVaultTheme.textSecondary, fontSize: 13),
          ),
        ),
      );
    }

    return SizedBox(
      height: 140,
      width: double.infinity,
      child: CustomPaint(
        painter: _VitalsTrendPainter(readings),
      ),
    );
  }
}

class _VitalsTrendPainter extends CustomPainter {
  _VitalsTrendPainter(this.readings);

  final List<VitalReading> readings;

  @override
  void paint(Canvas canvas, Size size) {
    const padLeft = 14.0;
    const padRight = 14.0;
    const padTop = 18.0;
    const padBottom = 22.0;

    final chartWidth = math.max(1.0, size.width - padLeft - padRight);
    final chartHeight = math.max(1.0, size.height - padTop - padBottom);

    final gridPaint = Paint()
      ..color = CareVaultTheme.border
      ..strokeWidth = 1;

    for (var i = 0; i <= 2; i++) {
      final y = padTop + (chartHeight / 2) * i;
      canvas.drawLine(
        Offset(padLeft, y),
        Offset(size.width - padRight, y),
        gridPaint,
      );
    }

    const minVal = 60.0;
    const maxVal = 170.0;
    final count = readings.length;

    final sysPath = Path();
    final diaPath = Path();
    final sysPoints = <Offset>[];
    final diaPoints = <Offset>[];

    for (var i = 0; i < count; i++) {
      final reading = readings[i];
      final t = count == 1 ? 0.5 : i / (count - 1);
      final x = padLeft + t * chartWidth;

      final sysNorm =
          ((reading.primaryValue - minVal) / (maxVal - minVal)).clamp(0.0, 1.0);
      final diaNorm =
          (((reading.secondaryValue ?? 78) - minVal) / (maxVal - minVal))
              .clamp(0.0, 1.0);

      final sysY = padTop + chartHeight * (1 - sysNorm);
      final diaY = padTop + chartHeight * (1 - diaNorm);

      final sPt = Offset(x, sysY);
      final dPt = Offset(x, diaY);
      sysPoints.add(sPt);
      diaPoints.add(dPt);

      if (i == 0) {
        sysPath.moveTo(sPt.dx, sPt.dy);
        diaPath.moveTo(dPt.dx, dPt.dy);
      } else {
        sysPath.lineTo(sPt.dx, sPt.dy);
        diaPath.lineTo(dPt.dx, dPt.dy);
      }
    }

    final sysLine = Paint()
      ..color = CareVaultTheme.primary
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final diaLine = Paint()
      ..color = CareVaultTheme.secondary
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    if (count > 1) {
      canvas.drawPath(sysPath, sysLine);
      canvas.drawPath(diaPath, diaLine);
    }

    final sysDot = Paint()..color = CareVaultTheme.primary;
    final diaDot = Paint()..color = CareVaultTheme.secondary;
    final whiteStroke = Paint()..color = Colors.white;

    for (var i = 0; i < count; i++) {
      canvas.drawCircle(sysPoints[i], 5.5, whiteStroke);
      canvas.drawCircle(sysPoints[i], 4, sysDot);
      canvas.drawCircle(diaPoints[i], 5, whiteStroke);
      canvas.drawCircle(diaPoints[i], 3.5, diaDot);

      final label = '${readings[i].primaryValue.round()}';
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: CareVaultTheme.textPrimary,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(sysPoints[i].dx - tp.width / 2, sysPoints[i].dy - 15),
      );
    }
  }

  @override
  bool shouldRepaint(_VitalsTrendPainter oldDelegate) =>
      oldDelegate.readings != readings;
}

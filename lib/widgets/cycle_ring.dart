import 'dart:math';
import 'package:flutter/material.dart';
import '../models/cycle_models.dart';

class CycleRing extends StatelessWidget {
  final int cycleDay;
  final int cycleLength;

  const CycleRing({super.key, required this.cycleDay, this.cycleLength = 28});

  @override
  Widget build(BuildContext context) {
    final size = 200.0;
    final trackWidth = 16.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _CycleRingPainter(
              cycleLength: cycleLength,
              trackWidth: trackWidth,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                cycleDay <= 0 ? '—' : '第 $cycleDay 天',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2A2130),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _predictionText,
                style: const TextStyle(fontSize: 11, color: Color(0xFF8A7F8C)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String get _predictionText {
    if (cycleDay <= 0) return '首次记录后开始预测';
    final ovulation = cycleLength - 14;
    if (cycleDay < ovulation) {
      return '预计 ${ovulation - cycleDay} 天后排卵';
    } else if (cycleDay == ovulation) {
      return '今天可能是排卵日';
    } else {
      final nextPeriod = cycleLength - cycleDay;
      if (nextPeriod <= 0) return '经期可能快来了';
      return '预计 ${nextPeriod + 1} 天后下次经期';
    }
  }
}

class _CycleRingPainter extends CustomPainter {
  final int cycleLength;
  final double trackWidth;

  _CycleRingPainter({required this.cycleLength, required this.trackWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - trackWidth) / 2;
    const startAngle = -pi / 2;

    // Phase definitions as day ranges.
    final phases = [
      _PhaseRange(0, 5, CyclePhase.menstruation.color),
      _PhaseRange(5, 13, CyclePhase.follicular.color),
      _PhaseRange(13, 16, CyclePhase.fertileWindow.color),
      _PhaseRange(16, cycleLength, CyclePhase.luteal.color),
    ];

    // Track.
    final trackPaint = Paint()
      ..color = const Color(0xFFF4E6EA)
      ..style = PaintingStyle.stroke
      ..strokeWidth = trackWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    const gap = 0.03; // radian gap between arcs
    double currentAngle = startAngle;
    for (final phase in phases) {
      final span = (phase.end - phase.start) / cycleLength * 2 * pi - gap;
      final paint = Paint()
        ..color = phase.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = trackWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        currentAngle,
        span.clamp(0.05, 2 * pi),
        false,
        paint,
      );
      currentAngle += span + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _CycleRingPainter oldDelegate) =>
      oldDelegate.cycleLength != cycleLength ||
      oldDelegate.trackWidth != trackWidth;
}

class _PhaseRange {
  final int start;
  final int end;
  final Color color;
  _PhaseRange(this.start, this.end, this.color);
}

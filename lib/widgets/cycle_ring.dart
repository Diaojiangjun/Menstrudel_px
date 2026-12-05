import 'dart:math';

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/cycle_models.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';

/// 周期环图。
///
/// 环段使用**阶段语义色**（P-1：不随强调色与主题变化）；轨道色取自
/// `palette.borderSubtle`（随主题深浅切换），字号走令牌。
class CycleRing extends StatelessWidget {
  /// 当前周期第几天。
  final int cycleDay;

  /// 周期长度（天）。
  final int cycleLength;

  const CycleRing({super.key, required this.cycleDay, this.cycleLength = 28});

  /// 环图直径。
  static const double _size = 200;

  /// 轨道宽度。
  static const double _trackWidth = 16;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return SizedBox(
      width: _size,
      height: _size,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          CustomPaint(
            size: const Size(_size, _size),
            painter: _CycleRingPainter(
              cycleDay: cycleDay,
              cycleLength: cycleLength,
              trackWidth: _trackWidth,
              trackColor: palette.borderSubtle,
              markerColor: palette.roseAccent,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                cycleDay <= 0 ? '—' : tr('第 {n} 天', {'n': cycleDay}),
                style: TextStyle(
                  fontSize: AppTypography.display,
                  fontWeight: FontWeight.w600,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.titleGap),
              Text(
                _predictionText,
                style: TextStyle(
                  fontSize: AppTypography.micro,
                  color: palette.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String get _predictionText {
    if (cycleDay <= 0) return tr('首次记录后开始预测');
    final ovulation = cycleLength - 14;
    if (cycleDay < ovulation) {
      return tr('预计 {n} 天后排卵', {'n': ovulation - cycleDay});
    } else if (cycleDay == ovulation) {
      return tr('今天可能是排卵日');
    } else {
      final nextPeriod = cycleLength - cycleDay;
      if (nextPeriod <= 0) return tr('经期可能快来了');
      return tr('预计 {n} 天后下次经期', {'n': nextPeriod + 1});
    }
  }
}

class _CycleRingPainter extends CustomPainter {
  final int cycleDay;
  final int cycleLength;
  final double trackWidth;
  final Color trackColor;
  final Color markerColor;

  _CycleRingPainter({
    required this.cycleDay,
    required this.cycleLength,
    required this.trackWidth,
    required this.trackColor,
    required this.markerColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - trackWidth) / 2;
    const startAngle = -pi / 2;

    // Phase definitions as day ranges.
    final phases = <_PhaseRange>[
      _PhaseRange(0, 5, CyclePhase.menstruation.color),
      _PhaseRange(5, 13, CyclePhase.follicular.color),
      _PhaseRange(13, 16, CyclePhase.fertileWindow.color),
      _PhaseRange(16, cycleLength, CyclePhase.luteal.color),
    ];

    // Track.
    final trackPaint = Paint()
      ..color = trackColor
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

    // 「今天」位置标记：白色圆点 + 强调色描边，让环上的当前进度一目了然。
    if (cycleDay >= 1 && cycleDay <= cycleLength) {
      final angle = startAngle + (cycleDay - 1) / cycleLength * 2 * pi;
      final markerCenter = Offset(
        center.dx + radius * cos(angle),
        center.dy + radius * sin(angle),
      );
      final beadRadius = trackWidth * 0.32;
      canvas.drawCircle(
        markerCenter,
        beadRadius,
        Paint()..color = const Color(0xFFFFFFFF),
      );
      canvas.drawCircle(
        markerCenter,
        beadRadius,
        Paint()
          ..color = markerColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CycleRingPainter oldDelegate) =>
      oldDelegate.cycleDay != cycleDay ||
      oldDelegate.cycleLength != cycleLength ||
      oldDelegate.trackWidth != trackWidth ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.markerColor != markerColor;
}

/// 环段定义。
class _PhaseRange {
  final int start;
  final int end;
  final Color color;

  const _PhaseRange(this.start, this.end, this.color);
}

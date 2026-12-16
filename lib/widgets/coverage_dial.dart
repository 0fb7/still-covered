import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/warranty.dart';
import '../theme/app_theme.dart';
import 'display_format.dart';

/// A ring that empties as the warranty runs out, with the time left inside.
class CoverageDial extends StatelessWidget {
  const CoverageDial({
    super.key,
    required this.warranty,
    required this.today,
    this.size = 64,
  });

  final Warranty warranty;
  final DateTime today;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final status = warranty.statusOn(today);
    final statusColor = AppTheme.coverageColor(status, colorScheme);
    final timeLeft = describePeriod(today, warranty.expiryDate);

    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(
          filledShare: warranty.coverageLeft(today),
          ringColor: statusColor,
          trackColor: statusColor.withValues(alpha: 0.18),
          ringWidth: size * 0.085,
        ),
        child: Padding(
          padding: EdgeInsets.all(size * 0.17),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: status == CoverageStatus.expired
                ? Icon(
                    Icons.close_rounded,
                    color: statusColor,
                    size: size * 0.45,
                    semanticLabel: 'Expired',
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${timeLeft.amount}',
                        style: textTheme.titleLarge?.copyWith(
                          fontSize: size * 0.32,
                          height: 1.05,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                      Text(
                        timeLeft.unit,
                        style: textTheme.labelSmall?.copyWith(
                          fontSize: size * 0.15,
                          height: 1.1,
                          letterSpacing: 0,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.filledShare,
    required this.ringColor,
    required this.trackColor,
    required this.ringWidth,
  });

  final double filledShare;
  final Color ringColor;
  final Color trackColor;
  final double ringWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final ringArea = (Offset.zero & size).deflate(ringWidth / 2);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = ringWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawOval(ringArea, ringPaint..color = trackColor);
    if (filledShare > 0) {
      // Starts at the top (12 o'clock) and goes clockwise.
      canvas.drawArc(
        ringArea,
        -math.pi / 2,
        2 * math.pi * filledShare,
        false,
        ringPaint..color = ringColor,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) {
    return filledShare != oldDelegate.filledShare ||
        ringColor != oldDelegate.ringColor ||
        trackColor != oldDelegate.trackColor;
  }
}

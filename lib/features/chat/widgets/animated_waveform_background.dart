import 'package:flutter/material.dart';
import 'dart:math';
import '../../../core/theme/app_colors.dart';

class WaveformPainter extends CustomPainter {
  final double animationValue;
  final bool active;
  final Color primaryColor;
  final Color accentColor;

  WaveformPainter({
    required this.animationValue,
    required this.active,
    required this.primaryColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (!active) return;

    final centerY = size.height / 2;
    
    // Draw 3 overlapping sine waves
    _drawWave(canvas, size, centerY, animationValue, primaryColor.withOpacity(0.4), 1.0, 0.4);
    _drawWave(canvas, size, centerY, animationValue + pi/3, accentColor.withOpacity(0.6), 1.5, 0.6);
    _drawWave(canvas, size, centerY, animationValue + pi/1.5, primaryColor, 2.0, 0.8);
  }

  void _drawWave(Canvas canvas, Size size, double centerY, double offset, Color color, double strokeWidth, double amplitudeScale) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final path = Path();
    
    // Smooth intro/outro fades at the edges using a bell curve envelope
    for (double x = 0; x <= size.width; x++) {
      // Normalized x from -1 to 1
      final normalizedX = (x / size.width) * 2 - 1;
      
      // Bell curve envelope: e^(-k * x^2)
      final envelope = exp(-3.0 * normalizedX * normalizedX);
      
      // Sine wave with animation offset
      // High frequency when active
      final frequency = 12.0; 
      // Base amplitude scales with height, envelope, and the passed scale
      final amplitude = (size.height * 0.4) * envelope * amplitudeScale;
      
      final y = centerY + sin(x * frequency / size.width * pi + offset) * amplitude;

      if (x == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant WaveformPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue || oldDelegate.active != active;
  }
}

class AnimatedWaveformBackground extends StatefulWidget {
  final bool isRecording;
  
  const AnimatedWaveformBackground({super.key, required this.isRecording});

  @override
  State<AnimatedWaveformBackground> createState() => _AnimatedWaveformBackgroundState();
}

class _AnimatedWaveformBackgroundState extends State<AnimatedWaveformBackground> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 2));
    if (widget.isRecording) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(AnimatedWaveformBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRecording && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.isRecording && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        return CustomPaint(
          size: Size.infinite,
          painter: WaveformPainter(
            animationValue: _ctrl.value * 2 * pi,
            active: widget.isRecording,
            primaryColor: cs.primary,
            accentColor: AppColors.cyan,
          ),
        );
      },
    );
  }
}

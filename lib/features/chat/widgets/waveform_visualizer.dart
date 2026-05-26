import 'dart:math';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Animated waveform bars simulating a mic input visualizer.
class WaveformVisualizer extends StatefulWidget {
  final bool active;
  final int barCount;
  final double height;

  const WaveformVisualizer({
    super.key,
    this.active = false,
    this.barCount = 30,
    this.height = 80,
  });

  @override
  State<WaveformVisualizer> createState() => _WaveformVisualizerState();
}

class _WaveformVisualizerState extends State<WaveformVisualizer>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  final _random = Random();
  late List<double> _values;

  @override
  void initState() {
    super.initState();
    _values = List.generate(widget.barCount, (_) => 0.15);
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 120))
      ..addListener(_tick);

    if (widget.active) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(WaveformVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.active && _ctrl.isAnimating) {
      _ctrl.stop();
      setState(() {
        _values = List.generate(widget.barCount, (_) => 0.15);
      });
    }
  }

  void _tick() {
    if (!widget.active) return;
    setState(() {
      for (int i = 0; i < _values.length; i++) {
        _values[i] = 0.15 + _random.nextDouble() * 0.85;
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: widget.height,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(widget.barCount, (i) {
          final h = _values[i] * widget.height;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            curve: Curves.easeOut,
            width: 3,
            height: h.clamp(4.0, widget.height),
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            decoration: BoxDecoration(
              color: widget.active
                  ? Color.lerp(cs.primary, AppColors.cyan, _values[i])
                  : cs.onSurface.withOpacity(0.15),
              borderRadius: BorderRadius.circular(2),
            ),
          );
        }),
      ),
    );
  }
}

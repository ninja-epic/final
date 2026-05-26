import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

class TypingIndicator extends StatefulWidget {
  const TypingIndicator({super.key});

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with TickerProviderStateMixin {
  late final List<AnimationController> _controllers;
  late final List<Animation<double>> _animations;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(3, (i) =>
      AnimationController(vsync: this, duration: const Duration(milliseconds: 600)),
    );

    _animations = _controllers.asMap().entries.map((entry) =>
      Tween<double>(begin: 0, end: -8).animate(
        CurvedAnimation(parent: entry.value, curve: Interval(entry.key * 0.2, 0.6 + entry.key * 0.2, curve: Curves.easeInOut)),
      ),
    ).toList();

    for (int i = 0; i < _controllers.length; i++) {
      Future.delayed(Duration(milliseconds: i * 150), () {
        if (mounted) _controllers[i].repeat(reverse: true);
      });
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32, height: 32,
          decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.auto_awesome_rounded, size: 16, color: Colors.white),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: AppTheme.s16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkModelBubble : AppColors.lightModelBubble,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18), topRight: Radius.circular(18),
              bottomRight: Radius.circular(18), bottomLeft: Radius.circular(4),
            ),
            border: Border.all(color: cs.outlineVariant.withOpacity(0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) =>
              AnimatedBuilder(
                animation: _animations[i],
                builder: (_, __) => Container(
                  margin: EdgeInsets.only(right: i < 2 ? 5 : 0),
                  child: Transform.translate(
                    offset: Offset(0, _animations[i].value),
                    child: Container(
                      width: 8, height: 8,
                      decoration: BoxDecoration(color: cs.primary.withOpacity(0.7), shape: BoxShape.circle),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

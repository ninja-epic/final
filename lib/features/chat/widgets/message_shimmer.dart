import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

/// Shimmer placeholder while AI is generating a response.
class MessageShimmer extends StatelessWidget {
  const MessageShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? AppColors.darkSurfaceContainer : AppColors.lightSurfaceContainer;
    final highlightColor = isDark ? AppColors.darkSurfaceBright : AppColors.lightSurfaceBright;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar shimmer
          Shimmer.fromColors(
            baseColor: baseColor,
            highlightColor: highlightColor,
            child: Container(width: 32, height: 32, decoration: BoxDecoration(color: baseColor, borderRadius: BorderRadius.circular(10))),
          ),
          const SizedBox(width: 10),

          // Message lines shimmer
          Expanded(
            child: Shimmer.fromColors(
              baseColor: baseColor,
              highlightColor: highlightColor,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(height: 14, width: double.infinity, decoration: BoxDecoration(color: baseColor, borderRadius: BorderRadius.circular(6))),
                  const SizedBox(height: 8),
                  Container(height: 14, width: MediaQuery.sizeOf(context).width * 0.55, decoration: BoxDecoration(color: baseColor, borderRadius: BorderRadius.circular(6))),
                  const SizedBox(height: 8),
                  Container(height: 14, width: MediaQuery.sizeOf(context).width * 0.35, decoration: BoxDecoration(color: baseColor, borderRadius: BorderRadius.circular(6))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

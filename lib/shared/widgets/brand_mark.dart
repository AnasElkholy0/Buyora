import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 48, this.glow = false});

  final double size;
  final bool glow;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(size * 0.24),
          boxShadow: glow
              ? [
                  BoxShadow(
                    color: AppTheme.primary.withValues(alpha: 0.36),
                    blurRadius: size * 0.48,
                    spreadRadius: size * 0.035,
                  ),
                ]
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.asset(
          'assets/brand/buyora_mark.png',
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
          errorBuilder: (context, error, stackTrace) => Icon(
            Icons.shopping_bag_rounded,
            size: size * 0.53,
            color: AppTheme.primary,
          ),
        ),
      );
}

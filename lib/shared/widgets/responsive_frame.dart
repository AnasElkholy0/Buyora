import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Keeps tablet and desktop layouts centered while preserving the full phone width.
class ResponsiveFrame extends StatelessWidget {
  const ResponsiveFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final width = math.min(constraints.maxWidth, 1280.0);
          final height = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : MediaQuery.sizeOf(context).height;
          final media = MediaQuery.of(context).copyWith(
            size: Size(width, height),
          );
          return ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: width,
                height: height,
                child: MediaQuery(data: media, child: child),
              ),
            ),
          );
        },
      );
}

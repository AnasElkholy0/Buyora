import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';

class EntranceAnimation extends StatefulWidget {
  const EntranceAnimation({
    required this.child,
    this.delay = Duration.zero,
    this.duration = AppMotion.entrance,
    super.key,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;

  @override
  State<EntranceAnimation> createState() => _EntranceAnimationState();
}

class _EntranceAnimationState extends State<EntranceAnimation> {
  bool _visible = false;
  Timer? _entranceTimer;

  @override
  void initState() {
    super.initState();
    _scheduleEntrance();
  }

  @override
  void didUpdateWidget(covariant EntranceAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.delay != widget.delay) {
      _entranceTimer?.cancel();
      _visible = false;
      _scheduleEntrance();
    }
  }

  void _scheduleEntrance() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _entranceTimer = Timer(widget.delay, () {
        if (mounted) setState(() => _visible = true);
      });
    });
  }

  @override
  void dispose() {
    _entranceTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      return widget.child;
    }
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: widget.duration,
      curve: AppMotion.easing,
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : const Offset(0, 0.045),
        duration: widget.duration,
        curve: AppMotion.easing,
        child: widget.child,
      ),
    );
  }
}

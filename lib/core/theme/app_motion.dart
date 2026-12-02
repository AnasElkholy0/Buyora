import 'package:flutter/material.dart';

abstract final class AppMotion {
  static const quick = Duration(milliseconds: 180);
  static const standard = Duration(milliseconds: 320);
  static const entrance = Duration(milliseconds: 420);
  static const route = Duration(milliseconds: 360);
  static const brandIntro = Duration(milliseconds: 5700);

  static const easing = Curves.easeOutCubic;
  static const reverseEasing = Curves.easeInCubic;
  static const reveal = Curves.easeOutBack;
}

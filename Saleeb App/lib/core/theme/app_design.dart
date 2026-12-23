import 'package:flutter/material.dart';

/// Shared spacing, shape and motion tokens for a coherent interface across
/// student, family and staff experiences.
abstract final class AppSpace {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double section = 28;
  static const double page = 16;
  static const double touchTarget = 48;
  static const double controlHeight = 52;
}

abstract final class AppRadii {
  static const double xs = 4;
  static const double control = 16;
  static const double card = 22;
  static const double hero = 28;
  static const double sheet = 28;
  static const double dialog = 24;
  static const double pill = 999;
}

abstract final class AppElevation {
  static const double flat = 0;
  static const double card = 1;
  static const double menu = 8;
  static const double modal = 12;
}

abstract final class AppMotion {
  static const Duration quick = Duration(milliseconds: 140);
  static const Duration standard = Duration(milliseconds: 220);
  static const Duration expressive = Duration(milliseconds: 360);

  static Duration accessible(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

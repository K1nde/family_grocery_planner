import 'package:flutter/material.dart';

/// Единые радиусы скругления в эстетике Notion:
/// 4px для чекбоксов, 6px для микро-бейджей, 8–10px для кнопок и чипов,
/// 12–14px для карточек, диалогов и поповеров.
abstract class AppRadius {
  AppRadius._();

  static const double checkbox = 4;
  static const double xs = 6;
  static const double small = 8;
  static const double button = 10;
  static const double medium = 12;
  static const double large = 14;
  static const double extraLarge = 14;
  static const double pill = 999;

  static const BorderRadius checkboxBorder =
      BorderRadius.all(Radius.circular(checkbox));
  static const BorderRadius xsBorder = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius smallBorder =
      BorderRadius.all(Radius.circular(small));
  static const BorderRadius buttonBorder =
      BorderRadius.all(Radius.circular(button));
  static const BorderRadius mediumBorder =
      BorderRadius.all(Radius.circular(medium));
  static const BorderRadius largeBorder =
      BorderRadius.all(Radius.circular(large));
  static const BorderRadius extraLargeBorder =
      BorderRadius.all(Radius.circular(extraLarge));
  static const BorderRadius pillBorder =
      BorderRadius.all(Radius.circular(pill));
}

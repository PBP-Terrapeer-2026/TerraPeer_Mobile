import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class GardenSetupStyles {
  GardenSetupStyles._();

  static const indoorTint = Color(0xFFE0EDF5);
  static const outdoorTint = Color(0xFFF5E7C4);
  static const greenTint = Color(0xFFDDE8D3);
  static const neutralTint = Color(0xFFEAE9D8);

  static const headerGradient = LinearGradient(
    colors: [outdoorTint, greenTint],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const cardShadow = [
    BoxShadow(color: Color(0x0D1B4032), blurRadius: 12, offset: Offset(0, 4)),
  ];

  static const pillShape = StadiumBorder(
    side: BorderSide(color: AppColors.lineStrong),
  );

  static ButtonStyle get pillButton =>
      FilledButton.styleFrom(shape: const StadiumBorder());
}

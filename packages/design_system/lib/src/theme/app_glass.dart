import 'package:flutter/widgets.dart';

import 'app_colors.dart';

/// Glass style for navigation, menus, chips and buttons (Figma v2; client
/// 17 Oct: "modern glass-style treatment" on every platform). The TV used
/// this from 15 Oct; the phone apps use the same surfaces.
abstract final class AppGlass {
  /// Flat Onn Player surfaces (design 2026-12-30): solid red when selected,
  /// a quiet grey pill otherwise. No glow, no gradient. Colours = tokens.
  static BoxDecoration surface({
    required BorderRadius radius,
    bool selected = false,
    bool circle = false,
    bool pressed = false,
  }) {
    return BoxDecoration(
      shape: circle ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: circle ? null : radius,
      color: selected
          ? (pressed ? AppColors.cyanDim : AppColors.primary)
          : (pressed ? AppColors.border : AppColors.surfaceElevated),
      border: Border.all(
        color: selected ? AppColors.primary : AppColors.border,
        width: 1,
      ),
    );
  }

  /// Bottom navigation bar: the page colour with a hairline on top.
  static BoxDecoration get bar => BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border)),
      );
}

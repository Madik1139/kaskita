import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_colors.dart';

/// Memetakan nama ikon di SQLite (`icon_name`) ke ikon Lucide (`LucideIcons`)
/// agar tidak menggunakan emoji pada sistem UI.
class CategoryIconMapper {
  CategoryIconMapper._();

  static IconData getIcon(String iconName) {
    switch (iconName) {
      case 'utensils':
        return LucideIcons.utensils;
      case 'car':
        return LucideIcons.car;
      case 'shopping_bag':
        return LucideIcons.shoppingBag;
      case 'zap':
        return LucideIcons.zap;
      case 'coffee':
        return LucideIcons.coffee;
      case 'briefcase':
        return LucideIcons.briefcase;
      case 'store':
        return LucideIcons.store;
      case 'gift':
        return LucideIcons.gift;
      case 'plus_circle':
        return LucideIcons.circlePlus;
      case 'wallet':
        return LucideIcons.wallet;
      case 'landmark':
        return LucideIcons.landmark;
      case 'smartphone':
        return LucideIcons.smartphone;
      case 'arrow_left_right':
        return LucideIcons.arrowLeftRight;
      case 'more_horizontal':
      default:
        return LucideIcons.ellipsis;
    }
  }

  static Color parseHexColor(String hexColor) {
    final String cleaned = hexColor.replaceAll('#', '');
    if (cleaned.length == 6) {
      final int? val = int.tryParse('FF$cleaned', radix: 16);
      if (val != null) {
        return Color(val);
      }
    }
    return AppColors.lightAccentPrimary;
  }

  /// Menghasilkan warna kategori yang adaptif terhadap Light/Dark Mode
  /// agar memenuhi standar kontras WCAG 2.1 AA pada kartu surface.
  static Color resolveAdaptiveColor(BuildContext context, String hexColor) {
    final Color base = parseHexColor(hexColor);
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final HSLColor hsl = HSLColor.fromColor(base);
    if (isDark) {
      final double adjustedLightness = hsl.lightness < 0.68 ? 0.68 : hsl.lightness;
      final double adjustedSaturation =
          hsl.saturation > 0.72 ? 0.72 : hsl.saturation;
      return hsl
          .withLightness(adjustedLightness)
          .withSaturation(adjustedSaturation)
          .toColor();
    }
    final double adjustedLightness = hsl.lightness > 0.38 ? 0.38 : hsl.lightness;
    return hsl.withLightness(adjustedLightness).toColor();
  }
}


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
  /// agar memenuhi standar kontras WCAG 2.1 AA (>= 4.5:1) pada kartu surface.
  static Color resolveAdaptiveColor(BuildContext context, String hexColor) {
    final Color base = parseHexColor(hexColor);
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color surface =
        isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final double surfaceLum = surface.computeLuminance();
    final HSLColor hsl = HSLColor.fromColor(base);

    double lightness = isDark
        ? (hsl.lightness < 0.68 ? 0.68 : hsl.lightness)
        : (hsl.lightness > 0.38 ? 0.38 : hsl.lightness);
    final double saturation =
        isDark && hsl.saturation > 0.72 ? 0.72 : hsl.saturation;

    Color candidate =
        hsl.withLightness(lightness).withSaturation(saturation).toColor();
    for (int i = 0; i < 12; i++) {
      final double lum = candidate.computeLuminance();
      final double hi = lum > surfaceLum ? lum : surfaceLum;
      final double lo = lum > surfaceLum ? surfaceLum : lum;
      final double contrast = (hi + 0.05) / (lo + 0.05);
      if (contrast >= 4.8) {
        break;
      }
      lightness = isDark
          ? (lightness + 0.04).clamp(0.0, 0.96)
          : (lightness - 0.04).clamp(0.08, 1.0);
      candidate =
          hsl.withLightness(lightness).withSaturation(saturation).toColor();
    }
    return candidate;
  }
}


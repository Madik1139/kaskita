import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_colors.dart';

/// Memetakan nama ikon di SQLite (`icon_name`) ke ikon Lucide (`LucideIcons`)
/// agar tidak menggunakan emoji pada sistem UI.
class CategoryIconMapper {
  CategoryIconMapper._();

  /// Katalog ikon Lucide yang dapat dipilih pengguna saat menambah/mengubah kategori.
  static const List<String> selectableIconNames = <String>[
    // Makan & Minum
    'utensils',
    'coffee',
    'cup_soda',
    'cake',
    // Transportasi & Perjalanan
    'car',
    'bike',
    'bus',
    'train',
    'fuel',
    'plane',
    'luggage',
    // Belanja, Fashion, & Kecantikan
    'shopping_bag',
    'shopping_cart',
    'shirt',
    'sparkles',
    'scissors',
    'flower',
    'gem',
    'bath',
    // Tagihan, Rumah Tangga, & Gadget
    'zap',
    'droplets',
    'wifi',
    'smartphone',
    'laptop',
    'home',
    'sofa',
    'washing_machine',
    'wrench',
    'package',
    // Kesehatan & Olahraga
    'heart_pulse',
    'pill',
    'stethoscope',
    'dumbbell',
    // Pendidikan, Hiburan, & Hobi
    'graduation_cap',
    'book_open',
    'gamepad',
    'film',
    'music',
    'ticket',
    'camera',
    'palette',
    // Keluarga, Sosial, & Ibadah
    'heart',
    'baby',
    'paw_print',
    'users',
    'heart_handshake',
    'moon_star',
    // Pemasukan, Keuangan, & Lainnya
    'briefcase',
    'store',
    'gift',
    'trending_up',
    'piggy_bank',
    'coins',
    'wallet',
    'landmark',
    'credit_card',
    'receipt',
    'shield',
    'plus_circle',
    'more_horizontal',
  ];

  /// Palet warna Tactile Financial Ledger yang aman untuk Light & Dark Mode.
  static const List<String> selectableColorHexes = <String>[
    '#0F5247', // Deep Forest Teal
    '#0D7A5F', // Emerald Ink
    '#C83349', // Crimson Terra
    '#D97706', // Amber Ochre
    '#1D4ED8', // Ledger Blue
    '#9333EA', // Deep Plum
    '#0284C7', // Slate Cyan
    '#B45309', // Burnt Sienna
    '#4F46E5', // Indigo Ink
    '#BE185D', // Berry Rose
    '#15803D', // Pine Green
    '#686B73', // Slate Grey
  ];

  static IconData getIcon(String iconName) {
    switch (iconName) {
      case 'utensils':
        return LucideIcons.utensils;
      case 'cup_soda':
        return LucideIcons.cupSoda;
      case 'cake':
        return LucideIcons.cake;
      case 'car':
        return LucideIcons.car;
      case 'bike':
        return LucideIcons.bike;
      case 'bus':
        return LucideIcons.bus;
      case 'train':
        return LucideIcons.trainFront;
      case 'fuel':
        return LucideIcons.fuel;
      case 'luggage':
        return LucideIcons.luggage;
      case 'shopping_bag':
        return LucideIcons.shoppingBag;
      case 'shopping_cart':
        return LucideIcons.shoppingCart;
      case 'shirt':
        return LucideIcons.shirt;
      case 'sparkles':
        return LucideIcons.sparkles;
      case 'scissors':
        return LucideIcons.scissors;
      case 'flower':
        return LucideIcons.flower2;
      case 'gem':
        return LucideIcons.gem;
      case 'bath':
        return LucideIcons.bath;
      case 'zap':
        return LucideIcons.zap;
      case 'droplets':
        return LucideIcons.droplets;
      case 'wifi':
        return LucideIcons.wifi;
      case 'coffee':
        return LucideIcons.coffee;
      case 'laptop':
        return LucideIcons.laptop;
      case 'home':
        return LucideIcons.house;
      case 'sofa':
        return LucideIcons.sofa;
      case 'washing_machine':
        return LucideIcons.washingMachine;
      case 'package':
        return LucideIcons.package;
      case 'heart_pulse':
        return LucideIcons.heartPulse;
      case 'pill':
        return LucideIcons.pill;
      case 'stethoscope':
        return LucideIcons.stethoscope;
      case 'graduation_cap':
        return LucideIcons.graduationCap;
      case 'book_open':
        return LucideIcons.bookOpen;
      case 'gamepad':
        return LucideIcons.gamepad2;
      case 'plane':
        return LucideIcons.plane;
      case 'film':
        return LucideIcons.film;
      case 'music':
        return LucideIcons.music;
      case 'ticket':
        return LucideIcons.ticket;
      case 'camera':
        return LucideIcons.camera;
      case 'palette':
        return LucideIcons.palette;
      case 'dumbbell':
        return LucideIcons.dumbbell;
      case 'heart':
        return LucideIcons.heart;
      case 'paw_print':
        return LucideIcons.pawPrint;
      case 'baby':
        return LucideIcons.baby;
      case 'users':
        return LucideIcons.users;
      case 'heart_handshake':
        return LucideIcons.heartHandshake;
      case 'moon_star':
        return LucideIcons.moonStar;
      case 'wrench':
        return LucideIcons.wrench;
      case 'briefcase':
        return LucideIcons.briefcase;
      case 'store':
        return LucideIcons.store;
      case 'gift':
        return LucideIcons.gift;
      case 'trending_up':
        return LucideIcons.trendingUp;
      case 'piggy_bank':
        return LucideIcons.piggyBank;
      case 'coins':
        return LucideIcons.coins;
      case 'plus_circle':
        return LucideIcons.circlePlus;
      case 'wallet':
        return LucideIcons.wallet;
      case 'landmark':
        return LucideIcons.landmark;
      case 'credit_card':
        return LucideIcons.creditCard;
      case 'receipt':
        return LucideIcons.receipt;
      case 'shield':
        return LucideIcons.shield;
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


import 'package:flutter/material.dart';

/// Utilitas animasi terpusat KasKita agar seluruh perpindahan halaman, form,
/// bottom sheet, dialog konfirmasi, dan transisi panel internal terasa mulus
/// sekaligus cepat (*snappy*) serta menghormati preferensi *Reduce Motion*.
class AppMotion {
  AppMotion._();

  static const Duration fast = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 240);
  static const Duration page = Duration(milliseconds: 260);
  static const Duration pageReverse = Duration(milliseconds: 210);
  static const Duration modal = Duration(milliseconds: 260);
  static const Duration modalReverse = Duration(milliseconds: 200);

  static const Curve enterCurve = Curves.easeOutCubic;
  static const Curve exitCurve = Curves.easeInCubic;

  /// Mengembalikan `Duration.zero` saat pengguna mengaktifkan *Reduce Motion*.
  static Duration durationOf(BuildContext context, Duration normal) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Duration.zero;
    }
    return normal;
  }

  /// Konfigurasi `PageTransitionsTheme` default untuk seluruh route aplikasi.
  static PageTransitionsTheme buildPageTransitionsTheme() {
    const PageTransitionsBuilder builder = _SmoothPageTransitionsBuilder();
    return const PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        TargetPlatform.android: builder,
        TargetPlatform.iOS: builder,
        TargetPlatform.macOS: builder,
        TargetPlatform.windows: builder,
        TargetPlatform.linux: builder,
        TargetPlatform.fuchsia: builder,
      },
    );
  }

  /// Mendorong halaman detail biasa dengan transisi geser horizontal lembut + fade.
  static Future<T?> pushPage<T>(
    BuildContext context, {
    required WidgetBuilder builder,
  }) {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Navigator.of(context).push<T>(
      PageRouteBuilder<T>(
        transitionDuration: reduceMotion ? Duration.zero : page,
        reverseTransitionDuration: reduceMotion ? Duration.zero : pageReverse,
        pageBuilder: (
          BuildContext ctx,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
        ) =>
            builder(ctx),
        transitionsBuilder: (
          BuildContext ctx,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
          Widget child,
        ) {
          if (reduceMotion) {
            return child;
          }
          final CurvedAnimation curved = CurvedAnimation(
            parent: animation,
            curve: enterCurve,
            reverseCurve: exitCurve,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.06, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  /// Mendorong form layar penuh dengan transisi slide-up lembut + fade.
  static Future<T?> pushFullScreenForm<T>(
    BuildContext context, {
    required WidgetBuilder builder,
  }) {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Navigator.of(context).push<T>(
      PageRouteBuilder<T>(
        fullscreenDialog: true,
        transitionDuration: reduceMotion ? Duration.zero : page,
        reverseTransitionDuration: reduceMotion ? Duration.zero : pageReverse,
        pageBuilder: (
          BuildContext ctx,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
        ) =>
            builder(ctx),
        transitionsBuilder: (
          BuildContext ctx,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
          Widget child,
        ) {
          if (reduceMotion) {
            return child;
          }
          final CurvedAnimation curved = CurvedAnimation(
            parent: animation,
            curve: enterCurve,
            reverseCurve: exitCurve,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.08),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  /// Menampilkan dialog / popup konfirmasi dengan animasi scale (0.94 -> 1.0) + fade.
  static Future<T?> showSmoothDialog<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool barrierDismissible = true,
    Color? barrierColor,
    String? barrierLabel,
    bool useRootNavigator = true,
  }) {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final String resolvedLabel = barrierLabel ??
        MaterialLocalizations.of(context).modalBarrierDismissLabel;
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: resolvedLabel,
      barrierColor: barrierColor ?? Colors.black54,
      useRootNavigator: useRootNavigator,
      transitionDuration: reduceMotion ? Duration.zero : medium,
      pageBuilder: (
        BuildContext ctx,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
      ) =>
          builder(ctx),
      transitionBuilder: (
        BuildContext ctx,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
        Widget child,
      ) {
        if (reduceMotion) {
          return child;
        }
        final CurvedAnimation curved = CurvedAnimation(
          parent: animation,
          curve: enterCurve,
          reverseCurve: exitCurve,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.03),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          ),
        );
      },
    );
  }

  /// Menampilkan modal bottom sheet dengan kurva animasi halus & seragam.
  static Future<T?> showSmoothBottomSheet<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool isScrollControlled = false,
    bool useSafeArea = false,
    bool isDismissible = true,
    bool enableDrag = true,
    Color? backgroundColor,
    ShapeBorder? shape,
    BoxConstraints? constraints,
    bool useRootNavigator = false,
  }) {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    return showModalBottomSheet<T>(
      context: context,
      builder: builder,
      isScrollControlled: isScrollControlled,
      useSafeArea: useSafeArea,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: backgroundColor,
      shape: shape,
      constraints: constraints,
      useRootNavigator: useRootNavigator,
      sheetAnimationStyle: reduceMotion
          ? AnimationStyle.noAnimation
          : const AnimationStyle(
              duration: modal,
              reverseDuration: modalReverse,
              curve: enterCurve,
              reverseCurve: exitCurve,
            ),
    );
  }
}

class _SmoothPageTransitionsBuilder extends PageTransitionsBuilder {
  const _SmoothPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    final CurvedAnimation curved = CurvedAnimation(
      parent: animation,
      curve: AppMotion.enterCurve,
      reverseCurve: AppMotion.exitCurve,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.05, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

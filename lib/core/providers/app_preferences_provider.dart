import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Hari awal minggu pada tampilan Kalender Beranda.
enum CalendarStartDay { monday, sunday }

/// Provider global untuk Mode Tema (System / Light / Dark).
final StateProvider<ThemeMode> themeModeProvider =
    StateProvider<ThemeMode>((Ref ref) => ThemeMode.system);

/// Provider global untuk Bahasa Aplikasi (`id` Bahasa Indonesia / `en` English).
final StateProvider<Locale> appLocaleProvider =
    StateProvider<Locale>((Ref ref) => const Locale('id'));

/// Provider global untuk visibilitas Kartu Saldo Dompet di Beranda (default tampil).
final StateProvider<bool> homeBalanceCardVisibleProvider =
    StateProvider<bool>((Ref ref) => true);

/// Provider global untuk Sub-Tab Awal Beranda (`daily` / `calendar` / `monthly`).
final StateProvider<String> defaultHomeSubTabProvider =
    StateProvider<String>((Ref ref) => 'daily');

/// Provider global untuk Hari Awal Minggu di Kalender (`monday` / `sunday`).
final StateProvider<CalendarStartDay> calendarStartDayProvider =
    StateProvider<CalendarStartDay>((Ref ref) => CalendarStartDay.monday);

/// Provider global untuk Tanggal Mulai Siklus Bulanan / Payday (`1..28`, default `1`).
final StateProvider<int> monthlyStartDayProvider =
    StateProvider<int>((Ref ref) => 1);


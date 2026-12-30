import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:sqflite/sqflite.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../../../core/constants/app_constants.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/utils/currency_formatter.dart';

/// Layanan Notifikasi Lokal Jatuh Tempo (H-1 dan Hari-H pukul 09.00 pagi).
class NotificationReminderService {
  NotificationReminderService(this._dbHelper);

  final DatabaseHelper _dbHelper;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _tzInitialized = false;
  bool _permissionGranted = true;

  static const String _channelId = 'kaskita_due_reminders';
  static const String _channelName = 'Pengingat Jatuh Tempo Hutang';
  static const String _dailyChannelId = 'kaskita_daily_reminder';
  static const String _dailyChannelName = 'Pengingat Catat Harian';
  static const String _quickShortcutChannelId = 'kaskita_quick_shortcut';
  static const String _quickShortcutChannelName = 'Pintasan Catat Cepat';
  static const String quickRecordPayload = 'kaskita_quick_record';
  static const int dailyReminderNotificationId = 900001;
  static const int dailyReminderMiddayNotificationId = 900002;
  static const int quickShortcutNotificationId = 900099;
  static const String _keyDueReminderEnabled = 'due_reminders_enabled';

  static void Function()? _onQuickRecordTap;

  /// Mendaftarkan callback global ketika pengguna mengetuk Pintasan Notifikasi Cepat.
  static void setQuickRecordCallback(void Function() callback) {
    _onQuickRecordTap = callback;
  }

  bool get isPermissionGranted => _permissionGranted;

  Future<void> initialize() async {
    if (!_tzInitialized) {
      tz_data.initializeTimeZones();
      _tzInitialized = true;
    }
    await _configureLocalTimezone();
    if (_initialized) {
      return;
    }
    try {
      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        const AndroidInitializationSettings androidSettings =
            AndroidInitializationSettings('@mipmap/ic_launcher');
        const DarwinInitializationSettings darwinSettings =
            DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );
        await _plugin.initialize(
          settings: const InitializationSettings(
            android: androidSettings,
            iOS: darwinSettings,
          ),
          onDidReceiveNotificationResponse: (NotificationResponse response) {
            if (response.payload == quickRecordPayload) {
              _onQuickRecordTap?.call();
            }
          },
        );
        final NotificationAppLaunchDetails? launchDetails =
            await _plugin.getNotificationAppLaunchDetails();
        if (launchDetails?.didNotificationLaunchApp == true &&
            launchDetails?.notificationResponse?.payload ==
                quickRecordPayload) {
          _onQuickRecordTap?.call();
        }
        final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
            _plugin.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        if (androidPlugin != null) {
          final bool? granted =
              await androidPlugin.requestNotificationsPermission();
          _permissionGranted = granted ?? true;
        }
      }
      _initialized = true;
    } catch (_) {
      // Aman di lingkungan unit test atau desktop tanpa channel notifikasi native
    }
  }

  /// Mengatur `tz.local` memakai IANA timezone asli perangkat (`flutter_timezone`)
  /// dengan fallback berbasis offset agar akurat terhadap DST maupun saat berpindah zona.
  Future<void> _configureLocalTimezone() async {
    try {
      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        final TimezoneInfo tzInfo = await FlutterTimezone.getLocalTimezone();
        if (tzInfo.identifier.isNotEmpty) {
          tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
          return;
        }
      }
    } catch (_) {
      // Fallback ke pencocokan offset di bawah
    }

    final Duration offset = DateTime.now().timeZoneOffset;
    if (offset.inHours == 7 && offset.inMinutes % 60 == 0) {
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
      return;
    }
    if (offset.inHours == 8 && offset.inMinutes % 60 == 0) {
      tz.setLocalLocation(tz.getLocation('Asia/Makassar'));
      return;
    }
    if (offset.inHours == 9 && offset.inMinutes % 60 == 0) {
      tz.setLocalLocation(tz.getLocation('Asia/Jayapura'));
      return;
    }
    for (final tz.Location loc in tz.timeZoneDatabase.locations.values) {
      if (loc.currentTimeZone.offset == offset) {
        tz.setLocalLocation(loc);
        return;
      }
    }
    tz.setLocalLocation(tz.UTC);
  }

  /// Membatalkan seluruh pengingat lokal yang telah dijadwalkan.
  Future<void> cancelAllReminders() async {
    await initialize();
    try {
      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        await _plugin.cancelAll();
      }
    } catch (_) {}
  }

  /// Menyinkronkan pengingat jatuh tempo dan pengingat catat harian sesuai preferensi.
  Future<int> syncIfEnabled({required String languageCode}) async {
    final Database db = await _dbHelper.database;
    final List<Map<String, Object?>> rows = await db.query('app_settings');
    final Map<String, String> settings = <String, String>{
      for (final Map<String, Object?> r in rows)
        if (r['setting_key'] is String && r['setting_value'] is String)
          r['setting_key']! as String: r['setting_value']! as String,
    };
    final bool dueEnabled = settings[_keyDueReminderEnabled] != '0';
    final bool dailyEnabled =
        settings[AppConstants.keyDailyReminderEnabled] != '0';
    final bool middayEnabled = dailyEnabled &&
        settings[AppConstants.keyDailyReminderMiddayEnabled] != '0';
    final bool eveningEnabled = dailyEnabled &&
        settings[AppConstants.keyDailyReminderEveningEnabled] != '0';
    final bool quickShortcutEnabled =
        settings[AppConstants.keyQuickNotificationShortcut] == '1';

    if (!dueEnabled && !middayEnabled && !eveningEnabled) {
      await cancelAllReminders();
      if (quickShortcutEnabled) {
        await syncQuickShortcutNotification(
          enabled: true,
          languageCode: languageCode,
        );
      }
      return 0;
    }

    int count = 0;
    if (dueEnabled) {
      count = await syncDueDateReminders(
        languageCode: languageCode,
        syncDailyAfter: false,
      );
    } else {
      await cancelAllReminders();
    }

    await _scheduleDailySlotsFromMap(settings, languageCode: languageCode);
    await syncQuickShortcutNotification(
      enabled: quickShortcutEnabled,
      languageCode: languageCode,
    );
    return count;
  }

  /// Menampilkan atau membatalkan Pintasan Notifikasi Cepat senyap (`ongoing`)
  /// agar pengguna dapat membuka form `+ Catat` dalam 1 ketukan dari bilah notifikasi.
  Future<bool> syncQuickShortcutNotification({
    required bool enabled,
    required String languageCode,
  }) async {
    await initialize();
    final bool isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    if (!isMobile) {
      return true;
    }
    try {
      if (!enabled) {
        await _plugin.cancel(id: quickShortcutNotificationId);
        return true;
      }
      if (!_permissionGranted) {
        return false;
      }
      final bool isEn = languageCode.toLowerCase().startsWith('en');
      final String title =
          isEn ? 'KasKita • Quick Record (+)' : 'KasKita • Catat Cepat (+)';
      final String body = isEn
          ? 'Tap to immediately log a new transaction (< 5 sec).'
          : 'Ketuk untuk langsung mencatat transaksi baru (< 5 detik).';
      await _plugin.show(
        id: quickShortcutNotificationId,
        title: title,
        body: body,
        payload: quickRecordPayload,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _quickShortcutChannelId,
            _quickShortcutChannelName,
            importance: Importance.low,
            priority: Priority.low,
            ongoing: true,
            autoCancel: false,
            playSound: false,
            enableVibration: false,
            showWhen: false,
          ),
          iOS: DarwinNotificationDetails(presentSound: false),
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Menjadwalkan pengingat H-1 dan Hari-H (pukul 09:00) untuk seluruh tagihan
  /// belum lunas yang memiliki tanggal jatuh tempo (`due_date`) ke depan.
  /// Mengembalikan jumlah pengingat yang dijadwalkan.
  Future<int> syncDueDateReminders({
    required String languageCode,
    bool syncDailyAfter = true,
  }) async {
    await initialize();

    final Database db = await _dbHelper.database;
    final List<Map<String, Object?>> lockRows = await db.query(
      'app_settings',
      columns: <String>['setting_value'],
      where: 'setting_key = ?',
      whereArgs: <Object>[AppConstants.keyAppLockEnabled],
      limit: 1,
    );
    final bool redactPii = lockRows.isNotEmpty &&
        (lockRows.first['setting_value'] as String?) == '1';

    final List<Map<String, Object?>> rows = await db.rawQuery('''
      SELECT 
        d.id,
        d.debt_type,
        d.remaining_amount,
        d.due_date,
        d.note,
        c.name AS contact_name
      FROM debts d
      INNER JOIN contacts c ON d.contact_id = c.id
      WHERE d.status != 'PAID'
        AND d.due_date IS NOT NULL
        AND d.due_date != ''
    ''');

    try {
      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        await _plugin.cancelAll();
      }
    } catch (_) {}

    final bool isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    if (isMobile && !_permissionGranted) {
      return 0;
    }

    final DateTime now = DateTime.now();
    int scheduledCount = 0;

    for (final Map<String, Object?> row in rows) {
      final int debtId = (row['id'] as int?) ?? 0;
      final String debtType = (row['debt_type'] as String?) ?? 'RECEIVABLE';
      final int remaining = (row['remaining_amount'] as int?) ?? 0;
      final String contactName = (row['contact_name'] as String?) ?? '';
      final String dueStr = (row['due_date'] as String?) ?? '';
      final DateTime? dueDate = DateTime.tryParse(dueStr);
      if (dueDate == null || remaining <= 0) {
        continue;
      }

      final DateTime hMinus1 = DateTime(
        dueDate.year,
        dueDate.month,
        dueDate.day - 1,
        9,
        0,
      );
      final DateTime dayD = DateTime(
        dueDate.year,
        dueDate.month,
        dueDate.day,
        9,
        0,
      );

      final String amountText = CurrencyFormatter.format(remaining);
      final bool isId = languageCode == 'id';

      if (hMinus1.isAfter(now)) {
        final String title = isId
            ? 'Pengingat H-1 Jatuh Tempo'
            : 'Due Tomorrow Reminder';
        final String body = redactPii
            ? (isId
                ? 'Ada tagihan yang jatuh tempo besok. Buka KasKita untuk melihat detail.'
                : 'You have a due item tomorrow. Open KasKita to view details.')
            : (debtType == 'RECEIVABLE'
                ? (isId
                    ? 'Besok jatuh tempo piutang $contactName ($amountText).'
                    : 'Tomorrow $contactName owes you $amountText due.')
                : (isId
                    ? 'Besok jatuh tempo hutang Anda ke $contactName ($amountText).'
                    : 'Tomorrow your payable to $contactName ($amountText) is due.'));
        final bool ok = await _scheduleAt(
          id: debtId * 10 + 1,
          when: hMinus1,
          title: title,
          body: body,
        );
        if (ok) {
          scheduledCount++;
        }
      }

      if (dayD.isAfter(now)) {
        final String title = isId
            ? 'Jatuh Tempo Hari Ini'
            : 'Due Today Reminder';
        final String body = redactPii
            ? (isId
                ? 'Ada tagihan yang jatuh tempo hari ini. Buka KasKita untuk melihat detail.'
                : 'You have a due item today. Open KasKita to view details.')
            : (debtType == 'RECEIVABLE'
                ? (isId
                    ? 'Hari ini jatuh tempo piutang $contactName ($amountText).'
                    : 'Today $contactName owes you $amountText due.')
                : (isId
                    ? 'Hari ini jatuh tempo hutang Anda ke $contactName ($amountText).'
                    : 'Today your payable to $contactName ($amountText) is due.'));
        final bool ok = await _scheduleAt(
          id: debtId * 10 + 2,
          when: dayD,
          title: title,
          body: body,
        );
        if (ok) {
          scheduledCount++;
        }
      }
    }

    if (syncDailyAfter) {
      final List<Map<String, Object?>> dailyRows = await db.query(
        'app_settings',
        where: 'setting_key IN (?, ?, ?, ?, ?, ?)',
        whereArgs: <Object>[
          AppConstants.keyDailyReminderEnabled,
          AppConstants.keyDailyReminderMiddayEnabled,
          AppConstants.keyDailyReminderMiddayHour,
          AppConstants.keyDailyReminderMiddayMinute,
          AppConstants.keyDailyReminderEveningEnabled,
          AppConstants.keyDailyReminderHour,
        ],
      );
      final List<Map<String, Object?>> minuteRows = await db.query(
        'app_settings',
        where: 'setting_key = ?',
        whereArgs: <Object>[AppConstants.keyDailyReminderMinute],
      );
      final Map<String, String> dailyMap = <String, String>{
        for (final Map<String, Object?> r in <Map<String, Object?>>[
          ...dailyRows,
          ...minuteRows,
        ])
          if (r['setting_key'] is String && r['setting_value'] is String)
            r['setting_key']! as String: r['setting_value']! as String,
      };
      await _scheduleDailySlotsFromMap(dailyMap, languageCode: languageCode);
    }

    return scheduledCount;
  }

  Future<void> _scheduleDailySlotsFromMap(
    Map<String, String> settings, {
    required String languageCode,
  }) async {
    final bool dailyEnabled =
        settings[AppConstants.keyDailyReminderEnabled] != '0';
    if (!dailyEnabled) {
      return;
    }
    final bool middayEnabled =
        settings[AppConstants.keyDailyReminderMiddayEnabled] != '0';
    final bool eveningEnabled =
        settings[AppConstants.keyDailyReminderEveningEnabled] != '0';

    if (middayEnabled) {
      final int middayHour = (int.tryParse(
                settings[AppConstants.keyDailyReminderMiddayHour] ?? '',
              ) ??
              AppConstants.defaultDailyReminderMiddayHour)
          .clamp(0, 23);
      final int middayMinute = (int.tryParse(
                settings[AppConstants.keyDailyReminderMiddayMinute] ?? '',
              ) ??
              AppConstants.defaultDailyReminderMiddayMinute)
          .clamp(0, 59);
      await scheduleDailyLoggingReminder(
        hour: middayHour,
        minute: middayMinute,
        languageCode: languageCode,
        isMiddaySlot: true,
      );
    }

    if (eveningEnabled) {
      final int eveningHour = (int.tryParse(
                settings[AppConstants.keyDailyReminderHour] ?? '',
              ) ??
              AppConstants.defaultDailyReminderHour)
          .clamp(0, 23);
      final int eveningMinute = (int.tryParse(
                settings[AppConstants.keyDailyReminderMinute] ?? '',
              ) ??
              AppConstants.defaultDailyReminderMinute)
          .clamp(0, 59);
      await scheduleDailyLoggingReminder(
        hour: eveningHour,
        minute: eveningMinute,
        languageCode: languageCode,
        isMiddaySlot: false,
      );
    }
  }

  /// Menjadwalkan pengingat catat harian berulang pada jam `hour:minute` lokal.
  /// Mendukung slot Siang (`isMiddaySlot: true`) dan slot Malam (`isMiddaySlot: false`).
  Future<bool> scheduleDailyLoggingReminder({
    required int hour,
    required int minute,
    required String languageCode,
    bool isMiddaySlot = false,
  }) async {
    await initialize();
    final bool isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    if (!isMobile) {
      return true;
    }
    if (!_permissionGranted) {
      return false;
    }
    final bool isId = languageCode == 'id';
    final String title = isMiddaySlot
        ? (isId
            ? 'Pengingat Siang • Catat Pengeluaran'
            : 'Midday Check-in • Log Expenses')
        : (isId
            ? 'Pengingat Malam • Rekap Keuangan Hari Ini'
            : 'Evening Wrap-up • Log Today’s Cashflow');
    final String body = isMiddaySlot
        ? (isId
            ? 'Ada makan siang, jajan, atau talangan teman tadi? Catat cepat di KasKita sebelum lupa.'
            : 'Had lunch, snacks, or shared bills? Record them quickly in KasKita before you forget.')
        : (isId
            ? 'Luangkan 5 detik untuk melengkapi catatan keuangan atau talangan hari ini di KasKita.'
            : 'Take 5 seconds to wrap up today’s expenses or shared bills in KasKita.');
    try {
      final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
      tz.TZDateTime next = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );
      if (!next.isAfter(now)) {
        next = next.add(const Duration(days: 1));
      }
      await _plugin.zonedSchedule(
        id: isMiddaySlot
            ? dailyReminderMiddayNotificationId
            : dailyReminderNotificationId,
        scheduledDate: next,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _dailyChannelId,
            _dailyChannelName,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _scheduleAt({
    required int id,
    required DateTime when,
    required String title,
    required String body,
  }) async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      return true;
    }
    try {
      final tz.TZDateTime tzWhen = tz.TZDateTime.from(when, tz.local);
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: tzWhen,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            importance: Importance.high,
            priority: Priority.high,
            visibility: NotificationVisibility.private,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}


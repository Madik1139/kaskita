class AppConstants {
  AppConstants._();

  static const String appName = 'KasKita';
  static const String appVersion = '1.11.1';
  static const String dbName = 'kaskita_ledger.db';
  static const int dbVersion = 8;

  // GitHub OTA Release Endpoint
  static const String githubRepoOwner = 'Madik1139';
  static const String githubRepoName = 'kaskita';
  static const String githubLatestReleaseApi =
      'https://api.github.com/repos/$githubRepoOwner/$githubRepoName/releases/latest';
  static const String githubReleasesWebUrl =
      'https://github.com/$githubRepoOwner/$githubRepoName/releases';
  static const String githubIssuesUrl =
      'https://github.com/$githubRepoOwner/$githubRepoName/issues/new';
  static const String feedbackEmail = 'emienda84@gmail.com';

  // App Settings Keys
  static const String keyLendingCapLimit = 'lending_cap_limit';
  static const String keyOnboardingPromptShown = 'onboarding_prompt_shown';
  static const String keyLastSeenAppVersion = 'last_seen_app_version';
  static const String keyIgnoredOtaVersion = 'ignored_ota_version';
  static const String keyThemeMode = 'theme_mode';
  static const String keyAppLocale = 'app_locale';
  static const String keyAppLockEnabled = 'app_lock_enabled';
  static const String keyAppLockGraceSeconds = 'app_lock_grace_seconds';
  static const int defaultAppLockGraceSeconds = 30;
  static const List<int> supportedAppLockGraceSeconds = <int>[0, 30, 60, 300];
  static const String keyDailyReminderEnabled = 'daily_reminder_enabled';
  static const String keyDailyReminderMiddayEnabled =
      'daily_reminder_midday_enabled';
  static const String keyDailyReminderMiddayHour = 'daily_reminder_midday_hour';
  static const String keyDailyReminderMiddayMinute =
      'daily_reminder_midday_minute';
  static const String keyDailyReminderEveningEnabled =
      'daily_reminder_evening_enabled';
  static const String keyDailyReminderHour = 'daily_reminder_hour';
  static const String keyDailyReminderMinute = 'daily_reminder_minute';
  static const String keyQuickNotificationShortcut =
      'quick_notification_shortcut';
  static const int defaultDailyReminderMiddayHour = 13;
  static const int defaultDailyReminderMiddayMinute = 0;
  static const int defaultDailyReminderHour = 20;
  static const int defaultDailyReminderMinute = 0;
  static const String keyHomeBalanceCardVisible = 'home_balance_card_visible';
  static const String keyDefaultHomeSubTab = 'default_home_sub_tab';
  static const String keyCalendarStartDay = 'calendar_start_day';
  static const String keyMonthlyStartDay = 'monthly_start_day';
  static const String keyAiAssistantEnabled = 'ai_assistant_enabled';
  static const String keyAiGeminiModel = 'ai_gemini_model';
  static const String secureKeyAppPin = 'kaskita_secure_app_pin';
  static const String secureKeyGeminiApiKey = 'kaskita_secure_gemini_api_key';

  static const String defaultGeminiModel = 'gemini-2.5-flash';
  static const List<String> supportedGeminiModels = <String>[
    'gemini-2.5-flash',
    'gemini-2.5-flash-lite',
    'gemini-2.5-pro',
  ];
  static const String googleAiStudioApiKeyUrl =
      'https://aistudio.google.com/apikey';

  // Default Lending Cap (Rp 1.000.000)
  static const int defaultLendingCap = 1000000;

  // Default Expense Categories (6 Fixed)
  static const List<Map<String, Object>> defaultExpenseCategories = <Map<String, Object>>[
    <String, Object>{
      'name': 'Makan & Minum',
      'type': 'EXPENSE',
      'icon_name': 'utensils',
      'color_hex': '#C83349',
      'is_default': 1,
      'sort_order': 0,
    },
    <String, Object>{
      'name': 'Transport & BBM',
      'type': 'EXPENSE',
      'icon_name': 'car',
      'color_hex': '#D97706',
      'is_default': 1,
      'sort_order': 1,
    },
    <String, Object>{
      'name': 'Belanja Harian',
      'type': 'EXPENSE',
      'icon_name': 'shopping_bag',
      'color_hex': '#0F5247',
      'is_default': 1,
      'sort_order': 2,
    },
    <String, Object>{
      'name': 'Tagihan & Kuota',
      'type': 'EXPENSE',
      'icon_name': 'zap',
      'color_hex': '#1D4ED8',
      'is_default': 1,
      'sort_order': 3,
    },
    <String, Object>{
      'name': 'Hiburan & Nongkrong',
      'type': 'EXPENSE',
      'icon_name': 'coffee',
      'color_hex': '#9333EA',
      'is_default': 1,
      'sort_order': 4,
    },
    <String, Object>{
      'name': 'Lainnya',
      'type': 'EXPENSE',
      'icon_name': 'more_horizontal',
      'color_hex': '#686B73',
      'is_default': 1,
      'sort_order': 5,
    },
  ];

  // Default Income Categories (4 Fixed)
  static const List<Map<String, Object>> defaultIncomeCategories = <Map<String, Object>>[
    <String, Object>{
      'name': 'Gaji / Upah',
      'type': 'INCOME',
      'icon_name': 'briefcase',
      'color_hex': '#0D7A5F',
      'is_default': 1,
      'sort_order': 0,
    },
    <String, Object>{
      'name': 'Hasil Usaha',
      'type': 'INCOME',
      'icon_name': 'store',
      'color_hex': '#0F5247',
      'is_default': 1,
      'sort_order': 1,
    },
    <String, Object>{
      'name': 'Bonus / Pemberian',
      'type': 'INCOME',
      'icon_name': 'gift',
      'color_hex': '#1D4ED8',
      'is_default': 1,
      'sort_order': 2,
    },
    <String, Object>{
      'name': 'Lainnya',
      'type': 'INCOME',
      'icon_name': 'plus_circle',
      'color_hex': '#686B73',
      'is_default': 1,
      'sort_order': 3,
    },
  ];
}


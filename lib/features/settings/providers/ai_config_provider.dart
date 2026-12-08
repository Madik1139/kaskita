import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
import '../../transactions/providers/smart_input_provider.dart';
import '../data/ai_config_service.dart';
import '../models/settings_models.dart';

final Provider<AiConfigService> aiConfigServiceProvider =
    Provider<AiConfigService>(
  (Ref ref) => AiConfigService(DatabaseHelper.instance),
);

final AsyncNotifierProvider<AiConfigNotifier, AiConfigModel> aiConfigProvider =
    AsyncNotifierProvider<AiConfigNotifier, AiConfigModel>(
  AiConfigNotifier.new,
);

class AiConfigNotifier extends AsyncNotifier<AiConfigModel> {
  @override
  Future<AiConfigModel> build() =>
      ref.read(aiConfigServiceProvider).loadConfig();

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(aiConfigServiceProvider).loadConfig(),
    );
  }

  /// Memverifikasi API Key terhadap Gemini API lalu menyimpannya terenkripsi.
  Future<void> verifyAndSaveApiKey({
    required String apiKey,
    required String model,
  }) async {
    final String trimmed = apiKey.trim();
    if (!AiConfigService.isPlausibleApiKey(trimmed)) {
      await ref.read(aiConfigServiceProvider).saveApiKey(trimmed, model: model);
      return;
    }
    await ref.read(geminiTransactionAiServiceProvider).verifyApiKey(
          apiKey: trimmed,
          model: model,
        );
    await ref
        .read(aiConfigServiceProvider)
        .saveApiKey(trimmed, model: model);
    await refresh();
  }

  Future<void> setEnabled(bool enabled) async {
    await ref.read(aiConfigServiceProvider).setEnabled(enabled);
    await refresh();
  }

  Future<void> setModel(String model) async {
    await ref.read(aiConfigServiceProvider).setModel(model);
    await refresh();
  }

  Future<void> clearApiKey() async {
    await ref.read(aiConfigServiceProvider).clearApiKey();
    await refresh();
  }
}

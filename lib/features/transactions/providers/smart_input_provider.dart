import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/gemini_transaction_ai_service.dart';
import '../data/receipt_ocr_service.dart';
import '../data/voice_input_service.dart';

final Provider<VoiceInputService> voiceInputServiceProvider =
    Provider<VoiceInputService>((Ref ref) => VoiceInputService());

final Provider<ReceiptOcrService> receiptOcrServiceProvider =
    Provider<ReceiptOcrService>((Ref ref) => ReceiptOcrService());

final Provider<GeminiTransactionAiService> geminiTransactionAiServiceProvider =
    Provider<GeminiTransactionAiService>(
  (Ref ref) => const GeminiTransactionAiService(),
);

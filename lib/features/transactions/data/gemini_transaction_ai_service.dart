import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/date_formatter.dart';
import '../../wallets/models/category_model.dart';
import '../../wallets/models/wallet_model.dart';
import '../models/smart_input_result.dart';
import '../models/transaction_model.dart';

/// Layanan Gemini Multimodal AI (BYOK) berbasis `dart:io` `HttpClient`
/// untuk menganalisis transkrip suara kompleks maupun foto struk/nota/transfer.
///
/// API Key selalu dikirim melalui header `x-goog-api-key` (tidak pernah di URL).
class GeminiTransactionAiService {
  const GeminiTransactionAiService({
    HttpClient Function()? httpClientFactory,
  }) : _httpClientFactory = httpClientFactory;

  final HttpClient Function()? _httpClientFactory;

  static const int _maxResponseBytes = 1024 * 1024; // 1 MB
  static const int _maxImageBytes = 12 * 1024 * 1024; // 12 MB
  static const Set<String> _validTrxTypes = <String>{
    'EXPENSE',
    'INCOME',
    'RECEIVABLE_OUT',
    'DEBT_IN',
  };

  /// Memverifikasi apakah API Key & model yang dimasukkan pengguna sah.
  /// Menggunakan endpoint metadata model AI Studio (`GET /v1beta/models/{model}`)
  /// agar bebas konsumsi token, serta fallback otomatis ke Vertex AI Express Mode
  /// (`aiplatform.googleapis.com`) jika key berformat `AQ.` berasal dari Google Cloud.
  Future<void> verifyApiKey({
    required String apiKey,
    String model = AppConstants.defaultGeminiModel,
  }) async {
    final String trimmedKey = apiKey.trim();
    final String safeModel =
        AppConstants.supportedGeminiModels.contains(model)
            ? model
            : AppConstants.defaultGeminiModel;
    final Uri aiStudioUri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$safeModel',
    );
    try {
      await _verifyGetEndpoint(uri: aiStudioUri, apiKey: trimmedKey);
      return;
    } on AppException catch (err) {
      if (err.code == AppErrorCode.aiApiKeyInvalid &&
          isAuthKeyFormat(trimmedKey)) {
        // Fallback: AQ.* key dapat berasal dari Vertex AI Express Mode.
        await _postToEndpoint(
          uri: _vertexExpressGenerateUri(safeModel),
          apiKey: trimmedKey,
          requestBody: <String, Object?>{
            'contents': <Object?>[
              <String, Object?>{
                'role': 'user',
                'parts': <Object?>[
                  <String, Object?>{'text': 'OK'},
                ],
              },
            ],
            'generationConfig': <String, Object?>{
              'maxOutputTokens': 1,
              'temperature': 0.0,
              if (safeModel == 'gemini-2.5-flash' ||
                  safeModel == 'gemini-2.5-flash-lite')
                'thinkingConfig': <String, Object?>{'thinkingBudget': 0},
            },
          },
          timeout: const Duration(seconds: 20),
          requireNonEmptyText: false,
        );
        return;
      }
      rethrow;
    }
  }

  Future<void> _verifyGetEndpoint({
    required Uri uri,
    required String apiKey,
  }) async {
    final HttpClient client = (_httpClientFactory?.call() ?? HttpClient())
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final HttpClientRequest request = await client.getUrl(uri);
      request.headers.set('x-goog-api-key', apiKey);

      final HttpClientResponse response =
          await request.close().timeout(const Duration(seconds: 20));
      await _throwIfErrorStatus(response);
      // Drain body agar koneksi ditutup bersih.
      await _readBoundedBody(response);
    } on AppException {
      rethrow;
    } catch (_) {
      throw const AppException(AppErrorCode.aiRequestFailed);
    } finally {
      client.close(force: true);
    }
  }

  /// Mendeteksi apakah key menggunakan format Google Auth Key modern (`AQ.`).
  static bool isAuthKeyFormat(String apiKey) =>
      apiKey.trim().startsWith('AQ.');

  static Uri _vertexExpressGenerateUri(String safeModel) => Uri.parse(
        'https://aiplatform.googleapis.com/v1/publishers/google/models/$safeModel:generateContent',
      );

  /// Menganalisis transkrip suara menggunakan Gemini dengan konteks dompet,
  /// kategori, dan kontak pengguna.
  Future<SmartInputResult> parseVoiceTranscript({
    required String apiKey,
    required String model,
    required String transcript,
    required List<WalletModel> wallets,
    required List<CategoryModel> categories,
    required List<ContactOptionModel> contacts,
    required DateTime referenceDate,
    String languageCode = 'id',
  }) async {
    final String prompt = _buildPrompt(
      isReceiptImage: false,
      transcript: transcript,
      wallets: wallets,
      categories: categories,
      contacts: contacts,
      referenceDate: referenceDate,
      languageCode: languageCode,
    );

    final Map<String, Object?> body = <String, Object?>{
      'contents': <Object?>[
        <String, Object?>{
          'role': 'user',
          'parts': <Object?>[
            <String, Object?>{'text': prompt},
          ],
        },
      ],
      'generationConfig': _buildGenerationConfig(model),
    };

    final String responseText = await _postGenerateContent(
      apiKey: apiKey,
      model: model,
      requestBody: body,
    );

    return parseAiJsonText(
      responseText,
      wallets: wallets,
      categories: categories,
      contacts: contacts,
      rawText: transcript,
    );
  }

  /// Menganalisis gambar struk/nota/bukti transfer secara langsung (multimodal vision).
  Future<SmartInputResult> parseReceiptImage({
    required String apiKey,
    required String model,
    required String imagePath,
    required List<WalletModel> wallets,
    required List<CategoryModel> categories,
    required List<ContactOptionModel> contacts,
    required DateTime referenceDate,
    bool savePhoto = false,
    String languageCode = 'id',
  }) async {
    final File imageFile = File(imagePath);
    if (!await imageFile.exists()) {
      throw const AppException(AppErrorCode.receiptScanFailed);
    }
    final List<int> imageBytes = await imageFile.readAsBytes();
    if (imageBytes.isEmpty || imageBytes.length > _maxImageBytes) {
      throw const AppException(AppErrorCode.receiptScanFailed);
    }

    final String mimeType = _resolveMimeType(imagePath);
    final String prompt = _buildPrompt(
      isReceiptImage: true,
      wallets: wallets,
      categories: categories,
      contacts: contacts,
      referenceDate: referenceDate,
      languageCode: languageCode,
    );

    final Map<String, Object?> body = <String, Object?>{
      'contents': <Object?>[
        <String, Object?>{
          'role': 'user',
          'parts': <Object?>[
            <String, Object?>{'text': prompt},
            <String, Object?>{
              'inlineData': <String, Object?>{
                'mimeType': mimeType,
                'data': base64Encode(imageBytes),
              },
            },
          ],
        },
      ],
      'generationConfig': _buildGenerationConfig(model),
    };

    final String responseText = await _postGenerateContent(
      apiKey: apiKey,
      model: model,
      requestBody: body,
      timeout: const Duration(seconds: 60),
    );

    return parseAiJsonText(
      responseText,
      wallets: wallets,
      categories: categories,
      contacts: contacts,
      rawText: '',
      tempImagePath: imagePath,
      savePhoto: savePhoto,
    );
  }

  Future<String> _postGenerateContent({
    required String apiKey,
    required String model,
    required Map<String, Object?> requestBody,
    Duration timeout = const Duration(seconds: 40),
  }) async {
    final String trimmedKey = apiKey.trim();
    final String safeModel =
        AppConstants.supportedGeminiModels.contains(model)
            ? model
            : AppConstants.defaultGeminiModel;
    final Uri aiStudioUri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$safeModel:generateContent',
    );
    try {
      return await _postWithConfigFallback(
        uri: aiStudioUri,
        apiKey: trimmedKey,
        requestBody: requestBody,
        timeout: timeout,
      );
    } on AppException catch (err) {
      if ((err.code == AppErrorCode.aiApiKeyInvalid ||
              err.code == AppErrorCode.aiRequestFailed) &&
          isAuthKeyFormat(trimmedKey)) {
        return _postWithConfigFallback(
          uri: _vertexExpressGenerateUri(safeModel),
          apiKey: trimmedKey,
          requestBody: requestBody,
          timeout: timeout,
        );
      }
      rethrow;
    }
  }

  /// Mengirim request ke endpoint Gemini; jika endpoint menolak field lanjutan
  /// (`thinkingConfig` / `responseMimeType`), otomatis mencoba ulang sekali
  /// dengan `generationConfig` minimal agar kompatibel dengan AI Studio & Vertex AI.
  Future<String> _postWithConfigFallback({
    required Uri uri,
    required String apiKey,
    required Map<String, Object?> requestBody,
    required Duration timeout,
  }) async {
    try {
      return await _postToEndpoint(
        uri: uri,
        apiKey: apiKey,
        requestBody: requestBody,
        timeout: timeout,
      );
    } on AppException catch (err) {
      final Object? genCfg = requestBody['generationConfig'];
      final bool hasExtendedConfig = genCfg is Map<String, Object?> &&
          (genCfg.containsKey('thinkingConfig') ||
              genCfg.containsKey('responseMimeType'));
      if (err.code == AppErrorCode.aiRequestFailed && hasExtendedConfig) {
        final Map<String, Object?> fallbackBody = <String, Object?>{
          ...requestBody,
          'generationConfig': const <String, Object?>{'temperature': 0.1},
        };
        return _postToEndpoint(
          uri: uri,
          apiKey: apiKey,
          requestBody: fallbackBody,
          timeout: timeout,
        );
      }
      rethrow;
    }
  }

  Future<String> _postToEndpoint({
    required Uri uri,
    required String apiKey,
    required Map<String, Object?> requestBody,
    Duration timeout = const Duration(seconds: 40),
    bool requireNonEmptyText = true,
  }) async {
    final HttpClient client = (_httpClientFactory?.call() ?? HttpClient())
      ..connectionTimeout = const Duration(seconds: 15);

    try {
      final HttpClientRequest request = await client.postUrl(uri);
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.headers.set('x-goog-api-key', apiKey);
      request.add(utf8.encode(jsonEncode(requestBody)));

      final HttpClientResponse response = await request.close().timeout(timeout);

      await _throwIfErrorStatus(response);

      final String rawBody = await _readBoundedBody(response);
      final Map<String, dynamic> decoded =
          jsonDecode(rawBody) as Map<String, dynamic>;
      final dynamic candidates = decoded['candidates'];
      if (candidates is! List<dynamic> || candidates.isEmpty) {
        if (!requireNonEmptyText) return '';
        throw const AppException(AppErrorCode.aiRequestFailed);
      }
      final dynamic content = (candidates.first as Map<String, dynamic>)['content'];
      final dynamic parts =
          content is Map<String, dynamic> ? content['parts'] : null;
      final String text = extractTextFromParts(parts);
      if (requireNonEmptyText && text.trim().isEmpty) {
        throw const AppException(AppErrorCode.aiRequestFailed);
      }
      return text;
    } on AppException {
      rethrow;
    } catch (_) {
      throw const AppException(AppErrorCode.aiRequestFailed);
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _throwIfErrorStatus(HttpClientResponse response) async {
    if (response.statusCode == HttpStatus.unauthorized ||
        response.statusCode == HttpStatus.forbidden ||
        response.statusCode == HttpStatus.badRequest) {
      final String errBody = await _readBoundedBody(response);
      final String lower = errBody.toLowerCase();
      if (lower.contains('api_key') ||
          lower.contains('api key') ||
          lower.contains('invalid argument') ||
          response.statusCode == HttpStatus.unauthorized ||
          response.statusCode == HttpStatus.forbidden) {
        throw const AppException(AppErrorCode.aiApiKeyInvalid);
      }
      throw const AppException(AppErrorCode.aiRequestFailed);
    }
    if (response.statusCode == HttpStatus.tooManyRequests) {
      throw const AppException(AppErrorCode.aiRateLimited);
    }
    if (response.statusCode != HttpStatus.ok) {
      throw const AppException(AppErrorCode.aiRequestFailed);
    }
  }

  Future<String> _readBoundedBody(HttpClientResponse response) async {
    final List<int> bytes = <int>[];
    await for (final List<int> chunk
        in response.timeout(const Duration(seconds: 20))) {
      if (bytes.length + chunk.length > _maxResponseBytes) {
        throw const AppException(AppErrorCode.aiRequestFailed);
      }
      bytes.addAll(chunk);
    }
    return utf8.decode(bytes);
  }

  /// Membangun `generationConfig` optimal per model Gemini (menonaktifkan atau
  /// membatasi *thinking* pada seri 2.5 agar ekstraksi JSON struk cepat & bebas timeout).
  static Map<String, Object?> _buildGenerationConfig(String model) {
    final String safeModel =
        AppConstants.supportedGeminiModels.contains(model)
            ? model
            : AppConstants.defaultGeminiModel;
    final Map<String, Object?> config = <String, Object?>{
      'responseMimeType': 'application/json',
      'temperature': 0.1,
    };
    if (safeModel == 'gemini-2.5-flash' ||
        safeModel == 'gemini-2.5-flash-lite') {
      config['thinkingConfig'] = <String, Object?>{'thinkingBudget': 0};
    } else if (safeModel == 'gemini-2.5-pro') {
      config['thinkingConfig'] = <String, Object?>{'thinkingBudget': 128};
    }
    return config;
  }

  /// Mengekstrak teks jawaban JSON dari array `parts` Gemini sambil melewati
  /// blok `thought: true` yang dapat muncul pada model Gemini 2.5.
  static String extractTextFromParts(dynamic parts) {
    if (parts is! List<dynamic> || parts.isEmpty) {
      return '';
    }
    final StringBuffer nonThoughtBuffer = StringBuffer();
    String fallbackText = '';
    for (final dynamic item in parts) {
      if (item is! Map<String, dynamic>) continue;
      final String? text = item['text'] as String?;
      if (text == null || text.trim().isEmpty) continue;
      if (item['thought'] == true) {
        fallbackText = text;
        continue;
      }
      nonThoughtBuffer.write(text);
    }
    final String result = nonThoughtBuffer.toString().trim();
    return result.isNotEmpty ? result : fallbackText.trim();
  }

  static String _resolveMimeType(String imagePath) {
    final String ext = p.extension(imagePath).toLowerCase();
    switch (ext) {
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      case '.heic':
        return 'image/heic';
      case '.heif':
        return 'image/heif';
      default:
        return 'image/jpeg';
    }
  }

  static String _buildPrompt({
    required bool isReceiptImage,
    required List<WalletModel> wallets,
    required List<CategoryModel> categories,
    required List<ContactOptionModel> contacts,
    required DateTime referenceDate,
    required String languageCode,
    String? transcript,
  }) {
    final String todayIso = DateFormatter.toIsoDate(referenceDate);
    final String walletList = wallets.map((WalletModel w) => w.name).join(', ');
    final String expenseCats = categories
        .where((CategoryModel c) => c.type == 'EXPENSE')
        .map((CategoryModel c) => c.name)
        .join(', ');
    final String incomeCats = categories
        .where((CategoryModel c) => c.type == 'INCOME')
        .map((CategoryModel c) => c.name)
        .join(', ');
    final String contactList =
        contacts.map((ContactOptionModel c) => c.name).join(', ');

    final String sourceInstruction = isReceiptImage
        ? 'Extract transaction details from this receipt, invoice, handwritten note, or payment screenshot. '
            'CRITICAL: For "amount", always extract the FINAL net amount actually paid after discounts/vouchers '
            '(e.g. "TOTAL BELANJA", "GRAND TOTAL", "NON TUNAI", "QRIS", "PURCHASE"). '
            'NEVER use "HARGA JUAL", "DPP", "SUBTOTAL" before discount, "ANDA HEMAT", or "KEMBALI". '
            'For "note", use the real store/merchant brand name (e.g. "Indomaret", "Alfamart"), NOT corporate office address lines like "Gedung Menara".'
        : 'Extract transaction details from this spoken user transcript: "${transcript ?? ''}"';

    return '''
You are a financial ledger parser for KasKita (Indonesian Rupiah integer amounts, no decimals).
Today's date is $todayIso. Preferred note language: ${languageCode == 'en' ? 'English' : 'Indonesian'}.
$sourceInstruction

Available wallets: [$walletList]
Available EXPENSE categories: [$expenseCats]
Available INCOME categories: [$incomeCats]
Known contacts: [$contactList]

Return ONLY a valid JSON object with these exact keys (use null if unknown):
{
  "trx_type": "EXPENSE" | "INCOME" | "RECEIVABLE_OUT" | "DEBT_IN",
  "amount": integer (total Rupiah paid/received, e.g. 35000, never negative),
  "note": string (short clean description or merchant name, max 60 chars),
  "wallet_name": string or null (must match one of Available wallets if mentioned),
  "category_name": string or null (must match one of the categories for trx_type),
  "trx_date": "YYYY-MM-DD" or null,
  "is_split_talangan": boolean (true ONLY if EXPENSE includes paying for a friend's share),
  "friend_share_amount": integer or 0 (friend's portion if is_split_talangan is true),
  "contact_name": string or null (friend's name for RECEIVABLE_OUT, DEBT_IN, or split talangan)
}
''';
  }

  /// Mem-parsing teks JSON keluaran Gemini menjadi `SmartInputResult` tervalidasi.
  static SmartInputResult parseAiJsonText(
    String rawAiText, {
    required List<WalletModel> wallets,
    required List<CategoryModel> categories,
    required List<ContactOptionModel> contacts,
    String rawText = '',
    String? tempImagePath,
    bool savePhoto = false,
  }) {
    String cleaned = rawAiText.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```(?:json)?\s*', caseSensitive: false), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }
    final int firstBrace = cleaned.indexOf('{');
    final int lastBrace = cleaned.lastIndexOf('}');
    if (firstBrace >= 0 && lastBrace > firstBrace) {
      cleaned = cleaned.substring(firstBrace, lastBrace + 1);
    }

    late final Map<String, dynamic> map;
    try {
      final dynamic decoded = jsonDecode(cleaned);
      if (decoded is! Map<String, dynamic>) {
        throw const AppException(AppErrorCode.aiRequestFailed);
      }
      map = decoded;
    } catch (_) {
      throw const AppException(AppErrorCode.aiRequestFailed);
    }

    final String rawType = ((map['trx_type'] as String?) ?? 'EXPENSE')
        .trim()
        .toUpperCase();
    final String trxType =
        _validTrxTypes.contains(rawType) ? rawType : 'EXPENSE';

    final int? amount = _parsePositiveInt(map['amount']);
    final String? note = _cleanString(map['note']);
    final DateTime? trxDate = _parseIsoDate(map['trx_date'] as String?);

    final int? walletId = _matchWalletId(
      map['wallet_name'] as String?,
      wallets,
    );
    final int? categoryId = _matchCategoryId(
      map['category_name'] as String?,
      trxType,
      categories,
    );

    final String? rawContactName = _cleanString(map['contact_name']);
    final ContactOptionModel? matchedContact =
        _matchContact(rawContactName, contacts);

    final bool rawSplit = map['is_split_talangan'] == true;
    final int rawFriendShare = _parsePositiveInt(map['friend_share_amount']) ?? 0;
    final bool validSplit = trxType == 'EXPENSE' &&
        rawSplit &&
        amount != null &&
        rawFriendShare > 0 &&
        rawFriendShare < amount;

    return SmartInputResult(
      trxType: trxType,
      amount: amount,
      note: note,
      matchedWalletId: walletId,
      matchedCategoryId: categoryId,
      matchedContactId: matchedContact?.id,
      matchedContactName: matchedContact?.name ?? rawContactName,
      trxDate: trxDate,
      isSplitTalangan: validSplit,
      friendShareAmount: validSplit ? rawFriendShare : 0,
      parsedByAi: true,
      rawText: rawText,
      tempImagePath: tempImagePath,
      savePhoto: savePhoto,
    );
  }

  static int? _parsePositiveInt(dynamic raw) {
    if (raw is int && raw > 0) return raw;
    if (raw is double && raw > 0) return raw.round();
    if (raw is String) {
      final String digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
      final int? val = int.tryParse(digits);
      if (val != null && val > 0) return val;
    }
    return null;
  }

  static String? _cleanString(dynamic raw) {
    if (raw is! String) return null;
    final String trimmed = raw.trim();
    return trimmed.isNotEmpty ? trimmed : null;
  }

  static DateTime? _parseIsoDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final DateTime? parsed = DateTime.tryParse(raw.trim());
    if (parsed == null || parsed.year < 2020 || parsed.year > 2035) {
      return null;
    }
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  static int? _matchWalletId(String? name, List<WalletModel> wallets) {
    final String needle = (name ?? '').trim().toLowerCase();
    if (needle.isEmpty) return null;
    for (final WalletModel w in wallets) {
      if (w.name.toLowerCase() == needle) return w.id;
    }
    for (final WalletModel w in wallets) {
      if (w.name.toLowerCase().contains(needle) ||
          needle.contains(w.name.toLowerCase())) {
        return w.id;
      }
    }
    return null;
  }

  static int? _matchCategoryId(
    String? name,
    String trxType,
    List<CategoryModel> categories,
  ) {
    if (trxType != 'EXPENSE' && trxType != 'INCOME') return null;
    final String needle = (name ?? '').trim().toLowerCase();
    if (needle.isEmpty) return null;
    final List<CategoryModel> scoped =
        categories.where((CategoryModel c) => c.type == trxType).toList();
    for (final CategoryModel c in scoped) {
      if (c.name.toLowerCase() == needle) return c.id;
    }
    for (final CategoryModel c in scoped) {
      if (c.name.toLowerCase().contains(needle) ||
          needle.contains(c.name.toLowerCase())) {
        return c.id;
      }
    }
    return null;
  }

  static ContactOptionModel? _matchContact(
    String? name,
    List<ContactOptionModel> contacts,
  ) {
    final String needle = (name ?? '').trim().toLowerCase();
    if (needle.isEmpty) return null;
    for (final ContactOptionModel c in contacts) {
      if (c.name.toLowerCase() == needle) return c;
    }
    for (final ContactOptionModel c in contacts) {
      if (c.name.toLowerCase().contains(needle) ||
          needle.contains(c.name.toLowerCase())) {
        return c;
      }
    }
    return null;
  }
}

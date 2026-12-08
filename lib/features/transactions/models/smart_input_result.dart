import 'package:equatable/equatable.dart';

/// Aksi pintasan cepat saat membuka form transaksi langsung ke mode suara atau struk.
enum TransactionQuickInputAction {
  voice,
  receipt,
}

/// Hasil ekstraksi terstruktur dari input Suara (Speech-to-Text) atau
/// Scan Struk/Gambar (OCR on-device) sebelum diterapkan ke Form Transaksi.
class SmartInputResult extends Equatable {
  const SmartInputResult({
    this.trxType,
    this.amount,
    this.note,
    this.matchedWalletId,
    this.matchedCategoryId,
    this.matchedContactId,
    this.matchedContactName,
    this.trxDate,
    this.isSplitTalangan = false,
    this.friendShareAmount = 0,
    this.parsedByAi = false,
    this.rawText = '',
    this.tempImagePath,
    this.savePhoto = false,
  });

  final String? trxType;
  final int? amount;
  final String? note;
  final int? matchedWalletId;
  final int? matchedCategoryId;
  final int? matchedContactId;
  final String? matchedContactName;
  final DateTime? trxDate;
  final bool isSplitTalangan;
  final int friendShareAmount;
  final bool parsedByAi;
  final String rawText;

  /// Path sementara gambar dari kamera/galeri.
  /// Hanya akan disalin ke folder permanen `receipts/` jika [savePhoto] bernilai `true`.
  final String? tempImagePath;

  /// Pilihan pengguna apakah foto struk disimpan di transaksi (default: `false`).
  final bool savePhoto;

  bool get hasAnyParsedField =>
      (amount != null && amount! > 0) ||
      (note != null && note!.trim().isNotEmpty) ||
      matchedCategoryId != null ||
      matchedContactId != null ||
      trxDate != null;

  SmartInputResult copyWith({
    String? trxType,
    int? amount,
    String? note,
    int? matchedWalletId,
    int? matchedCategoryId,
    int? matchedContactId,
    String? matchedContactName,
    DateTime? trxDate,
    bool? isSplitTalangan,
    int? friendShareAmount,
    bool? parsedByAi,
    String? rawText,
    String? tempImagePath,
    bool? savePhoto,
  }) {
    return SmartInputResult(
      trxType: trxType ?? this.trxType,
      amount: amount ?? this.amount,
      note: note ?? this.note,
      matchedWalletId: matchedWalletId ?? this.matchedWalletId,
      matchedCategoryId: matchedCategoryId ?? this.matchedCategoryId,
      matchedContactId: matchedContactId ?? this.matchedContactId,
      matchedContactName: matchedContactName ?? this.matchedContactName,
      trxDate: trxDate ?? this.trxDate,
      isSplitTalangan: isSplitTalangan ?? this.isSplitTalangan,
      friendShareAmount: friendShareAmount ?? this.friendShareAmount,
      parsedByAi: parsedByAi ?? this.parsedByAi,
      rawText: rawText ?? this.rawText,
      tempImagePath: tempImagePath ?? this.tempImagePath,
      savePhoto: savePhoto ?? this.savePhoto,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        trxType,
        amount,
        note,
        matchedWalletId,
        matchedCategoryId,
        matchedContactId,
        matchedContactName,
        trxDate,
        isSplitTalangan,
        friendShareAmount,
        parsedByAi,
        rawText,
        tempImagePath,
        savePhoto,
      ];
}

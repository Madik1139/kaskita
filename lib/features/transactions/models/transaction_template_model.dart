import 'package:equatable/equatable.dart';

/// Entitas Template / Bookmark Transaksi Favorit (`transaction_templates`).
class TransactionTemplateModel extends Equatable {
  const TransactionTemplateModel({
    required this.id,
    required this.title,
    required this.trxType,
    this.walletId,
    this.categoryId,
    this.contactId,
    this.amount = 0,
    this.note = '',
    this.description = '',
    this.sortOrder = 0,
    this.walletName,
    this.categoryName,
    this.categoryIconName,
    this.categoryColorHex,
    this.contactName,
  });

  factory TransactionTemplateModel.fromJoinedMap(Map<String, Object?> map) {
    return TransactionTemplateModel(
      id: (map['id'] as int?) ?? 0,
      title: (map['title'] as String?) ?? '',
      trxType: (map['trx_type'] as String?) ?? 'EXPENSE',
      walletId: map['wallet_id'] as int?,
      categoryId: map['category_id'] as int?,
      contactId: map['contact_id'] as int?,
      amount: (map['amount'] as int?) ?? 0,
      note: (map['note'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      sortOrder: (map['sort_order'] as int?) ?? 0,
      walletName: map['wallet_name'] as String?,
      categoryName: map['category_name'] as String?,
      categoryIconName: map['category_icon_name'] as String?,
      categoryColorHex: map['category_color_hex'] as String?,
      contactName: map['contact_name'] as String?,
    );
  }

  final int id;
  final String title;
  final String trxType; // 'EXPENSE', 'INCOME', 'RECEIVABLE_OUT', 'DEBT_IN'
  final int? walletId;
  final int? categoryId;
  final int? contactId;
  final int amount;
  final String note;
  final String description;
  final int sortOrder;
  final String? walletName;
  final String? categoryName;
  final String? categoryIconName;
  final String? categoryColorHex;
  final String? contactName;

  @override
  List<Object?> get props => <Object?>[
        id,
        title,
        trxType,
        walletId,
        categoryId,
        contactId,
        amount,
        note,
        description,
        sortOrder,
        walletName,
        categoryName,
        categoryIconName,
        categoryColorHex,
        contactName,
      ];
}

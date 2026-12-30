import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
import '../data/template_repository.dart';
import '../models/transaction_template_model.dart';

final Provider<TemplateRepository> templateRepositoryProvider =
    Provider<TemplateRepository>(
  (Ref ref) => TemplateRepository(DatabaseHelper.instance),
);

final AsyncNotifierProvider<TransactionTemplatesNotifier,
        List<TransactionTemplateModel>> transactionTemplatesProvider =
    AsyncNotifierProvider<TransactionTemplatesNotifier,
        List<TransactionTemplateModel>>(
  TransactionTemplatesNotifier.new,
);

class TransactionTemplatesNotifier
    extends AsyncNotifier<List<TransactionTemplateModel>> {
  @override
  Future<List<TransactionTemplateModel>> build() =>
      ref.read(templateRepositoryProvider).getAll();

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(templateRepositoryProvider).getAll(),
    );
  }

  Future<void> addTemplate({
    required String title,
    required String trxType,
    int? walletId,
    int? categoryId,
    int? contactId,
    int amount = 0,
    String? note,
    String? description,
  }) async {
    await ref.read(templateRepositoryProvider).create(
          title: title,
          trxType: trxType,
          walletId: walletId,
          categoryId: categoryId,
          contactId: contactId,
          amount: amount,
          note: note,
          description: description,
        );
    await refresh();
  }

  Future<void> deleteTemplate(int id) async {
    await ref.read(templateRepositoryProvider).delete(id);
    await refresh();
  }
}

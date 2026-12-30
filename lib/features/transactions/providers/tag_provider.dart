import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
import '../data/tag_repository.dart';
import '../models/tag_model.dart';
import 'transaction_provider.dart';

final Provider<TagRepository> tagRepositoryProvider = Provider<TagRepository>(
  (Ref ref) => TagRepository(DatabaseHelper.instance),
);

final AsyncNotifierProvider<TagsNotifier, List<TagModel>> tagsProvider =
    AsyncNotifierProvider<TagsNotifier, List<TagModel>>(TagsNotifier.new);

class TagsNotifier extends AsyncNotifier<List<TagModel>> {
  @override
  Future<List<TagModel>> build() => ref.read(tagRepositoryProvider).getAllTags();

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(tagRepositoryProvider).getAllTags(),
    );
  }

  Future<TagModel> createTag({
    required String name,
    String colorHex = '#0F5247',
  }) async {
    final TagModel created = await ref.read(tagRepositoryProvider).createTag(
          name: name,
          colorHex: colorHex,
        );
    await refresh();
    return created;
  }

  Future<void> deleteTag(int id) async {
    await ref.read(tagRepositoryProvider).deleteTag(id);
    await refresh();
    await ref.read(transactionsProvider.notifier).refresh();
  }
}

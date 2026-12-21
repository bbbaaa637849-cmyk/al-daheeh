import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/core/network/api_providers.dart';
import 'package:student_mobile/features/auth/presentation/auth_controller.dart';
import 'package:student_mobile/features/catalog/data/api_catalog_repository.dart';
import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';
import 'package:student_mobile/features/catalog/domain/catalog_repository.dart';

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return ApiCatalogRepository(ref.watch(apiClientProvider));
});

final contentLocaleProvider = Provider<String>((ref) {
  return ref.watch(authControllerProvider).value?.preferredContentLocale ??
      'en';
});

final subjectsProvider = FutureProvider<List<CatalogNamedItem>>((ref) async {
  final page = await ref.watch(catalogRepositoryProvider).listSubjects(
        locale: ref.watch(contentLocaleProvider),
      );
  return page.items;
});

final categoriesProvider = FutureProvider<List<CatalogNamedItem>>((ref) async {
  final page = await ref.watch(catalogRepositoryProvider).listCategories(
        locale: ref.watch(contentLocaleProvider),
      );
  return page.items;
});

final libraryProvider = FutureProvider<CatalogLibrary>((ref) {
  return ref.watch(catalogRepositoryProvider).getLibrary(
        locale: ref.watch(contentLocaleProvider),
      );
});

final chaptersProvider = FutureProvider.family<List<CatalogNamedItem>, String>(
  (ref, subjectId) async {
    final page = await ref.watch(catalogRepositoryProvider).listChapters(
          subjectId: subjectId,
          locale: ref.watch(contentLocaleProvider),
        );
    return page.items;
  },
);

final subjectContentProvider =
    FutureProvider.family<List<CatalogContent>, String>((ref, subjectId) async {
  final page = await ref.watch(catalogRepositoryProvider).listContent(
        locale: ref.watch(contentLocaleProvider),
        subjectId: subjectId,
      );
  return page.items;
});

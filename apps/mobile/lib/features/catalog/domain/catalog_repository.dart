import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';

abstract interface class CatalogRepository {
  Future<CatalogPage<CatalogNamedItem>> listSubjects({required String locale});

  Future<CatalogPage<CatalogNamedItem>> listCategories({
    required String locale,
  });

  Future<CatalogPage<CatalogNamedItem>> listChapters({
    required String subjectId,
    required String locale,
  });

  Future<CatalogPage<CatalogContent>> listContent({
    required String locale,
    String? kind,
    String? subjectId,
    String? chapterId,
    String? categoryId,
    String? query,
  });

  Future<CatalogContent> getContent({
    required String contentId,
    required String locale,
  });

  Future<void> setFavorite({
    required String contentId,
    required bool favorite,
  });

  Future<CatalogLibrary> getLibrary({required String locale});

  Future<CatalogPage<CatalogContent>> listFavoritesPage({
    required String locale,
    String? kind,
    String? query,
    String? cursor,
    int limit = 25,
  });

  Future<CatalogPage<CatalogContent>> listRecentPage({
    required String locale,
    String? query,
    String? cursor,
    int limit = 25,
  });
}

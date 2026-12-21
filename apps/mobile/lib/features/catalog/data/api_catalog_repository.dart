import 'package:api_client/api_client.dart';
import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';
import 'package:student_mobile/features/catalog/domain/catalog_repository.dart';

final class ApiCatalogRepository implements CatalogRepository {
  const ApiCatalogRepository(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<CatalogPage<CatalogNamedItem>> listSubjects({
    required String locale,
  }) async {
    return _namedPage(
      await _allNamed(
        (cursor) => _apiClient.listSubjects(
          locale: locale,
          limit: 100,
          cursor: cursor,
        ),
      ),
    );
  }

  @override
  Future<CatalogPage<CatalogNamedItem>> listCategories({
    required String locale,
  }) async {
    return _namedPage(
      await _allNamed(
        (cursor) => _apiClient.listCategories(
          locale: locale,
          limit: 100,
          cursor: cursor,
        ),
      ),
    );
  }

  @override
  Future<CatalogPage<CatalogNamedItem>> listChapters({
    required String subjectId,
    required String locale,
  }) async {
    return _namedPage(
      await _allNamed(
        (cursor) => _apiClient.listChapters(
          subjectId: subjectId,
          locale: locale,
          limit: 100,
          cursor: cursor,
        ),
      ),
    );
  }

  @override
  Future<CatalogPage<CatalogContent>> listContent({
    required String locale,
    String? kind,
    String? subjectId,
    String? chapterId,
    String? categoryId,
    String? query,
  }) async {
    final page = await _allContent(
      (cursor) => _apiClient.listContent(
        locale: locale,
        kind: kind,
        subjectId: subjectId,
        chapterId: chapterId,
        categoryId: categoryId,
        query: query,
        limit: 100,
        cursor: cursor,
      ),
    );
    return _contentPage(page);
  }

  @override
  Future<CatalogContent> getContent({
    required String contentId,
    required String locale,
  }) async {
    return _content(
      await _apiClient.getContent(contentId, locale: locale),
    );
  }

  @override
  Future<void> setFavorite({
    required String contentId,
    required bool favorite,
  }) async {
    if (favorite) {
      await _apiClient.addFavorite(contentId);
    } else {
      await _apiClient.removeFavorite(contentId);
    }
  }

  @override
  Future<CatalogLibrary> getLibrary({required String locale}) async {
    final results = await Future.wait([
      _allContent(
        (cursor) => _apiClient.listFavorites(
          locale: locale,
          limit: 100,
          cursor: cursor,
        ),
      ),
      _apiClient.listRecentContent(locale: locale, limit: 100),
    ]);
    return CatalogLibrary(
      favorites: results[0].items.map(_content).toList(growable: false),
      recent: results[1].items.map(_content).toList(growable: false),
    );
  }

  @override
  Future<CatalogPage<CatalogContent>> listFavoritesPage({
    required String locale,
    String? kind,
    String? query,
    String? cursor,
    int limit = 25,
  }) async =>
      _contentPage(await _apiClient.listFavorites(
        locale: locale,
        kind: kind,
        query: query,
        cursor: cursor,
        limit: limit,
      ));

  @override
  Future<CatalogPage<CatalogContent>> listRecentPage({
    required String locale,
    String? query,
    String? cursor,
    int limit = 25,
  }) async =>
      _contentPage(await _apiClient.listRecentContent(
        locale: locale,
        query: query,
        cursor: cursor,
        limit: limit,
      ));

  Future<NamedItemPage> _allNamed(
    Future<NamedItemPage> Function(String? cursor) fetch,
  ) async {
    final items = <LocalizedNamedItem>[];
    String? cursor;
    for (var pageNumber = 0; pageNumber < 100; pageNumber += 1) {
      final page = await fetch(cursor);
      items.addAll(page.items);
      cursor = page.nextCursor;
      if (cursor == null) return NamedItemPage(items: items, nextCursor: null);
    }
    throw StateError('Catalog pagination exceeded the client safety limit.');
  }

  Future<ContentPage> _allContent(
    Future<ContentPage> Function(String? cursor) fetch,
  ) async {
    final items = <EducationalContent>[];
    String? cursor;
    for (var pageNumber = 0; pageNumber < 100; pageNumber += 1) {
      final page = await fetch(cursor);
      items.addAll(page.items);
      cursor = page.nextCursor;
      if (cursor == null) return ContentPage(items: items, nextCursor: null);
    }
    throw StateError('Content pagination exceeded the client safety limit.');
  }

  CatalogPage<CatalogNamedItem> _namedPage(NamedItemPage page) {
    return CatalogPage(
      items: page.items
          .map(
            (item) => CatalogNamedItem(
              id: item.id,
              name: item.name,
              description: item.description,
              subjectId: item.subjectId,
            ),
          )
          .toList(growable: false),
      nextCursor: page.nextCursor,
    );
  }

  CatalogPage<CatalogContent> _contentPage(ContentPage page) {
    return CatalogPage(
      items: page.items.map(_content).toList(growable: false),
      nextCursor: page.nextCursor,
    );
  }

  CatalogContent _content(EducationalContent item) {
    return CatalogContent(
      id: item.id,
      kind: item.kind,
      subjectId: item.subjectId,
      chapterId: item.chapterId,
      categoryId: item.categoryId,
      title: item.title,
      description: item.description,
      body: item.body,
      files: item.files
          .map(
            (file) => CatalogDocument(
              associationId: file.associationId,
              fileId: file.fileId,
              filename: file.originalFilename,
              locale: file.locale,
              pageCount: file.pageCount,
              textAvailable: file.textAvailable,
              ocrStatus: file.ocrStatus,
              sha256: file.sha256,
              sizeBytes: file.sizeBytes,
            ),
          )
          .toList(growable: false),
      isFavorite: item.isFavorite,
    );
  }
}

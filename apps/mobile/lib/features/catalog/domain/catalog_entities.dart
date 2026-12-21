final class CatalogNamedItem {
  const CatalogNamedItem({
    required this.id,
    required this.name,
    required this.description,
    this.subjectId,
  });

  final String id;
  final String name;
  final String? description;
  final String? subjectId;
}

final class CatalogDocument {
  const CatalogDocument({
    required this.associationId,
    required this.fileId,
    required this.filename,
    required this.locale,
    required this.pageCount,
    required this.textAvailable,
    this.ocrStatus = 'not_needed',
    this.sha256,
    this.sizeBytes,
  });

  final String associationId;
  final String fileId;
  final String filename;
  final String locale;
  final int pageCount;
  final bool textAvailable;
  final String ocrStatus;
  final String? sha256;
  final int? sizeBytes;
}

final class CatalogContent {
  const CatalogContent({
    required this.id,
    required this.kind,
    required this.subjectId,
    required this.chapterId,
    required this.categoryId,
    required this.title,
    required this.description,
    required this.body,
    required this.files,
    required this.isFavorite,
  });

  final String id;
  final String kind;
  final String subjectId;
  final String? chapterId;
  final String? categoryId;
  final String title;
  final String? description;
  final String? body;
  final List<CatalogDocument> files;
  final bool isFavorite;
}

final class CatalogPage<T> {
  const CatalogPage({required this.items, required this.nextCursor});

  final List<T> items;
  final String? nextCursor;
}

final class CatalogLibrary {
  const CatalogLibrary({required this.favorites, required this.recent});

  final List<CatalogContent> favorites;
  final List<CatalogContent> recent;
}

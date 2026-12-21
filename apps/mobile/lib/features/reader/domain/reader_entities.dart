import 'dart:typed_data';

final class ReadingProgress {
  const ReadingProgress({
    required this.lastPage,
    required this.furthestPage,
    required this.pageCount,
    required this.percentage,
  });

  final int lastPage;
  final int furthestPage;
  final int pageCount;
  final double percentage;
}

final class PageBookmark {
  const PageBookmark({
    required this.id,
    required this.pageNumber,
    required this.createdAt,
  });

  final String id;
  final int pageNumber;
  final DateTime createdAt;
}

final class ReaderSession {
  const ReaderSession({
    required this.bytes,
    required this.progress,
    required this.bookmarks,
    this.isOffline = false,
    this.hasPendingSync = false,
  });

  final Uint8List bytes;
  final ReadingProgress progress;
  final List<PageBookmark> bookmarks;
  final bool isOffline;
  final bool hasPendingSync;
}

final class OfflineBookmarkOp {
  const OfflineBookmarkOp({
    required this.pageNumber,
    required this.add,
    required this.timestamp,
  });

  factory OfflineBookmarkOp.fromJson(Map<String, Object?> json) {
    return OfflineBookmarkOp(
      pageNumber: json['page_number'] as int,
      add: json['add'] as bool,
      timestamp: DateTime.parse(json['timestamp'] as String).toUtc(),
    );
  }

  final int pageNumber;
  final bool add;
  final DateTime timestamp;

  Map<String, Object?> toJson() => {
        'page_number': pageNumber,
        'add': add,
        'timestamp': timestamp.toUtc().toIso8601String(),
      };
}

final class OfflinePendingSync {
  const OfflinePendingSync({
    required this.clientMutationId,
    this.lastPage,
    this.furthestPage,
    this.clientUpdatedAt,
    this.bookmarkOps = const [],
  });

  factory OfflinePendingSync.fromJson(Map<String, Object?> json) {
    final rawOps = (json['bookmark_ops'] as List?) ?? const [];
    return OfflinePendingSync(
      clientMutationId: json['client_mutation_id'] as String,
      lastPage: json['last_page'] as int?,
      furthestPage: json['furthest_page'] as int?,
      clientUpdatedAt: json['client_updated_at'] == null
          ? null
          : DateTime.parse(json['client_updated_at'] as String).toUtc(),
      bookmarkOps: [
        for (final item in rawOps)
          OfflineBookmarkOp.fromJson(Map<String, Object?>.from(item as Map)),
      ],
    );
  }

  final String clientMutationId;
  final int? lastPage;
  final int? furthestPage;
  final DateTime? clientUpdatedAt;
  final List<OfflineBookmarkOp> bookmarkOps;

  bool get isEmpty =>
      lastPage == null && furthestPage == null && bookmarkOps.isEmpty;

  Map<String, Object?> toJson() => {
        'client_mutation_id': clientMutationId,
        if (lastPage != null) 'last_page': lastPage,
        if (furthestPage != null) 'furthest_page': furthestPage,
        if (clientUpdatedAt != null)
          'client_updated_at': clientUpdatedAt!.toUtc().toIso8601String(),
        'bookmark_ops': [for (final op in bookmarkOps) op.toJson()],
      };
}

final class OfflinePdfEntry {
  const OfflinePdfEntry({
    required this.contentFileId,
    required this.fileId,
    required this.title,
    required this.filename,
    required this.locale,
    required this.pageCount,
    required this.textAvailable,
    required this.sha256,
    required this.sizeBytes,
    required this.downloadedAt,
    required this.lastPage,
    required this.furthestPage,
    required this.bookmarks,
    this.pendingSync,
  });

  factory OfflinePdfEntry.fromJson(Map<String, Object?> json) {
    final rawBookmarks = (json['bookmarks'] as List?) ?? const [];
    return OfflinePdfEntry(
      contentFileId: json['content_file_id'] as String,
      fileId: json['file_id'] as String,
      title: json['title'] as String,
      filename: json['filename'] as String,
      locale: json['locale'] as String,
      pageCount: json['page_count'] as int,
      textAvailable: json['text_available'] as bool,
      sha256: json['sha256'] as String,
      sizeBytes: json['size_bytes'] as int,
      downloadedAt: DateTime.parse(json['downloaded_at'] as String).toUtc(),
      lastPage: json['last_page'] as int,
      furthestPage: json['furthest_page'] as int,
      bookmarks: [
        for (final item in rawBookmarks)
          PageBookmark(
            id: (item as Map)['id'] as String,
            pageNumber: item['page_number'] as int,
            createdAt: DateTime.parse(item['created_at'] as String).toUtc(),
          ),
      ],
      pendingSync: json['pending_sync'] == null
          ? null
          : OfflinePendingSync.fromJson(
              Map<String, Object?>.from(json['pending_sync'] as Map),
            ),
    );
  }

  final String contentFileId;
  final String fileId;
  final String title;
  final String filename;
  final String locale;
  final int pageCount;
  final bool textAvailable;
  final String sha256;
  final int sizeBytes;
  final DateTime downloadedAt;
  final int lastPage;
  final int furthestPage;
  final List<PageBookmark> bookmarks;
  final OfflinePendingSync? pendingSync;

  bool get hasPendingSync => pendingSync != null && !pendingSync!.isEmpty;

  ReadingProgress get progress => ReadingProgress(
        lastPage: lastPage.clamp(1, pageCount),
        furthestPage: furthestPage.clamp(0, pageCount),
        pageCount: pageCount,
        percentage: pageCount == 0
            ? 0
            : double.parse(
                ((furthestPage.clamp(0, pageCount) / pageCount) * 100)
                    .toStringAsFixed(2),
              ),
      );

  OfflinePdfEntry copyWith({
    int? lastPage,
    int? furthestPage,
    List<PageBookmark>? bookmarks,
    OfflinePendingSync? pendingSync,
    bool clearPendingSync = false,
  }) {
    return OfflinePdfEntry(
      contentFileId: contentFileId,
      fileId: fileId,
      title: title,
      filename: filename,
      locale: locale,
      pageCount: pageCount,
      textAvailable: textAvailable,
      sha256: sha256,
      sizeBytes: sizeBytes,
      downloadedAt: downloadedAt,
      lastPage: lastPage ?? this.lastPage,
      furthestPage: furthestPage ?? this.furthestPage,
      bookmarks: bookmarks ?? this.bookmarks,
      pendingSync: clearPendingSync ? null : (pendingSync ?? this.pendingSync),
    );
  }

  Map<String, Object?> toJson() => {
        'content_file_id': contentFileId,
        'file_id': fileId,
        'title': title,
        'filename': filename,
        'locale': locale,
        'page_count': pageCount,
        'text_available': textAvailable,
        'sha256': sha256,
        'size_bytes': sizeBytes,
        'downloaded_at': downloadedAt.toUtc().toIso8601String(),
        'last_page': lastPage,
        'furthest_page': furthestPage,
        'bookmarks': [
          for (final item in bookmarks)
            {
              'id': item.id,
              'page_number': item.pageNumber,
              'created_at': item.createdAt.toUtc().toIso8601String(),
            },
        ],
        if (pendingSync != null) 'pending_sync': pendingSync!.toJson(),
      };
}

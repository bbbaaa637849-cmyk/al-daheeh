final class ReadingProgressDto {
  const ReadingProgressDto({
    required this.contentFileId,
    required this.lastPage,
    required this.furthestPage,
    required this.pageCount,
    required this.progressPercentage,
    required this.updatedAt,
  });

  factory ReadingProgressDto.fromJson(Map<String, Object?> json) {
    return ReadingProgressDto(
      contentFileId: _requiredString(json, 'content_file_id'),
      lastPage: _requiredInt(json, 'last_page'),
      furthestPage: _requiredInt(json, 'furthest_page'),
      pageCount: _requiredInt(json, 'page_count'),
      progressPercentage: _requiredNumber(json, 'progress_percentage'),
      updatedAt: _optionalDateTime(json, 'updated_at'),
    );
  }

  final String contentFileId;
  final int lastPage;
  final int furthestPage;
  final int pageCount;
  final double progressPercentage;
  final DateTime? updatedAt;
}

final class PageBookmarkDto {
  const PageBookmarkDto({
    required this.id,
    required this.contentFileId,
    required this.pageNumber,
    required this.createdAt,
  });

  factory PageBookmarkDto.fromJson(Map<String, Object?> json) {
    return PageBookmarkDto(
      id: _requiredString(json, 'id'),
      contentFileId: _requiredString(json, 'content_file_id'),
      pageNumber: _requiredInt(json, 'page_number'),
      createdAt: _requiredDateTime(json, 'created_at'),
    );
  }

  final String id;
  final String contentFileId;
  final int pageNumber;
  final DateTime createdAt;
}

enum BookmarkSyncAction {
  add('add'),
  remove('remove');

  const BookmarkSyncAction(this.wireValue);

  final String wireValue;
}

final class BookmarkSyncOperationDto {
  const BookmarkSyncOperationDto({
    required this.pageNumber,
    required this.action,
    required this.clientTimestamp,
  });

  final int pageNumber;
  final BookmarkSyncAction action;
  final DateTime clientTimestamp;

  Map<String, Object?> toJson() {
    return {
      'page_number': pageNumber,
      'action': action.wireValue,
      'client_timestamp': clientTimestamp.toUtc().toIso8601String(),
    };
  }
}

final class ReadingStateSyncRequestDto {
  const ReadingStateSyncRequestDto({
    required this.clientMutationId,
    this.lastPage,
    this.furthestPage,
    this.clientUpdatedAt,
    this.bookmarkOperations = const [],
  });

  final String clientMutationId;
  final int? lastPage;
  final int? furthestPage;
  final DateTime? clientUpdatedAt;
  final List<BookmarkSyncOperationDto> bookmarkOperations;

  Map<String, Object?> toJson() {
    return {
      'client_mutation_id': clientMutationId,
      if (lastPage != null) 'last_page': lastPage,
      if (furthestPage != null) 'furthest_page': furthestPage,
      if (clientUpdatedAt != null)
        'client_updated_at': clientUpdatedAt!.toUtc().toIso8601String(),
      'bookmark_operations': [
        for (final item in bookmarkOperations) item.toJson(),
      ],
    };
  }
}

final class ReadingStateSyncResultDto {
  const ReadingStateSyncResultDto({
    required this.clientMutationId,
    required this.applied,
    required this.progress,
    required this.bookmarks,
  });

  factory ReadingStateSyncResultDto.fromJson(Map<String, Object?> json) {
    final applied = json['applied'];
    if (applied is! bool) {
      throw const FormatException('Expected "applied" to be a boolean.');
    }
    final rawProgress = json['progress'];
    if (rawProgress is! Map) {
      throw const FormatException('Expected "progress" to be a JSON object.');
    }
    final rawBookmarks = json['bookmarks'];
    if (rawBookmarks is! List) {
      throw const FormatException('Expected "bookmarks" to be a JSON array.');
    }
    return ReadingStateSyncResultDto(
      clientMutationId: _requiredString(json, 'client_mutation_id'),
      applied: applied,
      progress: ReadingProgressDto.fromJson(
        Map<String, Object?>.from(rawProgress),
      ),
      bookmarks: [
        for (final item in rawBookmarks)
          if (item is Map)
            PageBookmarkDto.fromJson(Map<String, Object?>.from(item))
          else
            throw const FormatException(
                'Expected bookmark item to be a JSON object.'),
      ],
    );
  }

  final String clientMutationId;
  final bool applied;
  final ReadingProgressDto progress;
  final List<PageBookmarkDto> bookmarks;
}

String _requiredString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('Expected "$key" to be a string.');
  }
  return value;
}

int _requiredInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) {
    throw FormatException('Expected "$key" to be an integer.');
  }
  return value;
}

double _requiredNumber(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! num) {
    throw FormatException('Expected "$key" to be a number.');
  }
  return value.toDouble();
}

DateTime _requiredDateTime(Map<String, Object?> json, String key) {
  final value = _requiredString(json, key);
  return DateTime.parse(value);
}

DateTime? _optionalDateTime(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String) {
    throw FormatException('Expected "$key" to be a nullable date string.');
  }
  return DateTime.parse(value);
}

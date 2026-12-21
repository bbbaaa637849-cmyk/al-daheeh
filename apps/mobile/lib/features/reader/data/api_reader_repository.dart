import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:student_mobile/features/reader/domain/reader_entities.dart';
import 'package:student_mobile/features/reader/domain/reader_repository.dart';

final class ApiReaderRepository implements ReaderRepository {
  const ApiReaderRepository(this._client);

  final ApiClient _client;

  @override
  Future<ReaderSession> openDocument({
    required String fileId,
    required String contentFileId,
  }) async {
    final results = await Future.wait<Object>([
      _client.downloadPdf(fileId),
      _client.getReadingProgress(contentFileId),
      _client.getPageBookmarks(contentFileId),
    ]);
    final bytes = results[0] as Uint8List;
    final progress = results[1] as ReadingProgressDto;
    final bookmarks = results[2] as List<PageBookmarkDto>;
    return ReaderSession(
      bytes: bytes,
      progress: _progress(progress),
      bookmarks: bookmarks.map(_bookmark).toList(growable: false),
    );
  }

  @override
  Future<ReadingProgress> saveProgress({
    required String contentFileId,
    required int currentPage,
  }) async {
    return _progress(
      await _client.saveReadingProgress(
        contentFileId,
        currentPage: currentPage,
      ),
    );
  }

  @override
  Future<PageBookmark> addBookmark({
    required String contentFileId,
    required int pageNumber,
  }) async {
    return _bookmark(
      await _client.addPageBookmark(
        contentFileId,
        pageNumber: pageNumber,
      ),
    );
  }

  @override
  Future<void> removeBookmark({
    required String contentFileId,
    required int pageNumber,
  }) {
    return _client.removePageBookmark(
      contentFileId,
      pageNumber: pageNumber,
    );
  }

  ReadingProgress _progress(ReadingProgressDto value) {
    return ReadingProgress(
      lastPage: value.lastPage,
      furthestPage: value.furthestPage,
      pageCount: value.pageCount,
      percentage: value.progressPercentage,
    );
  }

  PageBookmark _bookmark(PageBookmarkDto value) {
    return PageBookmark(
      id: value.id,
      pageNumber: value.pageNumber,
      createdAt: value.createdAt,
    );
  }
}

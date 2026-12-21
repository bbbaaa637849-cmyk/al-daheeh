import 'dart:async';
import 'dart:io';

import 'package:api_client/api_client.dart';
import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';
import 'package:student_mobile/features/reader/data/api_reader_repository.dart';
import 'package:student_mobile/features/reader/data/offline_pdf_store.dart';
import 'package:student_mobile/features/reader/domain/reader_entities.dart';
import 'package:student_mobile/features/reader/domain/reader_repository.dart';

abstract interface class OfflinePdfManager {
  Future<bool> isDownloaded(String contentFileId);

  Future<List<OfflinePdfEntry>> listDownloads();

  Future<OfflinePdfEntry> downloadDocument({
    required CatalogDocument document,
    required String title,
  });

  Future<void> removeDownload(String contentFileId);

  Future<OfflinePdfEntry?> syncDocument(String contentFileId);

  Future<int> syncAllPending();
}

final class OfflineAwareReaderRepository
    implements ReaderRepository, OfflinePdfManager {
  OfflineAwareReaderRepository({
    required ApiClient apiClient,
    required ApiReaderRepository remote,
    required OfflinePdfStore store,
    required String? Function() currentUserId,
    DateTime Function()? clock,
  })  : _apiClient = apiClient,
        _remote = remote,
        _store = store,
        _currentUserId = currentUserId,
        _clock = clock ?? _defaultUtcClock;

  static DateTime _defaultUtcClock() => DateTime.now().toUtc();

  final ApiClient _apiClient;
  final ApiReaderRepository _remote;
  final OfflinePdfStore _store;
  final String? Function() _currentUserId;
  final DateTime Function() _clock;

  String? get _userId => _currentUserId();

  @override
  Future<ReaderSession> openDocument({
    required String fileId,
    required String contentFileId,
  }) async {
    final userId = _userId;
    if (userId != null) {
      final entry = await _store.getDownload(userId, contentFileId);
      final bytes = entry == null
          ? null
          : await _store.readPdfBytes(userId, contentFileId);
      if (entry != null && bytes != null) {
        if (entry.hasPendingSync) {
          try {
            final synced = await syncDocument(contentFileId);
            if (synced != null) {
              return ReaderSession(
                bytes: bytes,
                progress: synced.progress,
                bookmarks: synced.bookmarks,
                isOffline: false,
                hasPendingSync: synced.hasPendingSync,
              );
            }
          } catch (error) {
            if (!_isOfflineError(error)) rethrow;
            return ReaderSession(
              bytes: bytes,
              progress: entry.progress,
              bookmarks: entry.bookmarks,
              isOffline: true,
              hasPendingSync: entry.hasPendingSync,
            );
          }
        }
        try {
          final results = await Future.wait<Object>([
            _apiClient.getReadingProgress(contentFileId),
            _apiClient.getPageBookmarks(contentFileId),
          ]);
          final progress = _progress(results[0] as ReadingProgressDto);
          final bookmarks = (results[1] as List<PageBookmarkDto>)
              .map(_bookmark)
              .toList(growable: false);
          await _store.updateCachedState(
            userId: userId,
            contentFileId: contentFileId,
            progress: progress,
            bookmarks: bookmarks,
          );
          return ReaderSession(
            bytes: bytes,
            progress: progress,
            bookmarks: bookmarks,
            isOffline: false,
            hasPendingSync: false,
          );
        } catch (error) {
          if (!_isOfflineError(error)) rethrow;
          return ReaderSession(
            bytes: bytes,
            progress: entry.progress,
            bookmarks: entry.bookmarks,
            isOffline: true,
            hasPendingSync: entry.hasPendingSync,
          );
        }
      }
    }
    return _remote.openDocument(
      fileId: fileId,
      contentFileId: contentFileId,
    );
  }

  @override
  Future<ReadingProgress> saveProgress({
    required String contentFileId,
    required int currentPage,
  }) async {
    final userId = _userId;
    try {
      final progress = await _remote.saveProgress(
        contentFileId: contentFileId,
        currentPage: currentPage,
      );
      if (userId != null) {
        await _store.updateCachedState(
          userId: userId,
          contentFileId: contentFileId,
          progress: progress,
        );
      }
      return progress;
    } catch (error) {
      if (userId != null && _isOfflineError(error)) {
        final queued = await _store.queueProgress(
          userId: userId,
          contentFileId: contentFileId,
          currentPage: currentPage,
          timestamp: _clock(),
        );
        if (queued != null) return queued.progress;
      }
      rethrow;
    }
  }

  @override
  Future<PageBookmark> addBookmark({
    required String contentFileId,
    required int pageNumber,
  }) async {
    final userId = _userId;
    try {
      final bookmark = await _remote.addBookmark(
        contentFileId: contentFileId,
        pageNumber: pageNumber,
      );
      if (userId != null) {
        final existing = await _store.getDownload(userId, contentFileId);
        if (existing != null) {
          final merged = [
            ...existing.bookmarks.where((b) => b.pageNumber != pageNumber),
            bookmark,
          ]..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
          await _store.updateCachedState(
            userId: userId,
            contentFileId: contentFileId,
            bookmarks: merged,
          );
        }
      }
      return bookmark;
    } catch (error) {
      if (userId != null && _isOfflineError(error)) {
        final queued = await _store.queueBookmark(
          userId: userId,
          contentFileId: contentFileId,
          pageNumber: pageNumber,
          add: true,
          timestamp: _clock(),
        );
        if (queued != null) {
          return queued.bookmarks.firstWhere((b) => b.pageNumber == pageNumber);
        }
      }
      rethrow;
    }
  }

  @override
  Future<void> removeBookmark({
    required String contentFileId,
    required int pageNumber,
  }) async {
    final userId = _userId;
    try {
      await _remote.removeBookmark(
        contentFileId: contentFileId,
        pageNumber: pageNumber,
      );
      if (userId != null) {
        final existing = await _store.getDownload(userId, contentFileId);
        if (existing != null) {
          final remaining = existing.bookmarks
              .where((b) => b.pageNumber != pageNumber)
              .toList(growable: false);
          await _store.updateCachedState(
            userId: userId,
            contentFileId: contentFileId,
            bookmarks: remaining,
          );
        }
      }
    } catch (error) {
      if (userId != null && _isOfflineError(error)) {
        final queued = await _store.queueBookmark(
          userId: userId,
          contentFileId: contentFileId,
          pageNumber: pageNumber,
          add: false,
          timestamp: _clock(),
        );
        if (queued != null) return;
      }
      rethrow;
    }
  }

  @override
  Future<bool> isDownloaded(String contentFileId) async {
    final userId = _userId;
    if (userId == null) return false;
    return (await _store.getDownload(userId, contentFileId)) != null;
  }

  @override
  Future<List<OfflinePdfEntry>> listDownloads() async {
    final userId = _userId;
    if (userId == null) return const [];
    return _store.listDownloads(userId);
  }

  @override
  Future<OfflinePdfEntry> downloadDocument({
    required CatalogDocument document,
    required String title,
  }) async {
    final userId = _userId;
    if (userId == null) {
      throw StateError('Sign in to download documents for offline reading.');
    }
    final session = await _remote.openDocument(
      fileId: document.fileId,
      contentFileId: document.associationId,
    );
    return _store.saveDownload(
      userId: userId,
      document: document,
      title: title,
      bytes: session.bytes,
      progress: session.progress,
      bookmarks: session.bookmarks,
    );
  }

  @override
  Future<void> removeDownload(String contentFileId) async {
    final userId = _userId;
    if (userId == null) return;
    await _store.removeDownload(userId, contentFileId);
  }

  @override
  Future<OfflinePdfEntry?> syncDocument(String contentFileId) async {
    final userId = _userId;
    if (userId == null) return null;
    final entry = await _store.getDownload(userId, contentFileId);
    if (entry == null || !entry.hasPendingSync) return entry;
    final pending = entry.pendingSync!;
    final result = await _apiClient.syncReadingState(
      contentFileId,
      ReadingStateSyncRequestDto(
        clientMutationId: pending.clientMutationId,
        lastPage: pending.lastPage,
        furthestPage: pending.furthestPage,
        clientUpdatedAt: pending.clientUpdatedAt,
        bookmarkOperations: [
          for (final op in pending.bookmarkOps)
            BookmarkSyncOperationDto(
              pageNumber: op.pageNumber,
              action:
                  op.add ? BookmarkSyncAction.add : BookmarkSyncAction.remove,
              clientTimestamp: op.timestamp,
            ),
        ],
      ),
    );
    return _store.updateCachedState(
      userId: userId,
      contentFileId: contentFileId,
      progress: _progress(result.progress),
      bookmarks: result.bookmarks.map(_bookmark).toList(growable: false),
      clearPendingSync: true,
    );
  }

  @override
  Future<int> syncAllPending() async {
    final downloads = await listDownloads();
    var syncedCount = 0;
    for (final entry in downloads) {
      if (!entry.hasPendingSync) continue;
      await syncDocument(entry.contentFileId);
      syncedCount += 1;
    }
    return syncedCount;
  }

  bool _isOfflineError(Object error) {
    return (error is ApiException && error.statusCode == null) ||
        error is SocketException ||
        error is TimeoutException;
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

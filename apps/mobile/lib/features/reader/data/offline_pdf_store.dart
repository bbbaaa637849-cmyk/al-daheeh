import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';
import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';
import 'package:student_mobile/features/reader/domain/reader_entities.dart';

abstract interface class OfflinePdfStore {
  Future<List<OfflinePdfEntry>> listDownloads(String userId);

  Future<OfflinePdfEntry?> getDownload(String userId, String contentFileId);

  Future<Uint8List?> readPdfBytes(String userId, String contentFileId);

  Future<OfflinePdfEntry> saveDownload({
    required String userId,
    required CatalogDocument document,
    required String title,
    required Uint8List bytes,
    required ReadingProgress progress,
    required List<PageBookmark> bookmarks,
  });

  Future<void> removeDownload(String userId, String contentFileId);

  Future<void> clearAccountDownloads(String userId);

  Future<OfflinePdfEntry?> updateCachedState({
    required String userId,
    required String contentFileId,
    ReadingProgress? progress,
    List<PageBookmark>? bookmarks,
    bool clearPendingSync = false,
  });

  Future<OfflinePdfEntry?> queueProgress({
    required String userId,
    required String contentFileId,
    required int currentPage,
    required DateTime timestamp,
  });

  Future<OfflinePdfEntry?> queueBookmark({
    required String userId,
    required String contentFileId,
    required int pageNumber,
    required bool add,
    required DateTime timestamp,
  });
}

final class LocalOfflinePdfStore implements OfflinePdfStore {
  LocalOfflinePdfStore({Future<Directory> Function()? rootDirectoryProvider})
      : _rootDirectoryProvider =
            rootDirectoryProvider ?? getApplicationSupportDirectory;

  static const _maxBytes = 50 * 1024 * 1024;

  final Future<Directory> Function() _rootDirectoryProvider;

  Future<Directory> _accountDir(String userId) async {
    final root = await _rootDirectoryProvider();
    final safeUser = _sanitizeSegment(userId);
    final dir = Directory(
      '${root.path}${Platform.pathSeparator}offline_pdfs${Platform.pathSeparator}$safeUser',
    );
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  File _indexFile(Directory accountDir) =>
      File('${accountDir.path}${Platform.pathSeparator}index.json');

  File _pdfFile(Directory accountDir, String contentFileId) => File(
        '${accountDir.path}${Platform.pathSeparator}${_sanitizeSegment(contentFileId)}.pdf',
      );

  Future<Map<String, OfflinePdfEntry>> _readIndex(Directory accountDir) async {
    final file = _indexFile(accountDir);
    if (!await file.exists()) return {};
    try {
      final raw = jsonDecode(await file.readAsString());
      if (raw is! Map) return {};
      final entries = <String, OfflinePdfEntry>{};
      for (final entry in raw.entries) {
        if (entry.key is String && entry.value is Map) {
          entries[entry.key as String] = OfflinePdfEntry.fromJson(
            Map<String, Object?>.from(entry.value as Map),
          );
        }
      }
      return entries;
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeIndex(
    Directory accountDir,
    Map<String, OfflinePdfEntry> index,
  ) async {
    final target = _indexFile(accountDir);
    final temp = File('${target.path}.tmp');
    final encoded = jsonEncode({
      for (final entry in index.entries) entry.key: entry.value.toJson(),
    });
    await temp.writeAsString(encoded, flush: true);
    await temp.rename(target.path);
  }

  @override
  Future<List<OfflinePdfEntry>> listDownloads(String userId) async {
    final dir = await _accountDir(userId);
    final index = await _readIndex(dir);
    final valid = <OfflinePdfEntry>[];
    var pruned = false;
    for (final key in index.keys.toList(growable: false)) {
      if (await _pdfFile(dir, key).exists()) {
        valid.add(index[key]!);
      } else {
        index.remove(key);
        pruned = true;
      }
    }
    if (pruned) {
      await _writeIndex(dir, index);
    }
    valid.sort((a, b) => b.downloadedAt.compareTo(a.downloadedAt));
    return valid;
  }

  @override
  Future<OfflinePdfEntry?> getDownload(
    String userId,
    String contentFileId,
  ) async {
    final dir = await _accountDir(userId);
    final index = await _readIndex(dir);
    final entry = index[contentFileId];
    if (entry == null) return null;
    if (!await _pdfFile(dir, contentFileId).exists()) {
      index.remove(contentFileId);
      await _writeIndex(dir, index);
      return null;
    }
    return entry;
  }

  @override
  Future<Uint8List?> readPdfBytes(String userId, String contentFileId) async {
    final dir = await _accountDir(userId);
    final index = await _readIndex(dir);
    final entry = index[contentFileId];
    if (entry == null) return null;
    final file = _pdfFile(dir, contentFileId);
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    if (!_hasPdfHeader(bytes)) return null;
    if (entry.sha256.isNotEmpty) {
      final actual = sha256.convert(bytes).toString();
      if (actual != entry.sha256) return null;
    }
    return bytes;
  }

  @override
  Future<OfflinePdfEntry> saveDownload({
    required String userId,
    required CatalogDocument document,
    required String title,
    required Uint8List bytes,
    required ReadingProgress progress,
    required List<PageBookmark> bookmarks,
  }) async {
    if (bytes.isEmpty || bytes.length > _maxBytes || !_hasPdfHeader(bytes)) {
      throw const FormatException('Invalid PDF payload for offline storage.');
    }
    final actualHash = sha256.convert(bytes).toString();
    if (document.sha256 != null &&
        document.sha256!.isNotEmpty &&
        actualHash != document.sha256) {
      throw const FormatException('Downloaded PDF checksum did not match.');
    }
    final dir = await _accountDir(userId);
    final target = _pdfFile(dir, document.associationId);
    final temp = File('${target.path}.tmp');
    await temp.writeAsBytes(bytes, flush: true);
    await temp.rename(target.path);

    final index = await _readIndex(dir);
    final existing = index[document.associationId];
    final entry = OfflinePdfEntry(
      contentFileId: document.associationId,
      fileId: document.fileId,
      title: title,
      filename: document.filename,
      locale: document.locale,
      pageCount: document.pageCount,
      textAvailable: document.textAvailable,
      sha256: actualHash,
      sizeBytes: bytes.length,
      downloadedAt: DateTime.now().toUtc(),
      lastPage: progress.lastPage,
      furthestPage: progress.furthestPage,
      bookmarks: bookmarks,
      pendingSync: existing?.pendingSync,
    );
    index[document.associationId] = entry;
    await _writeIndex(dir, index);
    return entry;
  }

  @override
  Future<void> removeDownload(String userId, String contentFileId) async {
    final dir = await _accountDir(userId);
    final file = _pdfFile(dir, contentFileId);
    if (await file.exists()) {
      await file.delete();
    }
    final index = await _readIndex(dir);
    if (index.remove(contentFileId) != null) {
      await _writeIndex(dir, index);
    }
  }

  @override
  Future<void> clearAccountDownloads(String userId) async {
    final root = await _rootDirectoryProvider();
    final safeUser = _sanitizeSegment(userId);
    final dir = Directory(
      '${root.path}${Platform.pathSeparator}offline_pdfs${Platform.pathSeparator}$safeUser',
    );
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }

  @override
  Future<OfflinePdfEntry?> updateCachedState({
    required String userId,
    required String contentFileId,
    ReadingProgress? progress,
    List<PageBookmark>? bookmarks,
    bool clearPendingSync = false,
  }) async {
    final dir = await _accountDir(userId);
    final index = await _readIndex(dir);
    final existing = index[contentFileId];
    if (existing == null) return null;
    final updated = existing.copyWith(
      lastPage: progress?.lastPage,
      furthestPage: progress?.furthestPage,
      bookmarks: bookmarks,
      clearPendingSync: clearPendingSync,
    );
    index[contentFileId] = updated;
    await _writeIndex(dir, index);
    return updated;
  }

  @override
  Future<OfflinePdfEntry?> queueProgress({
    required String userId,
    required String contentFileId,
    required int currentPage,
    required DateTime timestamp,
  }) async {
    final dir = await _accountDir(userId);
    final index = await _readIndex(dir);
    final existing = index[contentFileId];
    if (existing == null) return null;
    final clamped = currentPage.clamp(1, existing.pageCount);
    final furthest = max(existing.furthestPage, clamped);
    final prior = existing.pendingSync;
    final pending = OfflinePendingSync(
      clientMutationId: generateOfflineUuidV4(),
      lastPage: clamped,
      furthestPage: max(prior?.furthestPage ?? 0, furthest),
      clientUpdatedAt: timestamp.toUtc(),
      bookmarkOps: prior?.bookmarkOps ?? const [],
    );
    final updated = existing.copyWith(
      lastPage: clamped,
      furthestPage: furthest,
      pendingSync: pending,
    );
    index[contentFileId] = updated;
    await _writeIndex(dir, index);
    return updated;
  }

  @override
  Future<OfflinePdfEntry?> queueBookmark({
    required String userId,
    required String contentFileId,
    required int pageNumber,
    required bool add,
    required DateTime timestamp,
  }) async {
    final dir = await _accountDir(userId);
    final index = await _readIndex(dir);
    final existing = index[contentFileId];
    if (existing == null) return null;
    final clamped = pageNumber.clamp(1, existing.pageCount);
    final utcTime = timestamp.toUtc();
    final updatedBookmarks = List<PageBookmark>.from(existing.bookmarks);
    updatedBookmarks.removeWhere((item) => item.pageNumber == clamped);
    if (add) {
      updatedBookmarks.add(
        PageBookmark(
          id: 'offline-$clamped',
          pageNumber: clamped,
          createdAt: utcTime,
        ),
      );
      updatedBookmarks.sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
    }
    final prior = existing.pendingSync;
    final ops = [
      ...(prior?.bookmarkOps ?? const <OfflineBookmarkOp>[]),
      OfflineBookmarkOp(pageNumber: clamped, add: add, timestamp: utcTime),
    ];
    final boundedOps = ops.length > 100 ? ops.sublist(ops.length - 100) : ops;
    final pending = OfflinePendingSync(
      clientMutationId: generateOfflineUuidV4(),
      lastPage: prior?.lastPage,
      furthestPage: prior?.furthestPage,
      clientUpdatedAt: prior?.clientUpdatedAt,
      bookmarkOps: boundedOps,
    );
    final updated = existing.copyWith(
      bookmarks: updatedBookmarks,
      pendingSync: pending,
    );
    index[contentFileId] = updated;
    await _writeIndex(dir, index);
    return updated;
  }

  bool _hasPdfHeader(Uint8List bytes) {
    return bytes.length >= 5 &&
        bytes[0] == 0x25 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46 &&
        bytes[4] == 0x2D;
  }

  String _sanitizeSegment(String value) {
    final sanitized = value.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return sanitized.isEmpty ? 'unknown' : sanitized;
  }
}

String generateOfflineUuidV4([Random? random]) {
  final rng = random ?? Random.secure();
  final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
      '${hex.substring(20, 32)}';
}

import 'package:student_mobile/features/reader/domain/reader_entities.dart';

abstract interface class ReaderRepository {
  Future<ReaderSession> openDocument({
    required String fileId,
    required String contentFileId,
  });

  Future<ReadingProgress> saveProgress({
    required String contentFileId,
    required int currentPage,
  });

  Future<PageBookmark> addBookmark({
    required String contentFileId,
    required int pageNumber,
  });

  Future<void> removeBookmark({
    required String contentFileId,
    required int pageNumber,
  });
}

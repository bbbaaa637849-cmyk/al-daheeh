import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/core/network/api_providers.dart';
import 'package:student_mobile/features/auth/presentation/auth_controller.dart';
import 'package:student_mobile/features/reader/data/api_reader_repository.dart';
import 'package:student_mobile/features/reader/data/offline_aware_reader_repository.dart';
import 'package:student_mobile/features/reader/data/offline_pdf_store.dart';
import 'package:student_mobile/features/reader/domain/reader_repository.dart';
import 'package:student_mobile/features/reader/presentation/pdf_viewer_adapter.dart';
import 'package:student_mobile/features/reader/presentation/pdfrx_pdf_viewer_adapter.dart';

final offlinePdfStoreProvider = Provider<OfflinePdfStore>((ref) {
  return LocalOfflinePdfStore();
});

final offlineDownloadsRevisionProvider = StateProvider<int>((ref) => 0);

final offlineAwareReaderRepositoryProvider =
    Provider<OfflineAwareReaderRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final store = ref.watch(offlinePdfStoreProvider);
  return OfflineAwareReaderRepository(
    apiClient: apiClient,
    remote: ApiReaderRepository(apiClient),
    store: store,
    currentUserId: () => ref.read(authControllerProvider).valueOrNull?.id,
  );
});

final readerRepositoryProvider = Provider<ReaderRepository>((ref) {
  return ref.watch(offlineAwareReaderRepositoryProvider);
});

final offlinePdfManagerProvider = Provider<OfflinePdfManager>((ref) {
  return ref.watch(offlineAwareReaderRepositoryProvider);
});

typedef OcrSearchRunner = Future<FileOcrSearchResultDto> Function(
  String fileId,
  String query,
);

final ocrSearchRunnerProvider = Provider<OcrSearchRunner>((ref) {
  final client = ref.watch(apiClientProvider);
  return (fileId, query) => client.searchFileOcr(fileId, query: query);
});

final pdfViewerAdapterFactoryProvider =
    Provider<PdfViewerAdapter Function()>((ref) {
  return PdfrxPdfViewerAdapter.new;
});

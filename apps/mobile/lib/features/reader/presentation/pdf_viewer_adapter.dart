import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

final class PdfSearchState {
  const PdfSearchState({
    this.currentMatch = 0,
    this.matchCount = 0,
    this.isSearching = false,
  });

  final int currentMatch;
  final int matchCount;
  final bool isSearching;
}

abstract class PdfViewerAdapter extends ChangeNotifier {
  bool get isReady;
  PdfSearchState get searchState;

  Widget buildViewer({
    required Uint8List bytes,
    required String sourceName,
    required int initialPage,
    required ValueChanged<int> onPageChanged,
    required VoidCallback onError,
    required VoidCallback onViewerTap,
    required VoidCallback onViewerInteraction,
    required bool nightMode,
  });

  Future<void> goToPage(int pageNumber);
  Future<void> zoomIn();
  Future<void> zoomOut();
  void search(String query);
  Future<void> nextSearchMatch();
  Future<void> previousSearchMatch();
  void clearSearch();
}

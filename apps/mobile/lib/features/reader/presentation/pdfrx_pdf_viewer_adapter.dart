import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:student_mobile/features/reader/presentation/pdf_viewer_adapter.dart';
import 'package:study_design_system/design_system.dart';

final class PdfrxPdfViewerAdapter extends PdfViewerAdapter {
  final PdfViewerController _controller = PdfViewerController();
  PdfTextSearcher? _searcher;
  var _ready = false;

  @override
  bool get isReady => _ready && _controller.isReady;

  @override
  PdfSearchState get searchState {
    final searcher = _searcher;
    if (searcher == null) return const PdfSearchState();
    final current = searcher.currentIndex;
    return PdfSearchState(
      currentMatch: current == null ? 0 : current + 1,
      matchCount: searcher.matches.length,
      isSearching: searcher.isSearching,
    );
  }

  @override
  Widget buildViewer({
    required Uint8List bytes,
    required String sourceName,
    required int initialPage,
    required ValueChanged<int> onPageChanged,
    required VoidCallback onError,
    required VoidCallback onViewerTap,
    required VoidCallback onViewerInteraction,
    required bool nightMode,
  }) {
    return PdfViewer.data(
      bytes,
      sourceName: sourceName,
      controller: _controller,
      initialPageNumber: initialPage,
      params: PdfViewerParams(
        backgroundColor: nightMode ? Colors.white : StudyColors.lightCanvas,
        matchTextColor: nightMode
            ? StudyColors.nightPdfSearchSource.withValues(alpha: 0.50)
            : StudyColors.cyan.withValues(alpha: 0.45),
        activeMatchTextColor: nightMode
            ? StudyColors.nightPdfSearchSource.withValues(alpha: 0.75)
            : StudyColors.turquoise.withValues(alpha: 0.55),
        onGeneralTap: (_, __, details) {
          if (details.type == PdfViewerGeneralTapType.tap) onViewerTap();
          return false;
        },
        onInteractionStart: (_) => onViewerInteraction(),
        onViewerReady: (_, controller) {
          _searcher ??= PdfTextSearcher(controller)..addListener(_notify);
          _ready = true;
          _notify();
        },
        onPageChanged: (pageNumber) {
          if (pageNumber != null) onPageChanged(pageNumber);
        },
        onDocumentLoadFinished: (_, succeeded) {
          if (!succeeded) Future<void>.microtask(onError);
        },
        pagePaintCallbacks: [
          (canvas, pageRect, page) => _searcher?.pageTextMatchPaintCallback(
                canvas,
                pageRect,
                page,
              ),
        ],
        errorBannerBuilder: (_, __, ___, ____) => const Center(
          child: Icon(Icons.error_outline, size: 48),
        ),
      ),
    );
  }

  void _notify() => notifyListeners();

  @override
  Future<void> goToPage(int pageNumber) async {
    if (isReady) await _controller.goToPage(pageNumber: pageNumber);
  }

  @override
  Future<void> zoomIn() async {
    if (isReady) await _controller.zoomUp();
  }

  @override
  Future<void> zoomOut() async {
    if (isReady) await _controller.zoomDown();
  }

  @override
  void search(String query) {
    final value = query.trim();
    if (value.isEmpty) {
      clearSearch();
    } else {
      _searcher?.startTextSearch(value, searchImmediately: true);
    }
  }

  @override
  Future<void> nextSearchMatch() async {
    await _searcher?.goToNextMatch();
  }

  @override
  Future<void> previousSearchMatch() async {
    await _searcher?.goToPrevMatch();
  }

  @override
  void clearSearch() => _searcher?.resetTextSearch();

  @override
  void dispose() {
    _searcher?.removeListener(_notify);
    _searcher?.dispose();
    super.dispose();
  }
}

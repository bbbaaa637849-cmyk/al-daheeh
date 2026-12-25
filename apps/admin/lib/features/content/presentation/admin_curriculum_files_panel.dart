import 'package:api_client/api_client.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_admin/core/academic_structure.dart';
import 'package:student_admin/features/content/domain/admin_content_repository.dart';
import 'package:student_admin/features/content/presentation/admin_content_controller.dart';
import 'package:student_admin/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final class AdminCurriculumFilesPanel extends ConsumerStatefulWidget {
  const AdminCurriculumFilesPanel({super.key});

  @override
  ConsumerState<AdminCurriculumFilesPanel> createState() =>
      _AdminCurriculumFilesPanelState();
}

final class _AdminCurriculumFilesPanelState
    extends ConsumerState<AdminCurriculumFilesPanel> {
  static const _pageLimit = 25;

  final _search = TextEditingController();
  final _academicYear = TextEditingController();
  late Future<_CurriculumFilesData> _future;
  final _items = <AdminEducationalContent>[];
  String? _nextCursor;
  var _loadingMore = false;

  String? _stage;
  String? _gradeLevelId;
  String? _educationTrack;
  String? _stream;
  String? _term;
  String? _subjectId;
  String? _chapterId;
  String? _categoryId;
  String? _kind;
  String? _resourceType;
  String? _status;

  String? _editingResourceId;
  var _saving = false;

  AdminContentRepository get _repository =>
      ref.read(adminContentRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _search.dispose();
    _academicYear.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters =>
      _search.text.trim().isNotEmpty ||
      _academicYear.text.trim().isNotEmpty ||
      _stage != null ||
      _gradeLevelId != null ||
      _educationTrack != null ||
      _stream != null ||
      _term != null ||
      _subjectId != null ||
      _chapterId != null ||
      _categoryId != null ||
      _kind != null ||
      _resourceType != null ||
      _status != null;

  Future<_CurriculumFilesData> _load() async {
    final query = _search.text.trim();
    final academicYear = normalizeAcademicYear(_academicYear.text);
    final results = await Future.wait<Object>([
      _repository.gradeLevels(limit: 100),
      _repository.namedPage(
        resource: 'subjects',
        stage: _stage,
        gradeLevelId: _gradeLevelId,
        educationTrack: _educationTrack,
        stream: _stream,
        term: _term,
        academicYear: academicYear,
        limit: 100,
      ),
      _repository.namedPage(
        resource: 'chapters',
        subjectId: _subjectId,
        term: _term,
        limit: 100,
      ),
      _repository.namedPage(resource: 'categories', limit: 100),
      _repository.contentPage(
        query: query.isEmpty ? null : query,
        kind: _kind,
        resourceType: _resourceType,
        status: _status,
        subjectId: _subjectId,
        chapterId: _chapterId,
        categoryId: _categoryId,
        stage: _stage,
        gradeLevelId: _gradeLevelId,
        educationTrack: _educationTrack,
        stream: _stream,
        term: _term,
        academicYear: academicYear,
        limit: _pageLimit,
      ),
    ]);
    final page = results[4] as AdminContentPage;
    _items
      ..clear()
      ..addAll(page.items);
    _nextCursor = page.nextCursor;
    return _CurriculumFilesData(
      gradeLevels: (results[0] as AdminGradeLevelPageDto).items,
      subjects: (results[1] as AdminNamedItemPage).items,
      chapters: (results[2] as AdminNamedItemPage).items,
      categories: (results[3] as AdminNamedItemPage).items,
    );
  }

  Future<void> _reload() async {
    final next = _load();
    setState(() => _future = next);
    await next;
  }

  Future<void> _loadMore() async {
    if (_nextCursor == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final query = _search.text.trim();
      final academicYear = normalizeAcademicYear(_academicYear.text);
      final page = await _repository.contentPage(
        query: query.isEmpty ? null : query,
        kind: _kind,
        resourceType: _resourceType,
        status: _status,
        subjectId: _subjectId,
        chapterId: _chapterId,
        categoryId: _categoryId,
        stage: _stage,
        gradeLevelId: _gradeLevelId,
        educationTrack: _educationTrack,
        stream: _stream,
        term: _term,
        academicYear: academicYear,
        cursor: _nextCursor,
        limit: _pageLimit,
      );
      if (!mounted) return;
      setState(() {
        _items.addAll(page.items);
        _nextCursor = page.nextCursor;
      });
    } on Object {
      if (mounted) _showFailure();
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _clearFilters() {
    _search.clear();
    _academicYear.clear();
    _stage = null;
    _gradeLevelId = null;
    _educationTrack = null;
    _stream = null;
    _term = null;
    _subjectId = null;
    _chapterId = null;
    _categoryId = null;
    _kind = null;
    _resourceType = null;
    _status = null;
    _reload();
  }

  void _applyAcademicYearFilter() {
    if (!isValidAcademicYear(_academicYear.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).invalidAcademicYear)),
      );
      return;
    }
    _subjectId = null;
    _chapterId = null;
    _reload();
  }

  List<ContentDocument> _availablePdfsForLinking() {
    final byFileId = <String, ContentDocument>{};
    for (final item in _items) {
      for (final file in item.files) {
        byFileId.putIfAbsent(file.fileId, () => file);
      }
    }
    return byFileId.values.toList(growable: false);
  }

  Future<void> _openEditor(
    _CurriculumFilesData data, {
    AdminEducationalContent? existing,
  }) async {
    final draft = await showModalBottomSheet<_ResourceDraft>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => _PdfBookEditorSheet(
        data: data,
        existing: existing,
        availablePdfs: _availablePdfsForLinking(),
        initialSubjectId: existing?.subjectId ?? _subjectId,
        initialKind: existing?.kind ?? _kind ?? 'book',
      ),
    );
    if (draft == null || !mounted) return;
    await _saveDraft(draft, existing: existing);
  }

  Future<void> _saveDraft(
    _ResourceDraft draft, {
    AdminEducationalContent? existing,
  }) async {
    setState(() => _saving = true);
    try {
      var target = existing;
      final translations = _updatedTranslations(existing, draft);
      target ??= await _repository.createContent(
        kind: draft.kind,
        subjectId: draft.subjectId,
        chapterId: draft.chapterId,
        categoryId: draft.categoryId,
        resourceType: draft.resourceType,
        term: draft.term,
        academicYear: draft.academicYear,
        authorOrSource: draft.authorOrSource,
        translations: translations,
        status: 'draft',
        sortOrder: 0,
      );

      ContentDocument? attachedDoc;
      final pickedFile = draft.file;
      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        attachedDoc = await _repository.uploadPdf(
          contentId: target.id,
          filename: pickedFile.name,
          bytes: bytes,
          locale: draft.locale,
          purpose: draft.filePurpose,
          sortOrder: draft.fileSortOrder,
          startPage: draft.startPage,
          endPage: draft.endPage,
          label: draft.fileLabel,
        );
      } else if (draft.linkedFileId != null) {
        attachedDoc = await _repository.linkExistingPdf(
          contentId: target.id,
          fileId: draft.linkedFileId!,
          locale: draft.locale,
          purpose: draft.filePurpose,
          sortOrder: draft.fileSortOrder,
          startPage: draft.startPage,
          endPage: draft.endPage,
          label: draft.fileLabel,
        );
      }

      await _repository.updateContent(
        existing: target,
        subjectId: draft.subjectId,
        chapterId: draft.chapterId,
        categoryId: draft.categoryId,
        resourceType: draft.resourceType,
        term: draft.term,
        academicYear: draft.academicYear,
        authorOrSource: draft.authorOrSource,
        translations: translations,
        status: draft.publish ? 'published' : 'draft',
        sortOrder: target.sortOrder,
      );

      final jobResult = await _runAutoJobs(
        contentId: target.id,
        document: attachedDoc,
        autoQueueOcr: draft.autoQueueOcr,
        autoQueueRag: draft.autoQueueRag,
      );

      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      final message = jobResult.hadFailure
          ? l10n.autoJobsPartialFailure
          : jobResult.queuedAny
          ? l10n.autoOcrAndRagQueued
          : l10n.pdfBookSaved;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      await _reload();
      if (mounted) setState(() => _editingResourceId = null);
    } on Object {
      if (mounted) _showFailure();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<({bool queuedAny, bool hadFailure})> _runAutoJobs({
    required String contentId,
    required ContentDocument? document,
    required bool autoQueueOcr,
    required bool autoQueueRag,
  }) async {
    var queuedAny = false;
    var hadFailure = false;
    if (autoQueueOcr && document != null && !document.textAvailable) {
      try {
        await _repository.triggerFileOcr(document.fileId);
        queuedAny = true;
      } on Object {
        hadFailure = true;
      }
    }
    if (autoQueueRag) {
      try {
        await _repository.processRag(contentId, force: false);
        queuedAny = true;
      } on Object {
        hadFailure = true;
      }
    }
    return (queuedAny: queuedAny, hadFailure: hadFailure);
  }

  List<ContentTranslationInput> _updatedTranslations(
    AdminEducationalContent? existing,
    _ResourceDraft draft,
  ) {
    final retained =
        existing?.translations
            .where((item) => item.locale != draft.locale)
            .map(
              (item) => ContentTranslationInput(
                locale: item.locale,
                title: item.title,
                description: item.description,
                body: item.body,
              ),
            )
            .toList(growable: true) ??
        <ContentTranslationInput>[];
    final previous = existing?.translations
        .where((item) => item.locale == draft.locale)
        .firstOrNull;
    retained.add(
      ContentTranslationInput(
        locale: draft.locale,
        title: draft.title,
        description: previous?.description,
        body: previous?.body,
      ),
    );
    return retained;
  }

  Future<void> _addAttachment(AdminEducationalContent item) async {
    final result = await showDialog<_AttachmentUploadDraft>(
      context: context,
      builder: (_) => _AddAttachmentDialog(
        defaultPurpose: item.files.isEmpty ? 'primary_pdf' : 'attachment',
        defaultSortOrder: item.files.length,
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _saving = true);
    try {
      final bytes = await result.file.readAsBytes();
      final doc = await _repository.uploadPdf(
        contentId: item.id,
        filename: result.file.name,
        bytes: bytes,
        locale: result.locale,
        purpose: result.purpose,
        sortOrder: result.sortOrder,
        startPage: result.startPage,
        endPage: result.endPage,
        label: result.label,
      );
      final jobResult = await _runAutoJobs(
        contentId: item.id,
        document: doc,
        autoQueueOcr: result.autoQueueOcr,
        autoQueueRag: result.autoQueueRag,
      );
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            jobResult.hadFailure
                ? l10n.autoJobsPartialFailure
                : jobResult.queuedAny
                ? l10n.autoOcrAndRagQueued
                : l10n.pdfUploaded,
          ),
        ),
      );
      await _reload();
    } on Object {
      if (mounted) _showFailure();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _linkExistingPdf(AdminEducationalContent item) async {
    final available = _availablePdfsForLinking();
    final result = await showDialog<_LinkExistingPdfDraft>(
      context: context,
      builder: (_) => _LinkExistingPdfDialog(
        availablePdfs: available,
        defaultPurpose: item.files.isEmpty ? 'primary_pdf' : 'attachment',
        defaultSortOrder: item.files.length,
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _saving = true);
    try {
      final doc = await _repository.linkExistingPdf(
        contentId: item.id,
        fileId: result.fileId,
        locale: result.locale,
        purpose: result.purpose,
        sortOrder: result.sortOrder,
        startPage: result.startPage,
        endPage: result.endPage,
        label: result.label,
      );
      final jobResult = await _runAutoJobs(
        contentId: item.id,
        document: doc,
        autoQueueOcr: false,
        autoQueueRag: result.autoQueueRag,
      );
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            jobResult.hadFailure
                ? l10n.autoJobsPartialFailure
                : jobResult.queuedAny
                ? l10n.autoOcrAndRagQueued
                : l10n.fileLinkedSaved,
          ),
        ),
      );
      await _reload();
    } on Object {
      if (mounted) _showFailure();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _editAssociation(
    AdminEducationalContent item,
    ContentDocument document,
  ) async {
    final result = await showDialog<_EditAssociationDraft>(
      context: context,
      builder: (_) => _EditAssociationDialog(document: document),
    );
    if (result == null || !mounted) return;
    setState(() => _saving = true);
    try {
      await _repository.updatePdfAssociation(
        contentId: item.id,
        associationId: document.associationId,
        locale: result.locale,
        purpose: result.purpose,
        sortOrder: result.sortOrder,
        startPage: result.clearPageRange ? null : result.startPage,
        endPage: result.clearPageRange ? null : result.endPage,
        clearPageRange: result.clearPageRange,
        label: result.clearLabel ? null : result.label,
        clearLabel: result.clearLabel,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).fileUpdatedSaved)),
      );
      await _reload();
    } on Object {
      if (mounted) _showFailure();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _replaceDocument(
    AdminEducationalContent item,
    ContentDocument document,
  ) async {
    final l10n = AppLocalizations.of(context);
    if (!await _confirm(l10n.confirmReplacePdf)) return;
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'PDF',
          extensions: ['pdf'],
          mimeTypes: ['application/pdf'],
        ),
      ],
    );
    if (file == null || !mounted) return;
    setState(() => _saving = true);
    try {
      final bytes = await file.readAsBytes();
      await _repository.replacePdf(
        contentId: item.id,
        associationId: document.associationId,
        filename: file.name,
        bytes: bytes,
        startPage: document.startPage,
        endPage: document.endPage,
        label: document.label,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.pdfUploaded)),
      );
      await _reload();
    } on Object {
      if (mounted) _showFailure();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _archive(AdminEducationalContent item) async {
    final l10n = AppLocalizations.of(context);
    if (!await _confirm(l10n.confirmArchive)) return;
    try {
      await _repository.archiveContent(item.id);
      await _reload();
    } on Object {
      if (mounted) _showFailure();
    }
  }

  Future<void> _deleteDocument(
    AdminEducationalContent item,
    ContentDocument document,
  ) async {
    final l10n = AppLocalizations.of(context);
    if (!await _confirm(l10n.confirmDeletePdf)) return;
    try {
      await _repository.deletePdf(
        contentId: item.id,
        associationId: document.associationId,
      );
      await _reload();
    } on Object {
      if (mounted) _showFailure();
    }
  }

  Future<void> _triggerOcr(ContentDocument document) async {
    final l10n = AppLocalizations.of(context);
    try {
      await _repository.triggerFileOcr(
        document.fileId,
        force: document.ocrStatus == 'failed',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.ocrQueuedMessage)),
      );
      await _reload();
    } on ApiException catch (error) {
      if (!mounted) return;
      final message = error.statusCode == 503
          ? l10n.ocrUnavailableMessage
          : l10n.operationFailed;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } on Object {
      if (mounted) _showFailure();
    }
  }

  Future<void> _triggerRag(AdminEducationalContent item) async {
    final l10n = AppLocalizations.of(context);
    try {
      await _repository.processRag(item.id, force: false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.autoOcrAndRagQueued)),
      );
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.ragOperationFailed)),
        );
      }
    }
  }

  Future<bool> _confirm(String message) async {
    final l10n = AppLocalizations.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.confirm),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showFailure() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).operationFailed)),
    );
  }

  Widget _buildFilterCard(
    _CurriculumFilesData data,
    List<AdminNamedItem> chapters, {
    required bool compact,
  }) {
    final l = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final filteredGrades = _stage == null
        ? data.gradeLevels
        : data.gradeLevels.where((item) => item.stage == _stage).toList();
    final safeSubjectId = data.subjects.any((s) => s.id == _subjectId)
        ? _subjectId
        : null;
    final safeChapterId = chapters.any((c) => c.id == _chapterId)
        ? _chapterId
        : null;
    final safeCategoryId = data.categories.any((c) => c.id == _categoryId)
        ? _categoryId
        : null;

    return Card(
      key: const Key('curriculumSubjectCard'),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.subjectCurriculum,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (_hasActiveFilters)
                  TextButton.icon(
                    onPressed: _clearFilters,
                    icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                    label: Text(l.clearFilters),
                  ),
              ],
            ),
            if (compact) ...[
              const SizedBox(height: 4),
              Text(l.curriculumSubjectHint),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: compact ? 280 : 250,
                  child: TextField(
                    key: const Key('curriculumPdfSearch'),
                    controller: _search,
                    decoration: InputDecoration(
                      labelText: l.search,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: IconButton(
                        tooltip: l.search,
                        onPressed: _reload,
                        icon: const Icon(Icons.arrow_forward_rounded),
                      ),
                    ),
                    onSubmitted: (_) => _reload(),
                  ),
                ),
                SizedBox(
                  width: 165,
                  child: DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: _kind,
                    decoration: InputDecoration(labelText: l.kind),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.allKinds)),
                      for (final kind in kContentKinds)
                        DropdownMenuItem(
                          value: kind,
                          child: Text(contentKindLabel(l, kind)),
                        ),
                    ],
                    onChanged: (value) {
                      _kind = value;
                      _reload();
                    },
                  ),
                ),
                SizedBox(
                  width: 195,
                  child: DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: _resourceType,
                    decoration: InputDecoration(labelText: l.resourceType),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(l.allResourceTypes),
                      ),
                      for (final type in kEgyptianResourceTypes)
                        DropdownMenuItem(
                          value: type,
                          child: Text(resourceTypeLabel(l, type)),
                        ),
                    ],
                    onChanged: (value) {
                      _resourceType = value;
                      _reload();
                    },
                  ),
                ),
                SizedBox(
                  width: 160,
                  child: DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: _status,
                    decoration: InputDecoration(labelText: l.status),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(l.allStatuses),
                      ),
                      DropdownMenuItem(value: 'draft', child: Text(l.draft)),
                      DropdownMenuItem(
                        value: 'published',
                        child: Text(l.published),
                      ),
                      DropdownMenuItem(
                        value: 'archived',
                        child: Text(l.archived),
                      ),
                    ],
                    onChanged: (value) {
                      _status = value;
                      _reload();
                    },
                  ),
                ),
                SizedBox(
                  width: 165,
                  child: DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: _stage,
                    decoration: InputDecoration(labelText: l.stage),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.allStages)),
                      for (final stage in kEgyptianStages)
                        DropdownMenuItem(
                          value: stage,
                          child: Text(stageLabel(l, stage)),
                        ),
                    ],
                    onChanged: (value) {
                      _stage = value;
                      if (_gradeLevelId != null &&
                          value != null &&
                          !data.gradeLevels.any(
                            (g) => g.id == _gradeLevelId && g.stage == value,
                          )) {
                        _gradeLevelId = null;
                      }
                      _subjectId = null;
                      _chapterId = null;
                      _reload();
                    },
                  ),
                ),
                SizedBox(
                  width: 195,
                  child: DropdownButtonFormField<String?>(
                    key: ValueKey('pdf-grade-filter-$_stage-$compact'),
                    isExpanded: true,
                    initialValue:
                        filteredGrades.any((g) => g.id == _gradeLevelId)
                        ? _gradeLevelId
                        : null,
                    decoration: InputDecoration(labelText: l.gradeLevel),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.allGrades)),
                      for (final grade in filteredGrades)
                        DropdownMenuItem(
                          value: grade.id,
                          child: Text(gradeLevelLabel(grade, languageCode)),
                        ),
                    ],
                    onChanged: (value) {
                      _gradeLevelId = value;
                      _subjectId = null;
                      _chapterId = null;
                      _reload();
                    },
                  ),
                ),
                SizedBox(
                  width: 165,
                  child: DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: _educationTrack,
                    decoration: InputDecoration(labelText: l.educationTrack),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.allTracks)),
                      for (final track in kEgyptianTracks)
                        DropdownMenuItem(
                          value: track,
                          child: Text(trackLabel(l, track)),
                        ),
                    ],
                    onChanged: (value) {
                      _educationTrack = value;
                      _subjectId = null;
                      _chapterId = null;
                      _reload();
                    },
                  ),
                ),
                SizedBox(
                  width: 175,
                  child: DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: _stream,
                    decoration: InputDecoration(labelText: l.stream),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.allStreams)),
                      for (final stream in kEgyptianStreams)
                        DropdownMenuItem(
                          value: stream,
                          child: Text(streamLabel(l, stream)),
                        ),
                    ],
                    onChanged: (value) {
                      _stream = value;
                      _subjectId = null;
                      _chapterId = null;
                      _reload();
                    },
                  ),
                ),
                SizedBox(
                  width: 155,
                  child: DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: _term,
                    decoration: InputDecoration(labelText: l.term),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.allTerms)),
                      for (final term in kEgyptianTerms)
                        DropdownMenuItem(
                          value: term,
                          child: Text(termLabel(l, term)),
                        ),
                    ],
                    onChanged: (value) {
                      _term = value;
                      _subjectId = null;
                      _chapterId = null;
                      _reload();
                    },
                  ),
                ),
                SizedBox(
                  width: 165,
                  child: TextField(
                    key: const Key('curriculumPdfAcademicYearFilter'),
                    controller: _academicYear,
                    decoration: InputDecoration(
                      labelText: l.academicYear,
                      hintText: l.academicYearHint,
                      suffixIcon: IconButton(
                        tooltip: l.search,
                        onPressed: _applyAcademicYearFilter,
                        icon: const Icon(Icons.arrow_forward_rounded),
                      ),
                    ),
                    onSubmitted: (_) => _applyAcademicYearFilter(),
                  ),
                ),
                SizedBox(
                  width: compact ? 280 : 220,
                  child: DropdownButtonFormField<String?>(
                    key: const Key('curriculumSubjectFilter'),
                    initialValue: safeSubjectId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l.subject,
                      prefixIcon: compact
                          ? const Icon(Icons.school_outlined)
                          : null,
                    ),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.allSubjects)),
                      for (final subject in data.subjects)
                        DropdownMenuItem(
                          value: subject.id,
                          child: Text(
                            preferredNamedTitle(subject, languageCode),
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      _subjectId = value;
                      _chapterId = null;
                      _reload();
                    },
                  ),
                ),
                if (data.categories.isNotEmpty)
                  SizedBox(
                    width: 185,
                    child: DropdownButtonFormField<String?>(
                      isExpanded: true,
                      initialValue: safeCategoryId,
                      decoration: InputDecoration(labelText: l.category),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(l.notSpecified),
                        ),
                        for (final category in data.categories)
                          DropdownMenuItem(
                            value: category.id,
                            child: Text(
                              preferredNamedTitle(category, languageCode),
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        _categoryId = value;
                        _reload();
                      },
                    ),
                  ),
                if (compact)
                  FilledButton.icon(
                    key: const Key('addPdfBookButton'),
                    onPressed: data.subjects.isEmpty || _saving
                        ? null
                        : () => _openEditor(data),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l.addCurriculumResource),
                  ),
              ],
            ),
            if (chapters.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  FilterChip(
                    selected: safeChapterId == null,
                    label: Text(l.allChapters),
                    onSelected: (_) {
                      if (_chapterId != null) {
                        _chapterId = null;
                        _reload();
                      }
                    },
                  ),
                  for (final chapter in chapters)
                    FilterChip(
                      selected: safeChapterId == chapter.id,
                      avatar: compact
                          ? const Icon(Icons.menu_book_outlined, size: 16)
                          : null,
                      label: Text(preferredNamedTitle(chapter, languageCode)),
                      onSelected: (selected) {
                        _chapterId = selected ? chapter.id : null;
                        _reload();
                      },
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResourceCard(
    AdminEducationalContent item,
    _CurriculumFilesData data,
    String languageCode, {
    required bool compact,
  }) {
    final subject = data.subjects
        .where((s) => s.id == item.subjectId)
        .firstOrNull;
    final chapter = item.chapterId == null
        ? null
        : data.chapters.where((c) => c.id == item.chapterId).firstOrNull;
    final category = item.categoryId == null
        ? null
        : data.categories.where((c) => c.id == item.categoryId).firstOrNull;

    return _PdfBookCard(
      book: item,
      title: preferredContentTitle(item, languageCode),
      subjectLabel: subject == null
          ? null
          : preferredNamedTitle(subject, languageCode),
      chapterLabel: chapter == null
          ? null
          : preferredNamedTitle(chapter, languageCode),
      categoryLabel: category == null
          ? null
          : preferredNamedTitle(category, languageCode),
      onEdit: _saving
          ? null
          : () => compact
                ? _openEditor(data, existing: item)
                : setState(() => _editingResourceId = item.id),
      onArchive: _saving ? null : () => _archive(item),
      onAddAttachment: _saving ? null : () => _addAttachment(item),
      onLinkExistingPdf: _saving ? null : () => _linkExistingPdf(item),
      onTriggerRag: _saving ? null : () => _triggerRag(item),
      onEditDocument: _saving
          ? null
          : (doc) => _editAssociation(item, doc),
      onReplaceDocument: _saving
          ? null
          : (doc) => _replaceDocument(item, doc),
      onDeleteDocument: _saving
          ? null
          : (doc) => _deleteDocument(item, doc),
      onTriggerOcr: _saving ? null : (doc) => _triggerOcr(doc),
    );
  }

  Widget _desktopLayout(
    _CurriculumFilesData data,
    List<AdminNamedItem> chapters,
  ) {
    final l = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final editing = _items
        .where((item) => item.id == _editingResourceId)
        .firstOrNull;
    return Padding(
      padding: const EdgeInsetsDirectional.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              key: const Key('curriculumPdfPanel'),
              children: [
                _buildFilterCard(data, chapters, compact: false),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 4),
                  child: Text(
                    l.curriculumResourcesTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: 8),
                if (_items.isEmpty)
                  SizedBox(
                    height: 180,
                    child: StudyStateView(
                      icon: Icons.picture_as_pdf_outlined,
                      title: l.noPdfBooks,
                    ),
                  )
                else ...[
                  for (final item in _items) ...[
                    _buildResourceCard(item, data, languageCode, compact: false),
                    const SizedBox(height: 9),
                  ],
                  if (_nextCursor != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Center(
                        child: OutlinedButton(
                          onPressed: _loadingMore ? null : _loadMore,
                          child: _loadingMore
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(l.loadMore),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 390,
            child: Card(
              child: _PdfBookEditorSheet(
                key: ValueKey(_editingResourceId ?? 'new-resource'),
                data: data,
                existing: editing,
                availablePdfs: _availablePdfsForLinking(),
                initialSubjectId: editing?.subjectId ?? _subjectId,
                initialKind: editing?.kind ?? _kind ?? 'book',
                saving: _saving,
                onCancel: () => setState(() => _editingResourceId = null),
                onSave: (draft) => _saveDraft(draft, existing: editing),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    return FutureBuilder<_CurriculumFilesData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return StudyStateView(
            icon: Icons.cloud_off_rounded,
            title: l10n.loadFailed,
            actionLabel: l10n.retry,
            onAction: _reload,
          );
        }
        final data = snapshot.requireData;
        final chapters = data.chapters
            .where(
              (chapter) =>
                  _subjectId == null || chapter.subjectId == _subjectId,
            )
            .toList(growable: false);
        if (MediaQuery.sizeOf(context).width >= 950) {
          return _desktopLayout(data, chapters);
        }
        return RefreshIndicator(
          onRefresh: _reload,
          child: CustomScrollView(
            key: const Key('curriculumPdfPanel'),
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 12),
                sliver: SliverToBoxAdapter(child: _PanelHero()),
              ),
              SliverPadding(
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
                sliver: SliverToBoxAdapter(
                  child: _buildFilterCard(data, chapters, compact: true),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(24, 24, 24, 10),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    l10n.curriculumResourcesTitle,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              if (_items.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: StudyStateView(
                    icon: Icons.picture_as_pdf_outlined,
                    title: l10n.noPdfBooks,
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 32),
                  sliver: SliverList.separated(
                    itemCount: _items.length + (_nextCursor == null ? 0 : 1),
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      if (index == _items.length) {
                        return Center(
                          child: OutlinedButton(
                            onPressed: _loadingMore ? null : _loadMore,
                            child: _loadingMore
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(l10n.loadMore),
                          ),
                        );
                      }
                      return _buildResourceCard(
                        _items[index],
                        data,
                        languageCode,
                        compact: true,
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

final class _PanelHero extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StudyGradientPanel(
      minHeight: 124,
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Image.asset(
              'assets/branding/al-daheeh-icon-v1.png',
              semanticLabel: l10n.appTitle,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.curriculumPdfTitle,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.curriculumPdfSubtitle,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.88)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class _PdfBookCard extends StatelessWidget {
  const _PdfBookCard({
    required this.book,
    required this.title,
    required this.subjectLabel,
    required this.chapterLabel,
    required this.categoryLabel,
    required this.onEdit,
    required this.onArchive,
    required this.onAddAttachment,
    required this.onLinkExistingPdf,
    required this.onTriggerRag,
    required this.onEditDocument,
    required this.onReplaceDocument,
    required this.onDeleteDocument,
    required this.onTriggerOcr,
  });

  final AdminEducationalContent book;
  final String title;
  final String? subjectLabel;
  final String? chapterLabel;
  final String? categoryLabel;
  final VoidCallback? onEdit;
  final VoidCallback? onArchive;
  final VoidCallback? onAddAttachment;
  final VoidCallback? onLinkExistingPdf;
  final VoidCallback? onTriggerRag;
  final ValueChanged<ContentDocument>? onEditDocument;
  final ValueChanged<ContentDocument>? onReplaceDocument;
  final ValueChanged<ContentDocument>? onDeleteDocument;
  final ValueChanged<ContentDocument>? onTriggerOcr;

  String _ocrLabel(AppLocalizations l10n, String status) => switch (status) {
    'queued' => l10n.ocrStatusQueued,
    'processing' => l10n.ocrStatusProcessing,
    'completed' => l10n.ocrStatusCompleted,
    'failed' => l10n.ocrStatusFailed,
    _ => l10n.ocrStatusNotRequested,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final published = book.status == 'published';
    final archived = book.status == 'archived';
    final metadataSummary = formatResourceMetadataSummary(l10n, book);
    final locationParts = <String>[
      if (subjectLabel != null) subjectLabel!,
      if (categoryLabel != null) categoryLabel!,
      if (chapterLabel != null) chapterLabel!,
    ];
    final firstOcrCandidate = book.files
        .where((doc) => !doc.textAvailable)
        .firstOrNull;

    return Card(
      key: Key('curriculum-pdf-${book.id}'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsetsDirectional.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 56,
                  decoration: BoxDecoration(
                    color: StudyColors.cyan.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.picture_as_pdf_rounded,
                    color: StudyColors.skyBlue,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      if (locationParts.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          locationParts.join(' • '),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      if (metadataSummary.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          metadataSummary,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Chip(
                            avatar: Icon(
                              published
                                  ? Icons.verified_rounded
                                  : archived
                                  ? Icons.archive_outlined
                                  : Icons.pending_outlined,
                              size: 16,
                            ),
                            label: Text(
                              published
                                  ? l10n.published
                                  : archived
                                  ? l10n.archived
                                  : l10n.draft,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                          Chip(
                            label: Text(contentKindLabel(l10n, book.kind)),
                            visualDensity: VisualDensity.compact,
                          ),
                          if (book.files.length > 1)
                            Chip(
                              avatar: const Icon(
                                Icons.attach_file_rounded,
                                size: 16,
                              ),
                              label: Text(
                                l10n.attachedFilesCount(book.files.length),
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: Key('edit-curriculum-pdf-${book.id}'),
                  tooltip: l10n.edit,
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                PopupMenuButton<String>(
                  key: Key('curriculum-pdf-actions-${book.id}'),
                  tooltip: l10n.actions,
                  onSelected: (value) {
                    switch (value) {
                      case 'add-attachment':
                        onAddAttachment?.call();
                      case 'link-existing':
                        onLinkExistingPdf?.call();
                      case 'run-ocr':
                        if (firstOcrCandidate != null) {
                          onTriggerOcr?.call(firstOcrCandidate);
                        }
                      case 'run-rag':
                        onTriggerRag?.call();
                      case 'delete-first':
                        if (book.files.isNotEmpty) {
                          onDeleteDocument?.call(book.files.first);
                        }
                      case 'archive':
                        onArchive?.call();
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'add-attachment',
                      enabled: onAddAttachment != null,
                      child: Text(l10n.addAttachment),
                    ),
                    PopupMenuItem(
                      value: 'link-existing',
                      enabled: onLinkExistingPdf != null,
                      child: Text(l10n.linkExistingPdf),
                    ),
                    if (firstOcrCandidate != null)
                      PopupMenuItem(
                        value: 'run-ocr',
                        enabled: onTriggerOcr != null,
                        child: Text(l10n.ocrRunAction),
                      ),
                    PopupMenuItem(
                      value: 'run-rag',
                      enabled: onTriggerRag != null,
                      child: Text(l10n.processAiSearch),
                    ),
                    if (book.files.isNotEmpty)
                      PopupMenuItem(
                        value: 'delete-first',
                        enabled: onDeleteDocument != null,
                        child: Text(l10n.deletePdf),
                      ),
                    PopupMenuItem(
                      value: 'archive',
                      enabled: onArchive != null,
                      child: Text(l10n.archive),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (book.files.isEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 64),
                child: Text(
                  l10n.pdfRequired,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              )
            else
              for (final doc in book.files) ...[
                Container(
                  margin: const EdgeInsetsDirectional.only(top: 6),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.description_outlined, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              doc.label != null && doc.label!.trim().isNotEmpty
                                  ? '${doc.label} — ${doc.originalFilename}'
                                  : doc.originalFilename,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 2),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  [
                                    filePurposeLabel(l10n, doc.purpose),
                                    doc.locale.toUpperCase(),
                                    l10n.fileSizeMegabytes(
                                      (doc.sizeBytes / 1048576).toStringAsFixed(
                                        1,
                                      ),
                                    ),
                                    l10n.documentPages(doc.pageCount),
                                    if (formatPageRange(
                                          l10n,
                                          doc.startPage,
                                          doc.endPage,
                                        ) !=
                                        null)
                                      formatPageRange(
                                        l10n,
                                        doc.startPage,
                                        doc.endPage,
                                      )!,
                                  ].join(' · '),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                if (!doc.textAvailable)
                                  Chip(
                                    key: Key('ocr-status-${doc.fileId}'),
                                    avatar: const Icon(
                                      Icons.document_scanner_outlined,
                                      size: 14,
                                    ),
                                    label: Text(_ocrLabel(l10n, doc.ocrStatus)),
                                    visualDensity: VisualDensity.compact,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        tooltip: l10n.actions,
                        iconSize: 18,
                        onSelected: (value) {
                          switch (value) {
                            case 'edit-link':
                              onEditDocument?.call(doc);
                            case 'replace':
                              onReplaceDocument?.call(doc);
                            case 'ocr':
                              onTriggerOcr?.call(doc);
                            case 'delete':
                              onDeleteDocument?.call(doc);
                          }
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'edit-link',
                            enabled: onEditDocument != null,
                            child: Text(l10n.editFileLink),
                          ),
                          PopupMenuItem(
                            value: 'replace',
                            enabled: onReplaceDocument != null,
                            child: Text(l10n.replacePdf),
                          ),
                          if (!doc.textAvailable)
                            PopupMenuItem(
                              value: 'ocr',
                              enabled: onTriggerOcr != null,
                              child: Text(l10n.ocrRunAction),
                            ),
                          PopupMenuItem(
                            value: 'delete',
                            enabled: onDeleteDocument != null,
                            child: Text(l10n.deletePdf),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
          ],
        ),
      ),
    );
  }
}

final class _PdfBookEditorSheet extends StatefulWidget {
  const _PdfBookEditorSheet({
    super.key,
    required this.data,
    required this.existing,
    required this.availablePdfs,
    required this.initialSubjectId,
    required this.initialKind,
    this.onSave,
    this.onCancel,
    this.saving = false,
  });

  final _CurriculumFilesData data;
  final AdminEducationalContent? existing;
  final List<ContentDocument> availablePdfs;
  final String? initialSubjectId;
  final String initialKind;
  final Future<void> Function(_ResourceDraft)? onSave;
  final VoidCallback? onCancel;
  final bool saving;

  @override
  State<_PdfBookEditorSheet> createState() => _PdfBookEditorSheetState();
}

final class _PdfBookEditorSheetState extends State<_PdfBookEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _academicYear;
  late final TextEditingController _authorOrSource;
  late final TextEditingController _fileLabel;
  late final TextEditingController _fileSortOrder;
  late final TextEditingController _startPage;
  late final TextEditingController _endPage;

  late String _kind;
  late String _locale;
  String? _subjectId;
  String? _chapterId;
  String? _categoryId;
  String? _resourceType;
  String? _term;
  late String _filePurpose;
  String? _linkedFileId;
  late bool _publish;
  var _autoQueueOcr = false;
  var _autoQueueRag = false;
  XFile? _file;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _kind = existing?.kind ?? widget.initialKind;
    _locale = existing?.translations.firstOrNull?.locale ?? 'ar';
    _title = TextEditingController(
      text: existing == null ? '' : preferredContentTitle(existing, _locale),
    );
    _academicYear = TextEditingController(text: existing?.academicYear ?? '');
    _authorOrSource = TextEditingController(
      text: existing?.authorOrSource ?? '',
    );
    _fileLabel = TextEditingController();
    _fileSortOrder = TextEditingController(
      text: '${existing?.files.length ?? 0}',
    );
    _startPage = TextEditingController();
    _endPage = TextEditingController();

    _subjectId =
        widget.initialSubjectId ?? widget.data.subjects.firstOrNull?.id;
    _chapterId = existing?.chapterId;
    _categoryId = existing?.categoryId;
    _resourceType = existing?.resourceType;
    _term = existing?.term;
    _filePurpose = (existing?.files.isNotEmpty ?? false)
        ? 'attachment'
        : 'primary_pdf';
    _publish = existing?.status == 'published';
  }

  @override
  void dispose() {
    _title.dispose();
    _academicYear.dispose();
    _authorOrSource.dispose();
    _fileLabel.dispose();
    _fileSortOrder.dispose();
    _startPage.dispose();
    _endPage.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'PDF',
          extensions: ['pdf'],
          mimeTypes: ['application/pdf'],
        ),
      ],
    );
    if (file != null && mounted) {
      setState(() {
        _file = file;
        _linkedFileId = null;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final pageRange = _parsePageRange(_startPage.text, _endPage.text);
    if (pageRange.invalid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.invalidPageRange)),
      );
      return;
    }

    final normalizedYear = normalizeAcademicYear(_academicYear.text);
    final cleanedAuthor = _authorOrSource.text.trim();
    final cleanedLabel = _fileLabel.text.trim();
    final sortOrder = int.tryParse(_fileSortOrder.text.trim()) ?? 0;

    final draft = _ResourceDraft(
      kind: _kind,
      title: _title.text.trim(),
      locale: _locale,
      subjectId: _subjectId!,
      chapterId: _chapterId,
      categoryId: _categoryId,
      resourceType: _resourceType,
      term: _term,
      academicYear: normalizedYear,
      authorOrSource: cleanedAuthor.isEmpty ? null : cleanedAuthor,
      publish: _publish,
      file: _file,
      linkedFileId: _file == null ? _linkedFileId : null,
      filePurpose: _filePurpose,
      fileSortOrder: sortOrder < 0 ? 0 : sortOrder,
      fileLabel: cleanedLabel.isEmpty ? null : cleanedLabel,
      startPage: pageRange.start,
      endPage: pageRange.end,
      autoQueueOcr: _autoQueueOcr,
      autoQueueRag: _autoQueueRag,
    );
    if (widget.onSave != null) {
      await widget.onSave!(draft);
    } else if (mounted) {
      Navigator.of(context).pop(draft);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final safeSubjectId = widget.data.subjects.any((s) => s.id == _subjectId)
        ? _subjectId
        : widget.data.subjects.firstOrNull?.id;
    if (_subjectId != safeSubjectId) {
      _subjectId = safeSubjectId;
    }
    final chapters = widget.data.chapters
        .where((chapter) => chapter.subjectId == _subjectId)
        .toList(growable: false);
    final safeCategoryId =
        widget.data.categories.any((c) => c.id == _categoryId)
        ? _categoryId
        : null;
    final safeLinkedFileId =
        widget.availablePdfs.any((doc) => doc.fileId == _linkedFileId)
        ? _linkedFileId
        : null;

    final heading = widget.existing == null
        ? l10n.addCurriculumResource
        : widget.existing!.kind == 'book'
        ? l10n.editPdfBook
        : l10n.editCurriculumResource;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        16,
        12,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                heading,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _kind,
                decoration: InputDecoration(labelText: l10n.kind),
                items: [
                  for (final kind in kContentKinds)
                    DropdownMenuItem(
                      value: kind,
                      child: Text(contentKindLabel(l10n, kind)),
                    ),
                ],
                onChanged: widget.existing != null
                    ? null
                    : (value) => setState(() => _kind = value ?? 'book'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('pdfBookTitle'),
                controller: _title,
                decoration: InputDecoration(labelText: l10n.bookTitle),
                validator: (value) => value == null || value.trim().isEmpty
                    ? l10n.requiredField
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('pdfBookSubject'),
                initialValue: safeSubjectId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.subject),
                items: [
                  for (final subject in widget.data.subjects)
                    DropdownMenuItem(
                      value: subject.id,
                      child: Text(preferredNamedTitle(subject, languageCode)),
                    ),
                ],
                onChanged: (value) => setState(() {
                  _subjectId = value;
                  _chapterId = null;
                }),
                validator: (value) => value == null ? l10n.requiredField : null,
              ),
              const SizedBox(height: 12),
              if (widget.data.categories.isNotEmpty) ...[
                DropdownButtonFormField<String?>(
                  initialValue: safeCategoryId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: '${l10n.category} (${l10n.optional})',
                  ),
                  items: [
                    DropdownMenuItem(value: null, child: Text(l10n.optional)),
                    for (final category in widget.data.categories)
                      DropdownMenuItem(
                        value: category.id,
                        child: Text(
                          preferredNamedTitle(category, languageCode),
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _categoryId = value),
                ),
                const SizedBox(height: 12),
              ],
              DropdownButtonFormField<String?>(
                key: const Key('pdfBookChapter'),
                initialValue: chapters.any((c) => c.id == _chapterId)
                    ? _chapterId
                    : null,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: '${l10n.chapter} (${l10n.optional})',
                ),
                items: [
                  DropdownMenuItem(value: null, child: Text(l10n.optional)),
                  for (final chapter in chapters)
                    DropdownMenuItem(
                      value: chapter.id,
                      child: Text(preferredNamedTitle(chapter, languageCode)),
                    ),
                ],
                onChanged: (value) => setState(() => _chapterId = value),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: _resourceType,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: '${l10n.resourceType} (${l10n.optional})',
                ),
                items: [
                  DropdownMenuItem(value: null, child: Text(l10n.notSpecified)),
                  for (final type in kEgyptianResourceTypes)
                    DropdownMenuItem(
                      value: type,
                      child: Text(resourceTypeLabel(l10n, type)),
                    ),
                ],
                onChanged: (value) => setState(() => _resourceType = value),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: _term,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: '${l10n.term} (${l10n.optional})',
                ),
                items: [
                  DropdownMenuItem(value: null, child: Text(l10n.notSpecified)),
                  for (final term in kEgyptianTerms)
                    DropdownMenuItem(
                      value: term,
                      child: Text(termLabel(l10n, term)),
                    ),
                ],
                onChanged: (value) => setState(() => _term = value),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _academicYear,
                decoration: InputDecoration(
                  labelText: '${l10n.academicYear} (${l10n.optional})',
                  hintText: l10n.academicYearHint,
                ),
                validator: (value) => isValidAcademicYear(value)
                    ? null
                    : l10n.invalidAcademicYear,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _authorOrSource,
                decoration: InputDecoration(
                  labelText: '${l10n.authorOrSource} (${l10n.optional})',
                  hintText: l10n.authorOrSourceHint,
                ),
              ),
              const Divider(height: 24),
              DropdownButtonFormField<String>(
                initialValue: _locale,
                decoration: InputDecoration(labelText: l10n.fileLocale),
                items: [
                  DropdownMenuItem(
                    value: 'ar',
                    child: Text(l10n.arabicLanguage),
                  ),
                  DropdownMenuItem(
                    value: 'en',
                    child: Text(l10n.englishLanguage),
                  ),
                ],
                onChanged: (value) => setState(() => _locale = value ?? 'ar'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      initialValue: _filePurpose,
                      decoration: InputDecoration(labelText: l10n.filePurpose),
                      items: [
                        for (final purpose in kFilePurposes)
                          DropdownMenuItem(
                            value: purpose,
                            child: Text(filePurposeLabel(l10n, purpose)),
                          ),
                      ],
                      onChanged: (value) => setState(
                        () => _filePurpose = value ?? 'primary_pdf',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _fileSortOrder,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l10n.sortOrder),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _fileLabel,
                decoration: InputDecoration(
                  labelText: '${l10n.fileLabel} (${l10n.optional})',
                  hintText: l10n.fileLabelHint,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _startPage,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l10n.startPage),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _endPage,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l10n.endPage),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                key: const Key('pickPdfBookFile'),
                onPressed: _pickFile,
                icon: const Icon(Icons.upload_file_rounded),
                label: Text(
                  _file == null
                      ? l10n.choosePdf
                      : l10n.selectedPdfFile(_file!.name),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.choosePdfHint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (widget.availablePdfs.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: safeLinkedFileId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: '${l10n.linkExistingPdf} (${l10n.optional})',
                  ),
                  items: [
                    DropdownMenuItem(value: null, child: Text(l10n.optional)),
                    for (final doc in widget.availablePdfs)
                      DropdownMenuItem(
                        value: doc.fileId,
                        child: Text(
                          '${doc.originalFilename} (${l10n.documentPages(doc.pageCount)})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    _linkedFileId = value;
                    if (value != null) _file = null;
                  }),
                ),
              ],
              const SizedBox(height: 8),
              SwitchListTile(
                key: const Key('publishPdfBookSwitch'),
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.publishImmediately),
                value: _publish,
                onChanged: (value) => setState(() => _publish = value),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(l10n.autoQueueOcr),
                value: _autoQueueOcr,
                onChanged: (value) =>
                    setState(() => _autoQueueOcr = value ?? false),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(l10n.autoQueueRag),
                value: _autoQueueRag,
                onChanged: (value) =>
                    setState(() => _autoQueueRag = value ?? false),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                          widget.onCancel ?? () => Navigator.of(context).pop(),
                      child: Text(l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      key: const Key('savePdfBookButton'),
                      onPressed: widget.saving || widget.data.subjects.isEmpty
                          ? null
                          : _submit,
                      child: Text(l10n.saveCurriculumResource),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _AddAttachmentDialog extends StatefulWidget {
  const _AddAttachmentDialog({
    required this.defaultPurpose,
    required this.defaultSortOrder,
  });

  final String defaultPurpose;
  final int defaultSortOrder;

  @override
  State<_AddAttachmentDialog> createState() => _AddAttachmentDialogState();
}

final class _AddAttachmentDialogState extends State<_AddAttachmentDialog> {
  final _label = TextEditingController();
  late final TextEditingController _sortOrder;
  final _startPage = TextEditingController();
  final _endPage = TextEditingController();
  var _locale = 'ar';
  late String _purpose;
  var _autoQueueOcr = false;
  var _autoQueueRag = false;
  XFile? _file;
  String? _error;

  @override
  void initState() {
    super.initState();
    _purpose = widget.defaultPurpose;
    _sortOrder = TextEditingController(text: '${widget.defaultSortOrder}');
  }

  @override
  void dispose() {
    _label.dispose();
    _sortOrder.dispose();
    _startPage.dispose();
    _endPage.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'PDF',
          extensions: ['pdf'],
          mimeTypes: ['application/pdf'],
        ),
      ],
    );
    if (file != null && mounted) {
      setState(() {
        _file = file;
        _error = null;
      });
    }
  }

  void _submit() {
    final l10n = AppLocalizations.of(context);
    if (_file == null) {
      setState(() => _error = l10n.pdfRequired);
      return;
    }
    final range = _parsePageRange(_startPage.text, _endPage.text);
    if (range.invalid) {
      setState(() => _error = l10n.invalidPageRange);
      return;
    }
    final sortOrder = int.tryParse(_sortOrder.text.trim()) ?? 0;
    final label = _label.text.trim();
    Navigator.of(context).pop(
      _AttachmentUploadDraft(
        file: _file!,
        locale: _locale,
        purpose: _purpose,
        sortOrder: sortOrder < 0 ? 0 : sortOrder,
        startPage: range.start,
        endPage: range.end,
        label: label.isEmpty ? null : label,
        autoQueueOcr: _autoQueueOcr,
        autoQueueRag: _autoQueueRag,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.addAttachment),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutlinedButton.icon(
                onPressed: _pick,
                icon: const Icon(Icons.upload_file_rounded),
                label: Text(
                  _file == null
                      ? l10n.choosePdf
                      : l10n.selectedPdfFile(_file!.name),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _locale,
                decoration: InputDecoration(labelText: l10n.fileLocale),
                items: [
                  DropdownMenuItem(
                    value: 'ar',
                    child: Text(l10n.arabicLanguage),
                  ),
                  DropdownMenuItem(
                    value: 'en',
                    child: Text(l10n.englishLanguage),
                  ),
                ],
                onChanged: (value) => setState(() => _locale = value ?? 'ar'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      initialValue: _purpose,
                      decoration: InputDecoration(labelText: l10n.filePurpose),
                      items: [
                        for (final p in kFilePurposes)
                          DropdownMenuItem(
                            value: p,
                            child: Text(filePurposeLabel(l10n, p)),
                          ),
                      ],
                      onChanged: (value) =>
                          setState(() => _purpose = value ?? 'attachment'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _sortOrder,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l10n.sortOrder),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _label,
                decoration: InputDecoration(
                  labelText: '${l10n.fileLabel} (${l10n.optional})',
                  hintText: l10n.fileLabelHint,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _startPage,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l10n.startPage),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _endPage,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l10n.endPage),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(l10n.autoQueueOcr),
                value: _autoQueueOcr,
                onChanged: (v) => setState(() => _autoQueueOcr = v ?? false),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(l10n.autoQueueRag),
                value: _autoQueueRag,
                onChanged: (v) => setState(() => _autoQueueRag = v ?? false),
              ),
              if (_error != null) ...[
                const SizedBox(height: 6),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.uploadPdf)),
      ],
    );
  }
}

final class _LinkExistingPdfDialog extends StatefulWidget {
  const _LinkExistingPdfDialog({
    required this.availablePdfs,
    required this.defaultPurpose,
    required this.defaultSortOrder,
  });

  final List<ContentDocument> availablePdfs;
  final String defaultPurpose;
  final int defaultSortOrder;

  @override
  State<_LinkExistingPdfDialog> createState() => _LinkExistingPdfDialogState();
}

final class _LinkExistingPdfDialogState extends State<_LinkExistingPdfDialog> {
  final _label = TextEditingController();
  late final TextEditingController _sortOrder;
  final _startPage = TextEditingController();
  final _endPage = TextEditingController();
  String? _fileId;
  var _locale = 'ar';
  late String _purpose;
  var _autoQueueRag = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fileId = widget.availablePdfs.firstOrNull?.fileId;
    _locale = widget.availablePdfs.firstOrNull?.locale ?? 'ar';
    _purpose = widget.defaultPurpose;
    _sortOrder = TextEditingController(text: '${widget.defaultSortOrder}');
  }

  @override
  void dispose() {
    _label.dispose();
    _sortOrder.dispose();
    _startPage.dispose();
    _endPage.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = AppLocalizations.of(context);
    if (_fileId == null) {
      setState(() => _error = l10n.requiredField);
      return;
    }
    final selectedDoc = widget.availablePdfs
        .where((doc) => doc.fileId == _fileId)
        .firstOrNull;
    final range = _parsePageRange(
      _startPage.text,
      _endPage.text,
      maxPages: selectedDoc?.pageCount,
    );
    if (range.invalid) {
      setState(() => _error = l10n.invalidPageRange);
      return;
    }
    final sortOrder = int.tryParse(_sortOrder.text.trim()) ?? 0;
    final label = _label.text.trim();
    Navigator.of(context).pop(
      _LinkExistingPdfDraft(
        fileId: _fileId!,
        locale: _locale,
        purpose: _purpose,
        sortOrder: sortOrder < 0 ? 0 : sortOrder,
        startPage: range.start,
        endPage: range.end,
        label: label.isEmpty ? null : label,
        autoQueueRag: _autoQueueRag,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (widget.availablePdfs.isEmpty) {
      return AlertDialog(
        title: Text(l10n.linkExistingPdf),
        content: Text(l10n.noExistingPdfsToLink),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
        ],
      );
    }
    return AlertDialog(
      title: Text(l10n.linkExistingPdf),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _fileId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.selectExistingPdf),
                items: [
                  for (final doc in widget.availablePdfs)
                    DropdownMenuItem(
                      value: doc.fileId,
                      child: Text(
                        '${doc.originalFilename} (${l10n.documentPages(doc.pageCount)})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _fileId = value),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _locale,
                decoration: InputDecoration(labelText: l10n.fileLocale),
                items: [
                  DropdownMenuItem(
                    value: 'ar',
                    child: Text(l10n.arabicLanguage),
                  ),
                  DropdownMenuItem(
                    value: 'en',
                    child: Text(l10n.englishLanguage),
                  ),
                ],
                onChanged: (value) => setState(() => _locale = value ?? 'ar'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      initialValue: _purpose,
                      decoration: InputDecoration(labelText: l10n.filePurpose),
                      items: [
                        for (final p in kFilePurposes)
                          DropdownMenuItem(
                            value: p,
                            child: Text(filePurposeLabel(l10n, p)),
                          ),
                      ],
                      onChanged: (value) =>
                          setState(() => _purpose = value ?? 'primary_pdf'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _sortOrder,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l10n.sortOrder),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _label,
                decoration: InputDecoration(
                  labelText: '${l10n.fileLabel} (${l10n.optional})',
                  hintText: l10n.fileLabelHint,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _startPage,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l10n.startPage),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _endPage,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l10n.endPage),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(l10n.autoQueueRag),
                value: _autoQueueRag,
                onChanged: (v) => setState(() => _autoQueueRag = v ?? false),
              ),
              if (_error != null) ...[
                const SizedBox(height: 6),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.save)),
      ],
    );
  }
}

final class _EditAssociationDialog extends StatefulWidget {
  const _EditAssociationDialog({required this.document});

  final ContentDocument document;

  @override
  State<_EditAssociationDialog> createState() => _EditAssociationDialogState();
}

final class _EditAssociationDialogState extends State<_EditAssociationDialog> {
  late final TextEditingController _label;
  late final TextEditingController _sortOrder;
  late final TextEditingController _startPage;
  late final TextEditingController _endPage;
  late String _locale;
  late String _purpose;
  String? _error;

  @override
  void initState() {
    super.initState();
    final doc = widget.document;
    _locale = doc.locale;
    _purpose = kFilePurposes.contains(doc.purpose)
        ? doc.purpose
        : 'primary_pdf';
    _label = TextEditingController(text: doc.label ?? '');
    _sortOrder = TextEditingController(text: '${doc.sortOrder}');
    _startPage = TextEditingController(
      text: doc.startPage == null ? '' : '${doc.startPage}',
    );
    _endPage = TextEditingController(
      text: doc.endPage == null ? '' : '${doc.endPage}',
    );
  }

  @override
  void dispose() {
    _label.dispose();
    _sortOrder.dispose();
    _startPage.dispose();
    _endPage.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = AppLocalizations.of(context);
    final doc = widget.document;
    final range = _parsePageRange(
      _startPage.text,
      _endPage.text,
      maxPages: doc.pageCount,
    );
    if (range.invalid) {
      setState(() => _error = l10n.invalidPageRange);
      return;
    }
    final hadPageRange = doc.startPage != null || doc.endPage != null;
    final clearPageRange =
        hadPageRange && range.start == null && range.end == null;
    final cleanedLabel = _label.text.trim();
    final hadLabel = doc.label != null && doc.label!.trim().isNotEmpty;
    final clearLabel = hadLabel && cleanedLabel.isEmpty;
    final sortOrder = int.tryParse(_sortOrder.text.trim()) ?? doc.sortOrder;

    Navigator.of(context).pop(
      _EditAssociationDraft(
        locale: _locale,
        purpose: _purpose,
        sortOrder: sortOrder < 0 ? 0 : sortOrder,
        startPage: range.start,
        endPage: range.end,
        clearPageRange: clearPageRange,
        label: cleanedLabel.isEmpty ? null : cleanedLabel,
        clearLabel: clearLabel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.editFileLink),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${widget.document.originalFilename} (${l10n.documentPages(widget.document.pageCount)})',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _locale,
                decoration: InputDecoration(labelText: l10n.fileLocale),
                items: [
                  DropdownMenuItem(
                    value: 'ar',
                    child: Text(l10n.arabicLanguage),
                  ),
                  DropdownMenuItem(
                    value: 'en',
                    child: Text(l10n.englishLanguage),
                  ),
                ],
                onChanged: (value) => setState(() => _locale = value ?? 'ar'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      initialValue: _purpose,
                      decoration: InputDecoration(labelText: l10n.filePurpose),
                      items: [
                        for (final p in kFilePurposes)
                          DropdownMenuItem(
                            value: p,
                            child: Text(filePurposeLabel(l10n, p)),
                          ),
                      ],
                      onChanged: (value) =>
                          setState(() => _purpose = value ?? 'primary_pdf'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _sortOrder,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l10n.sortOrder),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _label,
                decoration: InputDecoration(
                  labelText: '${l10n.fileLabel} (${l10n.optional})',
                  hintText: l10n.fileLabelHint,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _startPage,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l10n.startPage),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _endPage,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l10n.endPage),
                    ),
                  ),
                ],
              ),
              if (_startPage.text.isNotEmpty || _endPage.text.isNotEmpty)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: () => setState(() {
                      _startPage.clear();
                      _endPage.clear();
                    }),
                    child: Text(l10n.clearPageRange),
                  ),
                ),
              if (_error != null) ...[
                const SizedBox(height: 6),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.save)),
      ],
    );
  }
}

({int? start, int? end, bool invalid}) _parsePageRange(
  String rawStart,
  String rawEnd, {
  int? maxPages,
}) {
  final startTrimmed = rawStart.trim();
  final endTrimmed = rawEnd.trim();
  if (startTrimmed.isEmpty && endTrimmed.isEmpty) {
    return (start: null, end: null, invalid: false);
  }
  final start = startTrimmed.isEmpty ? null : int.tryParse(startTrimmed);
  final end = endTrimmed.isEmpty ? null : int.tryParse(endTrimmed);
  if ((startTrimmed.isNotEmpty && (start == null || start < 1)) ||
      (endTrimmed.isNotEmpty && (end == null || end < 1))) {
    return (start: null, end: null, invalid: true);
  }
  if (start != null && end != null && end < start) {
    return (start: null, end: null, invalid: true);
  }
  if (maxPages != null && maxPages > 0) {
    if ((start != null && start > maxPages) ||
        (end != null && end > maxPages)) {
      return (start: null, end: null, invalid: true);
    }
  }
  return (start: start, end: end, invalid: false);
}

final class _CurriculumFilesData {
  const _CurriculumFilesData({
    required this.gradeLevels,
    required this.subjects,
    required this.chapters,
    required this.categories,
  });

  final List<AdminGradeLevelDto> gradeLevels;
  final List<AdminNamedItem> subjects;
  final List<AdminNamedItem> chapters;
  final List<AdminNamedItem> categories;
}

final class _ResourceDraft {
  const _ResourceDraft({
    required this.kind,
    required this.title,
    required this.locale,
    required this.subjectId,
    required this.chapterId,
    required this.categoryId,
    required this.resourceType,
    required this.term,
    required this.academicYear,
    required this.authorOrSource,
    required this.publish,
    required this.file,
    required this.linkedFileId,
    required this.filePurpose,
    required this.fileSortOrder,
    required this.fileLabel,
    required this.startPage,
    required this.endPage,
    required this.autoQueueOcr,
    required this.autoQueueRag,
  });

  final String kind;
  final String title;
  final String locale;
  final String subjectId;
  final String? chapterId;
  final String? categoryId;
  final String? resourceType;
  final String? term;
  final String? academicYear;
  final String? authorOrSource;
  final bool publish;
  final XFile? file;
  final String? linkedFileId;
  final String filePurpose;
  final int fileSortOrder;
  final String? fileLabel;
  final int? startPage;
  final int? endPage;
  final bool autoQueueOcr;
  final bool autoQueueRag;
}

final class _AttachmentUploadDraft {
  const _AttachmentUploadDraft({
    required this.file,
    required this.locale,
    required this.purpose,
    required this.sortOrder,
    required this.startPage,
    required this.endPage,
    required this.label,
    required this.autoQueueOcr,
    required this.autoQueueRag,
  });

  final XFile file;
  final String locale;
  final String purpose;
  final int sortOrder;
  final int? startPage;
  final int? endPage;
  final String? label;
  final bool autoQueueOcr;
  final bool autoQueueRag;
}

final class _LinkExistingPdfDraft {
  const _LinkExistingPdfDraft({
    required this.fileId,
    required this.locale,
    required this.purpose,
    required this.sortOrder,
    required this.startPage,
    required this.endPage,
    required this.label,
    required this.autoQueueRag,
  });

  final String fileId;
  final String locale;
  final String purpose;
  final int sortOrder;
  final int? startPage;
  final int? endPage;
  final String? label;
  final bool autoQueueRag;
}

final class _EditAssociationDraft {
  const _EditAssociationDraft({
    required this.locale,
    required this.purpose,
    required this.sortOrder,
    required this.startPage,
    required this.endPage,
    required this.clearPageRange,
    required this.label,
    required this.clearLabel,
  });

  final String locale;
  final String purpose;
  final int sortOrder;
  final int? startPage;
  final int? endPage;
  final bool clearPageRange;
  final String? label;
  final bool clearLabel;
}

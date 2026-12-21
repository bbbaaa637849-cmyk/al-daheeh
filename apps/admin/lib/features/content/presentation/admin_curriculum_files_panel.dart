import 'package:api_client/api_client.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  late Future<_CurriculumFilesData> _future;
  String? _subjectId;
  String? _editingBookId;
  var _saving = false;

  AdminContentRepository get _repository =>
      ref.read(adminContentRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_CurriculumFilesData> _load() async {
    final results = await Future.wait<Object>([
      _repository.namedPage(resource: 'subjects', limit: 100),
      _repository.namedPage(resource: 'chapters', limit: 100),
      _repository.contentPage(kind: 'book', subjectId: _subjectId, limit: 100),
    ]);
    return _CurriculumFilesData(
      subjects: (results[0] as AdminNamedItemPage).items,
      chapters: (results[1] as AdminNamedItemPage).items,
      books: (results[2] as AdminContentPage).items,
    );
  }

  Future<void> _reload() async {
    final next = _load();
    setState(() => _future = next);
    await next;
  }

  Future<void> _openEditor(
    _CurriculumFilesData data, {
    AdminEducationalContent? existing,
  }) async {
    final draft = await showModalBottomSheet<_PdfBookDraft>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => _PdfBookEditorSheet(
        data: data,
        existing: existing,
        initialSubjectId: existing?.subjectId ?? _subjectId,
      ),
    );
    if (draft == null || !mounted) return;
    await _saveDraft(draft, existing: existing);
  }

  Future<void> _saveDraft(
    _PdfBookDraft draft, {
    AdminEducationalContent? existing,
  }) async {
    setState(() => _saving = true);
    try {
      var target = existing;
      final translations = _updatedTranslations(existing, draft);
      target ??= await _repository.createContent(
        kind: 'book',
        subjectId: draft.subjectId,
        chapterId: draft.chapterId,
        translations: translations,
        status: 'draft',
        sortOrder: 0,
      );
      final pickedFile = draft.file;
      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        if (target.files.isEmpty) {
          await _repository.uploadPdf(
            contentId: target.id,
            filename: pickedFile.name,
            bytes: bytes,
            locale: draft.locale,
          );
        } else {
          await _repository.replacePdf(
            contentId: target.id,
            associationId: target.files.first.associationId,
            filename: pickedFile.name,
            bytes: bytes,
          );
        }
      }
      await _repository.updateContent(
        existing: target,
        subjectId: draft.subjectId,
        chapterId: draft.chapterId,
        categoryId: target.categoryId,
        translations: translations,
        status: draft.publish ? 'published' : 'draft',
        sortOrder: target.sortOrder,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).pdfBookSaved)),
      );
      await _reload();
      if (mounted) setState(() => _editingBookId = null);
    } on Object {
      if (mounted) _showFailure();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  List<ContentTranslationInput> _updatedTranslations(
    AdminEducationalContent? existing,
    _PdfBookDraft draft,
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.ocrQueuedMessage)));
      await _reload();
    } on ApiException catch (error) {
      if (!mounted) return;
      final message = error.statusCode == 503
          ? l10n.ocrUnavailableMessage
          : l10n.operationFailed;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } on Object {
      if (mounted) _showFailure();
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

  Widget _desktopLayout(
    _CurriculumFilesData data,
    List<AdminNamedItem> chapters,
  ) {
    final l = AppLocalizations.of(context);
    final editing = data.books
        .where((book) => book.id == _editingBookId)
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
                Card(
                  key: const Key('curriculumSubjectCard'),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l.subjectCurriculum,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String?>(
                          key: const Key('curriculumSubjectFilter'),
                          initialValue: _subjectId,
                          isExpanded: true,
                          decoration: InputDecoration(labelText: l.subject),
                          items: [
                            DropdownMenuItem(
                              value: null,
                              child: Text(l.allSubjects),
                            ),
                            for (final subject in data.subjects)
                              DropdownMenuItem(
                                value: subject.id,
                                child: Text(_namedTitle(subject)),
                              ),
                          ],
                          onChanged: (value) {
                            _subjectId = value;
                            _reload();
                          },
                        ),
                        if (chapters.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final chapter in chapters)
                                Chip(label: Text(_namedTitle(chapter))),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 4),
                  child: Text(
                    l.uploadedBooksPdf,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: 8),
                if (data.books.isEmpty)
                  SizedBox(
                    height: 180,
                    child: StudyStateView(
                      icon: Icons.picture_as_pdf_outlined,
                      title: l.noPdfBooks,
                    ),
                  )
                else
                  for (final book in data.books) ...[
                    _PdfBookCard(
                      book: book,
                      title: _contentTitle(book),
                      onEdit: _saving
                          ? null
                          : () => setState(() => _editingBookId = book.id),
                      onArchive: _saving ? null : () => _archive(book),
                      onDeleteDocument: book.files.isEmpty || _saving
                          ? null
                          : () => _deleteDocument(book, book.files.first),
                      onTriggerOcr:
                          book.files.isEmpty ||
                              _saving ||
                              book.files.first.textAvailable
                          ? null
                          : () => _triggerOcr(book.files.first),
                    ),
                    const SizedBox(height: 9),
                  ],
              ],
            ),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 370,
            child: Card(
              child: _PdfBookEditorSheet(
                key: ValueKey(_editingBookId ?? 'new-book'),
                data: data,
                existing: editing,
                initialSubjectId: editing?.subjectId ?? _subjectId,
                saving: _saving,
                onCancel: () => setState(() => _editingBookId = null),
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
                  child: Card(
                    key: const Key('curriculumSubjectCard'),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.subjectCurriculum,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 4),
                          Text(l10n.curriculumSubjectHint),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              SizedBox(
                                width: 300,
                                child: DropdownButtonFormField<String?>(
                                  key: const Key('curriculumSubjectFilter'),
                                  initialValue: _subjectId,
                                  isExpanded: true,
                                  decoration: InputDecoration(
                                    labelText: l10n.subject,
                                    prefixIcon: const Icon(
                                      Icons.school_outlined,
                                    ),
                                  ),
                                  items: [
                                    DropdownMenuItem(
                                      value: null,
                                      child: Text(l10n.allSubjects),
                                    ),
                                    for (final subject in data.subjects)
                                      DropdownMenuItem(
                                        value: subject.id,
                                        child: Text(_namedTitle(subject)),
                                      ),
                                  ],
                                  onChanged: (value) {
                                    _subjectId = value;
                                    _reload();
                                  },
                                ),
                              ),
                              FilledButton.icon(
                                key: const Key('addPdfBookButton'),
                                onPressed: data.subjects.isEmpty || _saving
                                    ? null
                                    : () => _openEditor(data),
                                icon: const Icon(Icons.add_rounded),
                                label: Text(l10n.addPdfBook),
                              ),
                            ],
                          ),
                          if (chapters.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final chapter in chapters)
                                  Chip(
                                    avatar: const Icon(
                                      Icons.menu_book_outlined,
                                      size: 18,
                                    ),
                                    label: Text(_namedTitle(chapter)),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(24, 24, 24, 10),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    l10n.uploadedBooksPdf,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              if (data.books.isEmpty)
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
                    itemCount: data.books.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final book = data.books[index];
                      return _PdfBookCard(
                        book: book,
                        title: _contentTitle(book),
                        onEdit: _saving
                            ? null
                            : () => _openEditor(data, existing: book),
                        onArchive: _saving ? null : () => _archive(book),
                        onDeleteDocument: book.files.isEmpty || _saving
                            ? null
                            : () => _deleteDocument(book, book.files.first),
                        onTriggerOcr:
                            book.files.isEmpty ||
                                _saving ||
                                book.files.first.textAvailable
                            ? null
                            : () => _triggerOcr(book.files.first),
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
    required this.onEdit,
    required this.onArchive,
    required this.onDeleteDocument,
    required this.onTriggerOcr,
  });

  final AdminEducationalContent book;
  final String title;
  final VoidCallback? onEdit;
  final VoidCallback? onArchive;
  final VoidCallback? onDeleteDocument;
  final VoidCallback? onTriggerOcr;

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
    final document = book.files.firstOrNull;
    final published = book.status == 'published';
    return Card(
      key: Key('curriculum-pdf-${book.id}'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsetsDirectional.all(12),
        child: Row(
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
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 8,
                    runSpacing: 5,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Chip(
                        avatar: Icon(
                          published
                              ? Icons.verified_rounded
                              : Icons.pending_outlined,
                          size: 17,
                        ),
                        label: Text(published ? l10n.published : l10n.draft),
                        visualDensity: VisualDensity.compact,
                      ),
                      if (document != null && !document.textAvailable)
                        Chip(
                          key: Key('ocr-status-${document.fileId}'),
                          avatar: const Icon(
                            Icons.document_scanner_outlined,
                            size: 16,
                          ),
                          label: Text(_ocrLabel(l10n, document.ocrStatus)),
                          visualDensity: VisualDensity.compact,
                        ),
                      if (document != null)
                        Text(
                          '${document.originalFilename} · '
                          '${l10n.fileSizeMegabytes((document.sizeBytes / 1048576).toStringAsFixed(1))} · '
                          '${l10n.documentPages(document.pageCount)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        )
                      else
                        Text(
                          l10n.pdfRequired,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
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
                if (value == 'run-ocr') {
                  onTriggerOcr?.call();
                } else if (value == 'delete-file') {
                  onDeleteDocument?.call();
                } else {
                  onArchive?.call();
                }
              },
              itemBuilder: (context) => [
                if (document != null && !document.textAvailable)
                  PopupMenuItem(
                    value: 'run-ocr',
                    enabled: onTriggerOcr != null,
                    child: Text(l10n.ocrRunAction),
                  ),
                if (document != null)
                  PopupMenuItem(
                    value: 'delete-file',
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
      ),
    );
  }
}

final class _PdfBookEditorSheet extends StatefulWidget {
  const _PdfBookEditorSheet({
    super.key,
    required this.data,
    required this.existing,
    required this.initialSubjectId,
    this.onSave,
    this.onCancel,
    this.saving = false,
  });

  final _CurriculumFilesData data;
  final AdminEducationalContent? existing;
  final String? initialSubjectId;
  final Future<void> Function(_PdfBookDraft)? onSave;
  final VoidCallback? onCancel;
  final bool saving;

  @override
  State<_PdfBookEditorSheet> createState() => _PdfBookEditorSheetState();
}

final class _PdfBookEditorSheetState extends State<_PdfBookEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late String _locale;
  String? _subjectId;
  String? _chapterId;
  late bool _publish;
  XFile? _file;

  @override
  void initState() {
    super.initState();
    _locale = widget.existing?.translations.firstOrNull?.locale ?? 'ar';
    _title = TextEditingController(
      text: widget.existing == null ? '' : _contentTitle(widget.existing!),
    );
    _subjectId =
        widget.initialSubjectId ?? widget.data.subjects.firstOrNull?.id;
    _chapterId = widget.existing?.chapterId;
    _publish = widget.existing?.status == 'published';
  }

  @override
  void dispose() {
    _title.dispose();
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
    if (file != null && mounted) setState(() => _file = file);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (widget.existing?.files.isEmpty != false && _file == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).pdfRequired)),
      );
      return;
    }
    final draft = _PdfBookDraft(
      title: _title.text.trim(),
      locale: _locale,
      subjectId: _subjectId!,
      chapterId: _chapterId,
      publish: _publish,
      file: _file,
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
    final chapters = widget.data.chapters
        .where((chapter) => chapter.subjectId == _subjectId)
        .toList(growable: false);
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        16,
        0,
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
                widget.existing == null ? l10n.addPdfBook : l10n.editPdfBook,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 16),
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
                initialValue: _subjectId,
                decoration: InputDecoration(labelText: l10n.subject),
                items: [
                  for (final subject in widget.data.subjects)
                    DropdownMenuItem(
                      value: subject.id,
                      child: Text(_namedTitle(subject)),
                    ),
                ],
                onChanged: (value) => setState(() {
                  _subjectId = value;
                  _chapterId = null;
                }),
                validator: (value) => value == null ? l10n.requiredField : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                key: const Key('pdfBookChapter'),
                initialValue: _chapterId,
                decoration: InputDecoration(
                  labelText: '${l10n.chapter} (${l10n.optional})',
                ),
                items: [
                  DropdownMenuItem(value: null, child: Text(l10n.optional)),
                  for (final chapter in chapters)
                    DropdownMenuItem(
                      value: chapter.id,
                      child: Text(_namedTitle(chapter)),
                    ),
                ],
                onChanged: (value) => setState(() => _chapterId = value),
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
              const SizedBox(height: 10),
              SwitchListTile(
                key: const Key('publishPdfBookSwitch'),
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.publishImmediately),
                value: _publish,
                onChanged: (value) => setState(() => _publish = value),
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
                      child: Text(l10n.savePdfBook),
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

final class _CurriculumFilesData {
  const _CurriculumFilesData({
    required this.subjects,
    required this.chapters,
    required this.books,
  });

  final List<AdminNamedItem> subjects;
  final List<AdminNamedItem> chapters;
  final List<AdminEducationalContent> books;
}

final class _PdfBookDraft {
  const _PdfBookDraft({
    required this.title,
    required this.locale,
    required this.subjectId,
    required this.chapterId,
    required this.publish,
    required this.file,
  });

  final String title;
  final String locale;
  final String subjectId;
  final String? chapterId;
  final bool publish;
  final XFile? file;
}

String _namedTitle(AdminNamedItem item) {
  final translation = item.translations
      .where((translation) => translation.locale == 'ar')
      .firstOrNull;
  return (translation ?? item.translations.firstOrNull)?.name ?? item.id;
}

String _contentTitle(AdminEducationalContent item) {
  final translation = item.translations
      .where((translation) => translation.locale == 'ar')
      .firstOrNull;
  return (translation ?? item.translations.firstOrNull)?.title ?? item.id;
}

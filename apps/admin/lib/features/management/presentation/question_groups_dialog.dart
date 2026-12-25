import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_admin/core/academic_structure.dart';
import 'package:student_admin/features/management/presentation/admin_operations_controller.dart';
import 'package:student_admin/features/management/presentation/question_media_and_math.dart';
import 'package:student_admin/l10n/generated/app_localizations.dart';

/// Opens a Passage (`question_group`) Manager dialog where admins can create,
/// edit, and archive passages for reading comprehension / shared stems.
/// Returns `true` if any passage was created, updated, or deleted.
Future<bool> showQuestionGroupsManagerDialog({
  required BuildContext context,
  required List<AdminNamedItem> subjects,
  required List<AdminNamedItem> chapters,
  required List<AdminEducationalContent> lessons,
  String? initialSubjectId,
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (_) => _QuestionGroupsManagerDialog(
          subjects: subjects,
          chapters: chapters,
          lessons: lessons,
          initialSubjectId: initialSubjectId,
        ),
      ) ??
      false;
}

final class _QuestionGroupsManagerDialog extends ConsumerStatefulWidget {
  const _QuestionGroupsManagerDialog({
    required this.subjects,
    required this.chapters,
    required this.lessons,
    this.initialSubjectId,
  });

  final List<AdminNamedItem> subjects;
  final List<AdminNamedItem> chapters;
  final List<AdminEducationalContent> lessons;
  final String? initialSubjectId;

  @override
  ConsumerState<_QuestionGroupsManagerDialog> createState() =>
      _QuestionGroupsManagerDialogState();
}

final class _QuestionGroupsManagerDialogState
    extends ConsumerState<_QuestionGroupsManagerDialog> {
  late String? _subjectFilter = widget.initialSubjectId;
  late Future<List<AdminQuestionGroupDto>> _future;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<AdminQuestionGroupDto>> _load() async {
    final page = await ref
        .read(adminOperationsRepositoryProvider)
        .questionGroups(subjectId: _subjectFilter, limit: 100);
    return page.items;
  }

  void _refresh() => setState(() => _future = _load());

  Future<void> _edit(AdminQuestionGroupDto? existing) async {
    final input = await showDialog<QuestionGroupMutationInputDto>(
      context: context,
      builder: (_) => _PassageEditorDialog(
        existing: existing,
        subjects: widget.subjects,
        chapters: widget.chapters,
        lessons: widget.lessons,
        initialSubjectId: existing?.subjectId ?? _subjectFilter,
      ),
    );
    if (input == null || !mounted) return;
    try {
      final repo = ref.read(adminOperationsRepositoryProvider);
      if (existing == null) {
        await repo.createQuestionGroup(input);
      } else {
        await repo.updateQuestionGroup(existing.id, input);
      }
      _changed = true;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).passageSaved)),
        );
      }
      _refresh();
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).operationFailed)),
        );
      }
    }
  }

  Future<void> _delete(AdminQuestionGroupDto item) async {
    final l = AppLocalizations.of(context);
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            content: Text(l.confirmDeletePassage),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(l.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(l.confirm),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !mounted) return;
    try {
      await ref
          .read(adminOperationsRepositoryProvider)
          .deleteQuestionGroup(item.id);
      _changed = true;
      _refresh();
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.operationFailed)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    return AlertDialog(
      title: Row(
        children: [
          Expanded(child: Text(l.passages)),
          FilledButton.icon(
            onPressed: () => _edit(null),
            icon: const Icon(Icons.add),
            label: Text(l.addPassage),
          ),
        ],
      ),
      content: SizedBox(
        width: 680,
        height: MediaQuery.sizeOf(context).height * 0.65,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: _subjectFilter,
              decoration: InputDecoration(labelText: l.subject),
              items: [
                DropdownMenuItem(value: null, child: Text(l.allSubjects)),
                for (final subject in widget.subjects)
                  DropdownMenuItem(
                    value: subject.id,
                    child: Text(preferredNamedTitle(subject, languageCode)),
                  ),
              ],
              onChanged: (value) {
                _subjectFilter = value;
                _refresh();
              },
            ),
            const SizedBox(height: 12),
            Expanded(
              child: FutureBuilder<List<AdminQuestionGroupDto>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: l.loading,
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: OutlinedButton(
                        onPressed: _refresh,
                        child: Text(l.retry),
                      ),
                    );
                  }
                  final items = snapshot.data ?? const [];
                  if (items.isEmpty) {
                    return Center(child: Text(l.empty));
                  }
                  return ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final translation = preferredQuestionGroupTranslation(
                        item,
                        languageCode,
                      );
                      return Card(
                        child: ListTile(
                          title: Text(
                            preferredQuestionGroupTitle(item, languageCode),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (translation.passageText.trim().isNotEmpty)
                                Text(
                                  translation.passageText,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              Text(
                                '${item.status == 'published' ? l.published : item.status == 'archived' ? l.archived : l.draft}'
                                '${item.imageMediaId != null ? ' • 🖼' : ''}',
                              ),
                            ],
                          ),
                          trailing: Wrap(
                            children: [
                              IconButton(
                                tooltip: l.edit,
                                onPressed: () => _edit(item),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: l.delete,
                                onPressed: () => _delete(item),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, _changed),
          child: Text(l.cancel),
        ),
      ],
    );
  }
}

final class _PassageEditorDialog extends ConsumerStatefulWidget {
  const _PassageEditorDialog({
    required this.existing,
    required this.subjects,
    required this.chapters,
    required this.lessons,
    this.initialSubjectId,
  });

  final AdminQuestionGroupDto? existing;
  final List<AdminNamedItem> subjects;
  final List<AdminNamedItem> chapters;
  final List<AdminEducationalContent> lessons;
  final String? initialSubjectId;

  @override
  ConsumerState<_PassageEditorDialog> createState() =>
      _PassageEditorDialogState();
}

final class _PassageEditorDialogState
    extends ConsumerState<_PassageEditorDialog> {
  final _form = GlobalKey<FormState>();
  late String? _subjectId =
      widget.existing?.subjectId ?? widget.initialSubjectId;
  late String? _chapterId = widget.existing?.chapterId;
  late String? _lessonId = widget.existing?.lessonId;
  late String? _imageMediaId = widget.existing?.imageMediaId;
  late String _status = widget.existing?.status ?? 'published';

  late final _titleEn = TextEditingController(
    text: findQuestionGroupTranslation(widget.existing, 'en').title,
  );
  late final _bodyEn = TextEditingController(
    text: findQuestionGroupTranslation(widget.existing, 'en').passageText,
  );
  late final _titleAr = TextEditingController(
    text: findQuestionGroupTranslation(widget.existing, 'ar').title,
  );
  late final _bodyAr = TextEditingController(
    text: findQuestionGroupTranslation(widget.existing, 'ar').passageText,
  );
  late TextEditingController _activeBodyController = _bodyAr;

  @override
  void dispose() {
    _titleEn.dispose();
    _bodyEn.dispose();
    _titleAr.dispose();
    _bodyAr.dispose();
    super.dispose();
  }

  void _save() {
    final l = AppLocalizations.of(context);
    if (!_form.currentState!.validate()) return;
    if (_subjectId == null) {
      _warn(l.requiredField);
      return;
    }
    final titleEn = _titleEn.text.trim();
    final bodyEn = _bodyEn.text.trim();
    final titleAr = _titleAr.text.trim();
    final bodyAr = _bodyAr.text.trim();
    final hasEn = titleEn.isNotEmpty || bodyEn.isNotEmpty;
    final hasAr = titleAr.isNotEmpty || bodyAr.isNotEmpty;
    if ((hasEn && (titleEn.isEmpty || bodyEn.isEmpty)) ||
        (hasAr && (titleAr.isEmpty || bodyAr.isEmpty))) {
      _warn(l.completeLanguagePairRequired);
      return;
    }
    if (!hasEn && !hasAr) {
      _warn(l.atLeastOneLanguageRequired);
      return;
    }
    Navigator.pop(
      context,
      QuestionGroupMutationInputDto(
        subjectId: _subjectId!,
        chapterId: _chapterId,
        lessonId: _lessonId,
        imageMediaId: _imageMediaId,
        translations: [
          if (hasEn)
            QuestionGroupTranslationInputDto(
              locale: 'en',
              title: titleEn,
              passageText: bodyEn,
            ),
          if (hasAr)
            QuestionGroupTranslationInputDto(
              locale: 'ar',
              title: titleAr,
              passageText: bodyAr,
            ),
        ],
        status: _status,
      ),
    );
  }

  void _warn(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final chapters = widget.chapters
        .where((item) => item.subjectId == _subjectId)
        .toList(growable: false);
    final lessons = widget.lessons
        .where(
          (item) =>
              item.subjectId == _subjectId &&
              (_chapterId == null || item.chapterId == _chapterId),
        )
        .toList(growable: false);
    final validChapterId = chapters.any((c) => c.id == _chapterId)
        ? _chapterId
        : null;
    final validLessonId = lessons.any((e) => e.id == _lessonId)
        ? _lessonId
        : null;
    return AlertDialog(
      title: Text(widget.existing == null ? l.addPassage : l.editPassage),
      content: SizedBox(
        width: 620,
        height: MediaQuery.sizeOf(context).height * 0.68,
        child: Form(
          key: _form,
          child: ListView(
            children: [
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _subjectId,
                decoration: InputDecoration(labelText: l.subject),
                items: [
                  for (final item in widget.subjects)
                    DropdownMenuItem(
                      value: item.id,
                      child: Text(preferredNamedTitle(item, languageCode)),
                    ),
                ],
                validator: (value) => value == null ? l.requiredField : null,
                onChanged: (value) => setState(() {
                  _subjectId = value;
                  _chapterId = null;
                  _lessonId = null;
                }),
              ),
              DropdownButtonFormField<String?>(
                key: ValueKey('passage-chapter-$_subjectId'),
                isExpanded: true,
                initialValue: validChapterId,
                decoration: InputDecoration(labelText: l.chapter),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.optional)),
                  for (final item in chapters)
                    DropdownMenuItem(
                      value: item.id,
                      child: Text(preferredNamedTitle(item, languageCode)),
                    ),
                ],
                onChanged: (value) => setState(() {
                  _chapterId = value;
                  _lessonId = null;
                }),
              ),
              DropdownButtonFormField<String?>(
                key: ValueKey('passage-lesson-$_subjectId-$validChapterId'),
                isExpanded: true,
                initialValue: validLessonId,
                decoration: InputDecoration(labelText: l.lesson),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.optional)),
                  for (final item in lessons)
                    DropdownMenuItem(
                      value: item.id,
                      child: Text(preferredContentTitle(item, languageCode)),
                    ),
                ],
                onChanged: (value) => setState(() => _lessonId = value),
              ),
              TextFormField(
                controller: _titleAr,
                decoration: InputDecoration(labelText: l.passageTitleAr),
              ),
              TextFormField(
                controller: _bodyAr,
                onTap: () => _activeBodyController = _bodyAr,
                decoration: InputDecoration(labelText: l.passageBodyAr),
                maxLines: 5,
              ),
              TextFormField(
                controller: _titleEn,
                decoration: InputDecoration(labelText: l.passageTitleEn),
              ),
              TextFormField(
                controller: _bodyEn,
                onTap: () => _activeBodyController = _bodyEn,
                decoration: InputDecoration(labelText: l.passageBodyEn),
                maxLines: 5,
              ),
              MathAuthoringHelper(
                targetController: () => _activeBodyController,
                previewControllers: [_bodyAr, _bodyEn],
              ),
              AssessmentImagePickerField(
                label: l.passageImage,
                mediaId: _imageMediaId,
                onChanged: (id) => setState(() => _imageMediaId = id),
              ),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: InputDecoration(labelText: l.status),
                items: [
                  DropdownMenuItem(value: 'draft', child: Text(l.draft)),
                  DropdownMenuItem(
                    value: 'published',
                    child: Text(l.published),
                  ),
                  DropdownMenuItem(value: 'archived', child: Text(l.archived)),
                ],
                onChanged: (value) => setState(() => _status = value!),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l.save)),
      ],
    );
  }
}

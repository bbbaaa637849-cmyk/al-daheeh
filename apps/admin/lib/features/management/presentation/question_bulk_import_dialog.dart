import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_admin/core/academic_structure.dart';
import 'package:student_admin/core/template_download.dart';
import 'package:student_admin/features/management/presentation/admin_operations_controller.dart';
import 'package:student_admin/l10n/generated/app_localizations.dart';

const String kQuestionBankCsvTemplate =
    'question_type,difficulty,question_text,explanation,correct_answer,marks,'
    'option_a,option_b,option_c,option_d,unit,numeric_tolerance,'
    'partial_credit_keywords,cognitive_level,source_tag,exam_year,term,status\n'
    'multiple_choice,medium,"ما ناتج حل المعادلة \$2x + 4 = 10\$؟",'
    '"بطرح 4 من الطرفين نحصل على \$2x = 6\$ ومنها \$x = 3\$.",B,1,'
    '2,3,4,5,,,,comprehension,كتاب الوزارة,2026,term_1,published\n'
    'multi_select,hard,"أي من الأعداد التالية أعداد أولية؟",'
    '"العددان 2 و 5 أعداد أولية لأن لكل منهما عاملين فقط.",A|C,1.5,'
    '2,4,5,9,,,,application,نماذج استرشادية,2026,term_1,published\n'
    'true_false,easy,"مجموع قياسات زوايا المثلث الداخلة يساوي \$180\\degree\$.",'
    '"قاعدة هندسية أساسية في الهندسة الإقليدية.",true,0.5,'
    ',,,,,,,recall,كتاب الوزارة,2026,term_1,published\n'
    'numerical,medium,"احسب مساحة دائرة نصف قطرها \$7\$ سم (اعتبر \$\\pi = 3.14\$).",'
    '"المساحة = \$\\pi r^2 = 3.14 \\times 49 = 153.86\$.",153.86,2,'
    ',,,,سم²,0.1,,application,ثانوية عامة,2024,full_year,published\n'
    'short_answer,medium,"اذكر وظيفة البلاستيدات الخضراء في الخلية النباتية.",'
    '"تقوم البلاستيدات الخضراء بعملية البناء الضوئي لإنتاج الغذاء.",'
    '"البناء الضوئي",1.5,,,,,,,'
    '"البناء الضوئي|الضوئي|غذاء النبات",recall,المعاصر,2025,term_2,published\n'
    'essay,hard,"اشرح أسباب قيام ثورة 23 يوليو 1952 بإيجاز.",'
    '"تُقيّم الإجابة بناءً على ذكر الاحتلال وفساد الحكم وسوء الأحوال الاجتماعية.",'
    '"استمرار الاحتلال البريطاني، فساد النظام الملكي، عدم وجود حياة ديمقراطية سليمة، وتدهور الأحوال الاقتصادية والاجتماعية.",'
    '3,,,,,,,,higher_order,ثانوية عامة,2024,full_year,draft\n';

const String kQuestionBankJsonTemplate = '''{
  "questions": [
    {
      "question_type": "multiple_choice",
      "difficulty": "medium",
      "question_text": "ما ناتج حل المعادلة \$2x + 4 = 10\$؟",
      "explanation": "بطرح 4 من الطرفين نحصل على \$2x = 6\$ ومنها \$x = 3\$.",
      "options": [
        { "key": "A", "text": "2" },
        { "key": "B", "text": "3" },
        { "key": "C", "text": "4" },
        { "key": "D", "text": "5" }
      ],
      "correct_answer": "B",
      "marks": 1,
      "cognitive_level": "comprehension",
      "source_tag": "كتاب الوزارة",
      "exam_year": 2026,
      "term": "term_1",
      "status": "published"
    },
    {
      "question_type": "multi_select",
      "difficulty": "hard",
      "question_text": "أي من الأعداد التالية أعداد أولية؟",
      "explanation": "العددان 2 و 5 أعداد أولية.",
      "options": [
        { "key": "A", "text": "2" },
        { "key": "B", "text": "4" },
        { "key": "C", "text": "5" },
        { "key": "D", "text": "9" }
      ],
      "correct_answer": ["A", "C"],
      "marks": 1.5,
      "cognitive_level": "application",
      "source_tag": "نماذج استرشادية",
      "exam_year": 2026,
      "term": "term_1",
      "status": "published"
    },
    {
      "question_type": "numerical",
      "difficulty": "medium",
      "question_text": "احسب مساحة دائرة نصف قطرها 7 سم (اعتبر π = 3.14).",
      "explanation": "المساحة = 3.14 × 49 = 153.86 سم².",
      "correct_answer": 153.86,
      "unit": "سم²",
      "numeric_tolerance": 0.1,
      "marks": 2,
      "cognitive_level": "application",
      "source_tag": "ثانوية عامة",
      "exam_year": 2024,
      "term": "full_year",
      "status": "published"
    },
    {
      "question_type": "essay",
      "difficulty": "hard",
      "question_text": "اشرح أسباب قيام ثورة 23 يوليو 1952 بإيجاز.",
      "explanation": "معيار التصحيح: ذكر 3 أسباب رئيسية على الأقل.",
      "correct_answer": "استمرار الاحتلال البريطاني، فساد النظام الملكي، وتدهور الأحوال الاقتصادية والاجتماعية.",
      "marks": 3,
      "cognitive_level": "higher_order",
      "source_tag": "ثانوية عامة",
      "exam_year": 2024,
      "term": "full_year",
      "status": "draft"
    }
  ]
}
''';

/// Shows the upgraded Egyptian Bulk Import dialog with cascading context
/// selectors (Grade -> Subject -> Chapter -> Lesson -> Passage -> Term -> Status)
/// and downloadable CSV / JSON templates.
/// Returns the [QuestionImportResultDto] on success or `null` if cancelled.
Future<QuestionImportResultDto?> showQuestionBulkImportDialog({
  required BuildContext context,
  required List<AdminGradeLevelDto> gradeLevels,
  required List<AdminNamedItem> subjects,
  required List<AdminNamedItem> chapters,
  required List<AdminEducationalContent> lessons,
  required List<AdminQuestionGroupDto> passages,
  String? initialGradeLevelId,
  String? initialSubjectId,
  String? initialChapterId,
  String? initialLessonId,
  String? initialGroupId,
  String? initialTerm,
}) {
  return showDialog<QuestionImportResultDto>(
    context: context,
    builder: (_) => _QuestionBulkImportDialog(
      gradeLevels: gradeLevels,
      subjects: subjects,
      chapters: chapters,
      lessons: lessons,
      passages: passages,
      initialGradeLevelId: initialGradeLevelId,
      initialSubjectId: initialSubjectId,
      initialChapterId: initialChapterId,
      initialLessonId: initialLessonId,
      initialGroupId: initialGroupId,
      initialTerm: initialTerm,
    ),
  );
}

final class _QuestionBulkImportDialog extends ConsumerStatefulWidget {
  const _QuestionBulkImportDialog({
    required this.gradeLevels,
    required this.subjects,
    required this.chapters,
    required this.lessons,
    required this.passages,
    this.initialGradeLevelId,
    this.initialSubjectId,
    this.initialChapterId,
    this.initialLessonId,
    this.initialGroupId,
    this.initialTerm,
  });

  final List<AdminGradeLevelDto> gradeLevels;
  final List<AdminNamedItem> subjects;
  final List<AdminNamedItem> chapters;
  final List<AdminEducationalContent> lessons;
  final List<AdminQuestionGroupDto> passages;
  final String? initialGradeLevelId;
  final String? initialSubjectId;
  final String? initialChapterId;
  final String? initialLessonId;
  final String? initialGroupId;
  final String? initialTerm;

  @override
  ConsumerState<_QuestionBulkImportDialog> createState() =>
      _QuestionBulkImportDialogState();
}

final class _QuestionBulkImportDialogState
    extends ConsumerState<_QuestionBulkImportDialog> {
  late String? _gradeLevelId = widget.initialGradeLevelId;
  late String? _subjectId = widget.initialSubjectId;
  late String? _chapterId = widget.initialChapterId;
  late String? _lessonId = widget.initialLessonId;
  late String? _groupId = widget.initialGroupId;
  late String? _term = widget.initialTerm;
  String? _status;
  String? _locale;
  String? _fileName;
  String? _fileFormat;
  String? _fileContent;
  bool _submitting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _locale ??= Localizations.localeOf(context).languageCode == 'ar'
        ? 'ar'
        : 'en';
  }

  Future<void> _downloadTemplate({required bool csv}) async {
    final l = AppLocalizations.of(context);
    final fileName = csv
        ? 'egyptian_question_bank_template.csv'
        : 'egyptian_question_bank_template.json';
    final content = csv
        ? kQuestionBankCsvTemplate
        : kQuestionBankJsonTemplate;
    final mimeType = csv ? 'text/csv' : 'application/json';
    final saved = await saveTextTemplate(
      fileName: fileName,
      content: content,
      mimeType: mimeType,
    );
    if (!mounted) return;
    if (saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.templateDownloaded(fileName))),
      );
    } else {
      await Clipboard.setData(ClipboardData(text: content));
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.templateCopied)));
    }
  }

  Future<void> _pickFile() async {
    final l = AppLocalizations.of(context);
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'CSV / JSON',
            extensions: ['csv', 'json'],
            mimeTypes: ['text/csv', 'application/json'],
          ),
        ],
      );
      if (file == null || !mounted) return;
      final extension = file.name.contains('.')
          ? file.name.split('.').last.toLowerCase()
          : '';
      if (extension != 'csv' && extension != 'json') {
        _snack(l.importQuestionsInvalid);
        return;
      }
      final rawBytes = await file.readAsBytes();
      final decoded = utf8.decode(rawBytes, allowMalformed: false);
      if (!mounted) return;
      setState(() {
        _fileName = file.name;
        _fileFormat = extension;
        _fileContent = decoded;
      });
    } on FormatException {
      if (mounted) _snack(l.importQuestionsInvalid);
    } on Object {
      if (mounted) _snack(l.operationFailed);
    }
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    if (_fileFormat == null || _fileContent == null) {
      _snack(l.noImportFileSelected);
      return;
    }
    setState(() => _submitting = true);
    try {
      final result = await ref
          .read(adminOperationsRepositoryProvider)
          .importQuestions(
            format: _fileFormat!,
            locale: _locale ?? 'ar',
            content: _fileContent!,
            defaultSubjectId: _subjectId,
            defaultChapterId: _chapterId,
            defaultLessonId: _lessonId,
            defaultGroupId: _groupId,
            defaultTerm: _term,
            defaultStatus: _status,
          );
      if (mounted) Navigator.pop(context, result);
    } on FormatException {
      if (mounted) _snack(l.importQuestionsInvalid);
    } on Object {
      if (mounted) _snack(l.operationFailed);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _snack(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final filteredSubjects = _gradeLevelId == null
        ? widget.subjects
        : widget.subjects
              .where(
                (subject) => subject.academicMappings.any(
                  (mapping) => mapping.gradeLevelId == _gradeLevelId,
                ),
              )
              .toList(growable: false);
    final validSubjectId = filteredSubjects.any((s) => s.id == _subjectId)
        ? _subjectId
        : null;
    final chapters = widget.chapters
        .where((c) => c.subjectId == validSubjectId)
        .toList(growable: false);
    final validChapterId = chapters.any((c) => c.id == _chapterId)
        ? _chapterId
        : null;
    final lessons = widget.lessons
        .where(
          (lesson) =>
              lesson.subjectId == validSubjectId &&
              (validChapterId == null || lesson.chapterId == validChapterId),
        )
        .toList(growable: false);
    final validLessonId = lessons.any((lesson) => lesson.id == _lessonId)
        ? _lessonId
        : null;
    final passages = widget.passages
        .where(
          (passage) =>
              validSubjectId == null || passage.subjectId == validSubjectId,
        )
        .toList(growable: false);
    final validGroupId = passages.any((p) => p.id == _groupId)
        ? _groupId
        : null;

    return AlertDialog(
      title: Text(l.importQuestions),
      content: SizedBox(
        width: 580,
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: ListView(
          children: [
            Text(l.importQuestionsHint),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  key: const Key('downloadCsvTemplateButton'),
                  onPressed: () => _downloadTemplate(csv: true),
                  icon: const Icon(Icons.download_outlined, size: 18),
                  label: Text(l.downloadCsvTemplate),
                ),
                OutlinedButton.icon(
                  key: const Key('downloadJsonTemplateButton'),
                  onPressed: () => _downloadTemplate(csv: false),
                  icon: const Icon(Icons.code_outlined, size: 18),
                  label: Text(l.downloadJsonTemplate),
                ),
              ],
            ),
            const Divider(height: 24),
            Text(
              l.importContextTitle,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            if (widget.gradeLevels.isNotEmpty)
              DropdownButtonFormField<String?>(
                isExpanded: true,
                initialValue: _gradeLevelId,
                decoration: InputDecoration(labelText: l.gradeLevel),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.allGrades)),
                  for (final grade in widget.gradeLevels)
                    DropdownMenuItem(
                      value: grade.id,
                      child: Text(gradeLevelLabel(grade, languageCode)),
                    ),
                ],
                onChanged: (value) => setState(() {
                  _gradeLevelId = value;
                  if (value != null &&
                      !widget.subjects.any(
                        (s) =>
                            s.id == _subjectId &&
                            s.academicMappings.any(
                              (m) => m.gradeLevelId == value,
                            ),
                      )) {
                    _subjectId = null;
                    _chapterId = null;
                    _lessonId = null;
                    _groupId = null;
                  }
                }),
              ),
            DropdownButtonFormField<String?>(
              key: ValueKey('import-subject-$_gradeLevelId'),
              isExpanded: true,
              initialValue: validSubjectId,
              decoration: InputDecoration(labelText: l.subject),
              items: [
                DropdownMenuItem(value: null, child: Text(l.optional)),
                for (final subject in filteredSubjects)
                  DropdownMenuItem(
                    value: subject.id,
                    child: Text(preferredNamedTitle(subject, languageCode)),
                  ),
              ],
              onChanged: (value) => setState(() {
                _subjectId = value;
                _chapterId = null;
                _lessonId = null;
                _groupId = null;
              }),
            ),
            DropdownButtonFormField<String?>(
              key: ValueKey('import-chapter-$validSubjectId'),
              isExpanded: true,
              initialValue: validChapterId,
              decoration: InputDecoration(labelText: l.chapter),
              items: [
                DropdownMenuItem(value: null, child: Text(l.optional)),
                for (final chapter in chapters)
                  DropdownMenuItem(
                    value: chapter.id,
                    child: Text(preferredNamedTitle(chapter, languageCode)),
                  ),
              ],
              onChanged: (value) => setState(() {
                _chapterId = value;
                _lessonId = null;
              }),
            ),
            DropdownButtonFormField<String?>(
              key: ValueKey('import-lesson-$validSubjectId-$validChapterId'),
              isExpanded: true,
              initialValue: validLessonId,
              decoration: InputDecoration(labelText: l.lesson),
              items: [
                DropdownMenuItem(value: null, child: Text(l.optional)),
                for (final lesson in lessons)
                  DropdownMenuItem(
                    value: lesson.id,
                    child: Text(preferredContentTitle(lesson, languageCode)),
                  ),
              ],
              onChanged: (value) => setState(() => _lessonId = value),
            ),
            if (passages.isNotEmpty)
              DropdownButtonFormField<String?>(
                key: ValueKey('import-group-$validSubjectId'),
                isExpanded: true,
                initialValue: validGroupId,
                decoration: InputDecoration(labelText: l.passage),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.noPassage)),
                  for (final passage in passages)
                    DropdownMenuItem(
                      value: passage.id,
                      child: Text(
                        preferredQuestionGroupTitle(passage, languageCode),
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _groupId = value),
              ),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: _term,
                    decoration: InputDecoration(labelText: l.term),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.optional)),
                      for (final term in kEgyptianTerms)
                        DropdownMenuItem(
                          value: term,
                          child: Text(termLabel(l, term)),
                        ),
                    ],
                    onChanged: (value) => setState(() => _term = value),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: _status,
                    decoration: InputDecoration(
                      labelText: l.importDefaultStatus,
                    ),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.optional)),
                      DropdownMenuItem(value: 'draft', child: Text(l.draft)),
                      DropdownMenuItem(
                        value: 'published',
                        child: Text(l.published),
                      ),
                    ],
                    onChanged: (value) => setState(() => _status = value),
                  ),
                ),
              ],
            ),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _locale ?? 'ar',
              decoration: InputDecoration(labelText: l.fileLocale),
              items: [
                DropdownMenuItem(value: 'ar', child: Text(l.arabicLanguage)),
                DropdownMenuItem(value: 'en', child: Text(l.englishLanguage)),
              ],
              onChanged: (value) =>
                  setState(() => _locale = value ?? _locale),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              key: const Key('pickImportQuestionsFileButton'),
              onPressed: _submitting ? null : _pickFile,
              icon: const Icon(Icons.attach_file_outlined),
              label: Text(l.chooseImportFile),
            ),
            const SizedBox(height: 6),
            Text(
              _fileName == null
                  ? l.noImportFileSelected
                  : l.importReadyFile(_fileName!),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton.icon(
          onPressed: _submitting || _fileContent == null ? null : _submit,
          icon: _submitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.upload_file_outlined),
          label: Text(l.importQuestions),
        ),
      ],
    );
  }
}

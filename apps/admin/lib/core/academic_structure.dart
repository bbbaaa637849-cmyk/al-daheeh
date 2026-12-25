import 'package:api_client/api_client.dart';
import 'package:student_admin/l10n/generated/app_localizations.dart';

const kEgyptianStages = <String>['primary', 'preparatory', 'secondary'];

const kEgyptianTracks = <String>['general', 'languages', 'azhar', 'technical'];

const kEgyptianStreams = <String>[
  'none',
  'scientific',
  'literary',
  'sci_science',
  'sci_math',
];

const kEgyptianTerms = <String>['term_1', 'term_2', 'full_year'];

const kEgyptianResourceTypes = <String>[
  'ministry_book',
  'external_book',
  'teacher_notes',
  'revision_summary',
  'question_bank_pdf',
  'past_exam',
  'answer_key',
];

const kContentKinds = <String>['lesson', 'book', 'summary'];

const kFilePurposes = <String>['primary_pdf', 'attachment'];

const kCognitiveLevels = <String>[
  'recall',
  'comprehension',
  'application',
  'higher_order',
];

const kQuestionTypes = <String>[
  'multiple_choice',
  'multi_select',
  'true_false',
  'numerical',
  'short_answer',
  'essay',
];

const kAssessmentKinds = <String>[
  'lesson_quiz',
  'unit_exam',
  'monthly_exam',
  'midterm_exam',
  'final_exam',
  'comprehensive_mock',
];

const kQuizReviewPolicies = <String>[
  'immediate',
  'after_close',
  'score_only',
];

const _arabicOptionLetters = <String, String>{
  'A': 'أ',
  'B': 'ب',
  'C': 'ج',
  'D': 'د',
  'E': 'هـ',
  'F': 'و',
  'G': 'ز',
  'H': 'ح',
  'I': 'ط',
  'J': 'ي',
};

final _academicYearPattern = RegExp(r'^(\d{4})[-/](\d{4})$');

/// Wraps LTR numeric ranges or inline math expressions with Unicode
/// Left-to-Right Isolate (LRI U+2066 .. PDI U+2069) so RTL Arabic layouts do
/// not reverse ranges such as `2026-2027` or `1-2`.
String isolateLtr(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return value;
  return '\u2066$trimmed\u2069';
}

String? normalizeAcademicYear(String? raw) {
  if (raw == null) return null;
  final trimmed = raw.trim().replaceAll('/', '-');
  return trimmed.isEmpty ? null : trimmed;
}

bool isValidAcademicYear(String? raw) {
  final normalized = normalizeAcademicYear(raw);
  if (normalized == null) return true;
  final match = _academicYearPattern.firstMatch(normalized);
  if (match == null) return false;
  final start = int.tryParse(match.group(1)!);
  final end = int.tryParse(match.group(2)!);
  if (start == null || end == null) return false;
  return start >= 2000 && start <= 2100 && end == start + 1;
}

String stageLabel(AppLocalizations l, String stage) => switch (stage) {
  'primary' => l.stagePrimary,
  'preparatory' => l.stagePreparatory,
  'secondary' => l.stageSecondary,
  _ => stage,
};

String trackLabel(AppLocalizations l, String track) => switch (track) {
  'general' => l.trackGeneral,
  'languages' => l.trackLanguages,
  'azhar' => l.trackAzhar,
  'technical' => l.trackTechnical,
  _ => track,
};

String streamLabel(AppLocalizations l, String stream) => switch (stream) {
  'none' => l.streamNone,
  'scientific' => l.streamScientific,
  'literary' => l.streamLiterary,
  'sci_science' => l.streamSciScience,
  'sci_math' => l.streamSciMath,
  _ => stream,
};

String termLabel(AppLocalizations l, String term) => switch (term) {
  'term_1' => l.termFirst,
  'term_2' => l.termSecond,
  'full_year' => l.termFullYear,
  _ => term,
};

String resourceTypeLabel(AppLocalizations l, String resourceType) =>
    switch (resourceType) {
      'ministry_book' => l.resourceMinistryBook,
      'external_book' => l.resourceExternalBook,
      'teacher_notes' => l.resourceTeacherNotes,
      'revision_summary' => l.resourceRevisionSummary,
      'question_bank_pdf' => l.resourceQuestionBankPdf,
      'past_exam' => l.resourcePastExam,
      'answer_key' => l.resourceAnswerKey,
      _ => resourceType,
    };

String contentKindLabel(AppLocalizations l, String kind) => switch (kind) {
  'book' => l.book,
  'summary' => l.summary,
  _ => l.lesson,
};

String filePurposeLabel(AppLocalizations l, String purpose) => switch (purpose) {
  'attachment' => l.purposeAttachment,
  'primary_pdf' || 'primary' => l.purposePrimaryPdf,
  _ => purpose,
};

String cognitiveLevelLabel(AppLocalizations l, String level) => switch (level) {
  'recall' => l.cognitiveRecall,
  'comprehension' || 'understanding' => l.cognitiveUnderstanding,
  'application' => l.cognitiveApplication,
  'higher_order' => l.cognitiveHigherOrder,
  _ => level,
};

String questionTypeLabel(AppLocalizations l, String type) => switch (type) {
  'multiple_choice' => l.multipleChoice,
  'multi_select' => l.multiSelect,
  'true_false' => l.trueFalse,
  'numerical' => l.numerical,
  'short_answer' => l.shortAnswer,
  'essay' => l.essay,
  _ => type,
};

String assessmentKindLabel(AppLocalizations l, String kind) => switch (kind) {
  'lesson_quiz' => l.assessmentLessonQuiz,
  'unit_exam' => l.assessmentUnitExam,
  'monthly_exam' => l.assessmentMonthlyExam,
  'midterm_exam' => l.assessmentMidtermExam,
  'final_exam' => l.assessmentFinalExam,
  'comprehensive_mock' => l.assessmentComprehensiveMock,
  _ => kind,
};

String quizReviewPolicyLabel(AppLocalizations l, String policy) =>
    switch (policy) {
      'immediate' => l.reviewPolicyImmediate,
      'after_close' => l.reviewPolicyAfterClose,
      'score_only' => l.reviewPolicyScoreOnly,
      _ => policy,
    };

String formatQuizAcademicSummary(
  AppLocalizations l,
  AdminQuizDto quiz,
  List<AdminGradeLevelDto> grades,
  String languageCode,
) {
  AdminGradeLevelDto? grade;
  if (quiz.gradeLevelId != null) {
    for (final item in grades) {
      if (item.id == quiz.gradeLevelId) {
        grade = item;
        break;
      }
    }
  }
  final parts = <String>[
    assessmentKindLabel(l, quiz.assessmentKind),
    if (grade != null) gradeLevelLabel(grade, languageCode),
    if (quiz.educationTrack != null) trackLabel(l, quiz.educationTrack!),
    if (quiz.stream != null && quiz.stream != 'none')
      streamLabel(l, quiz.stream!),
    if (quiz.term != null) termLabel(l, quiz.term!),
    if (quiz.academicYear != null && quiz.academicYear!.trim().isNotEmpty)
      isolateLtr(quiz.academicYear!),
    if (quiz.maxAttempts != null) l.attemptsLimitDisplay(quiz.maxAttempts!),
    if (quiz.reviewPolicy != 'immediate')
      quizReviewPolicyLabel(l, quiz.reviewPolicy),
  ];
  return parts.join(' • ');
}

String formatNotificationSegmentSummary(
  AppLocalizations l,
  NotificationCampaignDto item,
  List<AdminGradeLevelDto> grades,
  String languageCode,
) {
  AdminGradeLevelDto? grade;
  if (item.targetGradeLevelId != null) {
    for (final g in grades) {
      if (g.id == item.targetGradeLevelId) {
        grade = g;
        break;
      }
    }
  }
  final parts = <String>[
    if (item.targetEducationTrack != null)
      trackLabel(l, item.targetEducationTrack!),
    if (grade != null)
      gradeLevelLabel(grade, languageCode)
    else if (item.targetStage != null)
      stageLabel(l, item.targetStage!),
    if (item.targetStream != null && item.targetStream != 'none')
      streamLabel(l, item.targetStream!),
    if (item.targetAcademicYear != null &&
        item.targetAcademicYear!.trim().isNotEmpty)
      isolateLtr(item.targetAcademicYear!),
  ];
  return parts.isEmpty ? l.notificationsSegmentAudience : parts.join(' • ');
}

String formatOptionLetter(String canonicalKey, String languageCode) {
  final normalized = canonicalKey.trim().toUpperCase();
  if (languageCode == 'ar') {
    return _arabicOptionLetters[normalized] ?? normalized;
  }
  return normalized;
}

String formatMarks(double marks) {
  final rounded = marks.roundToDouble();
  if ((marks - rounded).abs() < 0.0001) {
    return rounded.toInt().toString();
  }
  final fixed = marks.toStringAsFixed(2);
  return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
}

String formatCorrectAnswer(
  AppLocalizations l,
  String questionType,
  Object answer,
  String languageCode,
) {
  if (questionType == 'multiple_choice') {
    return formatOptionLetter(answer.toString(), languageCode);
  }
  if (questionType == 'multi_select' && answer is List) {
    final sep = languageCode == 'ar' ? '، ' : ', ';
    return answer
        .map((item) => formatOptionLetter(item.toString(), languageCode))
        .join(sep);
  }
  if (questionType == 'true_false') {
    return answer == true ? l.trueAnswer : l.falseAnswer;
  }
  return answer.toString();
}

String formatQuestionMetadataSummary(
  AppLocalizations l,
  AdminQuestionDto item,
) {
  final parts = <String>[
    questionTypeLabel(l, item.questionType),
    if (item.cognitiveLevel != null)
      cognitiveLevelLabel(l, item.cognitiveLevel!),
    if (item.term != null) termLabel(l, item.term!),
    if (item.examYear != null) isolateLtr('${item.examYear}'),
    if (item.sourceTag != null && item.sourceTag!.trim().isNotEmpty)
      item.sourceTag!.trim(),
  ];
  return parts.join(' • ');
}

QuestionGroupTranslationDto findQuestionGroupTranslation(
  AdminQuestionGroupDto? item,
  String locale,
) {
  if (item != null) {
    for (final translation in item.translations) {
      if (translation.locale == locale) return translation;
    }
  }
  return QuestionGroupTranslationDto(
    locale: locale,
    title: '',
    passageText: '',
  );
}

QuestionGroupTranslationDto preferredQuestionGroupTranslation(
  AdminQuestionGroupDto item,
  String languageCode,
) {
  for (final translation in item.translations) {
    if (translation.locale == languageCode &&
        (translation.title.trim().isNotEmpty ||
            translation.passageText.trim().isNotEmpty)) {
      return translation;
    }
  }
  for (final translation in item.translations) {
    if (translation.title.trim().isNotEmpty ||
        translation.passageText.trim().isNotEmpty) {
      return translation;
    }
  }
  if (item.translations.isNotEmpty) return item.translations.first;
  return QuestionGroupTranslationDto(
    locale: languageCode,
    title: item.id,
    passageText: '',
  );
}

String preferredQuestionGroupTitle(
  AdminQuestionGroupDto item,
  String languageCode,
) {
  final translation = preferredQuestionGroupTranslation(item, languageCode);
  if (translation.title.trim().isNotEmpty) return translation.title;
  final body = translation.passageText.trim();
  if (body.length <= 60) return body;
  return '${body.substring(0, 60)}…';
}

bool containsMathMarkup(String text) =>
    text.contains(r'$') ||
    text.contains(r'\frac') ||
    text.contains(r'\sqrt') ||
    text.contains(r'\times') ||
    text.contains(r'\div') ||
    text.contains(r'\pm') ||
    text.contains(r'\pi') ||
    text.contains(r'\theta') ||
    text.contains(r'\leq') ||
    text.contains(r'\geq') ||
    text.contains(r'\neq') ||
    text.contains(r'\sum') ||
    text.contains(r'\int') ||
    text.contains('^') ||
    text.contains('_');

String renderReadableMathPreview(String raw) {
  var text = raw;
  text = text.replaceAll(r'$$', '');
  text = text.replaceAll(r'$', '');
  final frac = RegExp(r'\\frac\{([^{}]+)\}\{([^{}]+)\}');
  for (var i = 0; i < 4 && frac.hasMatch(text); i++) {
    text = text.replaceAllMapped(frac, (m) => '(${m[1]})/(${m[2]})');
  }
  final sqrt = RegExp(r'\\sqrt\{([^{}]+)\}');
  for (var i = 0; i < 4 && sqrt.hasMatch(text); i++) {
    text = text.replaceAllMapped(sqrt, (m) => '√(${m[1]})');
  }
  const replacements = <String, String>{
    r'\times': '×',
    r'\cdot': '·',
    r'\div': '÷',
    r'\pm': '±',
    r'\mp': '∓',
    r'\leq': '≤',
    r'\le': '≤',
    r'\geq': '≥',
    r'\ge': '≥',
    r'\neq': '≠',
    r'\ne': '≠',
    r'\approx': '≈',
    r'\equiv': '≡',
    r'\infty': '∞',
    r'\sum': '∑',
    r'\prod': '∏',
    r'\int': '∫',
    r'\rightarrow': '→',
    r'\to': '→',
    r'\leftarrow': '←',
    r'\Rightarrow': '⇒',
    r'\Leftrightarrow': '⇔',
    r'\degree': '°',
    r'^\circ': '°',
    r'\alpha': 'α',
    r'\beta': 'β',
    r'\gamma': 'γ',
    r'\delta': 'δ',
    r'\Delta': 'Δ',
    r'\theta': 'θ',
    r'\lambda': 'λ',
    r'\mu': 'μ',
    r'\pi': 'π',
    r'\sigma': 'σ',
    r'\Sigma': 'Σ',
    r'\phi': 'φ',
    r'\omega': 'ω',
    r'\Omega': 'Ω',
  };
  for (final entry in replacements.entries) {
    text = text.replaceAll(entry.key, entry.value);
  }
  const supMap = <String, String>{
    '0': '⁰',
    '1': '¹',
    '2': '²',
    '3': '³',
    '4': '⁴',
    '5': '⁵',
    '6': '⁶',
    '7': '⁷',
    '8': '⁸',
    '9': '⁹',
    '+': '⁺',
    '-': '⁻',
    'n': 'ⁿ',
  };
  const subMap = <String, String>{
    '0': '₀',
    '1': '₁',
    '2': '₂',
    '3': '₃',
    '4': '₄',
    '5': '₅',
    '6': '₆',
    '7': '₇',
    '8': '₈',
    '9': '₉',
    '+': '₊',
    '-': '₋',
  };
  String mapChars(String input, Map<String, String> table) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      if (!table.containsKey(ch)) return input;
      buffer.write(table[ch]);
    }
    return buffer.toString();
  }

  text = text.replaceAllMapped(RegExp(r'\^\{([^{}]+)\}'), (m) {
    final content = m[1]!;
    final mapped = mapChars(content, supMap);
    return mapped == content ? '^($content)' : mapped;
  });
  text = text.replaceAllMapped(RegExp(r'\^([0-9n])'), (m) {
    return supMap[m[1]!] ?? m[0]!;
  });
  text = text.replaceAllMapped(RegExp(r'_\{([^{}]+)\}'), (m) {
    final content = m[1]!;
    final mapped = mapChars(content, subMap);
    return mapped == content ? '_($content)' : mapped;
  });
  text = text.replaceAllMapped(RegExp(r'_([0-9])'), (m) {
    return subMap[m[1]!] ?? m[0]!;
  });
  return text;
}

final _dollarMathSpanPattern = RegExp(r'\$\$(.+?)\$\$|\$([^$\n]+?)\$', dotAll: true);

/// Safely formats a text string containing inline/display LaTeX (`$...$` or
/// `$$...$$`) or LaTeX math tokens into readable Unicode math with LTR Bidi
/// isolation for math spans. Falls back cleanly to [raw] for plain or malformed
/// text.
String formatMathDisplayText(String raw) {
  if (raw.isEmpty || !containsMathMarkup(raw)) return raw;
  try {
    if (_dollarMathSpanPattern.hasMatch(raw)) {
      return raw.replaceAllMapped(_dollarMathSpanPattern, (match) {
        final inner = (match.group(1) ?? match.group(2) ?? '').trim();
        if (inner.isEmpty) return match.group(0)!;
        final rendered = renderReadableMathPreview(inner).trim();
        return rendered.isEmpty ? match.group(0)! : isolateLtr(rendered);
      });
    }
    final rendered = renderReadableMathPreview(raw);
    return rendered.trim().isEmpty ? raw : rendered;
  } on Object {
    return raw;
  }
}

String? formatPageRange(
  AppLocalizations l,
  int? startPage,
  int? endPage,
) {
  if (startPage == null && endPage == null) return null;
  final start = startPage ?? 1;
  final end = endPage ?? start;
  final rawRange = '$start-$end';
  return l.pageRangeDisplay(start, end).replaceFirst(
    rawRange,
    isolateLtr(rawRange),
  );
}

String formatResourceMetadataSummary(
  AppLocalizations l,
  AdminEducationalContent item,
) {
  final parts = <String>[
    if (item.resourceType != null) resourceTypeLabel(l, item.resourceType!),
    if (item.term != null) termLabel(l, item.term!),
    if (item.academicYear != null && item.academicYear!.trim().isNotEmpty)
      isolateLtr(item.academicYear!),
    if (item.authorOrSource != null && item.authorOrSource!.trim().isNotEmpty)
      item.authorOrSource!,
  ];
  return parts.join(' • ');
}

String gradeLevelLabel(AdminGradeLevelDto grade, String languageCode) {
  if (languageCode == 'ar') {
    return grade.nameAr.trim().isNotEmpty ? grade.nameAr : grade.nameEn;
  }
  return grade.nameEn.trim().isNotEmpty ? grade.nameEn : grade.nameAr;
}

String mappingGradeLabel(
  SubjectAcademicMappingDto mapping,
  String languageCode,
) {
  if (languageCode == 'ar') {
    return mapping.gradeNameAr.trim().isNotEmpty
        ? mapping.gradeNameAr
        : mapping.gradeNameEn;
  }
  return mapping.gradeNameEn.trim().isNotEmpty
      ? mapping.gradeNameEn
      : mapping.gradeNameAr;
}

String formatAcademicMappingSummary(
  AppLocalizations l,
  SubjectAcademicMappingDto mapping,
  String languageCode,
) {
  final parts = <String>[
    mappingGradeLabel(mapping, languageCode),
    trackLabel(l, mapping.educationTrack),
    if (mapping.stream != 'none') streamLabel(l, mapping.stream),
    termLabel(l, mapping.term),
    if (mapping.academicYear != null && mapping.academicYear!.trim().isNotEmpty)
      isolateLtr(mapping.academicYear!),
  ];
  return parts.join(' • ');
}

String formatStudentAcademicSummary(
  AppLocalizations l,
  AuthenticatedUser user,
  List<AdminGradeLevelDto> grades,
  String languageCode,
) {
  AdminGradeLevelDto? grade;
  if (user.gradeLevelId != null) {
    for (final item in grades) {
      if (item.id == user.gradeLevelId) {
        grade = item;
        break;
      }
    }
  }
  final parts = <String>[
    if (grade != null)
      gradeLevelLabel(grade, languageCode)
    else if (user.stage != null)
      stageLabel(l, user.stage!),
    if (user.educationTrack != null) trackLabel(l, user.educationTrack!),
    if (user.stream != null && user.stream != 'none')
      streamLabel(l, user.stream!),
    if (user.academicYear != null && user.academicYear!.trim().isNotEmpty)
      isolateLtr(user.academicYear!),
  ];
  return parts.isEmpty ? l.academicProfileUnset : parts.join(' • ');
}

AdminNamedTranslation? findNamedTranslation(
  AdminNamedItem? item,
  String locale,
) {
  if (item == null) return null;
  for (final translation in item.translations) {
    if (translation.locale == locale) return translation;
  }
  return null;
}

AdminNamedTranslation preferredNamedTranslation(
  AdminNamedItem item,
  String languageCode,
) {
  final preferred = findNamedTranslation(item, languageCode);
  if (preferred != null && preferred.name.trim().isNotEmpty) {
    return preferred;
  }
  for (final translation in item.translations) {
    if (translation.name.trim().isNotEmpty) return translation;
  }
  if (item.translations.isNotEmpty) return item.translations.first;
  return AdminNamedTranslation(
    locale: languageCode,
    name: item.id,
    description: null,
  );
}

String preferredNamedTitle(AdminNamedItem item, String languageCode) =>
    preferredNamedTranslation(item, languageCode).name;

AdminContentTranslation? findContentTranslation(
  AdminEducationalContent? item,
  String locale,
) {
  if (item == null) return null;
  for (final translation in item.translations) {
    if (translation.locale == locale) return translation;
  }
  return null;
}

AdminContentTranslation preferredContentTranslation(
  AdminEducationalContent item,
  String languageCode,
) {
  final preferred = findContentTranslation(item, languageCode);
  if (preferred != null && preferred.title.trim().isNotEmpty) {
    return preferred;
  }
  for (final translation in item.translations) {
    if (translation.title.trim().isNotEmpty) return translation;
  }
  if (item.translations.isNotEmpty) return item.translations.first;
  return AdminContentTranslation(
    locale: languageCode,
    title: item.id,
    description: null,
    body: null,
  );
}

String preferredContentTitle(
  AdminEducationalContent item,
  String languageCode,
) => preferredContentTranslation(item, languageCode).title;

QuestionTranslationDto findQuestionTranslation(
  AdminQuestionDto? item,
  String locale,
) {
  if (item != null) {
    for (final translation in item.translations) {
      if (translation.locale == locale) return translation;
    }
  }
  return QuestionTranslationDto(
    locale: locale,
    questionText: '',
    explanation: '',
  );
}

QuestionTranslationDto preferredQuestionTranslation(
  AdminQuestionDto item,
  String languageCode,
) {
  for (final translation in item.translations) {
    if (translation.locale == languageCode &&
        translation.questionText.trim().isNotEmpty) {
      return translation;
    }
  }
  for (final translation in item.translations) {
    if (translation.questionText.trim().isNotEmpty) return translation;
  }
  if (item.translations.isNotEmpty) return item.translations.first;
  return QuestionTranslationDto(
    locale: languageCode,
    questionText: item.id,
    explanation: '',
  );
}

String findOptionText(AdminQuestionOptionDto item, String locale) {
  for (final translation in item.translations) {
    if (translation.locale == locale) return translation.text;
  }
  return '';
}

String preferredOptionText(AdminQuestionOptionDto item, String languageCode) {
  final preferred = findOptionText(item, languageCode);
  if (preferred.trim().isNotEmpty) return preferred;
  for (final translation in item.translations) {
    if (translation.text.trim().isNotEmpty) return translation.text;
  }
  return '';
}

QuizTranslationDto findQuizTranslation(AdminQuizDto? item, String locale) {
  if (item != null) {
    for (final translation in item.translations) {
      if (translation.locale == locale) return translation;
    }
  }
  return QuizTranslationDto(locale: locale, title: '', description: '');
}

String preferredQuizTitle(AdminQuizDto item, String languageCode) {
  for (final translation in item.translations) {
    if (translation.locale == languageCode &&
        translation.title.trim().isNotEmpty) {
      return translation.title;
    }
  }
  for (final translation in item.translations) {
    if (translation.title.trim().isNotEmpty) return translation.title;
  }
  return item.translations.isEmpty ? item.id : item.translations.first.title;
}

String preferredCampaignTitle(
  NotificationCampaignDto item,
  String languageCode,
) {
  if (languageCode == 'ar' &&
      item.titleAr != null &&
      item.titleAr!.trim().isNotEmpty) {
    return item.titleAr!;
  }
  if (item.titleEn.trim().isNotEmpty) return item.titleEn;
  return item.titleAr ?? '';
}

String preferredCampaignBody(
  NotificationCampaignDto item,
  String languageCode,
) {
  if (languageCode == 'ar' &&
      item.bodyAr != null &&
      item.bodyAr!.trim().isNotEmpty) {
    return item.bodyAr!;
  }
  if (item.bodyEn.trim().isNotEmpty) return item.bodyEn;
  return item.bodyAr ?? '';
}

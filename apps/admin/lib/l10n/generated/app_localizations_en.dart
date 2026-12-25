// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Student Learning - Admin Panel';

  @override
  String get adminAccessRequired => 'An administrator account is required.';

  @override
  String get operationComplete => 'Changes saved successfully.';

  @override
  String get accountStatus => 'Status';

  @override
  String get searchSections => 'Search sections...';

  @override
  String get navigationTitle => 'Navigation';

  @override
  String get peopleSection => 'Students and administrators';

  @override
  String get curriculumSection => 'Subjects and books';

  @override
  String get assessmentsSection => 'Questions and quizzes';

  @override
  String get announcementsSection => 'Groups and announcements';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get systemTheme => 'System';

  @override
  String get lightTheme => 'Light';

  @override
  String get darkTheme => 'Dark';

  @override
  String get languageTitle => 'Language';

  @override
  String get restoringSession => 'Restoring the admin session';

  @override
  String get restoreSessionFailed =>
      'The admin session could not be restored. Check the connection and try again.';

  @override
  String get adminLogin => 'Administrator sign in';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get signIn => 'Sign in';

  @override
  String get requiredField => 'This field is required.';

  @override
  String get invalidEmail => 'Enter a valid email address.';

  @override
  String get loginFailed =>
      'Sign-in failed. Check the administrator credentials.';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get signingIn => 'Signing in';

  @override
  String get logout => 'Log out';

  @override
  String get dashboard => 'Overview';

  @override
  String get dashboardSubtitle => 'Live counts from stored platform activity';

  @override
  String get completedQuizzes => 'Completed quizzes';

  @override
  String get studyHours => 'Study hours';

  @override
  String get indexedSources => 'da7hee7 sources';

  @override
  String get weeklyStudyQuizActivity => 'Weekly study and quiz activity';

  @override
  String get studyMinutes => 'Study minutes';

  @override
  String get quizSubmissions => 'Quiz submissions';

  @override
  String get quickActions => 'Quick actions';

  @override
  String get createQuizAction => 'Create quiz';

  @override
  String get sendAnnouncementAction => 'Send announcement';

  @override
  String get sourceCountDefinition =>
      'Published content with a completed search index.';

  @override
  String get dashboardLoadFailed => 'The dashboard could not be loaded.';

  @override
  String get refresh => 'Refresh';

  @override
  String get totalStudents => 'Total students';

  @override
  String get activeStudents => 'Active students';

  @override
  String get activeStudentsDefinition =>
      'Active students used a signed-in session or recorded a learning event in the last 30 days.';

  @override
  String get last7Days => 'Last 7 days (UTC)';

  @override
  String get readingActivity => 'Reading';

  @override
  String get quizActivity => 'Quizzes';

  @override
  String get aiUsage => 'AI responses';

  @override
  String get readingActivityDefinition =>
      'Reading counts distinct content records last opened each day, not every page view.';

  @override
  String get recentActivity => 'Recent admin changes';

  @override
  String get noRecentActivity => 'No admin changes have been recorded yet.';

  @override
  String get students => 'Students';

  @override
  String get admins => 'Admins';

  @override
  String get student => 'Student';

  @override
  String get admin => 'Admin';

  @override
  String get lessons => 'Lessons';

  @override
  String get books => 'Books';

  @override
  String get summaries => 'Summaries';

  @override
  String get files => 'Files';

  @override
  String get curriculumPdfNav => 'Curriculum & PDFs';

  @override
  String get curriculumPdfTitle => 'Manage subjects, books, and PDF files';

  @override
  String get curriculumPdfSubtitle =>
      'Create real book records, attach validated PDFs, and control student publication.';

  @override
  String get subjectCurriculum => 'Subject curriculum';

  @override
  String get curriculumSubjectHint =>
      'Choose a subject to review its chapters and uploaded books.';

  @override
  String get uploadedBooksPdf => 'Books and uploaded PDF files';

  @override
  String get addPdfBook => 'Add PDF book';

  @override
  String get editPdfBook => 'Edit PDF book';

  @override
  String get bookTitle => 'Book title';

  @override
  String get choosePdf => 'Choose a PDF file';

  @override
  String get choosePdfHint =>
      'PDF only; the server validates its signature, size, and pages.';

  @override
  String selectedPdfFile(String name) {
    return 'Selected: $name';
  }

  @override
  String get publishImmediately => 'Publish immediately';

  @override
  String get savePdfBook => 'Save book and PDF';

  @override
  String get pdfRequired => 'Choose a PDF before saving this book.';

  @override
  String get noPdfBooks => 'No PDF books match this subject yet.';

  @override
  String fileSizeMegabytes(String size) {
    return '$size MB';
  }

  @override
  String get pdfBookSaved => 'The book and PDF were saved.';

  @override
  String get questions => 'Questions';

  @override
  String get quizzes => 'Quizzes';

  @override
  String get aiSources => 'AI sources';

  @override
  String get loadMore => 'Load more';

  @override
  String get allStatuses => 'All statuses';

  @override
  String get active => 'Active';

  @override
  String get disabled => 'Disabled';

  @override
  String get actions => 'Actions';

  @override
  String get activeSessions => 'Active sessions';

  @override
  String studentSessions(String name) {
    return 'Sessions for $name';
  }

  @override
  String activeSessionCount(int count) {
    return 'Active sessions: $count';
  }

  @override
  String get noActiveSessions => 'No active sessions.';

  @override
  String get forceLogout => 'Force logout';

  @override
  String confirmForceLogout(String name) {
    return 'End every active session for $name? The student will need to sign in again.';
  }

  @override
  String get forceLogoutComplete => 'All student sessions were revoked.';

  @override
  String get delete => 'Delete';

  @override
  String get searchAccounts => 'Search name or email';

  @override
  String get addAccount => 'Add account';

  @override
  String get editAccount => 'Edit account';

  @override
  String get displayName => 'Display name';

  @override
  String get initialPassword => 'Initial password';

  @override
  String get passwordMinLength => 'Use at least 12 characters.';

  @override
  String get role => 'Role';

  @override
  String get confirmDisableAccount =>
      'Disable this account or remove admin access? Existing sessions will be revoked.';

  @override
  String get confirmDeleteAccount =>
      'Permanently delete this account and its private data? This cannot be undone.';

  @override
  String get searchQuestions => 'Search question text';

  @override
  String get searchQuizzes => 'Search quiz title';

  @override
  String get assessmentManagementTitle => 'Manage questions and build quizzes';

  @override
  String get assessmentManagementSubtitle =>
      'Search the question bank, filter the curriculum, and publish real student quizzes.';

  @override
  String get newQuiz => 'New quiz';

  @override
  String get importQuestions => 'Import questions';

  @override
  String get importQuestionsFormats => 'CSV / JSON';

  @override
  String get importQuestionsHint =>
      'Choose a UTF-8 CSV or JSON file matching the documented question import format.';

  @override
  String importQuestionsComplete(int count) {
    return 'Imported $count questions successfully.';
  }

  @override
  String get importQuestionsInvalid =>
      'Choose a valid .csv or .json question file.';

  @override
  String get allChapters => 'All chapters';

  @override
  String get filterAssessments => 'Filter quizzes';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get quizBuilder => 'Build and publish quizzes';

  @override
  String get quizQuestionPreview => 'Included questions';

  @override
  String get questionPreviewUnavailable =>
      'The question text is outside the current result page.';

  @override
  String get allSubjects => 'All subjects';

  @override
  String get difficulty => 'Difficulty';

  @override
  String get allDifficulties => 'All difficulties';

  @override
  String get easy => 'Easy';

  @override
  String get medium => 'Medium';

  @override
  String get hard => 'Hard';

  @override
  String get marks => 'Marks';

  @override
  String get correctAnswer => 'Correct answer';

  @override
  String get numericalUnitOptional => 'Unit (optional)';

  @override
  String get partialCreditKeywordsOptional =>
      'Partial credit keywords, comma separated (optional)';

  @override
  String get explanation => 'Explanation';

  @override
  String get addQuestion => 'Add question';

  @override
  String get editQuestion => 'Edit question';

  @override
  String get confirmDeleteQuestion =>
      'Delete or archive this question? Existing attempts remain reviewable.';

  @override
  String get questionType => 'Question type';

  @override
  String get multipleChoice => 'Multiple choice';

  @override
  String get trueFalse => 'True / false';

  @override
  String get numerical => 'Numerical';

  @override
  String get shortAnswer => 'Short answer';

  @override
  String get englishQuestion => 'Question in English';

  @override
  String get arabicQuestion => 'Question in Arabic';

  @override
  String get englishExplanation => 'Explanation in English';

  @override
  String get arabicExplanation => 'Explanation in Arabic';

  @override
  String get option => 'Option';

  @override
  String get englishOption => 'Option in English';

  @override
  String get arabicOption => 'Option in Arabic';

  @override
  String get addOption => 'Add option';

  @override
  String get removeOption => 'Remove option';

  @override
  String get trueAnswer => 'True';

  @override
  String get falseAnswer => 'False';

  @override
  String get invalidNumber => 'Enter a valid number in the allowed range.';

  @override
  String get addQuiz => 'Add quiz';

  @override
  String get editQuiz => 'Edit quiz';

  @override
  String get timeLimitMinutes => 'Time limit (minutes)';

  @override
  String get numberOfQuestions => 'Number of questions';

  @override
  String get passingScore => 'Passing score (%)';

  @override
  String get quizScheduleLabel => 'Exam start time';

  @override
  String get quizScheduleNone => 'Available when published';

  @override
  String get quizSchedulePick => 'Set start time';

  @override
  String get quizScheduleClear => 'Clear start time';

  @override
  String get randomizeQuestions => 'Randomize questions';

  @override
  String get randomizeOptions => 'Randomize answer options';

  @override
  String get selectQuestions => 'Select published questions';

  @override
  String get selected => 'Selected';

  @override
  String get questionCountExceedsSelection =>
      'Select at least as many questions as the quiz will ask.';

  @override
  String get minutes => 'minutes';

  @override
  String get publish => 'Publish';

  @override
  String get unpublish => 'Unpublish';

  @override
  String get confirmPublishQuiz => 'Publish this quiz for students?';

  @override
  String get confirmUnpublishQuiz =>
      'Unpublish this quiz? Students will no longer start it.';

  @override
  String get confirmDeleteQuiz =>
      'Delete or archive this quiz? Existing attempts will remain available.';

  @override
  String get subjects => 'Subjects';

  @override
  String get categories => 'Subject branches';

  @override
  String get chapters => 'Chapters';

  @override
  String get content => 'Content';

  @override
  String get add => 'Add';

  @override
  String get edit => 'Edit';

  @override
  String get archive => 'Archive';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get retry => 'Retry';

  @override
  String get loading => 'Loading real catalog data';

  @override
  String get loadFailed => 'The catalog could not be loaded.';

  @override
  String get empty => 'There are no records in this section.';

  @override
  String get englishName => 'English name';

  @override
  String get arabicName => 'Arabic name';

  @override
  String get englishDescription => 'English description';

  @override
  String get arabicDescription => 'Arabic description';

  @override
  String get englishTitle => 'English title';

  @override
  String get arabicTitle => 'Arabic title';

  @override
  String get englishBody => 'English body';

  @override
  String get arabicBody => 'Arabic body';

  @override
  String get status => 'Publication status';

  @override
  String get draft => 'Draft';

  @override
  String get published => 'Published';

  @override
  String get archived => 'Archived';

  @override
  String get sortOrder => 'Sort order';

  @override
  String get subject => 'Subject';

  @override
  String get category => 'Subject branch';

  @override
  String get chapter => 'Chapter';

  @override
  String get optional => 'Optional';

  @override
  String get kind => 'Content type';

  @override
  String get book => 'Book';

  @override
  String get summary => 'Summary';

  @override
  String get lesson => 'Lesson';

  @override
  String get search => 'Search content';

  @override
  String get uploadPdf => 'Upload PDF';

  @override
  String get fileLocale => 'Document language';

  @override
  String get englishLanguage => 'English';

  @override
  String get arabicLanguage => 'Arabic';

  @override
  String get replacePdf => 'Replace PDF';

  @override
  String get deletePdf => 'Delete PDF';

  @override
  String get pdfUploaded => 'The PDF was validated and uploaded.';

  @override
  String get operationFailed => 'The operation could not be completed.';

  @override
  String get confirmArchive =>
      'Archive this record? Students will no longer see it.';

  @override
  String get confirmUnpublish =>
      'Unpublish this record? Students will no longer see it.';

  @override
  String get confirmDeletePdf =>
      'Delete this file association? Unreferenced bytes will be removed safely.';

  @override
  String get confirmReplacePdf =>
      'Replace this PDF? The current file association will be removed.';

  @override
  String get confirmRemoveAiSource =>
      'Remove AI search data for this content? It can be processed again later.';

  @override
  String get confirmReprocessAiSource =>
      'Re-process this AI source and replace its existing searchable chunks?';

  @override
  String get confirm => 'Confirm';

  @override
  String documentPages(int pages) {
    return '$pages pages';
  }

  @override
  String get manageAiSearch => 'Manage AI search';

  @override
  String get aiSearchStatus => 'Educational AI search status';

  @override
  String get processAiSearch => 'Process';

  @override
  String get reprocessAiSearch => 'Re-process';

  @override
  String get removeAiSearch => 'Remove embeddings';

  @override
  String get ragNotProcessed =>
      'This content has not been processed for educational AI search.';

  @override
  String get ragStatusLoadFailed =>
      'The processing status could not be loaded.';

  @override
  String get ragOperationFailed =>
      'The AI search operation could not be completed. Check the local embedding provider.';

  @override
  String get ragPdfSource => 'PDF';

  @override
  String get ragBodySource => 'Lesson text';

  @override
  String get ragQueued => 'Queued';

  @override
  String get ragProcessing => 'Processing';

  @override
  String get ragCompleted => 'Completed';

  @override
  String get ragFailed => 'Failed';

  @override
  String get ragSuperseded => 'Superseded';

  @override
  String ragChunkCount(int count) {
    return '$count searchable chunks';
  }

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsAnnouncements => 'Announcements';

  @override
  String get notificationsGroups => 'Student groups';

  @override
  String get notificationsNewAnnouncement => 'New announcement';

  @override
  String get notificationsNewGroup => 'New group';

  @override
  String get notificationsEditGroup => 'Edit group';

  @override
  String get notificationsGroupName => 'Group name';

  @override
  String get notificationsSearchStudents => 'Search students';

  @override
  String notificationsMemberCount(int count) {
    return '$count selected students';
  }

  @override
  String get notificationsGroupRequired =>
      'Enter a group name and select at least one student.';

  @override
  String get notificationsLoadFailed => 'Could not load notifications.';

  @override
  String get notificationsActionFailed => 'Could not save this change.';

  @override
  String get notificationsEmpty => 'Nothing here yet.';

  @override
  String get notificationsMore => 'Load more';

  @override
  String get notificationsCancel => 'Cancel announcement';

  @override
  String get notificationsConfirmCancel =>
      'Cancel this scheduled announcement?';

  @override
  String get notificationsBack => 'Back';

  @override
  String get notificationsSave => 'Save group';

  @override
  String get notificationsSend => 'Schedule notification';

  @override
  String get notificationsCancelled => 'Cancelled';

  @override
  String get notificationsSent => 'Due';

  @override
  String get notificationsAllStudents => 'All students';

  @override
  String get notificationsType => 'Type';

  @override
  String get notificationsAnnouncementType => 'Important announcement';

  @override
  String get notificationsSystemType => 'System notification';

  @override
  String get notificationsQuizType => 'Quiz reminder';

  @override
  String get notificationsAudience => 'Audience';

  @override
  String get notificationsTitleEn => 'English title';

  @override
  String get notificationsTitleAr => 'Arabic title';

  @override
  String get notificationsBodyEn => 'English message';

  @override
  String get notificationsBodyAr => 'Arabic message';

  @override
  String get notificationsSchedule => 'Delivery date and time';

  @override
  String get notificationsRequired =>
      'Enter at least one complete language (title and message) and select a group if needed.';

  @override
  String get ocrRunAction => 'Run OCR';

  @override
  String get ocrQueuedMessage => 'OCR queued for background processing.';

  @override
  String get ocrUnavailableMessage => 'Local OCR is not enabled on the server.';

  @override
  String get ocrStatusNotRequested => 'Scanned PDF (OCR not run)';

  @override
  String get ocrStatusQueued => 'OCR queued';

  @override
  String get ocrStatusProcessing => 'OCR running';

  @override
  String get ocrStatusCompleted => 'OCR searchable';

  @override
  String get ocrStatusFailed => 'OCR failed';

  @override
  String get gradeLevels => 'Grade levels';

  @override
  String get gradeLevel => 'Grade level';

  @override
  String get allGrades => 'All grades';

  @override
  String get addGradeLevel => 'Add grade level';

  @override
  String get editGradeLevel => 'Edit grade level';

  @override
  String get gradeCode => 'Grade code';

  @override
  String get gradeNumber => 'Grade number';

  @override
  String get confirmDeleteGradeLevel =>
      'Archive or delete this grade level? Linked subjects and student records remain safe.';

  @override
  String get stage => 'Educational stage';

  @override
  String get allStages => 'All stages';

  @override
  String get stagePrimary => 'Primary';

  @override
  String get stagePreparatory => 'Preparatory';

  @override
  String get stageSecondary => 'Secondary';

  @override
  String get educationTrack => 'Education track';

  @override
  String get allTracks => 'All tracks';

  @override
  String get trackGeneral => 'General (Arabic)';

  @override
  String get trackLanguages => 'Languages';

  @override
  String get trackAzhar => 'Al-Azhar';

  @override
  String get trackTechnical => 'Technical';

  @override
  String get stream => 'Stream';

  @override
  String get allStreams => 'All streams';

  @override
  String get streamNone => 'General / No stream';

  @override
  String get streamScientific => 'Scientific';

  @override
  String get streamLiterary => 'Literary';

  @override
  String get streamSciScience => 'Scientific - Sciences';

  @override
  String get streamSciMath => 'Scientific - Math';

  @override
  String get term => 'Term';

  @override
  String get allTerms => 'All terms';

  @override
  String get termFirst => 'Term 1';

  @override
  String get termSecond => 'Term 2';

  @override
  String get termFullYear => 'Full year';

  @override
  String get academicYear => 'Academic year';

  @override
  String get academicYearHint => 'e.g. 2026-2027';

  @override
  String get invalidAcademicYear =>
      'Enter an academic year like 2026-2027 (consecutive years).';

  @override
  String get academicProfile => 'Academic profile';

  @override
  String get academicProfileUnset => 'Not set';

  @override
  String get clearAcademicProfile => 'Clear academic profile';

  @override
  String get subjectMappings => 'Grade & track assignments';

  @override
  String get addSubjectMapping => 'Add grade assignment';

  @override
  String get removeSubjectMapping => 'Remove assignment';

  @override
  String get noSubjectMappings =>
      'No grade assignments yet. Link this subject to one or more grades, tracks, or streams.';

  @override
  String get atLeastOneLanguageRequired =>
      'Enter content in at least one language (Arabic or English).';

  @override
  String get completeLanguagePairRequired =>
      'Complete all required fields for each language you fill.';

  @override
  String get notSpecified => 'Not specified';

  @override
  String get resourceType => 'Resource type';

  @override
  String get allResourceTypes => 'All resource types';

  @override
  String get resourceMinistryBook => 'Ministry textbook';

  @override
  String get resourceExternalBook => 'External book';

  @override
  String get resourceTeacherNotes => 'Teacher notes';

  @override
  String get resourceRevisionSummary => 'Revision summary';

  @override
  String get resourceQuestionBankPdf => 'Question bank PDF';

  @override
  String get resourcePastExam => 'Past exam';

  @override
  String get resourceAnswerKey => 'Answer key';

  @override
  String get authorOrSource => 'Author / source';

  @override
  String get authorOrSourceHint => 'e.g. Ministry of Education, El-Moasser';

  @override
  String get allKinds => 'All content kinds';

  @override
  String get filePurpose => 'File purpose';

  @override
  String get purposePrimaryPdf => 'Primary PDF';

  @override
  String get purposeAttachment => 'Attachment';

  @override
  String get fileLabel => 'File label';

  @override
  String get fileLabelHint => 'e.g. Chapter 1, Answer Key';

  @override
  String get startPage => 'Start page';

  @override
  String get endPage => 'End page';

  @override
  String get pageRange => 'Page range';

  @override
  String pageRangeDisplay(int start, int end) {
    return 'Pages $start-$end';
  }

  @override
  String get invalidPageRange =>
      'Enter valid positive page numbers with end page >= start page.';

  @override
  String get addAttachment => 'Add PDF / attachment';

  @override
  String get editFileLink => 'Edit file settings';

  @override
  String get linkExistingPdf => 'Link existing PDF';

  @override
  String get selectExistingPdf => 'Select existing PDF';

  @override
  String get noExistingPdfsToLink =>
      'No uploaded PDFs are available in the current view to link.';

  @override
  String get fileLinkedSaved => 'PDF linked successfully.';

  @override
  String get fileUpdatedSaved => 'File settings updated.';

  @override
  String get autoQueueOcr => 'Auto-queue OCR after upload';

  @override
  String get autoQueueRag => 'Auto-queue AI / RAG indexing after save';

  @override
  String get autoOcrAndRagQueued =>
      'Resource saved and background jobs queued.';

  @override
  String get autoJobsPartialFailure =>
      'Resource saved, but one or more background jobs could not be queued.';

  @override
  String get curriculumResourcesTitle => 'Curriculum resources & PDFs';

  @override
  String get addCurriculumResource => 'Add curriculum resource';

  @override
  String get editCurriculumResource => 'Edit curriculum resource';

  @override
  String get saveCurriculumResource => 'Save resource';

  @override
  String attachedFilesCount(int count) {
    return '$count files';
  }

  @override
  String get clearPageRange => 'Clear page range';

  @override
  String get multiSelect => 'Multiple select';

  @override
  String get essay => 'Essay';

  @override
  String get allQuestionTypes => 'All question types';

  @override
  String get cognitiveLevel => 'Cognitive level';

  @override
  String get allCognitiveLevels => 'All cognitive levels';

  @override
  String get cognitiveRecall => 'Recall / Knowledge';

  @override
  String get cognitiveUnderstanding => 'Understanding';

  @override
  String get cognitiveApplication => 'Application';

  @override
  String get cognitiveHigherOrder => 'Higher-order thinking';

  @override
  String get sourceTag => 'Source / Exam tag';

  @override
  String get sourceTagHint => 'e.g. Thanawiya 2024, Ministry Book, El-Moasser';

  @override
  String get examYear => 'Exam year';

  @override
  String get examYearHint => 'e.g. 2024';

  @override
  String get invalidExamYear => 'Enter a valid year between 1990 and 2100.';

  @override
  String get numericToleranceOptional => 'Numeric tolerance ± (optional)';

  @override
  String get modelAnswerRubric => 'Model answer / Rubric';

  @override
  String get multiSelectAnswerHint => 'Select one or more correct options';

  @override
  String get selectAtLeastOneOption => 'Select at least one correct option.';

  @override
  String get passage => 'Passage / Shared stem';

  @override
  String get passages => 'Passages';

  @override
  String get allPassages => 'All passages';

  @override
  String get noPassage => 'Standalone question (no passage)';

  @override
  String get managePassages => 'Manage passages';

  @override
  String get addPassage => 'Add passage';

  @override
  String get editPassage => 'Edit passage';

  @override
  String get passageTitleEn => 'Passage title (English)';

  @override
  String get passageTitleAr => 'Passage title (Arabic)';

  @override
  String get passageBodyEn => 'Passage text (English)';

  @override
  String get passageBodyAr => 'Passage text (Arabic)';

  @override
  String get confirmDeletePassage =>
      'Delete or archive this passage? Linked questions will remain intact.';

  @override
  String get passageSaved => 'Passage saved successfully.';

  @override
  String get questionImage => 'Question image';

  @override
  String get passageImage => 'Passage image';

  @override
  String get uploadImage => 'Upload image';

  @override
  String get replaceImage => 'Replace image';

  @override
  String get removeImage => 'Remove image';

  @override
  String get imageUploaded => 'Image uploaded successfully.';

  @override
  String get imageUploadHint => 'PNG, JPEG, or WebP up to 5 MB.';

  @override
  String get invalidImageFile => 'Choose a valid PNG, JPEG, or WebP image.';

  @override
  String get mathHelperTitle => 'Math / LaTeX helper';

  @override
  String get mathPreview => 'Math preview';

  @override
  String get mathHelperHint =>
      'Wrap inline math in \$...\$ or display formulas in \$\$...\$\$.';

  @override
  String get importContextTitle =>
      'Default import context (optional — avoids raw UUIDs in file)';

  @override
  String get downloadCsvTemplate => 'Download CSV template';

  @override
  String get downloadJsonTemplate => 'Download JSON template';

  @override
  String templateDownloaded(String name) {
    return 'Template saved: $name';
  }

  @override
  String get templateCopied => 'Template copied to clipboard.';

  @override
  String get chooseImportFile => 'Choose CSV / JSON file';

  @override
  String get noImportFileSelected => 'No file selected yet.';

  @override
  String get importDefaultStatus => 'Default publication status';

  @override
  String importReadyFile(String name) {
    return 'Selected file: $name';
  }

  @override
  String get allLessons => 'All lessons';

  @override
  String get assessmentKind => 'Assessment kind';

  @override
  String get allAssessmentKinds => 'All assessment kinds';

  @override
  String get assessmentLessonQuiz => 'Lesson quiz';

  @override
  String get assessmentUnitExam => 'Unit exam';

  @override
  String get assessmentMonthlyExam => 'Monthly exam';

  @override
  String get assessmentMidtermExam => 'Midterm exam';

  @override
  String get assessmentFinalExam => 'Final exam';

  @override
  String get assessmentComprehensiveMock => 'Comprehensive mock';

  @override
  String get quizEndsAtLabel => 'Exam closing time';

  @override
  String get quizEndsAtNone => 'No closing deadline';

  @override
  String get quizEndsAtPick => 'Set closing time';

  @override
  String get quizEndsAtClear => 'Clear closing time';

  @override
  String get quizEndsBeforeStarts =>
      'Closing time must be after the start time.';

  @override
  String get maxAttemptsLabel => 'Max attempts (blank for unlimited)';

  @override
  String get unlimitedAttempts => 'Unlimited';

  @override
  String attemptsLimitDisplay(int count) {
    return '$count max attempts';
  }

  @override
  String get reviewPolicyLabel => 'Answer review policy';

  @override
  String get reviewPolicyImmediate => 'Show answers immediately';

  @override
  String get reviewPolicyAfterClose => 'Show after exam closes';

  @override
  String get reviewPolicyScoreOnly => 'Score only (hide answers)';

  @override
  String get examAcademicTargeting => 'Academic targeting (optional)';

  @override
  String get generateBlueprint => 'Generate blueprint';

  @override
  String get blueprintDialogTitle => 'Exam blueprint generator';

  @override
  String get blueprintDialogSubtitle =>
      'Sample questions by difficulty, cognitive level, or type while keeping shared passages together.';

  @override
  String get blueprintEasyCount => 'Easy questions';

  @override
  String get blueprintMediumCount => 'Medium questions';

  @override
  String get blueprintHardCount => 'Hard questions';

  @override
  String get blueprintCognitiveQuotas => 'Cognitive level quotas (optional)';

  @override
  String get blueprintTypeQuotas => 'Question type quotas (optional)';

  @override
  String get blueprintKeepPassagesTogether => 'Keep passage questions together';

  @override
  String get blueprintPublishedOnly => 'Published questions only';

  @override
  String get blueprintGenerateAction => 'Generate selection';

  @override
  String blueprintSummary(int count, String marks) {
    return 'Selected $count questions ($marks marks)';
  }

  @override
  String blueprintShortfallWarning(String key, int requested, int selected) {
    return 'Shortfall on $key: requested $requested, selected $selected';
  }

  @override
  String get blueprintZeroQuotaError =>
      'Request at least one question in difficulty, cognitive level, or type.';

  @override
  String get blueprintNoMatchingQuestions =>
      'No questions matched the blueprint criteria.';

  @override
  String blueprintAppliedMessage(int count, String marks) {
    return 'Applied $count blueprint questions ($marks marks).';
  }

  @override
  String get notificationsSegmentAudience => 'Academic segment';

  @override
  String get notificationsSegmentHint =>
      'Choose at least one academic filter (track, stage, grade, stream, or academic year).';

  @override
  String get notificationsSegmentRequired =>
      'Select at least one academic filter for the target segment.';

  @override
  String get dashboardAcademicFilters => 'Academic filters';

  @override
  String get examPassRate => 'Exam pass rate';

  @override
  String get averageExamScore => 'Average exam score';

  @override
  String get stageBreakdownTitle => 'Performance by educational stage';

  @override
  String get trackBreakdownTitle => 'Students by education track';

  @override
  String get assessmentKindBreakdownTitle => 'Exams by assessment kind';

  @override
  String get noBreakdownData =>
      'No breakdown data available for the current filters.';

  @override
  String activeStudentsShort(int active, int total) {
    return '$active / $total active';
  }

  @override
  String attemptsCountShort(int count) {
    return '$count attempts';
  }

  @override
  String passRateShort(String rate) {
    return 'Pass: $rate%';
  }

  @override
  String avgScoreShort(String score) {
    return 'Avg: $score%';
  }

  @override
  String get notAvailableShort => 'N/A';

  @override
  String get aiIndexingStatus => 'Indexing status';

  @override
  String get allIndexingStatuses => 'All statuses';

  @override
  String get aiStatusIndexed => 'Indexed';

  @override
  String aiStatusIndexedChunks(int count) {
    return 'Indexed ($count chunks)';
  }

  @override
  String get aiStatusNotIndexed => 'Not indexed';

  @override
  String get aiStatusProcessing => 'Processing';

  @override
  String get aiStatusQueued => 'Queued';

  @override
  String get aiStatusFailed => 'Indexing failed';
}

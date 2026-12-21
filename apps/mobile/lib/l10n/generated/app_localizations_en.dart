// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Student Learning';

  @override
  String get foundationTitle => 'Project foundation';

  @override
  String get foundationDescription =>
      'The mobile shell is connected to the local development API.';

  @override
  String get backendStatus => 'Backend status';

  @override
  String get checkingStatus => 'Checking the local API…';

  @override
  String get connectedStatus => 'Connected';

  @override
  String get unavailableStatus => 'Unavailable';

  @override
  String serviceVersion(String service, String version) {
    return '$service, version $version';
  }

  @override
  String get apiEndpoint => 'API endpoint';

  @override
  String get retry => 'Retry';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get connectionError =>
      'The local API could not be reached. Start the backend and try again.';

  @override
  String get restoringSession => 'Restoring your secure session';

  @override
  String get restoreSessionFailed =>
      'Your session could not be restored. Check the connection and try again.';

  @override
  String get splashEnglishTitle => 'Student Learning';

  @override
  String get splashProductTitle => 'Student Learning';

  @override
  String get splashTagline => 'Your smart companion for study success';

  @override
  String get splashLoading => 'Loading...';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingPrevious => 'Previous';

  @override
  String get onboardingSwitchLanguage => 'عربي';

  @override
  String get onboardingLibraryTitle => 'Your study library in one place';

  @override
  String get onboardingLibraryDescription =>
      'Browse your books and summaries, search inside PDF files, and add notes to every page.';

  @override
  String get onboardingAssistantTitle => 'Learn smarter with da7hee7';

  @override
  String get onboardingAssistantDescription =>
      'Your study companion for explanations, summaries, and step-by-step solutions with trusted references.';

  @override
  String get onboardingPlannerTitle => 'Plan your study and track progress';

  @override
  String get onboardingPlannerDescription =>
      'Practice questions and timed exams, organize your daily plan, and use the scientific calculator whenever you need it.';

  @override
  String get onboardingStart => 'Start your journey now';

  @override
  String get onboardingAlreadyHaveAccount => 'Already have an account? Sign in';

  @override
  String get onboardingPreferenceFailed =>
      'Could not save your choice. Try again.';

  @override
  String get authenticationTitle => 'Understand it your way';

  @override
  String get authenticationDescription =>
      'Your learning, plans, and progress in one secure place.';

  @override
  String get signIn => 'Sign in';

  @override
  String get loginAction => 'Enter Al Daheeh';

  @override
  String get createAccount => 'Create account';

  @override
  String get emailLabel => 'Email';

  @override
  String get displayNameLabel => 'Display name';

  @override
  String get passwordLabel => 'Password';

  @override
  String get confirmPasswordLabel => 'Confirm password';

  @override
  String get passwordHelp => 'Use at least 12 characters.';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get requiredField => 'This field is required.';

  @override
  String get invalidEmail => 'Enter a valid email address.';

  @override
  String get passwordTooShort =>
      'Password must contain at least 12 characters.';

  @override
  String get passwordTooLong =>
      'Password must contain no more than 128 characters.';

  @override
  String get passwordWhitespace =>
      'Password must not start or end with spaces.';

  @override
  String get passwordMismatch => 'Passwords do not match.';

  @override
  String get displayNameLength =>
      'Display name must contain 2 to 120 characters.';

  @override
  String get invalidCredentials => 'The email or password is incorrect.';

  @override
  String get emailAlreadyRegistered => 'That email is already registered.';

  @override
  String get authenticationFailed =>
      'Authentication could not be completed. Check the local server and try again.';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get resetPasswordTitle => 'Reset your password';

  @override
  String get resetPasswordIntro =>
      'Enter your account email to request a reset code.';

  @override
  String get sendResetCode => 'Send reset code';

  @override
  String get requestAnotherResetCode => 'Request another code';

  @override
  String get resetCodeSent =>
      'If this email belongs to an active account, a reset code has been sent. Check your inbox and spam folder.';

  @override
  String get resetCodeLabel => '10-digit code';

  @override
  String get resetCodeInvalidFormat =>
      'Enter the 10-digit code from your email.';

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get resetPasswordAction => 'Reset password';

  @override
  String get invalidResetCode =>
      'The code is invalid or has expired. Request a new one and try again.';

  @override
  String get resetEmailUnavailable =>
      'Email delivery is not configured on the server yet.';

  @override
  String get resetPasswordSuccess =>
      'Your password has been changed. Sign in with your new password.';

  @override
  String get plannerTitle => 'Study planner';

  @override
  String get plannerSubtitle => 'Plan a little, learn a lot.';

  @override
  String get plannerToday => 'Today';

  @override
  String get plannerWeek => 'Week';

  @override
  String get plannerOverdue => 'Overdue';

  @override
  String get plannerCompleted => 'Completed';

  @override
  String get plannerStudyTime => 'Study time this week';

  @override
  String get plannerWeeklyProgress => 'Weekly progress';

  @override
  String plannerTaskCount(int completed, int total) {
    return '$completed of $total tasks';
  }

  @override
  String plannerMinutes(int count) {
    return '$count min';
  }

  @override
  String get plannerAddTask => 'Add task';

  @override
  String get plannerEditTask => 'Edit task';

  @override
  String get plannerTaskTitle => 'Task title';

  @override
  String get plannerTaskNotes => 'Notes (optional)';

  @override
  String get plannerSubject => 'Subject (optional)';

  @override
  String get plannerChapter => 'Chapter (optional)';

  @override
  String get plannerNoSubject => 'No subject';

  @override
  String get plannerNoChapter => 'No chapter';

  @override
  String get plannerPriority => 'Priority';

  @override
  String get plannerLow => 'Low';

  @override
  String get plannerNormal => 'Normal';

  @override
  String get plannerHigh => 'High';

  @override
  String get plannerEstimate => 'Estimated minutes';

  @override
  String get plannerDueDate => 'Due date';

  @override
  String get plannerSave => 'Save task';

  @override
  String get plannerCancel => 'Cancel';

  @override
  String get plannerDelete => 'Delete task';

  @override
  String get plannerDeleteConfirm =>
      'Delete this task? Recorded study time will be kept.';

  @override
  String get plannerNoTasks => 'No tasks here yet.';

  @override
  String get plannerLoadFailed => 'Could not load your study plan. Try again.';

  @override
  String get plannerSaveFailed =>
      'Could not save the task. Check the fields and try again.';

  @override
  String get plannerActionFailed =>
      'Could not complete that action. Try again.';

  @override
  String get plannerStartStudy => 'Start studying';

  @override
  String get plannerStopStudy => 'Stop session';

  @override
  String get plannerActiveSession => 'Study session in progress';

  @override
  String get plannerLoadMore => 'Load more';

  @override
  String get plannerPrevious => 'Previous date';

  @override
  String get plannerNext => 'Next date';

  @override
  String get plannerSubjectLoadFailed => 'Could not load subjects.';

  @override
  String get plannerChapterLoadFailed => 'Could not load chapters.';

  @override
  String get backToSignIn => 'Back to sign in';

  @override
  String get profileTitle => 'Your profile';

  @override
  String get profileSettingsTitle => 'Profile & Settings';

  @override
  String get editProfile => 'Edit account information';

  @override
  String get changeProfilePhoto => 'Change profile photo';

  @override
  String get profilePhotoTooLarge =>
      'Choose a profile photo smaller than 5 MB.';

  @override
  String get profilePhotoInvalid => 'Choose a PNG or JPEG profile photo.';

  @override
  String get profilePhotoUploadFailed =>
      'The profile photo could not be uploaded. Try again.';

  @override
  String get languageDirection => 'Language and direction';

  @override
  String get appearance => 'Appearance';

  @override
  String get lightMode => 'Light mode';

  @override
  String get darkMode => 'Dark mode';

  @override
  String get systemMode => 'Use device setting';

  @override
  String get quizReviewLesson => 'Review lesson';

  @override
  String get quizAdditionalPractice => 'Additional practice';

  @override
  String get accountSecurity => 'Account and security';

  @override
  String get changePassword => 'Change password';

  @override
  String get sessionSecurity => 'Manage sessions';

  @override
  String get currentSessionTitle => 'Your current session';

  @override
  String get currentSessionBody =>
      'This device keeps your refresh credential in secure storage. Logging out revokes the active session.';

  @override
  String get manageSessionsTitle => 'Manage sessions';

  @override
  String get activeSessions => 'Active sessions';

  @override
  String get sessionsSecurityNotice =>
      'Keep track of devices connected to your account to protect it and avoid conflicts during exams.';

  @override
  String get currentDeviceSection => 'Current device';

  @override
  String otherDevicesCount(int count) {
    return 'Other devices ($count)';
  }

  @override
  String get currentDeviceActive => 'This device • Active now';

  @override
  String get currentDevice => 'This device';

  @override
  String sessionCount(int count) {
    return '$count active';
  }

  @override
  String get sessionLastActiveNow => 'Active now';

  @override
  String sessionLastActiveMinutes(int count) {
    return 'Active $count min ago';
  }

  @override
  String sessionLastActiveHours(int count) {
    return 'Active $count h ago';
  }

  @override
  String sessionLastActiveDays(int count) {
    return 'Active $count d ago';
  }

  @override
  String get revokeSession => 'End session';

  @override
  String get revokeOtherSessions => 'Log out of all other devices';

  @override
  String endSessionQuestion(String deviceName) {
    return 'End session on $deviceName?';
  }

  @override
  String get endOtherSessionsQuestion => 'End all other sessions?';

  @override
  String get endSessionExplanation =>
      'This device will be signed out immediately. Your current device and local calculator history will not be affected.';

  @override
  String get endOtherSessionsExplanation =>
      'All other devices connected to your account will be signed out immediately. This device and local calculator history will not be affected.';

  @override
  String get confirmEndSession => 'Confirm end';

  @override
  String confirmRevokeSession(String deviceName) {
    return 'Log out $deviceName? That device will need to sign in again.';
  }

  @override
  String get confirmRevokeOtherSessions =>
      'Log out every other device? Your current session will stay active.';

  @override
  String get sessionRevoked => 'Session ended successfully';

  @override
  String get otherSessionsRevoked => 'Other sessions ended successfully';

  @override
  String get onlyCurrentSession =>
      'No other devices are connected to your account right now.';

  @override
  String get sessionsLoadFailed => 'Could not load active sessions.';

  @override
  String get sessionActionFailed => 'Could not update sessions. Try again.';

  @override
  String get sessionEndedBySecurity =>
      'This session was ended from another device or by an administrator. Sign in again to continue.';

  @override
  String welcomeUser(String name) {
    return 'Welcome, $name';
  }

  @override
  String get studentRole => 'Student';

  @override
  String get adminRole => 'Administrator';

  @override
  String get uiLanguage => 'Application language';

  @override
  String get contentLanguage => 'Educational content language';

  @override
  String get englishLanguage => 'English';

  @override
  String get arabicLanguage => 'Arabic';

  @override
  String get saveProfile => 'Save profile';

  @override
  String get profileUpdated => 'Profile updated.';

  @override
  String get profileUpdateFailed =>
      'The profile could not be updated. Try again.';

  @override
  String get logout => 'Log out';

  @override
  String get subjectsTitle => 'Subjects';

  @override
  String get subjectsHeroSubtitle =>
      'Choose a subject and continue your learning journey.';

  @override
  String get homeNavigation => 'Home';

  @override
  String get homeProgressSnapshot => 'Progress snapshot';

  @override
  String get homeTodayTasks => 'Today\'s tasks';

  @override
  String get homeNoTasks => 'No study tasks are scheduled for today.';

  @override
  String get homeStudyTools => 'Study tools';

  @override
  String get homeViewAll => 'View all';

  @override
  String get exploreTitle => 'Explore';

  @override
  String get exploreHeroSubtitle =>
      'Find books, summaries, and lessons made for your learning goals.';

  @override
  String get libraryTitle => 'My library';

  @override
  String get chaptersTitle => 'Chapters';

  @override
  String get subjectContentTitle => 'Educational content';

  @override
  String get booksTitle => 'Books';

  @override
  String get summariesTitle => 'Summaries';

  @override
  String get lessonsTitle => 'Lessons';

  @override
  String get favoritesTitle => 'Favorites';

  @override
  String get recentTitle => 'Recently viewed';

  @override
  String get documentsTitle => 'Documents';

  @override
  String get contentDetailsTitle => 'Content details';

  @override
  String get searchContent => 'Search educational content';

  @override
  String get searchAction => 'Search';

  @override
  String get allContent => 'All';

  @override
  String get categoryFilter => 'Educational category';

  @override
  String get allCategories => 'All categories';

  @override
  String get noSubjects => 'No published subjects are available yet.';

  @override
  String get noChapters => 'This subject has no published chapters.';

  @override
  String get noContent => 'No published content is available here.';

  @override
  String get noLessons => 'This chapter has no published lessons.';

  @override
  String get noSearchResults => 'No content matches your search and filters.';

  @override
  String get emptyLibrary => 'Your favorites and reading history are empty.';

  @override
  String get noFavorites =>
      'You have not added any books or summaries to favorites.';

  @override
  String get noRecent => 'You have not opened any educational content yet.';

  @override
  String get loadingContent => 'Loading educational content';

  @override
  String get contentLoadFailed =>
      'Educational content could not be loaded. Try again.';

  @override
  String get addFavorite => 'Add to favorites';

  @override
  String get removeFavorite => 'Remove from favorites';

  @override
  String get bookType => 'Book';

  @override
  String get summaryType => 'Summary';

  @override
  String get lessonType => 'Lesson';

  @override
  String get textAvailable => 'Text is available in this PDF';

  @override
  String get scannedDocument =>
      'Text is not available; this may be a scanned PDF';

  @override
  String documentPages(int pageCount, String locale) {
    return '$pageCount pages • $locale';
  }

  @override
  String get openDocument => 'Open PDF';

  @override
  String get loadingDocument => 'Loading PDF securely';

  @override
  String get documentLoadFailed =>
      'The PDF could not be opened. It may be invalid, unavailable, or you may not have access.';

  @override
  String get previousPage => 'Previous page';

  @override
  String get nextPage => 'Next page';

  @override
  String pageIndicator(int current, int total) {
    return 'Page $current of $total';
  }

  @override
  String practicePositionCompact(int current, int total) {
    return '$current / $total';
  }

  @override
  String get zoomIn => 'Zoom in';

  @override
  String get zoomOut => 'Zoom out';

  @override
  String get searchDocument => 'Search in PDF';

  @override
  String get searchUnavailable => 'Text search is unavailable for this PDF.';

  @override
  String searchMatches(int current, int total) {
    return '$current of $total';
  }

  @override
  String get addPageBookmark => 'Bookmark this page';

  @override
  String get removePageBookmark => 'Remove this page bookmark';

  @override
  String get pageBookmarks => 'Page bookmarks';

  @override
  String get noPageBookmarks => 'No bookmarked pages yet.';

  @override
  String readingProgress(int percentage) {
    return 'Reading progress: $percentage%';
  }

  @override
  String readingPercent(int percentage) {
    return '$percentage%';
  }

  @override
  String pageLabel(int page) {
    return 'Page $page';
  }

  @override
  String get readingStateSaveFailed =>
      'Your reading state could not be saved. Try again.';

  @override
  String get calculatorTitle => 'Calculator';

  @override
  String get calculatorMode => 'Mode';

  @override
  String get calculatorShiftKey => 'SHIFT';

  @override
  String get calculatorAlphaKey => 'ALPHA';

  @override
  String get basicMode => 'Basic';

  @override
  String get scientificMode => 'Scientific';

  @override
  String get fractionsMode => 'Fractions';

  @override
  String get complexMode => 'Complex';

  @override
  String get statisticsMode => 'Statistics';

  @override
  String get equationsMode => 'Equations';

  @override
  String get polynomialMode => 'Polynomials';

  @override
  String get matricesMode => 'Matrices';

  @override
  String get vectorsMode => 'Vectors';

  @override
  String get numericalMode => 'Numerical';

  @override
  String get expressionLabel => 'Expression';

  @override
  String get resultLabel => 'Result';

  @override
  String get calculateAction => 'Calculate';

  @override
  String get clearAction => 'Clear';

  @override
  String get deleteAction => 'Delete last character';

  @override
  String get historyTitle => 'Calculation history';

  @override
  String get emptyHistory => 'No calculations in this session yet.';

  @override
  String get degreesLabel => 'Degrees';

  @override
  String get radiansLabel => 'Radians';

  @override
  String get automaticDisplay => 'Auto';

  @override
  String get decimalDisplay => 'Decimal';

  @override
  String get scientificDisplay => 'Scientific';

  @override
  String get improperFraction => 'Improper';

  @override
  String get mixedFraction => 'Mixed';

  @override
  String get calculatorInvalidExpression =>
      'Check the expression and try again.';

  @override
  String get calculatorDivisionByZero => 'Division by zero is undefined.';

  @override
  String get calculatorDomainError =>
      'That value is outside the operation\'s valid domain.';

  @override
  String get calculatorOverflow => 'The result is too large or is not finite.';

  @override
  String get calculatorInvalidDimensions =>
      'The entered dimensions are not valid for this operation.';

  @override
  String get calculatorSingularMatrix =>
      'This matrix is singular and has no inverse.';

  @override
  String get calculatorInvalidEquation =>
      'The equation data is invalid or has no unique local solution.';

  @override
  String get calculatorConvergenceError =>
      'The numerical method did not converge.';

  @override
  String get calculatorUnsupported => 'This operation is not supported.';

  @override
  String get calculatorServerFailed =>
      'The exact solver could not complete the request. Check the local server and input.';

  @override
  String get datasetXLabel => 'X values';

  @override
  String get datasetYLabel => 'Y values (optional for regression)';

  @override
  String get datasetHint => 'Example: 1, 2, 3, 4';

  @override
  String get oneVariableStats => 'One-variable statistics';

  @override
  String get linearRegressionAction => 'Linear regression';

  @override
  String get countLabel => 'Count';

  @override
  String get sumLabel => 'Sum';

  @override
  String get meanLabel => 'Mean';

  @override
  String get medianLabel => 'Median';

  @override
  String get populationVarianceLabel => 'Population variance';

  @override
  String get sampleVarianceLabel => 'Sample variance';

  @override
  String get populationDeviationLabel => 'Population standard deviation';

  @override
  String get sampleDeviationLabel => 'Sample standard deviation';

  @override
  String get minimumLabel => 'Minimum';

  @override
  String get maximumLabel => 'Maximum';

  @override
  String get slopeLabel => 'Slope';

  @override
  String get interceptLabel => 'Intercept';

  @override
  String get correlationLabel => 'Correlation';

  @override
  String get matrixALabel => 'Matrix A';

  @override
  String get matrixBLabel => 'Matrix B';

  @override
  String get matrixHint =>
      'Rows use semicolons; values use commas. Example: 1,2;3,4';

  @override
  String get operationLabel => 'Operation';

  @override
  String get addOperation => 'Add';

  @override
  String get subtractOperation => 'Subtract';

  @override
  String get multiplyOperation => 'Multiply';

  @override
  String get determinantOperation => 'Determinant of A';

  @override
  String get inverseOperation => 'Inverse of A';

  @override
  String get transposeOperation => 'Transpose A';

  @override
  String get vectorALabel => 'Vector A';

  @override
  String get vectorBLabel => 'Vector B';

  @override
  String get vectorHint => 'Enter 2 or 3 components separated by commas';

  @override
  String get dotProductOperation => 'Dot product';

  @override
  String get crossProductOperation => 'Cross product';

  @override
  String get magnitudeOperation => 'Magnitude of A';

  @override
  String get polynomialCoefficientsLabel => 'Coefficients';

  @override
  String get polynomialCoefficientsHint =>
      'Highest degree first. Example: 1, -5, 6';

  @override
  String get variableLabel => 'Variable';

  @override
  String get exactSolverNotice =>
      'Exact roots are calculated by the authenticated local server.';

  @override
  String get equationRowsLabel => 'Augmented equation rows';

  @override
  String get equationRowsHint => 'Example: 2,1,5;1,-1,1';

  @override
  String get variablesLabel => 'Variables';

  @override
  String get variablesHint => 'Example: x,y';

  @override
  String get numericalExpressionHint =>
      'Use x as the variable. Example: sin(x)';

  @override
  String get derivativeOperation => 'Derivative at x';

  @override
  String get integralOperation => 'Simpson integral';

  @override
  String get rootOperation => 'Bisection root';

  @override
  String get pointLabel => 'Point x';

  @override
  String get lowerBoundLabel => 'Lower bound';

  @override
  String get upperBoundLabel => 'Upper bound';

  @override
  String get sessionHistoryNotice =>
      'History is kept only for this open app session.';

  @override
  String get assistantTitle => 'da7hee7';

  @override
  String get assistantWelcome => 'Welcome to da7hee7';

  @override
  String get assistantWelcomeDescription =>
      'Your study companion for explanations, summaries, and questions';

  @override
  String get assistantHistory => 'Previous conversations';

  @override
  String get assistantHistorySearch => 'Search your conversations...';

  @override
  String get assistantToday => 'Today';

  @override
  String get assistantThisWeek => 'This week';

  @override
  String get assistantEarlier => 'Earlier';

  @override
  String get assistantExplainPrompt => 'Explain a lesson simply';

  @override
  String get assistantSummarizePrompt => 'Summarize a chapter in points';

  @override
  String get assistantSolvePrompt => 'Solve a problem step by step';

  @override
  String get assistantReviewPrompt => 'Give me a quick review';

  @override
  String get assistantThinking => 'da7hee7 is preparing an explanation...';

  @override
  String get assistantFollowupPractice => 'Give me a practice question';

  @override
  String get assistantFollowupSimpler => 'Explain with a simpler example';

  @override
  String get assistantSaveNote => 'Save to my notes';

  @override
  String get assistantSaveWorkspace => 'Save to personal space';

  @override
  String get assistantSaved => 'Saved to your personal space.';

  @override
  String get assistantSourceTitle => 'Related educational source';

  @override
  String assistantOpenPage(int page) {
    return 'Open page $page in PDF reader';
  }

  @override
  String get assistantSourceUnavailable =>
      'This source cannot be opened as a PDF.';

  @override
  String get assistantMessageHintNew =>
      'Ask da7hee7 about a lesson or problem...';

  @override
  String get assistantDescription =>
      'Your AI study companion. Ask a question, understand ideas step by step, or summarize what you\'re studying.';

  @override
  String get assistantHistoryTitle => 'Conversation history';

  @override
  String get newConversation => 'New conversation';

  @override
  String get newConversationTitle => 'Start a conversation';

  @override
  String get conversationTitleOptional => 'Title (optional)';

  @override
  String get conversationPurpose => 'Learning goal';

  @override
  String get purposeGeneral => 'Ask a question';

  @override
  String get purposeExplainConcept => 'Explain a concept';

  @override
  String get purposeSummarizeContent => 'Summarize content';

  @override
  String get purposePracticeQuestions => 'Generate practice questions';

  @override
  String get purposeExplainMistake => 'Explain a mistake';

  @override
  String get purposeMathSteps => 'Step-by-step mathematics';

  @override
  String get purposeAnalyzeContent => 'Analyze educational content';

  @override
  String get createAction => 'Create';

  @override
  String get cancelAction => 'Cancel';

  @override
  String get loadingConversations => 'Loading conversations';

  @override
  String get noConversations => 'Start your first conversation with da7hee7.';

  @override
  String get conversationHistoryFailed =>
      'Conversation history could not be loaded.';

  @override
  String get conversationLoadFailed => 'This conversation could not be loaded.';

  @override
  String messageCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages',
      one: '1 message',
      zero: 'No messages',
    );
    return '$_temp0';
  }

  @override
  String get aiProviderUnavailable => 'da7hee7 is unavailable right now';

  @override
  String get aiProviderUnavailableDetail =>
      'Answers cannot be generated at the moment. Your conversation history is still available. Please try again later.';

  @override
  String get noConversationMessages =>
      'Ask the first question in this conversation.';

  @override
  String get aiMessageHint => 'Type your educational question';

  @override
  String get sendMessage => 'Send message';

  @override
  String get sendingMessage => 'Generating a response';

  @override
  String get aiMessageRequired => 'Enter a question before sending.';

  @override
  String get aiMessageTooLong => 'A message cannot exceed 4000 characters.';

  @override
  String get aiMessageSendFailed =>
      'Your question could not be sent. Please try again in a moment.';

  @override
  String get copyResponse => 'Copy response';

  @override
  String get responseCopied => 'Response copied.';

  @override
  String get clearConversation => 'Clear conversation';

  @override
  String get clearConversationQuestion =>
      'Remove every message from this conversation? The conversation session will remain.';

  @override
  String get keepConversation => 'Keep messages';

  @override
  String get conversationCleared => 'Conversation cleared.';

  @override
  String get conversationClearFailed =>
      'The conversation could not be cleared.';

  @override
  String get addContext => 'Add context';

  @override
  String get removeContext => 'Remove context';

  @override
  String get contextLabel => 'Context for the next question';

  @override
  String get contextHint =>
      'Paste a lesson or note for the assistant to explain, summarize, or analyze';

  @override
  String get contextOneMessageNotice =>
      'This context is sent with the next question only and is not saved in conversation history.';

  @override
  String get studentContextLabel => 'Student-provided context';

  @override
  String get assistantDisclaimer =>
      'AI responses may contain mistakes. Verify important facts and calculations.';

  @override
  String get chooseEducationalSources => 'Choose educational sources';

  @override
  String get wholeSubject => 'Whole subject';

  @override
  String get selectedContent => 'Selected content';

  @override
  String get useSources => 'Use sources';

  @override
  String get ragUnavailable =>
      'Search within educational sources is unavailable right now. Please try again later.';

  @override
  String get ragScopeLoadFailed => 'Educational sources could not be loaded.';

  @override
  String get ragInsufficientContext =>
      'The selected educational sources do not contain enough relevant context for this question.';

  @override
  String get sourceReferences => 'Educational sources';

  @override
  String sourceReferenceLabel(int order) {
    return 'Source $order';
  }

  @override
  String subjectScopeLabel(String name) {
    return 'Subject: $name';
  }

  @override
  String contentScopeLabel(int count) {
    return '$count selected sources';
  }

  @override
  String get askAboutContent => 'Ask the assistant about this content';

  @override
  String get assistantConversationStartFailed =>
      'A scoped assistant conversation could not be started.';

  @override
  String get questionBankTitle => 'Question bank';

  @override
  String get questionBankSubtitle =>
      'Practice at your level and understand every answer with a clear explanation.';

  @override
  String get questionBankLoadFailed =>
      'Questions could not be loaded. Check the local server and try again.';

  @override
  String get noQuestionsMatch =>
      'No published questions match these filters yet.';

  @override
  String get allQuestionsLoaded =>
      'You have reached the end of these questions.';

  @override
  String get loadMoreQuestions => 'Load more questions';

  @override
  String get filterQuestions => 'Find the right practice';

  @override
  String get filterBySubject => 'Subject';

  @override
  String get filterByChapter => 'Chapter';

  @override
  String get filterByDifficulty => 'Difficulty';

  @override
  String get allDifficulties => 'All';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get difficultyEasy => 'Easy';

  @override
  String get difficultyMedium => 'Medium';

  @override
  String get difficultyHard => 'Hard';

  @override
  String get questionTypeMultipleChoice => 'Multiple choice';

  @override
  String get questionTypeTrueFalse => 'True or false';

  @override
  String get questionTypeNumerical => 'Numerical';

  @override
  String get questionTypeShortAnswer => 'Short answer';

  @override
  String marksLabel(int count) {
    return '$count marks';
  }

  @override
  String get practiceQuestion => 'Practice question';

  @override
  String get trueAnswer => 'True';

  @override
  String get falseAnswer => 'False';

  @override
  String get numericalAnswer => 'Numerical answer';

  @override
  String get shortAnswer => 'Your short answer';

  @override
  String get answerHint => 'Enter your answer';

  @override
  String get answerRequired => 'Choose or enter an answer before submitting.';

  @override
  String get submitAnswer => 'Submit answer';

  @override
  String get practiceSubmitToCheck => 'Submit answer to check';

  @override
  String practiceQuestionOf(int current, int total) {
    return 'Question $current of $total';
  }

  @override
  String practiceQuestionNumber(int current) {
    return 'Question $current';
  }

  @override
  String practiceCharacters(int current, int maximum) {
    return '$current / $maximum characters';
  }

  @override
  String get practiceYourAnswer => 'Your answer';

  @override
  String get practiceModelAnswer => 'Model answer';

  @override
  String get practicePartiallyCorrect => 'Partly correct';

  @override
  String get practiceNeedsReview => 'Needs review';

  @override
  String get practiceDetailedExplanation => 'Detailed explanation';

  @override
  String get practiceSolutionSteps => 'Solution steps';

  @override
  String get practiceSaveForReview => 'Save for review';

  @override
  String get practiceNextQuestion => 'Next question';

  @override
  String get practiceCalculator => 'Calculator';

  @override
  String get answerSubmissionFailed =>
      'Your answer could not be checked. Try again.';

  @override
  String get correctAnswerResult => 'Correct answer';

  @override
  String get incorrectAnswerResult => 'Keep learning';

  @override
  String get correctAnswerLabel => 'Correct answer';

  @override
  String get explanationLabel => 'Explanation';

  @override
  String get quizzesTitle => 'Exams';

  @override
  String get quizSearchHint => 'Search exams...';

  @override
  String get quizAllSubjects => 'All';

  @override
  String get quizAvailableTab => 'Available now';

  @override
  String get quizCompletedTab => 'Completed';

  @override
  String get quizUpcomingTab => 'Upcoming';

  @override
  String get quizAvailableBadge => 'Available now';

  @override
  String quizCompletedBadge(int percentage) {
    return 'Completed • $percentage%';
  }

  @override
  String quizUpcomingBadge(String when) {
    return 'Starts $when';
  }

  @override
  String get quizNotStartedYet =>
      'This exam has not reached its scheduled start time.';

  @override
  String get quizOnlineLabel => 'Online';

  @override
  String get quizShowInstructions => 'View instructions and start';

  @override
  String get quizReviewResult => 'Review result';

  @override
  String get quizNoCompleted => 'You have not completed any exams yet.';

  @override
  String get quizNoUpcoming => 'There are no scheduled exams right now.';

  @override
  String get quizInstructionsTitle => 'Exam instructions';

  @override
  String get quizImportantInstructions =>
      'Important instructions before starting';

  @override
  String get quizInstructionTimer =>
      'The timer starts immediately and cannot be paused.';

  @override
  String get quizInstructionOnline =>
      'A stable internet connection is required.';

  @override
  String get quizInstructionDevice =>
      'Only one active device may open this exam at a time.';

  @override
  String get quizInstructionReview =>
      'You can review questions before submitting answers.';

  @override
  String get quizInstructionsAgree =>
      'I have read the instructions and am ready to start';

  @override
  String get quizStartNow => 'Start exam now';

  @override
  String get quizOfflineAlert =>
      'Could not reach the server. Connect to the internet and try again.';

  @override
  String get quizOpenSessions => 'Manage sessions';

  @override
  String get quizReviewLoadFailed => 'Could not load the result. Try again.';

  @override
  String get quizzesSubtitle =>
      'Test your understanding with timed, secure assessments and learn from every result.';

  @override
  String get browseQuizzes => 'Browse quizzes';

  @override
  String get quizListLoadFailed =>
      'Quizzes could not be loaded. Check the local server and try again.';

  @override
  String get noQuizzesAvailable => 'No published quizzes are available yet.';

  @override
  String get allQuizzesLoaded => 'You have reached the end of the quizzes.';

  @override
  String get loadMoreQuizzes => 'Load more quizzes';

  @override
  String quizMinutesLabel(int count) {
    return '$count min';
  }

  @override
  String quizQuestionsLabel(int count) {
    return '$count questions';
  }

  @override
  String quizPassingScoreLabel(int percentage) {
    return 'Pass at $percentage%';
  }

  @override
  String get quizRandomizedLabel => 'Randomized';

  @override
  String get startQuiz => 'Start quiz';

  @override
  String get resumeQuiz => 'Resume quiz';

  @override
  String get quizStartTitle => 'Ready to begin?';

  @override
  String get quizStartMessage =>
      'The timer starts immediately. Your answers are saved securely and your score is calculated only by the server.';

  @override
  String get quizStartFailed =>
      'The quiz could not be started. It may no longer be available.';

  @override
  String get quizActiveOnAnotherSession =>
      'This timed exam is already active on another device. Finish it there before starting here.';

  @override
  String quizQuestionProgress(int current, int total) {
    return 'Question $current of $total';
  }

  @override
  String quizAnsweredProgress(int answered, int total) {
    return '$answered of $total answered';
  }

  @override
  String get quizTimeRemaining => 'Time remaining';

  @override
  String get quizPreviousQuestion => 'Previous';

  @override
  String get quizNextQuestion => 'Next';

  @override
  String get quizSaveAnswer => 'Save answer';

  @override
  String get quizAnswerSaved => 'Answer saved';

  @override
  String get quizAnswerSaveFailed =>
      'The answer could not be saved. Check the connection and try again.';

  @override
  String get quizNumericalInvalid => 'Enter a valid number before continuing.';

  @override
  String get quizSubmit => 'Submit quiz';

  @override
  String get quizSubmitTitle => 'Submit your quiz?';

  @override
  String quizSubmitMessage(int count) {
    return 'You still have $count unanswered questions. You cannot change answers after submitting.';
  }

  @override
  String get quizSubmitCompleteMessage =>
      'You have answered every question. You cannot change answers after submitting.';

  @override
  String get keepAnswering => 'Keep answering';

  @override
  String get confirmSubmission => 'Submit now';

  @override
  String get quizSubmitting => 'Submitting and calculating your score';

  @override
  String get quizSubmitFailed => 'The quiz could not be submitted. Try again.';

  @override
  String get quizTimeExpired =>
      'Time is up. Your saved answers are being submitted.';

  @override
  String get quizResultsTitle => 'Quiz results';

  @override
  String get quizPassed => 'Well done, you passed!';

  @override
  String get quizNotPassed => 'Keep practicing—you are getting closer.';

  @override
  String get quizScoreLabel => 'Score';

  @override
  String get quizPercentageLabel => 'Percentage';

  @override
  String get quizTimeSpentLabel => 'Time spent';

  @override
  String get quizCorrectLabel => 'Correct';

  @override
  String get quizWrongLabel => 'Wrong';

  @override
  String get quizUnansweredLabel => 'Unanswered';

  @override
  String get quizWeakTopics => 'Topics to revisit';

  @override
  String quizLostMarksLabel(int count) {
    return '$count marks to recover';
  }

  @override
  String get quizReviewTitle => 'Answer review';

  @override
  String get quizYourAnswer => 'Your answer';

  @override
  String get quizNoAnswer => 'No answer';

  @override
  String quizQuestionResultMarks(int awarded, int total) {
    return '$awarded / $total marks';
  }

  @override
  String quizDurationHoursMinutes(int hours, int minutes) {
    return '$hours hr $minutes min';
  }

  @override
  String quizDurationMinutesSeconds(int minutes, int seconds) {
    return '$minutes min $seconds sec';
  }

  @override
  String get workspaceTitle => 'My workspace';

  @override
  String get workspaceSavedContent => 'Saved content';

  @override
  String get workspaceBooks => 'Books';

  @override
  String get workspaceSummaries => 'Summaries';

  @override
  String get workspaceNotes => 'Notes';

  @override
  String get workspaceBookmarks => 'Bookmarks';

  @override
  String get workspaceQuestions => 'Saved questions';

  @override
  String get workspaceCalculations => 'Recent calculations';

  @override
  String get workspaceAddNote => 'Add note';

  @override
  String get workspaceEditNote => 'Edit note';

  @override
  String get workspaceNoteTitle => 'Title';

  @override
  String get workspaceNoteBody => 'Your note';

  @override
  String get workspaceNoteSearch => 'Search notes';

  @override
  String get workspaceQuestionSearch => 'Search saved questions';

  @override
  String get workspaceSave => 'Save';

  @override
  String get workspaceDelete => 'Delete';

  @override
  String get workspaceDeleteNoteConfirm =>
      'Delete this note? This cannot be undone.';

  @override
  String get workspaceCancel => 'Cancel';

  @override
  String get workspaceSaveQuestion => 'Save question';

  @override
  String get workspaceRemoveQuestion => 'Remove saved question';

  @override
  String get workspaceSavedQuestion => 'Question saved';

  @override
  String get workspaceEmpty => 'Nothing here yet.';

  @override
  String get workspaceLoadMore => 'Load more';

  @override
  String workspacePage(int page) {
    return 'Page $page';
  }

  @override
  String get workspaceAttachedContent => 'Attached to content';

  @override
  String workspaceAttachedPage(int page) {
    return 'Attached to PDF page $page';
  }

  @override
  String get workspaceActionFailed => 'Could not save your change. Try again.';

  @override
  String get workspaceLocalHistory =>
      'Stored securely on this device for this account. Calculations are not sent to the server.';

  @override
  String get progressTitle => 'My progress';

  @override
  String get progressRealData =>
      'Built from your saved learning activity — no estimated scores.';

  @override
  String get progressOverview => 'Overview';

  @override
  String get progressWeeklyStudy => 'This week\'s study time (UTC)';

  @override
  String get progressWeeklyScale =>
      'Bars compare days in this week; they are not a completion goal.';

  @override
  String get progressSubjects => 'Subject progress';

  @override
  String progressSubjectsCount(int shown, int total) {
    return 'Showing $shown of $total subjects';
  }

  @override
  String get progressLoadMoreSubjects => 'Load more subjects';

  @override
  String get progressQuizPerformance => 'Recent quiz results';

  @override
  String get progressWeakTopics => 'Topics to revisit';

  @override
  String get progressNoSubjects => 'No published subjects yet.';

  @override
  String get progressNoQuizzes => 'No submitted quizzes yet.';

  @override
  String get progressNoWeakTopics =>
      'No topic has enough answers to identify a weak area yet.';

  @override
  String get progressLoadFailed => 'Could not load your progress.';

  @override
  String get progressBooksOpened => 'Books opened';

  @override
  String get progressReadingDocuments => 'PDFs with reading progress';

  @override
  String get progressReadingAverage => 'Average PDF progress';

  @override
  String progressReadingAverageLabel(String value) {
    return 'Average PDF progress: $value';
  }

  @override
  String get progressCompletedLessons => 'Lessons completed';

  @override
  String get progressQuizAttempts => 'Submitted quizzes';

  @override
  String get progressQuizAverage => 'Average quiz score';

  @override
  String progressQuizAverageLabel(String value) {
    return 'Average quiz score: $value';
  }

  @override
  String get progressQuestionsSolved => 'Questions answered';

  @override
  String get progressCorrectAnswers => 'Correct answers';

  @override
  String get progressWrongAnswers => 'Wrong answers';

  @override
  String get progressStudySessions => 'Finished study sessions';

  @override
  String progressSessionsCount(int count) {
    return '$count sessions';
  }

  @override
  String get progressStudyDuration => 'Recorded study time';

  @override
  String get progressAiUsage => 'AI responses';

  @override
  String get progressCalculatorUsage => 'Calculations here since update';

  @override
  String get progressUnavailable => 'Unavailable';

  @override
  String get progressNotAvailable => 'Not yet available';

  @override
  String progressDuration(int hours, int minutes, int seconds) {
    return '${hours}h ${minutes}m ${seconds}s';
  }

  @override
  String progressLessonsOf(int completed, int available) {
    return '$completed of $available published lessons completed';
  }

  @override
  String progressSubjectDetails(int books, int quizzes, int questions) {
    return '$books books · $quizzes quizzes · $questions answers';
  }

  @override
  String progressSubjectAccuracy(int correct, int wrong) {
    return '$correct correct · $wrong wrong';
  }

  @override
  String progressStudyDurationLabel(String duration) {
    return 'Study time: $duration';
  }

  @override
  String progressWeakEvidence(int solved, int wrong) {
    return '$solved answered · $wrong wrong';
  }

  @override
  String get progressMarkLessonComplete => 'Mark lesson complete';

  @override
  String get progressLessonCompleted => 'Lesson completed — tap to undo';

  @override
  String get progressLessonUpdateFailed =>
      'Could not update lesson completion.';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsSubtitle => 'Reminders and announcements';

  @override
  String get notificationsLoadFailed => 'Could not load notifications.';

  @override
  String get notificationsActionFailed => 'Could not update notification.';

  @override
  String get notificationsEmpty => 'No notifications yet.';

  @override
  String get notificationsReadAll => 'Read all';

  @override
  String get notificationsMarkRead => 'Mark as read';

  @override
  String get notificationsDelete => 'Delete';

  @override
  String get notificationsActions => 'Notification actions';

  @override
  String get notificationsMore => 'Load more';

  @override
  String get moreNavigation => 'More';

  @override
  String get offlineDownloadAction => 'Download for offline reading';

  @override
  String get offlineRemoveAction => 'Remove offline copy';

  @override
  String get offlineDownloadedMessage => 'Saved for offline reading.';

  @override
  String get offlineRemovedMessage => 'Removed offline copy.';

  @override
  String get offlineDownloadFailed =>
      'Could not download this PDF for offline reading.';

  @override
  String get offlineReadingBanner => 'Reading offline copy';

  @override
  String get offlinePendingSyncBanner => 'Offline changes waiting to sync';

  @override
  String get offlineSyncNow => 'Sync now';

  @override
  String get offlineSyncSuccess => 'Reading progress and bookmarks synced.';

  @override
  String get offlineSyncFailed =>
      'Could not sync offline changes. Check your connection.';

  @override
  String get workspaceOfflineDownloads => 'Offline PDFs';

  @override
  String get workspaceOfflineEmpty => 'No downloaded PDFs yet.';

  @override
  String get workspaceOfflineSyncAll => 'Sync pending changes';

  @override
  String get workspaceOfflineRemoveConfirm =>
      'Remove this downloaded PDF from this device?';

  @override
  String workspaceOfflineMeta(int pages, String size) {
    return '$pages pages · $size';
  }

  @override
  String get deleteAccountAction => 'Delete account permanently';

  @override
  String get deleteAccountWarning =>
      'This permanently deletes your account, notes, bookmarks, reading progress, study plan, and AI conversations. Enter your current password to confirm.';

  @override
  String get deleteAccountWrongPassword =>
      'The password you entered is incorrect.';

  @override
  String get deleteAccountFailed => 'Could not delete your account. Try again.';
}

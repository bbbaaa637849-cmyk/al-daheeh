import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Student Learning - Admin Panel'**
  String get appTitle;

  /// No description provided for @adminAccessRequired.
  ///
  /// In en, this message translates to:
  /// **'An administrator account is required.'**
  String get adminAccessRequired;

  /// No description provided for @operationComplete.
  ///
  /// In en, this message translates to:
  /// **'Changes saved successfully.'**
  String get operationComplete;

  /// No description provided for @accountStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get accountStatus;

  /// No description provided for @searchSections.
  ///
  /// In en, this message translates to:
  /// **'Search sections...'**
  String get searchSections;

  /// No description provided for @navigationTitle.
  ///
  /// In en, this message translates to:
  /// **'Navigation'**
  String get navigationTitle;

  /// No description provided for @peopleSection.
  ///
  /// In en, this message translates to:
  /// **'Students and administrators'**
  String get peopleSection;

  /// No description provided for @curriculumSection.
  ///
  /// In en, this message translates to:
  /// **'Subjects and books'**
  String get curriculumSection;

  /// No description provided for @assessmentsSection.
  ///
  /// In en, this message translates to:
  /// **'Questions and quizzes'**
  String get assessmentsSection;

  /// No description provided for @announcementsSection.
  ///
  /// In en, this message translates to:
  /// **'Groups and announcements'**
  String get announcementsSection;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @appearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// No description provided for @systemTheme.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get systemTheme;

  /// No description provided for @lightTheme.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lightTheme;

  /// No description provided for @darkTheme.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get darkTheme;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @restoringSession.
  ///
  /// In en, this message translates to:
  /// **'Restoring the admin session'**
  String get restoringSession;

  /// No description provided for @restoreSessionFailed.
  ///
  /// In en, this message translates to:
  /// **'The admin session could not be restored. Check the connection and try again.'**
  String get restoreSessionFailed;

  /// No description provided for @adminLogin.
  ///
  /// In en, this message translates to:
  /// **'Administrator sign in'**
  String get adminLogin;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get requiredField;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get invalidEmail;

  /// No description provided for @loginFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed. Check the administrator credentials.'**
  String get loginFailed;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @signingIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in'**
  String get signingIn;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get dashboard;

  /// No description provided for @dashboardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Live counts from stored platform activity'**
  String get dashboardSubtitle;

  /// No description provided for @completedQuizzes.
  ///
  /// In en, this message translates to:
  /// **'Completed quizzes'**
  String get completedQuizzes;

  /// No description provided for @studyHours.
  ///
  /// In en, this message translates to:
  /// **'Study hours'**
  String get studyHours;

  /// No description provided for @indexedSources.
  ///
  /// In en, this message translates to:
  /// **'da7hee7 sources'**
  String get indexedSources;

  /// No description provided for @weeklyStudyQuizActivity.
  ///
  /// In en, this message translates to:
  /// **'Weekly study and quiz activity'**
  String get weeklyStudyQuizActivity;

  /// No description provided for @studyMinutes.
  ///
  /// In en, this message translates to:
  /// **'Study minutes'**
  String get studyMinutes;

  /// No description provided for @quizSubmissions.
  ///
  /// In en, this message translates to:
  /// **'Quiz submissions'**
  String get quizSubmissions;

  /// No description provided for @quickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get quickActions;

  /// No description provided for @createQuizAction.
  ///
  /// In en, this message translates to:
  /// **'Create quiz'**
  String get createQuizAction;

  /// No description provided for @sendAnnouncementAction.
  ///
  /// In en, this message translates to:
  /// **'Send announcement'**
  String get sendAnnouncementAction;

  /// No description provided for @sourceCountDefinition.
  ///
  /// In en, this message translates to:
  /// **'Published content with a completed search index.'**
  String get sourceCountDefinition;

  /// No description provided for @dashboardLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The dashboard could not be loaded.'**
  String get dashboardLoadFailed;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @totalStudents.
  ///
  /// In en, this message translates to:
  /// **'Total students'**
  String get totalStudents;

  /// No description provided for @activeStudents.
  ///
  /// In en, this message translates to:
  /// **'Active students'**
  String get activeStudents;

  /// No description provided for @activeStudentsDefinition.
  ///
  /// In en, this message translates to:
  /// **'Active students used a signed-in session or recorded a learning event in the last 30 days.'**
  String get activeStudentsDefinition;

  /// No description provided for @last7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days (UTC)'**
  String get last7Days;

  /// No description provided for @readingActivity.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get readingActivity;

  /// No description provided for @quizActivity.
  ///
  /// In en, this message translates to:
  /// **'Quizzes'**
  String get quizActivity;

  /// No description provided for @aiUsage.
  ///
  /// In en, this message translates to:
  /// **'AI responses'**
  String get aiUsage;

  /// No description provided for @readingActivityDefinition.
  ///
  /// In en, this message translates to:
  /// **'Reading counts distinct content records last opened each day, not every page view.'**
  String get readingActivityDefinition;

  /// No description provided for @recentActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent admin changes'**
  String get recentActivity;

  /// No description provided for @noRecentActivity.
  ///
  /// In en, this message translates to:
  /// **'No admin changes have been recorded yet.'**
  String get noRecentActivity;

  /// No description provided for @students.
  ///
  /// In en, this message translates to:
  /// **'Students'**
  String get students;

  /// No description provided for @admins.
  ///
  /// In en, this message translates to:
  /// **'Admins'**
  String get admins;

  /// No description provided for @student.
  ///
  /// In en, this message translates to:
  /// **'Student'**
  String get student;

  /// No description provided for @admin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get admin;

  /// No description provided for @lessons.
  ///
  /// In en, this message translates to:
  /// **'Lessons'**
  String get lessons;

  /// No description provided for @books.
  ///
  /// In en, this message translates to:
  /// **'Books'**
  String get books;

  /// No description provided for @summaries.
  ///
  /// In en, this message translates to:
  /// **'Summaries'**
  String get summaries;

  /// No description provided for @files.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get files;

  /// No description provided for @curriculumPdfNav.
  ///
  /// In en, this message translates to:
  /// **'Curriculum & PDFs'**
  String get curriculumPdfNav;

  /// No description provided for @curriculumPdfTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage subjects, books, and PDF files'**
  String get curriculumPdfTitle;

  /// No description provided for @curriculumPdfSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create real book records, attach validated PDFs, and control student publication.'**
  String get curriculumPdfSubtitle;

  /// No description provided for @subjectCurriculum.
  ///
  /// In en, this message translates to:
  /// **'Subject curriculum'**
  String get subjectCurriculum;

  /// No description provided for @curriculumSubjectHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a subject to review its chapters and uploaded books.'**
  String get curriculumSubjectHint;

  /// No description provided for @uploadedBooksPdf.
  ///
  /// In en, this message translates to:
  /// **'Books and uploaded PDF files'**
  String get uploadedBooksPdf;

  /// No description provided for @addPdfBook.
  ///
  /// In en, this message translates to:
  /// **'Add PDF book'**
  String get addPdfBook;

  /// No description provided for @editPdfBook.
  ///
  /// In en, this message translates to:
  /// **'Edit PDF book'**
  String get editPdfBook;

  /// No description provided for @bookTitle.
  ///
  /// In en, this message translates to:
  /// **'Book title'**
  String get bookTitle;

  /// No description provided for @choosePdf.
  ///
  /// In en, this message translates to:
  /// **'Choose a PDF file'**
  String get choosePdf;

  /// No description provided for @choosePdfHint.
  ///
  /// In en, this message translates to:
  /// **'PDF only; the server validates its signature, size, and pages.'**
  String get choosePdfHint;

  /// No description provided for @selectedPdfFile.
  ///
  /// In en, this message translates to:
  /// **'Selected: {name}'**
  String selectedPdfFile(String name);

  /// No description provided for @publishImmediately.
  ///
  /// In en, this message translates to:
  /// **'Publish immediately'**
  String get publishImmediately;

  /// No description provided for @savePdfBook.
  ///
  /// In en, this message translates to:
  /// **'Save book and PDF'**
  String get savePdfBook;

  /// No description provided for @pdfRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a PDF before saving this book.'**
  String get pdfRequired;

  /// No description provided for @noPdfBooks.
  ///
  /// In en, this message translates to:
  /// **'No PDF books match this subject yet.'**
  String get noPdfBooks;

  /// No description provided for @fileSizeMegabytes.
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String fileSizeMegabytes(String size);

  /// No description provided for @pdfBookSaved.
  ///
  /// In en, this message translates to:
  /// **'The book and PDF were saved.'**
  String get pdfBookSaved;

  /// No description provided for @questions.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get questions;

  /// No description provided for @quizzes.
  ///
  /// In en, this message translates to:
  /// **'Quizzes'**
  String get quizzes;

  /// No description provided for @aiSources.
  ///
  /// In en, this message translates to:
  /// **'AI sources'**
  String get aiSources;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @allStatuses.
  ///
  /// In en, this message translates to:
  /// **'All statuses'**
  String get allStatuses;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @disabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get disabled;

  /// No description provided for @actions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get actions;

  /// No description provided for @activeSessions.
  ///
  /// In en, this message translates to:
  /// **'Active sessions'**
  String get activeSessions;

  /// No description provided for @studentSessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions for {name}'**
  String studentSessions(String name);

  /// No description provided for @activeSessionCount.
  ///
  /// In en, this message translates to:
  /// **'Active sessions: {count}'**
  String activeSessionCount(int count);

  /// No description provided for @noActiveSessions.
  ///
  /// In en, this message translates to:
  /// **'No active sessions.'**
  String get noActiveSessions;

  /// No description provided for @forceLogout.
  ///
  /// In en, this message translates to:
  /// **'Force logout'**
  String get forceLogout;

  /// No description provided for @confirmForceLogout.
  ///
  /// In en, this message translates to:
  /// **'End every active session for {name}? The student will need to sign in again.'**
  String confirmForceLogout(String name);

  /// No description provided for @forceLogoutComplete.
  ///
  /// In en, this message translates to:
  /// **'All student sessions were revoked.'**
  String get forceLogoutComplete;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @searchAccounts.
  ///
  /// In en, this message translates to:
  /// **'Search name or email'**
  String get searchAccounts;

  /// No description provided for @addAccount.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get addAccount;

  /// No description provided for @editAccount.
  ///
  /// In en, this message translates to:
  /// **'Edit account'**
  String get editAccount;

  /// No description provided for @displayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get displayName;

  /// No description provided for @initialPassword.
  ///
  /// In en, this message translates to:
  /// **'Initial password'**
  String get initialPassword;

  /// No description provided for @passwordMinLength.
  ///
  /// In en, this message translates to:
  /// **'Use at least 12 characters.'**
  String get passwordMinLength;

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get role;

  /// No description provided for @confirmDisableAccount.
  ///
  /// In en, this message translates to:
  /// **'Disable this account or remove admin access? Existing sessions will be revoked.'**
  String get confirmDisableAccount;

  /// No description provided for @confirmDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete this account and its private data? This cannot be undone.'**
  String get confirmDeleteAccount;

  /// No description provided for @searchQuestions.
  ///
  /// In en, this message translates to:
  /// **'Search question text'**
  String get searchQuestions;

  /// No description provided for @searchQuizzes.
  ///
  /// In en, this message translates to:
  /// **'Search quiz title'**
  String get searchQuizzes;

  /// No description provided for @assessmentManagementTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage questions and build quizzes'**
  String get assessmentManagementTitle;

  /// No description provided for @assessmentManagementSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Search the question bank, filter the curriculum, and publish real student quizzes.'**
  String get assessmentManagementSubtitle;

  /// No description provided for @newQuiz.
  ///
  /// In en, this message translates to:
  /// **'New quiz'**
  String get newQuiz;

  /// No description provided for @importQuestions.
  ///
  /// In en, this message translates to:
  /// **'Import questions'**
  String get importQuestions;

  /// No description provided for @importQuestionsFormats.
  ///
  /// In en, this message translates to:
  /// **'CSV / JSON'**
  String get importQuestionsFormats;

  /// No description provided for @importQuestionsHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a UTF-8 CSV or JSON file matching the documented question import format.'**
  String get importQuestionsHint;

  /// No description provided for @importQuestionsComplete.
  ///
  /// In en, this message translates to:
  /// **'Imported {count} questions successfully.'**
  String importQuestionsComplete(int count);

  /// No description provided for @importQuestionsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Choose a valid .csv or .json question file.'**
  String get importQuestionsInvalid;

  /// No description provided for @allChapters.
  ///
  /// In en, this message translates to:
  /// **'All chapters'**
  String get allChapters;

  /// No description provided for @filterAssessments.
  ///
  /// In en, this message translates to:
  /// **'Filter quizzes'**
  String get filterAssessments;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @quizBuilder.
  ///
  /// In en, this message translates to:
  /// **'Build and publish quizzes'**
  String get quizBuilder;

  /// No description provided for @quizQuestionPreview.
  ///
  /// In en, this message translates to:
  /// **'Included questions'**
  String get quizQuestionPreview;

  /// No description provided for @questionPreviewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The question text is outside the current result page.'**
  String get questionPreviewUnavailable;

  /// No description provided for @allSubjects.
  ///
  /// In en, this message translates to:
  /// **'All subjects'**
  String get allSubjects;

  /// No description provided for @difficulty.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get difficulty;

  /// No description provided for @allDifficulties.
  ///
  /// In en, this message translates to:
  /// **'All difficulties'**
  String get allDifficulties;

  /// No description provided for @easy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get easy;

  /// No description provided for @medium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get medium;

  /// No description provided for @hard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get hard;

  /// No description provided for @marks.
  ///
  /// In en, this message translates to:
  /// **'Marks'**
  String get marks;

  /// No description provided for @correctAnswer.
  ///
  /// In en, this message translates to:
  /// **'Correct answer'**
  String get correctAnswer;

  /// No description provided for @numericalUnitOptional.
  ///
  /// In en, this message translates to:
  /// **'Unit (optional)'**
  String get numericalUnitOptional;

  /// No description provided for @partialCreditKeywordsOptional.
  ///
  /// In en, this message translates to:
  /// **'Partial credit keywords, comma separated (optional)'**
  String get partialCreditKeywordsOptional;

  /// No description provided for @explanation.
  ///
  /// In en, this message translates to:
  /// **'Explanation'**
  String get explanation;

  /// No description provided for @addQuestion.
  ///
  /// In en, this message translates to:
  /// **'Add question'**
  String get addQuestion;

  /// No description provided for @editQuestion.
  ///
  /// In en, this message translates to:
  /// **'Edit question'**
  String get editQuestion;

  /// No description provided for @confirmDeleteQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete or archive this question? Existing attempts remain reviewable.'**
  String get confirmDeleteQuestion;

  /// No description provided for @questionType.
  ///
  /// In en, this message translates to:
  /// **'Question type'**
  String get questionType;

  /// No description provided for @multipleChoice.
  ///
  /// In en, this message translates to:
  /// **'Multiple choice'**
  String get multipleChoice;

  /// No description provided for @trueFalse.
  ///
  /// In en, this message translates to:
  /// **'True / false'**
  String get trueFalse;

  /// No description provided for @numerical.
  ///
  /// In en, this message translates to:
  /// **'Numerical'**
  String get numerical;

  /// No description provided for @shortAnswer.
  ///
  /// In en, this message translates to:
  /// **'Short answer'**
  String get shortAnswer;

  /// No description provided for @englishQuestion.
  ///
  /// In en, this message translates to:
  /// **'Question in English'**
  String get englishQuestion;

  /// No description provided for @arabicQuestion.
  ///
  /// In en, this message translates to:
  /// **'Question in Arabic'**
  String get arabicQuestion;

  /// No description provided for @englishExplanation.
  ///
  /// In en, this message translates to:
  /// **'Explanation in English'**
  String get englishExplanation;

  /// No description provided for @arabicExplanation.
  ///
  /// In en, this message translates to:
  /// **'Explanation in Arabic'**
  String get arabicExplanation;

  /// No description provided for @option.
  ///
  /// In en, this message translates to:
  /// **'Option'**
  String get option;

  /// No description provided for @englishOption.
  ///
  /// In en, this message translates to:
  /// **'Option in English'**
  String get englishOption;

  /// No description provided for @arabicOption.
  ///
  /// In en, this message translates to:
  /// **'Option in Arabic'**
  String get arabicOption;

  /// No description provided for @addOption.
  ///
  /// In en, this message translates to:
  /// **'Add option'**
  String get addOption;

  /// No description provided for @removeOption.
  ///
  /// In en, this message translates to:
  /// **'Remove option'**
  String get removeOption;

  /// No description provided for @trueAnswer.
  ///
  /// In en, this message translates to:
  /// **'True'**
  String get trueAnswer;

  /// No description provided for @falseAnswer.
  ///
  /// In en, this message translates to:
  /// **'False'**
  String get falseAnswer;

  /// No description provided for @invalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number in the allowed range.'**
  String get invalidNumber;

  /// No description provided for @addQuiz.
  ///
  /// In en, this message translates to:
  /// **'Add quiz'**
  String get addQuiz;

  /// No description provided for @editQuiz.
  ///
  /// In en, this message translates to:
  /// **'Edit quiz'**
  String get editQuiz;

  /// No description provided for @timeLimitMinutes.
  ///
  /// In en, this message translates to:
  /// **'Time limit (minutes)'**
  String get timeLimitMinutes;

  /// No description provided for @numberOfQuestions.
  ///
  /// In en, this message translates to:
  /// **'Number of questions'**
  String get numberOfQuestions;

  /// No description provided for @passingScore.
  ///
  /// In en, this message translates to:
  /// **'Passing score (%)'**
  String get passingScore;

  /// No description provided for @quizScheduleLabel.
  ///
  /// In en, this message translates to:
  /// **'Exam start time'**
  String get quizScheduleLabel;

  /// No description provided for @quizScheduleNone.
  ///
  /// In en, this message translates to:
  /// **'Available when published'**
  String get quizScheduleNone;

  /// No description provided for @quizSchedulePick.
  ///
  /// In en, this message translates to:
  /// **'Set start time'**
  String get quizSchedulePick;

  /// No description provided for @quizScheduleClear.
  ///
  /// In en, this message translates to:
  /// **'Clear start time'**
  String get quizScheduleClear;

  /// No description provided for @randomizeQuestions.
  ///
  /// In en, this message translates to:
  /// **'Randomize questions'**
  String get randomizeQuestions;

  /// No description provided for @randomizeOptions.
  ///
  /// In en, this message translates to:
  /// **'Randomize answer options'**
  String get randomizeOptions;

  /// No description provided for @selectQuestions.
  ///
  /// In en, this message translates to:
  /// **'Select published questions'**
  String get selectQuestions;

  /// No description provided for @selected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get selected;

  /// No description provided for @questionCountExceedsSelection.
  ///
  /// In en, this message translates to:
  /// **'Select at least as many questions as the quiz will ask.'**
  String get questionCountExceedsSelection;

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'minutes'**
  String get minutes;

  /// No description provided for @publish.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get publish;

  /// No description provided for @unpublish.
  ///
  /// In en, this message translates to:
  /// **'Unpublish'**
  String get unpublish;

  /// No description provided for @confirmPublishQuiz.
  ///
  /// In en, this message translates to:
  /// **'Publish this quiz for students?'**
  String get confirmPublishQuiz;

  /// No description provided for @confirmUnpublishQuiz.
  ///
  /// In en, this message translates to:
  /// **'Unpublish this quiz? Students will no longer start it.'**
  String get confirmUnpublishQuiz;

  /// No description provided for @confirmDeleteQuiz.
  ///
  /// In en, this message translates to:
  /// **'Delete or archive this quiz? Existing attempts will remain available.'**
  String get confirmDeleteQuiz;

  /// No description provided for @subjects.
  ///
  /// In en, this message translates to:
  /// **'Subjects'**
  String get subjects;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @chapters.
  ///
  /// In en, this message translates to:
  /// **'Chapters'**
  String get chapters;

  /// No description provided for @content.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get content;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading real catalog data'**
  String get loading;

  /// No description provided for @loadFailed.
  ///
  /// In en, this message translates to:
  /// **'The catalog could not be loaded.'**
  String get loadFailed;

  /// No description provided for @empty.
  ///
  /// In en, this message translates to:
  /// **'There are no records in this section.'**
  String get empty;

  /// No description provided for @englishName.
  ///
  /// In en, this message translates to:
  /// **'English name'**
  String get englishName;

  /// No description provided for @arabicName.
  ///
  /// In en, this message translates to:
  /// **'Arabic name'**
  String get arabicName;

  /// No description provided for @englishDescription.
  ///
  /// In en, this message translates to:
  /// **'English description'**
  String get englishDescription;

  /// No description provided for @arabicDescription.
  ///
  /// In en, this message translates to:
  /// **'Arabic description'**
  String get arabicDescription;

  /// No description provided for @englishTitle.
  ///
  /// In en, this message translates to:
  /// **'English title'**
  String get englishTitle;

  /// No description provided for @arabicTitle.
  ///
  /// In en, this message translates to:
  /// **'Arabic title'**
  String get arabicTitle;

  /// No description provided for @englishBody.
  ///
  /// In en, this message translates to:
  /// **'English body'**
  String get englishBody;

  /// No description provided for @arabicBody.
  ///
  /// In en, this message translates to:
  /// **'Arabic body'**
  String get arabicBody;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Publication status'**
  String get status;

  /// No description provided for @draft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get draft;

  /// No description provided for @published.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get published;

  /// No description provided for @archived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archived;

  /// No description provided for @sortOrder.
  ///
  /// In en, this message translates to:
  /// **'Sort order'**
  String get sortOrder;

  /// No description provided for @subject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get subject;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @chapter.
  ///
  /// In en, this message translates to:
  /// **'Chapter'**
  String get chapter;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// No description provided for @kind.
  ///
  /// In en, this message translates to:
  /// **'Content type'**
  String get kind;

  /// No description provided for @book.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get book;

  /// No description provided for @summary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get summary;

  /// No description provided for @lesson.
  ///
  /// In en, this message translates to:
  /// **'Lesson'**
  String get lesson;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search content'**
  String get search;

  /// No description provided for @uploadPdf.
  ///
  /// In en, this message translates to:
  /// **'Upload PDF'**
  String get uploadPdf;

  /// No description provided for @fileLocale.
  ///
  /// In en, this message translates to:
  /// **'Document language'**
  String get fileLocale;

  /// No description provided for @englishLanguage.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get englishLanguage;

  /// No description provided for @arabicLanguage.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get arabicLanguage;

  /// No description provided for @replacePdf.
  ///
  /// In en, this message translates to:
  /// **'Replace PDF'**
  String get replacePdf;

  /// No description provided for @deletePdf.
  ///
  /// In en, this message translates to:
  /// **'Delete PDF'**
  String get deletePdf;

  /// No description provided for @pdfUploaded.
  ///
  /// In en, this message translates to:
  /// **'The PDF was validated and uploaded.'**
  String get pdfUploaded;

  /// No description provided for @operationFailed.
  ///
  /// In en, this message translates to:
  /// **'The operation could not be completed.'**
  String get operationFailed;

  /// No description provided for @confirmArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive this record? Students will no longer see it.'**
  String get confirmArchive;

  /// No description provided for @confirmUnpublish.
  ///
  /// In en, this message translates to:
  /// **'Unpublish this record? Students will no longer see it.'**
  String get confirmUnpublish;

  /// No description provided for @confirmDeletePdf.
  ///
  /// In en, this message translates to:
  /// **'Delete this file association? Unreferenced bytes will be removed safely.'**
  String get confirmDeletePdf;

  /// No description provided for @confirmReplacePdf.
  ///
  /// In en, this message translates to:
  /// **'Replace this PDF? The current file association will be removed.'**
  String get confirmReplacePdf;

  /// No description provided for @confirmRemoveAiSource.
  ///
  /// In en, this message translates to:
  /// **'Remove AI search data for this content? It can be processed again later.'**
  String get confirmRemoveAiSource;

  /// No description provided for @confirmReprocessAiSource.
  ///
  /// In en, this message translates to:
  /// **'Re-process this AI source and replace its existing searchable chunks?'**
  String get confirmReprocessAiSource;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @documentPages.
  ///
  /// In en, this message translates to:
  /// **'{pages} pages'**
  String documentPages(int pages);

  /// No description provided for @manageAiSearch.
  ///
  /// In en, this message translates to:
  /// **'Manage AI search'**
  String get manageAiSearch;

  /// No description provided for @aiSearchStatus.
  ///
  /// In en, this message translates to:
  /// **'Educational AI search status'**
  String get aiSearchStatus;

  /// No description provided for @processAiSearch.
  ///
  /// In en, this message translates to:
  /// **'Process'**
  String get processAiSearch;

  /// No description provided for @reprocessAiSearch.
  ///
  /// In en, this message translates to:
  /// **'Re-process'**
  String get reprocessAiSearch;

  /// No description provided for @removeAiSearch.
  ///
  /// In en, this message translates to:
  /// **'Remove embeddings'**
  String get removeAiSearch;

  /// No description provided for @ragNotProcessed.
  ///
  /// In en, this message translates to:
  /// **'This content has not been processed for educational AI search.'**
  String get ragNotProcessed;

  /// No description provided for @ragStatusLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The processing status could not be loaded.'**
  String get ragStatusLoadFailed;

  /// No description provided for @ragOperationFailed.
  ///
  /// In en, this message translates to:
  /// **'The AI search operation could not be completed. Check the local embedding provider.'**
  String get ragOperationFailed;

  /// No description provided for @ragPdfSource.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get ragPdfSource;

  /// No description provided for @ragBodySource.
  ///
  /// In en, this message translates to:
  /// **'Lesson text'**
  String get ragBodySource;

  /// No description provided for @ragQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get ragQueued;

  /// No description provided for @ragProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get ragProcessing;

  /// No description provided for @ragCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get ragCompleted;

  /// No description provided for @ragFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get ragFailed;

  /// No description provided for @ragSuperseded.
  ///
  /// In en, this message translates to:
  /// **'Superseded'**
  String get ragSuperseded;

  /// No description provided for @ragChunkCount.
  ///
  /// In en, this message translates to:
  /// **'{count} searchable chunks'**
  String ragChunkCount(int count);

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @notificationsAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get notificationsAnnouncements;

  /// No description provided for @notificationsGroups.
  ///
  /// In en, this message translates to:
  /// **'Student groups'**
  String get notificationsGroups;

  /// No description provided for @notificationsNewAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'New announcement'**
  String get notificationsNewAnnouncement;

  /// No description provided for @notificationsNewGroup.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get notificationsNewGroup;

  /// No description provided for @notificationsEditGroup.
  ///
  /// In en, this message translates to:
  /// **'Edit group'**
  String get notificationsEditGroup;

  /// No description provided for @notificationsGroupName.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get notificationsGroupName;

  /// No description provided for @notificationsSearchStudents.
  ///
  /// In en, this message translates to:
  /// **'Search students'**
  String get notificationsSearchStudents;

  /// No description provided for @notificationsMemberCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected students'**
  String notificationsMemberCount(int count);

  /// No description provided for @notificationsGroupRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a group name and select at least one student.'**
  String get notificationsGroupRequired;

  /// No description provided for @notificationsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load notifications.'**
  String get notificationsLoadFailed;

  /// No description provided for @notificationsActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save this change.'**
  String get notificationsActionFailed;

  /// No description provided for @notificationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet.'**
  String get notificationsEmpty;

  /// No description provided for @notificationsMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get notificationsMore;

  /// No description provided for @notificationsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel announcement'**
  String get notificationsCancel;

  /// No description provided for @notificationsConfirmCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel this scheduled announcement?'**
  String get notificationsConfirmCancel;

  /// No description provided for @notificationsBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get notificationsBack;

  /// No description provided for @notificationsSave.
  ///
  /// In en, this message translates to:
  /// **'Save group'**
  String get notificationsSave;

  /// No description provided for @notificationsSend.
  ///
  /// In en, this message translates to:
  /// **'Schedule notification'**
  String get notificationsSend;

  /// No description provided for @notificationsCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get notificationsCancelled;

  /// No description provided for @notificationsSent.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get notificationsSent;

  /// No description provided for @notificationsAllStudents.
  ///
  /// In en, this message translates to:
  /// **'All students'**
  String get notificationsAllStudents;

  /// No description provided for @notificationsType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get notificationsType;

  /// No description provided for @notificationsAnnouncementType.
  ///
  /// In en, this message translates to:
  /// **'Important announcement'**
  String get notificationsAnnouncementType;

  /// No description provided for @notificationsSystemType.
  ///
  /// In en, this message translates to:
  /// **'System notification'**
  String get notificationsSystemType;

  /// No description provided for @notificationsQuizType.
  ///
  /// In en, this message translates to:
  /// **'Quiz reminder'**
  String get notificationsQuizType;

  /// No description provided for @notificationsAudience.
  ///
  /// In en, this message translates to:
  /// **'Audience'**
  String get notificationsAudience;

  /// No description provided for @notificationsTitleEn.
  ///
  /// In en, this message translates to:
  /// **'English title'**
  String get notificationsTitleEn;

  /// No description provided for @notificationsTitleAr.
  ///
  /// In en, this message translates to:
  /// **'Arabic title (optional)'**
  String get notificationsTitleAr;

  /// No description provided for @notificationsBodyEn.
  ///
  /// In en, this message translates to:
  /// **'English message'**
  String get notificationsBodyEn;

  /// No description provided for @notificationsBodyAr.
  ///
  /// In en, this message translates to:
  /// **'Arabic message (optional)'**
  String get notificationsBodyAr;

  /// No description provided for @notificationsSchedule.
  ///
  /// In en, this message translates to:
  /// **'Delivery date and time'**
  String get notificationsSchedule;

  /// No description provided for @notificationsRequired.
  ///
  /// In en, this message translates to:
  /// **'Complete the required fields and select a group if needed.'**
  String get notificationsRequired;

  /// No description provided for @ocrRunAction.
  ///
  /// In en, this message translates to:
  /// **'Run OCR'**
  String get ocrRunAction;

  /// No description provided for @ocrQueuedMessage.
  ///
  /// In en, this message translates to:
  /// **'OCR queued for background processing.'**
  String get ocrQueuedMessage;

  /// No description provided for @ocrUnavailableMessage.
  ///
  /// In en, this message translates to:
  /// **'Local OCR is not enabled on the server.'**
  String get ocrUnavailableMessage;

  /// No description provided for @ocrStatusNotRequested.
  ///
  /// In en, this message translates to:
  /// **'Scanned PDF (OCR not run)'**
  String get ocrStatusNotRequested;

  /// No description provided for @ocrStatusQueued.
  ///
  /// In en, this message translates to:
  /// **'OCR queued'**
  String get ocrStatusQueued;

  /// No description provided for @ocrStatusProcessing.
  ///
  /// In en, this message translates to:
  /// **'OCR running'**
  String get ocrStatusProcessing;

  /// No description provided for @ocrStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'OCR searchable'**
  String get ocrStatusCompleted;

  /// No description provided for @ocrStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'OCR failed'**
  String get ocrStatusFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

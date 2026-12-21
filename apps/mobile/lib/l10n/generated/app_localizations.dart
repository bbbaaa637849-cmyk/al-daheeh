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
    Locale('en')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Student Learning'**
  String get appTitle;

  /// No description provided for @foundationTitle.
  ///
  /// In en, this message translates to:
  /// **'Project foundation'**
  String get foundationTitle;

  /// No description provided for @foundationDescription.
  ///
  /// In en, this message translates to:
  /// **'The mobile shell is connected to the local development API.'**
  String get foundationDescription;

  /// No description provided for @backendStatus.
  ///
  /// In en, this message translates to:
  /// **'Backend status'**
  String get backendStatus;

  /// No description provided for @checkingStatus.
  ///
  /// In en, this message translates to:
  /// **'Checking the local API…'**
  String get checkingStatus;

  /// No description provided for @connectedStatus.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get connectedStatus;

  /// No description provided for @unavailableStatus.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get unavailableStatus;

  /// No description provided for @serviceVersion.
  ///
  /// In en, this message translates to:
  /// **'{service}, version {version}'**
  String serviceVersion(String service, String version);

  /// No description provided for @apiEndpoint.
  ///
  /// In en, this message translates to:
  /// **'API endpoint'**
  String get apiEndpoint;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @connectionError.
  ///
  /// In en, this message translates to:
  /// **'The local API could not be reached. Start the backend and try again.'**
  String get connectionError;

  /// No description provided for @restoringSession.
  ///
  /// In en, this message translates to:
  /// **'Restoring your secure session'**
  String get restoringSession;

  /// No description provided for @restoreSessionFailed.
  ///
  /// In en, this message translates to:
  /// **'Your session could not be restored. Check the connection and try again.'**
  String get restoreSessionFailed;

  /// No description provided for @splashEnglishTitle.
  ///
  /// In en, this message translates to:
  /// **'Student Learning'**
  String get splashEnglishTitle;

  /// No description provided for @splashProductTitle.
  ///
  /// In en, this message translates to:
  /// **'Student Learning'**
  String get splashProductTitle;

  /// No description provided for @splashTagline.
  ///
  /// In en, this message translates to:
  /// **'Your smart companion for study success'**
  String get splashTagline;

  /// No description provided for @splashLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get splashLoading;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get onboardingPrevious;

  /// No description provided for @onboardingSwitchLanguage.
  ///
  /// In en, this message translates to:
  /// **'عربي'**
  String get onboardingSwitchLanguage;

  /// No description provided for @onboardingLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Your study library in one place'**
  String get onboardingLibraryTitle;

  /// No description provided for @onboardingLibraryDescription.
  ///
  /// In en, this message translates to:
  /// **'Browse your books and summaries, search inside PDF files, and add notes to every page.'**
  String get onboardingLibraryDescription;

  /// No description provided for @onboardingAssistantTitle.
  ///
  /// In en, this message translates to:
  /// **'Learn smarter with da7hee7'**
  String get onboardingAssistantTitle;

  /// No description provided for @onboardingAssistantDescription.
  ///
  /// In en, this message translates to:
  /// **'Your study companion for explanations, summaries, and step-by-step solutions with trusted references.'**
  String get onboardingAssistantDescription;

  /// No description provided for @onboardingPlannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan your study and track progress'**
  String get onboardingPlannerTitle;

  /// No description provided for @onboardingPlannerDescription.
  ///
  /// In en, this message translates to:
  /// **'Practice questions and timed exams, organize your daily plan, and use the scientific calculator whenever you need it.'**
  String get onboardingPlannerDescription;

  /// No description provided for @onboardingStart.
  ///
  /// In en, this message translates to:
  /// **'Start your journey now'**
  String get onboardingStart;

  /// No description provided for @onboardingAlreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get onboardingAlreadyHaveAccount;

  /// No description provided for @onboardingPreferenceFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save your choice. Try again.'**
  String get onboardingPreferenceFailed;

  /// No description provided for @authenticationTitle.
  ///
  /// In en, this message translates to:
  /// **'Understand it your way'**
  String get authenticationTitle;

  /// No description provided for @authenticationDescription.
  ///
  /// In en, this message translates to:
  /// **'Your learning, plans, and progress in one secure place.'**
  String get authenticationDescription;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @loginAction.
  ///
  /// In en, this message translates to:
  /// **'Enter Al Daheeh'**
  String get loginAction;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @displayNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get displayNameLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPasswordLabel;

  /// No description provided for @passwordHelp.
  ///
  /// In en, this message translates to:
  /// **'Use at least 12 characters.'**
  String get passwordHelp;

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

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must contain at least 12 characters.'**
  String get passwordTooShort;

  /// No description provided for @passwordTooLong.
  ///
  /// In en, this message translates to:
  /// **'Password must contain no more than 128 characters.'**
  String get passwordTooLong;

  /// No description provided for @passwordWhitespace.
  ///
  /// In en, this message translates to:
  /// **'Password must not start or end with spaces.'**
  String get passwordWhitespace;

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get passwordMismatch;

  /// No description provided for @displayNameLength.
  ///
  /// In en, this message translates to:
  /// **'Display name must contain 2 to 120 characters.'**
  String get displayNameLength;

  /// No description provided for @invalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'The email or password is incorrect.'**
  String get invalidCredentials;

  /// No description provided for @emailAlreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'That email is already registered.'**
  String get emailAlreadyRegistered;

  /// No description provided for @authenticationFailed.
  ///
  /// In en, this message translates to:
  /// **'Authentication could not be completed. Check the local server and try again.'**
  String get authenticationFailed;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get resetPasswordTitle;

  /// No description provided for @resetPasswordIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter your account email to request a reset code.'**
  String get resetPasswordIntro;

  /// No description provided for @sendResetCode.
  ///
  /// In en, this message translates to:
  /// **'Send reset code'**
  String get sendResetCode;

  /// No description provided for @requestAnotherResetCode.
  ///
  /// In en, this message translates to:
  /// **'Request another code'**
  String get requestAnotherResetCode;

  /// No description provided for @resetCodeSent.
  ///
  /// In en, this message translates to:
  /// **'If this email belongs to an active account, a reset code has been sent. Check your inbox and spam folder.'**
  String get resetCodeSent;

  /// No description provided for @resetCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'10-digit code'**
  String get resetCodeLabel;

  /// No description provided for @resetCodeInvalidFormat.
  ///
  /// In en, this message translates to:
  /// **'Enter the 10-digit code from your email.'**
  String get resetCodeInvalidFormat;

  /// No description provided for @newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPasswordLabel;

  /// No description provided for @resetPasswordAction.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPasswordAction;

  /// No description provided for @invalidResetCode.
  ///
  /// In en, this message translates to:
  /// **'The code is invalid or has expired. Request a new one and try again.'**
  String get invalidResetCode;

  /// No description provided for @resetEmailUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Email delivery is not configured on the server yet.'**
  String get resetEmailUnavailable;

  /// No description provided for @resetPasswordSuccess.
  ///
  /// In en, this message translates to:
  /// **'Your password has been changed. Sign in with your new password.'**
  String get resetPasswordSuccess;

  /// No description provided for @plannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Study planner'**
  String get plannerTitle;

  /// No description provided for @plannerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Plan a little, learn a lot.'**
  String get plannerSubtitle;

  /// No description provided for @plannerToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get plannerToday;

  /// No description provided for @plannerWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get plannerWeek;

  /// No description provided for @plannerOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get plannerOverdue;

  /// No description provided for @plannerCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get plannerCompleted;

  /// No description provided for @plannerStudyTime.
  ///
  /// In en, this message translates to:
  /// **'Study time this week'**
  String get plannerStudyTime;

  /// No description provided for @plannerWeeklyProgress.
  ///
  /// In en, this message translates to:
  /// **'Weekly progress'**
  String get plannerWeeklyProgress;

  /// No description provided for @plannerTaskCount.
  ///
  /// In en, this message translates to:
  /// **'{completed} of {total} tasks'**
  String plannerTaskCount(int completed, int total);

  /// No description provided for @plannerMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String plannerMinutes(int count);

  /// No description provided for @plannerAddTask.
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get plannerAddTask;

  /// No description provided for @plannerEditTask.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get plannerEditTask;

  /// No description provided for @plannerTaskTitle.
  ///
  /// In en, this message translates to:
  /// **'Task title'**
  String get plannerTaskTitle;

  /// No description provided for @plannerTaskNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get plannerTaskNotes;

  /// No description provided for @plannerSubject.
  ///
  /// In en, this message translates to:
  /// **'Subject (optional)'**
  String get plannerSubject;

  /// No description provided for @plannerChapter.
  ///
  /// In en, this message translates to:
  /// **'Chapter (optional)'**
  String get plannerChapter;

  /// No description provided for @plannerNoSubject.
  ///
  /// In en, this message translates to:
  /// **'No subject'**
  String get plannerNoSubject;

  /// No description provided for @plannerNoChapter.
  ///
  /// In en, this message translates to:
  /// **'No chapter'**
  String get plannerNoChapter;

  /// No description provided for @plannerPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get plannerPriority;

  /// No description provided for @plannerLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get plannerLow;

  /// No description provided for @plannerNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get plannerNormal;

  /// No description provided for @plannerHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get plannerHigh;

  /// No description provided for @plannerEstimate.
  ///
  /// In en, this message translates to:
  /// **'Estimated minutes'**
  String get plannerEstimate;

  /// No description provided for @plannerDueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get plannerDueDate;

  /// No description provided for @plannerSave.
  ///
  /// In en, this message translates to:
  /// **'Save task'**
  String get plannerSave;

  /// No description provided for @plannerCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get plannerCancel;

  /// No description provided for @plannerDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete task'**
  String get plannerDelete;

  /// No description provided for @plannerDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this task? Recorded study time will be kept.'**
  String get plannerDeleteConfirm;

  /// No description provided for @plannerNoTasks.
  ///
  /// In en, this message translates to:
  /// **'No tasks here yet.'**
  String get plannerNoTasks;

  /// No description provided for @plannerLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your study plan. Try again.'**
  String get plannerLoadFailed;

  /// No description provided for @plannerSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the task. Check the fields and try again.'**
  String get plannerSaveFailed;

  /// No description provided for @plannerActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not complete that action. Try again.'**
  String get plannerActionFailed;

  /// No description provided for @plannerStartStudy.
  ///
  /// In en, this message translates to:
  /// **'Start studying'**
  String get plannerStartStudy;

  /// No description provided for @plannerStopStudy.
  ///
  /// In en, this message translates to:
  /// **'Stop session'**
  String get plannerStopStudy;

  /// No description provided for @plannerActiveSession.
  ///
  /// In en, this message translates to:
  /// **'Study session in progress'**
  String get plannerActiveSession;

  /// No description provided for @plannerLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get plannerLoadMore;

  /// No description provided for @plannerPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous date'**
  String get plannerPrevious;

  /// No description provided for @plannerNext.
  ///
  /// In en, this message translates to:
  /// **'Next date'**
  String get plannerNext;

  /// No description provided for @plannerSubjectLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load subjects.'**
  String get plannerSubjectLoadFailed;

  /// No description provided for @plannerChapterLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load chapters.'**
  String get plannerChapterLoadFailed;

  /// No description provided for @backToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get backToSignIn;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Your profile'**
  String get profileTitle;

  /// No description provided for @profileSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile & Settings'**
  String get profileSettingsTitle;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit account information'**
  String get editProfile;

  /// No description provided for @changeProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change profile photo'**
  String get changeProfilePhoto;

  /// No description provided for @profilePhotoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Choose a profile photo smaller than 5 MB.'**
  String get profilePhotoTooLarge;

  /// No description provided for @profilePhotoInvalid.
  ///
  /// In en, this message translates to:
  /// **'Choose a PNG or JPEG profile photo.'**
  String get profilePhotoInvalid;

  /// No description provided for @profilePhotoUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'The profile photo could not be uploaded. Try again.'**
  String get profilePhotoUploadFailed;

  /// No description provided for @languageDirection.
  ///
  /// In en, this message translates to:
  /// **'Language and direction'**
  String get languageDirection;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @lightMode.
  ///
  /// In en, this message translates to:
  /// **'Light mode'**
  String get lightMode;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get darkMode;

  /// No description provided for @systemMode.
  ///
  /// In en, this message translates to:
  /// **'Use device setting'**
  String get systemMode;

  /// No description provided for @quizReviewLesson.
  ///
  /// In en, this message translates to:
  /// **'Review lesson'**
  String get quizReviewLesson;

  /// No description provided for @quizAdditionalPractice.
  ///
  /// In en, this message translates to:
  /// **'Additional practice'**
  String get quizAdditionalPractice;

  /// No description provided for @accountSecurity.
  ///
  /// In en, this message translates to:
  /// **'Account and security'**
  String get accountSecurity;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @sessionSecurity.
  ///
  /// In en, this message translates to:
  /// **'Manage sessions'**
  String get sessionSecurity;

  /// No description provided for @currentSessionTitle.
  ///
  /// In en, this message translates to:
  /// **'Your current session'**
  String get currentSessionTitle;

  /// No description provided for @currentSessionBody.
  ///
  /// In en, this message translates to:
  /// **'This device keeps your refresh credential in secure storage. Logging out revokes the active session.'**
  String get currentSessionBody;

  /// No description provided for @manageSessionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage sessions'**
  String get manageSessionsTitle;

  /// No description provided for @activeSessions.
  ///
  /// In en, this message translates to:
  /// **'Active sessions'**
  String get activeSessions;

  /// No description provided for @sessionsSecurityNotice.
  ///
  /// In en, this message translates to:
  /// **'Keep track of devices connected to your account to protect it and avoid conflicts during exams.'**
  String get sessionsSecurityNotice;

  /// No description provided for @currentDeviceSection.
  ///
  /// In en, this message translates to:
  /// **'Current device'**
  String get currentDeviceSection;

  /// No description provided for @otherDevicesCount.
  ///
  /// In en, this message translates to:
  /// **'Other devices ({count})'**
  String otherDevicesCount(int count);

  /// No description provided for @currentDeviceActive.
  ///
  /// In en, this message translates to:
  /// **'This device • Active now'**
  String get currentDeviceActive;

  /// No description provided for @currentDevice.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get currentDevice;

  /// No description provided for @sessionCount.
  ///
  /// In en, this message translates to:
  /// **'{count} active'**
  String sessionCount(int count);

  /// No description provided for @sessionLastActiveNow.
  ///
  /// In en, this message translates to:
  /// **'Active now'**
  String get sessionLastActiveNow;

  /// No description provided for @sessionLastActiveMinutes.
  ///
  /// In en, this message translates to:
  /// **'Active {count} min ago'**
  String sessionLastActiveMinutes(int count);

  /// No description provided for @sessionLastActiveHours.
  ///
  /// In en, this message translates to:
  /// **'Active {count} h ago'**
  String sessionLastActiveHours(int count);

  /// No description provided for @sessionLastActiveDays.
  ///
  /// In en, this message translates to:
  /// **'Active {count} d ago'**
  String sessionLastActiveDays(int count);

  /// No description provided for @revokeSession.
  ///
  /// In en, this message translates to:
  /// **'End session'**
  String get revokeSession;

  /// No description provided for @revokeOtherSessions.
  ///
  /// In en, this message translates to:
  /// **'Log out of all other devices'**
  String get revokeOtherSessions;

  /// No description provided for @endSessionQuestion.
  ///
  /// In en, this message translates to:
  /// **'End session on {deviceName}?'**
  String endSessionQuestion(String deviceName);

  /// No description provided for @endOtherSessionsQuestion.
  ///
  /// In en, this message translates to:
  /// **'End all other sessions?'**
  String get endOtherSessionsQuestion;

  /// No description provided for @endSessionExplanation.
  ///
  /// In en, this message translates to:
  /// **'This device will be signed out immediately. Your current device and local calculator history will not be affected.'**
  String get endSessionExplanation;

  /// No description provided for @endOtherSessionsExplanation.
  ///
  /// In en, this message translates to:
  /// **'All other devices connected to your account will be signed out immediately. This device and local calculator history will not be affected.'**
  String get endOtherSessionsExplanation;

  /// No description provided for @confirmEndSession.
  ///
  /// In en, this message translates to:
  /// **'Confirm end'**
  String get confirmEndSession;

  /// No description provided for @confirmRevokeSession.
  ///
  /// In en, this message translates to:
  /// **'Log out {deviceName}? That device will need to sign in again.'**
  String confirmRevokeSession(String deviceName);

  /// No description provided for @confirmRevokeOtherSessions.
  ///
  /// In en, this message translates to:
  /// **'Log out every other device? Your current session will stay active.'**
  String get confirmRevokeOtherSessions;

  /// No description provided for @sessionRevoked.
  ///
  /// In en, this message translates to:
  /// **'Session ended successfully'**
  String get sessionRevoked;

  /// No description provided for @otherSessionsRevoked.
  ///
  /// In en, this message translates to:
  /// **'Other sessions ended successfully'**
  String get otherSessionsRevoked;

  /// No description provided for @onlyCurrentSession.
  ///
  /// In en, this message translates to:
  /// **'No other devices are connected to your account right now.'**
  String get onlyCurrentSession;

  /// No description provided for @sessionsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load active sessions.'**
  String get sessionsLoadFailed;

  /// No description provided for @sessionActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update sessions. Try again.'**
  String get sessionActionFailed;

  /// No description provided for @sessionEndedBySecurity.
  ///
  /// In en, this message translates to:
  /// **'This session was ended from another device or by an administrator. Sign in again to continue.'**
  String get sessionEndedBySecurity;

  /// No description provided for @welcomeUser.
  ///
  /// In en, this message translates to:
  /// **'Welcome, {name}'**
  String welcomeUser(String name);

  /// No description provided for @studentRole.
  ///
  /// In en, this message translates to:
  /// **'Student'**
  String get studentRole;

  /// No description provided for @adminRole.
  ///
  /// In en, this message translates to:
  /// **'Administrator'**
  String get adminRole;

  /// No description provided for @uiLanguage.
  ///
  /// In en, this message translates to:
  /// **'Application language'**
  String get uiLanguage;

  /// No description provided for @contentLanguage.
  ///
  /// In en, this message translates to:
  /// **'Educational content language'**
  String get contentLanguage;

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

  /// No description provided for @saveProfile.
  ///
  /// In en, this message translates to:
  /// **'Save profile'**
  String get saveProfile;

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated.'**
  String get profileUpdated;

  /// No description provided for @profileUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'The profile could not be updated. Try again.'**
  String get profileUpdateFailed;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @subjectsTitle.
  ///
  /// In en, this message translates to:
  /// **'Subjects'**
  String get subjectsTitle;

  /// No description provided for @subjectsHeroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a subject and continue your learning journey.'**
  String get subjectsHeroSubtitle;

  /// No description provided for @homeNavigation.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeNavigation;

  /// No description provided for @homeProgressSnapshot.
  ///
  /// In en, this message translates to:
  /// **'Progress snapshot'**
  String get homeProgressSnapshot;

  /// No description provided for @homeTodayTasks.
  ///
  /// In en, this message translates to:
  /// **'Today\'s tasks'**
  String get homeTodayTasks;

  /// No description provided for @homeNoTasks.
  ///
  /// In en, this message translates to:
  /// **'No study tasks are scheduled for today.'**
  String get homeNoTasks;

  /// No description provided for @homeStudyTools.
  ///
  /// In en, this message translates to:
  /// **'Study tools'**
  String get homeStudyTools;

  /// No description provided for @homeViewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get homeViewAll;

  /// No description provided for @exploreTitle.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get exploreTitle;

  /// No description provided for @exploreHeroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find books, summaries, and lessons made for your learning goals.'**
  String get exploreHeroSubtitle;

  /// No description provided for @libraryTitle.
  ///
  /// In en, this message translates to:
  /// **'My library'**
  String get libraryTitle;

  /// No description provided for @chaptersTitle.
  ///
  /// In en, this message translates to:
  /// **'Chapters'**
  String get chaptersTitle;

  /// No description provided for @subjectContentTitle.
  ///
  /// In en, this message translates to:
  /// **'Educational content'**
  String get subjectContentTitle;

  /// No description provided for @booksTitle.
  ///
  /// In en, this message translates to:
  /// **'Books'**
  String get booksTitle;

  /// No description provided for @summariesTitle.
  ///
  /// In en, this message translates to:
  /// **'Summaries'**
  String get summariesTitle;

  /// No description provided for @lessonsTitle.
  ///
  /// In en, this message translates to:
  /// **'Lessons'**
  String get lessonsTitle;

  /// No description provided for @favoritesTitle.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favoritesTitle;

  /// No description provided for @recentTitle.
  ///
  /// In en, this message translates to:
  /// **'Recently viewed'**
  String get recentTitle;

  /// No description provided for @documentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get documentsTitle;

  /// No description provided for @contentDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Content details'**
  String get contentDetailsTitle;

  /// No description provided for @searchContent.
  ///
  /// In en, this message translates to:
  /// **'Search educational content'**
  String get searchContent;

  /// No description provided for @searchAction.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchAction;

  /// No description provided for @allContent.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allContent;

  /// No description provided for @categoryFilter.
  ///
  /// In en, this message translates to:
  /// **'Educational category'**
  String get categoryFilter;

  /// No description provided for @allCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get allCategories;

  /// No description provided for @noSubjects.
  ///
  /// In en, this message translates to:
  /// **'No published subjects are available yet.'**
  String get noSubjects;

  /// No description provided for @noChapters.
  ///
  /// In en, this message translates to:
  /// **'This subject has no published chapters.'**
  String get noChapters;

  /// No description provided for @noContent.
  ///
  /// In en, this message translates to:
  /// **'No published content is available here.'**
  String get noContent;

  /// No description provided for @noLessons.
  ///
  /// In en, this message translates to:
  /// **'This chapter has no published lessons.'**
  String get noLessons;

  /// No description provided for @noSearchResults.
  ///
  /// In en, this message translates to:
  /// **'No content matches your search and filters.'**
  String get noSearchResults;

  /// No description provided for @emptyLibrary.
  ///
  /// In en, this message translates to:
  /// **'Your favorites and reading history are empty.'**
  String get emptyLibrary;

  /// No description provided for @noFavorites.
  ///
  /// In en, this message translates to:
  /// **'You have not added any books or summaries to favorites.'**
  String get noFavorites;

  /// No description provided for @noRecent.
  ///
  /// In en, this message translates to:
  /// **'You have not opened any educational content yet.'**
  String get noRecent;

  /// No description provided for @loadingContent.
  ///
  /// In en, this message translates to:
  /// **'Loading educational content'**
  String get loadingContent;

  /// No description provided for @contentLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Educational content could not be loaded. Try again.'**
  String get contentLoadFailed;

  /// No description provided for @addFavorite.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get addFavorite;

  /// No description provided for @removeFavorite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get removeFavorite;

  /// No description provided for @bookType.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get bookType;

  /// No description provided for @summaryType.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get summaryType;

  /// No description provided for @lessonType.
  ///
  /// In en, this message translates to:
  /// **'Lesson'**
  String get lessonType;

  /// No description provided for @textAvailable.
  ///
  /// In en, this message translates to:
  /// **'Text is available in this PDF'**
  String get textAvailable;

  /// No description provided for @scannedDocument.
  ///
  /// In en, this message translates to:
  /// **'Text is not available; this may be a scanned PDF'**
  String get scannedDocument;

  /// No description provided for @documentPages.
  ///
  /// In en, this message translates to:
  /// **'{pageCount} pages • {locale}'**
  String documentPages(int pageCount, String locale);

  /// No description provided for @openDocument.
  ///
  /// In en, this message translates to:
  /// **'Open PDF'**
  String get openDocument;

  /// No description provided for @loadingDocument.
  ///
  /// In en, this message translates to:
  /// **'Loading PDF securely'**
  String get loadingDocument;

  /// No description provided for @documentLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The PDF could not be opened. It may be invalid, unavailable, or you may not have access.'**
  String get documentLoadFailed;

  /// No description provided for @previousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get previousPage;

  /// No description provided for @nextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get nextPage;

  /// No description provided for @pageIndicator.
  ///
  /// In en, this message translates to:
  /// **'Page {current} of {total}'**
  String pageIndicator(int current, int total);

  /// No description provided for @practicePositionCompact.
  ///
  /// In en, this message translates to:
  /// **'{current} / {total}'**
  String practicePositionCompact(int current, int total);

  /// No description provided for @zoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get zoomIn;

  /// No description provided for @zoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get zoomOut;

  /// No description provided for @searchDocument.
  ///
  /// In en, this message translates to:
  /// **'Search in PDF'**
  String get searchDocument;

  /// No description provided for @searchUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Text search is unavailable for this PDF.'**
  String get searchUnavailable;

  /// No description provided for @searchMatches.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String searchMatches(int current, int total);

  /// No description provided for @addPageBookmark.
  ///
  /// In en, this message translates to:
  /// **'Bookmark this page'**
  String get addPageBookmark;

  /// No description provided for @removePageBookmark.
  ///
  /// In en, this message translates to:
  /// **'Remove this page bookmark'**
  String get removePageBookmark;

  /// No description provided for @pageBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Page bookmarks'**
  String get pageBookmarks;

  /// No description provided for @noPageBookmarks.
  ///
  /// In en, this message translates to:
  /// **'No bookmarked pages yet.'**
  String get noPageBookmarks;

  /// No description provided for @readingProgress.
  ///
  /// In en, this message translates to:
  /// **'Reading progress: {percentage}%'**
  String readingProgress(int percentage);

  /// No description provided for @readingPercent.
  ///
  /// In en, this message translates to:
  /// **'{percentage}%'**
  String readingPercent(int percentage);

  /// No description provided for @pageLabel.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String pageLabel(int page);

  /// No description provided for @readingStateSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Your reading state could not be saved. Try again.'**
  String get readingStateSaveFailed;

  /// No description provided for @calculatorTitle.
  ///
  /// In en, this message translates to:
  /// **'Calculator'**
  String get calculatorTitle;

  /// No description provided for @calculatorMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get calculatorMode;

  /// No description provided for @calculatorShiftKey.
  ///
  /// In en, this message translates to:
  /// **'SHIFT'**
  String get calculatorShiftKey;

  /// No description provided for @calculatorAlphaKey.
  ///
  /// In en, this message translates to:
  /// **'ALPHA'**
  String get calculatorAlphaKey;

  /// No description provided for @basicMode.
  ///
  /// In en, this message translates to:
  /// **'Basic'**
  String get basicMode;

  /// No description provided for @scientificMode.
  ///
  /// In en, this message translates to:
  /// **'Scientific'**
  String get scientificMode;

  /// No description provided for @fractionsMode.
  ///
  /// In en, this message translates to:
  /// **'Fractions'**
  String get fractionsMode;

  /// No description provided for @complexMode.
  ///
  /// In en, this message translates to:
  /// **'Complex'**
  String get complexMode;

  /// No description provided for @statisticsMode.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statisticsMode;

  /// No description provided for @equationsMode.
  ///
  /// In en, this message translates to:
  /// **'Equations'**
  String get equationsMode;

  /// No description provided for @polynomialMode.
  ///
  /// In en, this message translates to:
  /// **'Polynomials'**
  String get polynomialMode;

  /// No description provided for @matricesMode.
  ///
  /// In en, this message translates to:
  /// **'Matrices'**
  String get matricesMode;

  /// No description provided for @vectorsMode.
  ///
  /// In en, this message translates to:
  /// **'Vectors'**
  String get vectorsMode;

  /// No description provided for @numericalMode.
  ///
  /// In en, this message translates to:
  /// **'Numerical'**
  String get numericalMode;

  /// No description provided for @expressionLabel.
  ///
  /// In en, this message translates to:
  /// **'Expression'**
  String get expressionLabel;

  /// No description provided for @resultLabel.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get resultLabel;

  /// No description provided for @calculateAction.
  ///
  /// In en, this message translates to:
  /// **'Calculate'**
  String get calculateAction;

  /// No description provided for @clearAction.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearAction;

  /// No description provided for @deleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete last character'**
  String get deleteAction;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'Calculation history'**
  String get historyTitle;

  /// No description provided for @emptyHistory.
  ///
  /// In en, this message translates to:
  /// **'No calculations in this session yet.'**
  String get emptyHistory;

  /// No description provided for @degreesLabel.
  ///
  /// In en, this message translates to:
  /// **'Degrees'**
  String get degreesLabel;

  /// No description provided for @radiansLabel.
  ///
  /// In en, this message translates to:
  /// **'Radians'**
  String get radiansLabel;

  /// No description provided for @automaticDisplay.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get automaticDisplay;

  /// No description provided for @decimalDisplay.
  ///
  /// In en, this message translates to:
  /// **'Decimal'**
  String get decimalDisplay;

  /// No description provided for @scientificDisplay.
  ///
  /// In en, this message translates to:
  /// **'Scientific'**
  String get scientificDisplay;

  /// No description provided for @improperFraction.
  ///
  /// In en, this message translates to:
  /// **'Improper'**
  String get improperFraction;

  /// No description provided for @mixedFraction.
  ///
  /// In en, this message translates to:
  /// **'Mixed'**
  String get mixedFraction;

  /// No description provided for @calculatorInvalidExpression.
  ///
  /// In en, this message translates to:
  /// **'Check the expression and try again.'**
  String get calculatorInvalidExpression;

  /// No description provided for @calculatorDivisionByZero.
  ///
  /// In en, this message translates to:
  /// **'Division by zero is undefined.'**
  String get calculatorDivisionByZero;

  /// No description provided for @calculatorDomainError.
  ///
  /// In en, this message translates to:
  /// **'That value is outside the operation\'s valid domain.'**
  String get calculatorDomainError;

  /// No description provided for @calculatorOverflow.
  ///
  /// In en, this message translates to:
  /// **'The result is too large or is not finite.'**
  String get calculatorOverflow;

  /// No description provided for @calculatorInvalidDimensions.
  ///
  /// In en, this message translates to:
  /// **'The entered dimensions are not valid for this operation.'**
  String get calculatorInvalidDimensions;

  /// No description provided for @calculatorSingularMatrix.
  ///
  /// In en, this message translates to:
  /// **'This matrix is singular and has no inverse.'**
  String get calculatorSingularMatrix;

  /// No description provided for @calculatorInvalidEquation.
  ///
  /// In en, this message translates to:
  /// **'The equation data is invalid or has no unique local solution.'**
  String get calculatorInvalidEquation;

  /// No description provided for @calculatorConvergenceError.
  ///
  /// In en, this message translates to:
  /// **'The numerical method did not converge.'**
  String get calculatorConvergenceError;

  /// No description provided for @calculatorUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This operation is not supported.'**
  String get calculatorUnsupported;

  /// No description provided for @calculatorServerFailed.
  ///
  /// In en, this message translates to:
  /// **'The exact solver could not complete the request. Check the local server and input.'**
  String get calculatorServerFailed;

  /// No description provided for @datasetXLabel.
  ///
  /// In en, this message translates to:
  /// **'X values'**
  String get datasetXLabel;

  /// No description provided for @datasetYLabel.
  ///
  /// In en, this message translates to:
  /// **'Y values (optional for regression)'**
  String get datasetYLabel;

  /// No description provided for @datasetHint.
  ///
  /// In en, this message translates to:
  /// **'Example: 1, 2, 3, 4'**
  String get datasetHint;

  /// No description provided for @oneVariableStats.
  ///
  /// In en, this message translates to:
  /// **'One-variable statistics'**
  String get oneVariableStats;

  /// No description provided for @linearRegressionAction.
  ///
  /// In en, this message translates to:
  /// **'Linear regression'**
  String get linearRegressionAction;

  /// No description provided for @countLabel.
  ///
  /// In en, this message translates to:
  /// **'Count'**
  String get countLabel;

  /// No description provided for @sumLabel.
  ///
  /// In en, this message translates to:
  /// **'Sum'**
  String get sumLabel;

  /// No description provided for @meanLabel.
  ///
  /// In en, this message translates to:
  /// **'Mean'**
  String get meanLabel;

  /// No description provided for @medianLabel.
  ///
  /// In en, this message translates to:
  /// **'Median'**
  String get medianLabel;

  /// No description provided for @populationVarianceLabel.
  ///
  /// In en, this message translates to:
  /// **'Population variance'**
  String get populationVarianceLabel;

  /// No description provided for @sampleVarianceLabel.
  ///
  /// In en, this message translates to:
  /// **'Sample variance'**
  String get sampleVarianceLabel;

  /// No description provided for @populationDeviationLabel.
  ///
  /// In en, this message translates to:
  /// **'Population standard deviation'**
  String get populationDeviationLabel;

  /// No description provided for @sampleDeviationLabel.
  ///
  /// In en, this message translates to:
  /// **'Sample standard deviation'**
  String get sampleDeviationLabel;

  /// No description provided for @minimumLabel.
  ///
  /// In en, this message translates to:
  /// **'Minimum'**
  String get minimumLabel;

  /// No description provided for @maximumLabel.
  ///
  /// In en, this message translates to:
  /// **'Maximum'**
  String get maximumLabel;

  /// No description provided for @slopeLabel.
  ///
  /// In en, this message translates to:
  /// **'Slope'**
  String get slopeLabel;

  /// No description provided for @interceptLabel.
  ///
  /// In en, this message translates to:
  /// **'Intercept'**
  String get interceptLabel;

  /// No description provided for @correlationLabel.
  ///
  /// In en, this message translates to:
  /// **'Correlation'**
  String get correlationLabel;

  /// No description provided for @matrixALabel.
  ///
  /// In en, this message translates to:
  /// **'Matrix A'**
  String get matrixALabel;

  /// No description provided for @matrixBLabel.
  ///
  /// In en, this message translates to:
  /// **'Matrix B'**
  String get matrixBLabel;

  /// No description provided for @matrixHint.
  ///
  /// In en, this message translates to:
  /// **'Rows use semicolons; values use commas. Example: 1,2;3,4'**
  String get matrixHint;

  /// No description provided for @operationLabel.
  ///
  /// In en, this message translates to:
  /// **'Operation'**
  String get operationLabel;

  /// No description provided for @addOperation.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addOperation;

  /// No description provided for @subtractOperation.
  ///
  /// In en, this message translates to:
  /// **'Subtract'**
  String get subtractOperation;

  /// No description provided for @multiplyOperation.
  ///
  /// In en, this message translates to:
  /// **'Multiply'**
  String get multiplyOperation;

  /// No description provided for @determinantOperation.
  ///
  /// In en, this message translates to:
  /// **'Determinant of A'**
  String get determinantOperation;

  /// No description provided for @inverseOperation.
  ///
  /// In en, this message translates to:
  /// **'Inverse of A'**
  String get inverseOperation;

  /// No description provided for @transposeOperation.
  ///
  /// In en, this message translates to:
  /// **'Transpose A'**
  String get transposeOperation;

  /// No description provided for @vectorALabel.
  ///
  /// In en, this message translates to:
  /// **'Vector A'**
  String get vectorALabel;

  /// No description provided for @vectorBLabel.
  ///
  /// In en, this message translates to:
  /// **'Vector B'**
  String get vectorBLabel;

  /// No description provided for @vectorHint.
  ///
  /// In en, this message translates to:
  /// **'Enter 2 or 3 components separated by commas'**
  String get vectorHint;

  /// No description provided for @dotProductOperation.
  ///
  /// In en, this message translates to:
  /// **'Dot product'**
  String get dotProductOperation;

  /// No description provided for @crossProductOperation.
  ///
  /// In en, this message translates to:
  /// **'Cross product'**
  String get crossProductOperation;

  /// No description provided for @magnitudeOperation.
  ///
  /// In en, this message translates to:
  /// **'Magnitude of A'**
  String get magnitudeOperation;

  /// No description provided for @polynomialCoefficientsLabel.
  ///
  /// In en, this message translates to:
  /// **'Coefficients'**
  String get polynomialCoefficientsLabel;

  /// No description provided for @polynomialCoefficientsHint.
  ///
  /// In en, this message translates to:
  /// **'Highest degree first. Example: 1, -5, 6'**
  String get polynomialCoefficientsHint;

  /// No description provided for @variableLabel.
  ///
  /// In en, this message translates to:
  /// **'Variable'**
  String get variableLabel;

  /// No description provided for @exactSolverNotice.
  ///
  /// In en, this message translates to:
  /// **'Exact roots are calculated by the authenticated local server.'**
  String get exactSolverNotice;

  /// No description provided for @equationRowsLabel.
  ///
  /// In en, this message translates to:
  /// **'Augmented equation rows'**
  String get equationRowsLabel;

  /// No description provided for @equationRowsHint.
  ///
  /// In en, this message translates to:
  /// **'Example: 2,1,5;1,-1,1'**
  String get equationRowsHint;

  /// No description provided for @variablesLabel.
  ///
  /// In en, this message translates to:
  /// **'Variables'**
  String get variablesLabel;

  /// No description provided for @variablesHint.
  ///
  /// In en, this message translates to:
  /// **'Example: x,y'**
  String get variablesHint;

  /// No description provided for @numericalExpressionHint.
  ///
  /// In en, this message translates to:
  /// **'Use x as the variable. Example: sin(x)'**
  String get numericalExpressionHint;

  /// No description provided for @derivativeOperation.
  ///
  /// In en, this message translates to:
  /// **'Derivative at x'**
  String get derivativeOperation;

  /// No description provided for @integralOperation.
  ///
  /// In en, this message translates to:
  /// **'Simpson integral'**
  String get integralOperation;

  /// No description provided for @rootOperation.
  ///
  /// In en, this message translates to:
  /// **'Bisection root'**
  String get rootOperation;

  /// No description provided for @pointLabel.
  ///
  /// In en, this message translates to:
  /// **'Point x'**
  String get pointLabel;

  /// No description provided for @lowerBoundLabel.
  ///
  /// In en, this message translates to:
  /// **'Lower bound'**
  String get lowerBoundLabel;

  /// No description provided for @upperBoundLabel.
  ///
  /// In en, this message translates to:
  /// **'Upper bound'**
  String get upperBoundLabel;

  /// No description provided for @sessionHistoryNotice.
  ///
  /// In en, this message translates to:
  /// **'History is kept only for this open app session.'**
  String get sessionHistoryNotice;

  /// No description provided for @assistantTitle.
  ///
  /// In en, this message translates to:
  /// **'da7hee7'**
  String get assistantTitle;

  /// No description provided for @assistantWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to da7hee7'**
  String get assistantWelcome;

  /// No description provided for @assistantWelcomeDescription.
  ///
  /// In en, this message translates to:
  /// **'Your study companion for explanations, summaries, and questions'**
  String get assistantWelcomeDescription;

  /// No description provided for @assistantHistory.
  ///
  /// In en, this message translates to:
  /// **'Previous conversations'**
  String get assistantHistory;

  /// No description provided for @assistantHistorySearch.
  ///
  /// In en, this message translates to:
  /// **'Search your conversations...'**
  String get assistantHistorySearch;

  /// No description provided for @assistantToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get assistantToday;

  /// No description provided for @assistantThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get assistantThisWeek;

  /// No description provided for @assistantEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get assistantEarlier;

  /// No description provided for @assistantExplainPrompt.
  ///
  /// In en, this message translates to:
  /// **'Explain a lesson simply'**
  String get assistantExplainPrompt;

  /// No description provided for @assistantSummarizePrompt.
  ///
  /// In en, this message translates to:
  /// **'Summarize a chapter in points'**
  String get assistantSummarizePrompt;

  /// No description provided for @assistantSolvePrompt.
  ///
  /// In en, this message translates to:
  /// **'Solve a problem step by step'**
  String get assistantSolvePrompt;

  /// No description provided for @assistantReviewPrompt.
  ///
  /// In en, this message translates to:
  /// **'Give me a quick review'**
  String get assistantReviewPrompt;

  /// No description provided for @assistantThinking.
  ///
  /// In en, this message translates to:
  /// **'da7hee7 is preparing an explanation...'**
  String get assistantThinking;

  /// No description provided for @assistantFollowupPractice.
  ///
  /// In en, this message translates to:
  /// **'Give me a practice question'**
  String get assistantFollowupPractice;

  /// No description provided for @assistantFollowupSimpler.
  ///
  /// In en, this message translates to:
  /// **'Explain with a simpler example'**
  String get assistantFollowupSimpler;

  /// No description provided for @assistantSaveNote.
  ///
  /// In en, this message translates to:
  /// **'Save to my notes'**
  String get assistantSaveNote;

  /// No description provided for @assistantSaveWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Save to personal space'**
  String get assistantSaveWorkspace;

  /// No description provided for @assistantSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to your personal space.'**
  String get assistantSaved;

  /// No description provided for @assistantSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Related educational source'**
  String get assistantSourceTitle;

  /// No description provided for @assistantOpenPage.
  ///
  /// In en, this message translates to:
  /// **'Open page {page} in PDF reader'**
  String assistantOpenPage(int page);

  /// No description provided for @assistantSourceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This source cannot be opened as a PDF.'**
  String get assistantSourceUnavailable;

  /// No description provided for @assistantMessageHintNew.
  ///
  /// In en, this message translates to:
  /// **'Ask da7hee7 about a lesson or problem...'**
  String get assistantMessageHintNew;

  /// No description provided for @assistantDescription.
  ///
  /// In en, this message translates to:
  /// **'Your AI study companion. Ask a question, understand ideas step by step, or summarize what you\'re studying.'**
  String get assistantDescription;

  /// No description provided for @assistantHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Conversation history'**
  String get assistantHistoryTitle;

  /// No description provided for @newConversation.
  ///
  /// In en, this message translates to:
  /// **'New conversation'**
  String get newConversation;

  /// No description provided for @newConversationTitle.
  ///
  /// In en, this message translates to:
  /// **'Start a conversation'**
  String get newConversationTitle;

  /// No description provided for @conversationTitleOptional.
  ///
  /// In en, this message translates to:
  /// **'Title (optional)'**
  String get conversationTitleOptional;

  /// No description provided for @conversationPurpose.
  ///
  /// In en, this message translates to:
  /// **'Learning goal'**
  String get conversationPurpose;

  /// No description provided for @purposeGeneral.
  ///
  /// In en, this message translates to:
  /// **'Ask a question'**
  String get purposeGeneral;

  /// No description provided for @purposeExplainConcept.
  ///
  /// In en, this message translates to:
  /// **'Explain a concept'**
  String get purposeExplainConcept;

  /// No description provided for @purposeSummarizeContent.
  ///
  /// In en, this message translates to:
  /// **'Summarize content'**
  String get purposeSummarizeContent;

  /// No description provided for @purposePracticeQuestions.
  ///
  /// In en, this message translates to:
  /// **'Generate practice questions'**
  String get purposePracticeQuestions;

  /// No description provided for @purposeExplainMistake.
  ///
  /// In en, this message translates to:
  /// **'Explain a mistake'**
  String get purposeExplainMistake;

  /// No description provided for @purposeMathSteps.
  ///
  /// In en, this message translates to:
  /// **'Step-by-step mathematics'**
  String get purposeMathSteps;

  /// No description provided for @purposeAnalyzeContent.
  ///
  /// In en, this message translates to:
  /// **'Analyze educational content'**
  String get purposeAnalyzeContent;

  /// No description provided for @createAction.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get createAction;

  /// No description provided for @cancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelAction;

  /// No description provided for @loadingConversations.
  ///
  /// In en, this message translates to:
  /// **'Loading conversations'**
  String get loadingConversations;

  /// No description provided for @noConversations.
  ///
  /// In en, this message translates to:
  /// **'Start your first conversation with da7hee7.'**
  String get noConversations;

  /// No description provided for @conversationHistoryFailed.
  ///
  /// In en, this message translates to:
  /// **'Conversation history could not be loaded.'**
  String get conversationHistoryFailed;

  /// No description provided for @conversationLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'This conversation could not be loaded.'**
  String get conversationLoadFailed;

  /// No description provided for @messageCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No messages} =1{1 message} other{{count} messages}}'**
  String messageCountLabel(int count);

  /// No description provided for @aiProviderUnavailable.
  ///
  /// In en, this message translates to:
  /// **'da7hee7 is unavailable right now'**
  String get aiProviderUnavailable;

  /// No description provided for @aiProviderUnavailableDetail.
  ///
  /// In en, this message translates to:
  /// **'Answers cannot be generated at the moment. Your conversation history is still available. Please try again later.'**
  String get aiProviderUnavailableDetail;

  /// No description provided for @noConversationMessages.
  ///
  /// In en, this message translates to:
  /// **'Ask the first question in this conversation.'**
  String get noConversationMessages;

  /// No description provided for @aiMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Type your educational question'**
  String get aiMessageHint;

  /// No description provided for @sendMessage.
  ///
  /// In en, this message translates to:
  /// **'Send message'**
  String get sendMessage;

  /// No description provided for @sendingMessage.
  ///
  /// In en, this message translates to:
  /// **'Generating a response'**
  String get sendingMessage;

  /// No description provided for @aiMessageRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a question before sending.'**
  String get aiMessageRequired;

  /// No description provided for @aiMessageTooLong.
  ///
  /// In en, this message translates to:
  /// **'A message cannot exceed 4000 characters.'**
  String get aiMessageTooLong;

  /// No description provided for @aiMessageSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Your question could not be sent. Please try again in a moment.'**
  String get aiMessageSendFailed;

  /// No description provided for @copyResponse.
  ///
  /// In en, this message translates to:
  /// **'Copy response'**
  String get copyResponse;

  /// No description provided for @responseCopied.
  ///
  /// In en, this message translates to:
  /// **'Response copied.'**
  String get responseCopied;

  /// No description provided for @clearConversation.
  ///
  /// In en, this message translates to:
  /// **'Clear conversation'**
  String get clearConversation;

  /// No description provided for @clearConversationQuestion.
  ///
  /// In en, this message translates to:
  /// **'Remove every message from this conversation? The conversation session will remain.'**
  String get clearConversationQuestion;

  /// No description provided for @keepConversation.
  ///
  /// In en, this message translates to:
  /// **'Keep messages'**
  String get keepConversation;

  /// No description provided for @conversationCleared.
  ///
  /// In en, this message translates to:
  /// **'Conversation cleared.'**
  String get conversationCleared;

  /// No description provided for @conversationClearFailed.
  ///
  /// In en, this message translates to:
  /// **'The conversation could not be cleared.'**
  String get conversationClearFailed;

  /// No description provided for @addContext.
  ///
  /// In en, this message translates to:
  /// **'Add context'**
  String get addContext;

  /// No description provided for @removeContext.
  ///
  /// In en, this message translates to:
  /// **'Remove context'**
  String get removeContext;

  /// No description provided for @contextLabel.
  ///
  /// In en, this message translates to:
  /// **'Context for the next question'**
  String get contextLabel;

  /// No description provided for @contextHint.
  ///
  /// In en, this message translates to:
  /// **'Paste a lesson or note for the assistant to explain, summarize, or analyze'**
  String get contextHint;

  /// No description provided for @contextOneMessageNotice.
  ///
  /// In en, this message translates to:
  /// **'This context is sent with the next question only and is not saved in conversation history.'**
  String get contextOneMessageNotice;

  /// No description provided for @studentContextLabel.
  ///
  /// In en, this message translates to:
  /// **'Student-provided context'**
  String get studentContextLabel;

  /// No description provided for @assistantDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'AI responses may contain mistakes. Verify important facts and calculations.'**
  String get assistantDisclaimer;

  /// No description provided for @chooseEducationalSources.
  ///
  /// In en, this message translates to:
  /// **'Choose educational sources'**
  String get chooseEducationalSources;

  /// No description provided for @wholeSubject.
  ///
  /// In en, this message translates to:
  /// **'Whole subject'**
  String get wholeSubject;

  /// No description provided for @selectedContent.
  ///
  /// In en, this message translates to:
  /// **'Selected content'**
  String get selectedContent;

  /// No description provided for @useSources.
  ///
  /// In en, this message translates to:
  /// **'Use sources'**
  String get useSources;

  /// No description provided for @ragUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Search within educational sources is unavailable right now. Please try again later.'**
  String get ragUnavailable;

  /// No description provided for @ragScopeLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Educational sources could not be loaded.'**
  String get ragScopeLoadFailed;

  /// No description provided for @ragInsufficientContext.
  ///
  /// In en, this message translates to:
  /// **'The selected educational sources do not contain enough relevant context for this question.'**
  String get ragInsufficientContext;

  /// No description provided for @sourceReferences.
  ///
  /// In en, this message translates to:
  /// **'Educational sources'**
  String get sourceReferences;

  /// No description provided for @sourceReferenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Source {order}'**
  String sourceReferenceLabel(int order);

  /// No description provided for @subjectScopeLabel.
  ///
  /// In en, this message translates to:
  /// **'Subject: {name}'**
  String subjectScopeLabel(String name);

  /// No description provided for @contentScopeLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} selected sources'**
  String contentScopeLabel(int count);

  /// No description provided for @askAboutContent.
  ///
  /// In en, this message translates to:
  /// **'Ask the assistant about this content'**
  String get askAboutContent;

  /// No description provided for @assistantConversationStartFailed.
  ///
  /// In en, this message translates to:
  /// **'A scoped assistant conversation could not be started.'**
  String get assistantConversationStartFailed;

  /// No description provided for @questionBankTitle.
  ///
  /// In en, this message translates to:
  /// **'Question bank'**
  String get questionBankTitle;

  /// No description provided for @questionBankSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Practice at your level and understand every answer with a clear explanation.'**
  String get questionBankSubtitle;

  /// No description provided for @questionBankLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Questions could not be loaded. Check the local server and try again.'**
  String get questionBankLoadFailed;

  /// No description provided for @noQuestionsMatch.
  ///
  /// In en, this message translates to:
  /// **'No published questions match these filters yet.'**
  String get noQuestionsMatch;

  /// No description provided for @allQuestionsLoaded.
  ///
  /// In en, this message translates to:
  /// **'You have reached the end of these questions.'**
  String get allQuestionsLoaded;

  /// No description provided for @loadMoreQuestions.
  ///
  /// In en, this message translates to:
  /// **'Load more questions'**
  String get loadMoreQuestions;

  /// No description provided for @filterQuestions.
  ///
  /// In en, this message translates to:
  /// **'Find the right practice'**
  String get filterQuestions;

  /// No description provided for @filterBySubject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get filterBySubject;

  /// No description provided for @filterByChapter.
  ///
  /// In en, this message translates to:
  /// **'Chapter'**
  String get filterByChapter;

  /// No description provided for @filterByDifficulty.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get filterByDifficulty;

  /// No description provided for @allDifficulties.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allDifficulties;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @difficultyEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get difficultyEasy;

  /// No description provided for @difficultyMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get difficultyMedium;

  /// No description provided for @difficultyHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get difficultyHard;

  /// No description provided for @questionTypeMultipleChoice.
  ///
  /// In en, this message translates to:
  /// **'Multiple choice'**
  String get questionTypeMultipleChoice;

  /// No description provided for @questionTypeTrueFalse.
  ///
  /// In en, this message translates to:
  /// **'True or false'**
  String get questionTypeTrueFalse;

  /// No description provided for @questionTypeNumerical.
  ///
  /// In en, this message translates to:
  /// **'Numerical'**
  String get questionTypeNumerical;

  /// No description provided for @questionTypeShortAnswer.
  ///
  /// In en, this message translates to:
  /// **'Short answer'**
  String get questionTypeShortAnswer;

  /// No description provided for @marksLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} marks'**
  String marksLabel(int count);

  /// No description provided for @practiceQuestion.
  ///
  /// In en, this message translates to:
  /// **'Practice question'**
  String get practiceQuestion;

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

  /// No description provided for @numericalAnswer.
  ///
  /// In en, this message translates to:
  /// **'Numerical answer'**
  String get numericalAnswer;

  /// No description provided for @shortAnswer.
  ///
  /// In en, this message translates to:
  /// **'Your short answer'**
  String get shortAnswer;

  /// No description provided for @answerHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your answer'**
  String get answerHint;

  /// No description provided for @answerRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose or enter an answer before submitting.'**
  String get answerRequired;

  /// No description provided for @submitAnswer.
  ///
  /// In en, this message translates to:
  /// **'Submit answer'**
  String get submitAnswer;

  /// No description provided for @practiceSubmitToCheck.
  ///
  /// In en, this message translates to:
  /// **'Submit answer to check'**
  String get practiceSubmitToCheck;

  /// No description provided for @practiceQuestionOf.
  ///
  /// In en, this message translates to:
  /// **'Question {current} of {total}'**
  String practiceQuestionOf(int current, int total);

  /// No description provided for @practiceQuestionNumber.
  ///
  /// In en, this message translates to:
  /// **'Question {current}'**
  String practiceQuestionNumber(int current);

  /// No description provided for @practiceCharacters.
  ///
  /// In en, this message translates to:
  /// **'{current} / {maximum} characters'**
  String practiceCharacters(int current, int maximum);

  /// No description provided for @practiceYourAnswer.
  ///
  /// In en, this message translates to:
  /// **'Your answer'**
  String get practiceYourAnswer;

  /// No description provided for @practiceModelAnswer.
  ///
  /// In en, this message translates to:
  /// **'Model answer'**
  String get practiceModelAnswer;

  /// No description provided for @practicePartiallyCorrect.
  ///
  /// In en, this message translates to:
  /// **'Partly correct'**
  String get practicePartiallyCorrect;

  /// No description provided for @practiceNeedsReview.
  ///
  /// In en, this message translates to:
  /// **'Needs review'**
  String get practiceNeedsReview;

  /// No description provided for @practiceDetailedExplanation.
  ///
  /// In en, this message translates to:
  /// **'Detailed explanation'**
  String get practiceDetailedExplanation;

  /// No description provided for @practiceSolutionSteps.
  ///
  /// In en, this message translates to:
  /// **'Solution steps'**
  String get practiceSolutionSteps;

  /// No description provided for @practiceSaveForReview.
  ///
  /// In en, this message translates to:
  /// **'Save for review'**
  String get practiceSaveForReview;

  /// No description provided for @practiceNextQuestion.
  ///
  /// In en, this message translates to:
  /// **'Next question'**
  String get practiceNextQuestion;

  /// No description provided for @practiceCalculator.
  ///
  /// In en, this message translates to:
  /// **'Calculator'**
  String get practiceCalculator;

  /// No description provided for @answerSubmissionFailed.
  ///
  /// In en, this message translates to:
  /// **'Your answer could not be checked. Try again.'**
  String get answerSubmissionFailed;

  /// No description provided for @correctAnswerResult.
  ///
  /// In en, this message translates to:
  /// **'Correct answer'**
  String get correctAnswerResult;

  /// No description provided for @incorrectAnswerResult.
  ///
  /// In en, this message translates to:
  /// **'Keep learning'**
  String get incorrectAnswerResult;

  /// No description provided for @correctAnswerLabel.
  ///
  /// In en, this message translates to:
  /// **'Correct answer'**
  String get correctAnswerLabel;

  /// No description provided for @explanationLabel.
  ///
  /// In en, this message translates to:
  /// **'Explanation'**
  String get explanationLabel;

  /// No description provided for @quizzesTitle.
  ///
  /// In en, this message translates to:
  /// **'Exams'**
  String get quizzesTitle;

  /// No description provided for @quizSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search exams...'**
  String get quizSearchHint;

  /// No description provided for @quizAllSubjects.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get quizAllSubjects;

  /// No description provided for @quizAvailableTab.
  ///
  /// In en, this message translates to:
  /// **'Available now'**
  String get quizAvailableTab;

  /// No description provided for @quizCompletedTab.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get quizCompletedTab;

  /// No description provided for @quizUpcomingTab.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get quizUpcomingTab;

  /// No description provided for @quizAvailableBadge.
  ///
  /// In en, this message translates to:
  /// **'Available now'**
  String get quizAvailableBadge;

  /// No description provided for @quizCompletedBadge.
  ///
  /// In en, this message translates to:
  /// **'Completed • {percentage}%'**
  String quizCompletedBadge(int percentage);

  /// No description provided for @quizUpcomingBadge.
  ///
  /// In en, this message translates to:
  /// **'Starts {when}'**
  String quizUpcomingBadge(String when);

  /// No description provided for @quizNotStartedYet.
  ///
  /// In en, this message translates to:
  /// **'This exam has not reached its scheduled start time.'**
  String get quizNotStartedYet;

  /// No description provided for @quizOnlineLabel.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get quizOnlineLabel;

  /// No description provided for @quizShowInstructions.
  ///
  /// In en, this message translates to:
  /// **'View instructions and start'**
  String get quizShowInstructions;

  /// No description provided for @quizReviewResult.
  ///
  /// In en, this message translates to:
  /// **'Review result'**
  String get quizReviewResult;

  /// No description provided for @quizNoCompleted.
  ///
  /// In en, this message translates to:
  /// **'You have not completed any exams yet.'**
  String get quizNoCompleted;

  /// No description provided for @quizNoUpcoming.
  ///
  /// In en, this message translates to:
  /// **'There are no scheduled exams right now.'**
  String get quizNoUpcoming;

  /// No description provided for @quizInstructionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Exam instructions'**
  String get quizInstructionsTitle;

  /// No description provided for @quizImportantInstructions.
  ///
  /// In en, this message translates to:
  /// **'Important instructions before starting'**
  String get quizImportantInstructions;

  /// No description provided for @quizInstructionTimer.
  ///
  /// In en, this message translates to:
  /// **'The timer starts immediately and cannot be paused.'**
  String get quizInstructionTimer;

  /// No description provided for @quizInstructionOnline.
  ///
  /// In en, this message translates to:
  /// **'A stable internet connection is required.'**
  String get quizInstructionOnline;

  /// No description provided for @quizInstructionDevice.
  ///
  /// In en, this message translates to:
  /// **'Only one active device may open this exam at a time.'**
  String get quizInstructionDevice;

  /// No description provided for @quizInstructionReview.
  ///
  /// In en, this message translates to:
  /// **'You can review questions before submitting answers.'**
  String get quizInstructionReview;

  /// No description provided for @quizInstructionsAgree.
  ///
  /// In en, this message translates to:
  /// **'I have read the instructions and am ready to start'**
  String get quizInstructionsAgree;

  /// No description provided for @quizStartNow.
  ///
  /// In en, this message translates to:
  /// **'Start exam now'**
  String get quizStartNow;

  /// No description provided for @quizOfflineAlert.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Connect to the internet and try again.'**
  String get quizOfflineAlert;

  /// No description provided for @quizOpenSessions.
  ///
  /// In en, this message translates to:
  /// **'Manage sessions'**
  String get quizOpenSessions;

  /// No description provided for @quizReviewLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the result. Try again.'**
  String get quizReviewLoadFailed;

  /// No description provided for @quizzesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Test your understanding with timed, secure assessments and learn from every result.'**
  String get quizzesSubtitle;

  /// No description provided for @browseQuizzes.
  ///
  /// In en, this message translates to:
  /// **'Browse quizzes'**
  String get browseQuizzes;

  /// No description provided for @quizListLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Quizzes could not be loaded. Check the local server and try again.'**
  String get quizListLoadFailed;

  /// No description provided for @noQuizzesAvailable.
  ///
  /// In en, this message translates to:
  /// **'No published quizzes are available yet.'**
  String get noQuizzesAvailable;

  /// No description provided for @allQuizzesLoaded.
  ///
  /// In en, this message translates to:
  /// **'You have reached the end of the quizzes.'**
  String get allQuizzesLoaded;

  /// No description provided for @loadMoreQuizzes.
  ///
  /// In en, this message translates to:
  /// **'Load more quizzes'**
  String get loadMoreQuizzes;

  /// No description provided for @quizMinutesLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String quizMinutesLabel(int count);

  /// No description provided for @quizQuestionsLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} questions'**
  String quizQuestionsLabel(int count);

  /// No description provided for @quizPassingScoreLabel.
  ///
  /// In en, this message translates to:
  /// **'Pass at {percentage}%'**
  String quizPassingScoreLabel(int percentage);

  /// No description provided for @quizRandomizedLabel.
  ///
  /// In en, this message translates to:
  /// **'Randomized'**
  String get quizRandomizedLabel;

  /// No description provided for @startQuiz.
  ///
  /// In en, this message translates to:
  /// **'Start quiz'**
  String get startQuiz;

  /// No description provided for @resumeQuiz.
  ///
  /// In en, this message translates to:
  /// **'Resume quiz'**
  String get resumeQuiz;

  /// No description provided for @quizStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready to begin?'**
  String get quizStartTitle;

  /// No description provided for @quizStartMessage.
  ///
  /// In en, this message translates to:
  /// **'The timer starts immediately. Your answers are saved securely and your score is calculated only by the server.'**
  String get quizStartMessage;

  /// No description provided for @quizStartFailed.
  ///
  /// In en, this message translates to:
  /// **'The quiz could not be started. It may no longer be available.'**
  String get quizStartFailed;

  /// No description provided for @quizActiveOnAnotherSession.
  ///
  /// In en, this message translates to:
  /// **'This timed exam is already active on another device. Finish it there before starting here.'**
  String get quizActiveOnAnotherSession;

  /// No description provided for @quizQuestionProgress.
  ///
  /// In en, this message translates to:
  /// **'Question {current} of {total}'**
  String quizQuestionProgress(int current, int total);

  /// No description provided for @quizAnsweredProgress.
  ///
  /// In en, this message translates to:
  /// **'{answered} of {total} answered'**
  String quizAnsweredProgress(int answered, int total);

  /// No description provided for @quizTimeRemaining.
  ///
  /// In en, this message translates to:
  /// **'Time remaining'**
  String get quizTimeRemaining;

  /// No description provided for @quizPreviousQuestion.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get quizPreviousQuestion;

  /// No description provided for @quizNextQuestion.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get quizNextQuestion;

  /// No description provided for @quizSaveAnswer.
  ///
  /// In en, this message translates to:
  /// **'Save answer'**
  String get quizSaveAnswer;

  /// No description provided for @quizAnswerSaved.
  ///
  /// In en, this message translates to:
  /// **'Answer saved'**
  String get quizAnswerSaved;

  /// No description provided for @quizAnswerSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The answer could not be saved. Check the connection and try again.'**
  String get quizAnswerSaveFailed;

  /// No description provided for @quizNumericalInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number before continuing.'**
  String get quizNumericalInvalid;

  /// No description provided for @quizSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit quiz'**
  String get quizSubmit;

  /// No description provided for @quizSubmitTitle.
  ///
  /// In en, this message translates to:
  /// **'Submit your quiz?'**
  String get quizSubmitTitle;

  /// No description provided for @quizSubmitMessage.
  ///
  /// In en, this message translates to:
  /// **'You still have {count} unanswered questions. You cannot change answers after submitting.'**
  String quizSubmitMessage(int count);

  /// No description provided for @quizSubmitCompleteMessage.
  ///
  /// In en, this message translates to:
  /// **'You have answered every question. You cannot change answers after submitting.'**
  String get quizSubmitCompleteMessage;

  /// No description provided for @keepAnswering.
  ///
  /// In en, this message translates to:
  /// **'Keep answering'**
  String get keepAnswering;

  /// No description provided for @confirmSubmission.
  ///
  /// In en, this message translates to:
  /// **'Submit now'**
  String get confirmSubmission;

  /// No description provided for @quizSubmitting.
  ///
  /// In en, this message translates to:
  /// **'Submitting and calculating your score'**
  String get quizSubmitting;

  /// No description provided for @quizSubmitFailed.
  ///
  /// In en, this message translates to:
  /// **'The quiz could not be submitted. Try again.'**
  String get quizSubmitFailed;

  /// No description provided for @quizTimeExpired.
  ///
  /// In en, this message translates to:
  /// **'Time is up. Your saved answers are being submitted.'**
  String get quizTimeExpired;

  /// No description provided for @quizResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'Quiz results'**
  String get quizResultsTitle;

  /// No description provided for @quizPassed.
  ///
  /// In en, this message translates to:
  /// **'Well done, you passed!'**
  String get quizPassed;

  /// No description provided for @quizNotPassed.
  ///
  /// In en, this message translates to:
  /// **'Keep practicing—you are getting closer.'**
  String get quizNotPassed;

  /// No description provided for @quizScoreLabel.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get quizScoreLabel;

  /// No description provided for @quizPercentageLabel.
  ///
  /// In en, this message translates to:
  /// **'Percentage'**
  String get quizPercentageLabel;

  /// No description provided for @quizTimeSpentLabel.
  ///
  /// In en, this message translates to:
  /// **'Time spent'**
  String get quizTimeSpentLabel;

  /// No description provided for @quizCorrectLabel.
  ///
  /// In en, this message translates to:
  /// **'Correct'**
  String get quizCorrectLabel;

  /// No description provided for @quizWrongLabel.
  ///
  /// In en, this message translates to:
  /// **'Wrong'**
  String get quizWrongLabel;

  /// No description provided for @quizUnansweredLabel.
  ///
  /// In en, this message translates to:
  /// **'Unanswered'**
  String get quizUnansweredLabel;

  /// No description provided for @quizWeakTopics.
  ///
  /// In en, this message translates to:
  /// **'Topics to revisit'**
  String get quizWeakTopics;

  /// No description provided for @quizLostMarksLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} marks to recover'**
  String quizLostMarksLabel(int count);

  /// No description provided for @quizReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Answer review'**
  String get quizReviewTitle;

  /// No description provided for @quizYourAnswer.
  ///
  /// In en, this message translates to:
  /// **'Your answer'**
  String get quizYourAnswer;

  /// No description provided for @quizNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'No answer'**
  String get quizNoAnswer;

  /// No description provided for @quizQuestionResultMarks.
  ///
  /// In en, this message translates to:
  /// **'{awarded} / {total} marks'**
  String quizQuestionResultMarks(int awarded, int total);

  /// No description provided for @quizDurationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} hr {minutes} min'**
  String quizDurationHoursMinutes(int hours, int minutes);

  /// No description provided for @quizDurationMinutesSeconds.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min {seconds} sec'**
  String quizDurationMinutesSeconds(int minutes, int seconds);

  /// No description provided for @workspaceTitle.
  ///
  /// In en, this message translates to:
  /// **'My workspace'**
  String get workspaceTitle;

  /// No description provided for @workspaceSavedContent.
  ///
  /// In en, this message translates to:
  /// **'Saved content'**
  String get workspaceSavedContent;

  /// No description provided for @workspaceBooks.
  ///
  /// In en, this message translates to:
  /// **'Books'**
  String get workspaceBooks;

  /// No description provided for @workspaceSummaries.
  ///
  /// In en, this message translates to:
  /// **'Summaries'**
  String get workspaceSummaries;

  /// No description provided for @workspaceNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get workspaceNotes;

  /// No description provided for @workspaceBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get workspaceBookmarks;

  /// No description provided for @workspaceQuestions.
  ///
  /// In en, this message translates to:
  /// **'Saved questions'**
  String get workspaceQuestions;

  /// No description provided for @workspaceCalculations.
  ///
  /// In en, this message translates to:
  /// **'Recent calculations'**
  String get workspaceCalculations;

  /// No description provided for @workspaceAddNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get workspaceAddNote;

  /// No description provided for @workspaceEditNote.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get workspaceEditNote;

  /// No description provided for @workspaceNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get workspaceNoteTitle;

  /// No description provided for @workspaceNoteBody.
  ///
  /// In en, this message translates to:
  /// **'Your note'**
  String get workspaceNoteBody;

  /// No description provided for @workspaceNoteSearch.
  ///
  /// In en, this message translates to:
  /// **'Search notes'**
  String get workspaceNoteSearch;

  /// No description provided for @workspaceQuestionSearch.
  ///
  /// In en, this message translates to:
  /// **'Search saved questions'**
  String get workspaceQuestionSearch;

  /// No description provided for @workspaceSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get workspaceSave;

  /// No description provided for @workspaceDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get workspaceDelete;

  /// No description provided for @workspaceDeleteNoteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this note? This cannot be undone.'**
  String get workspaceDeleteNoteConfirm;

  /// No description provided for @workspaceCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get workspaceCancel;

  /// No description provided for @workspaceSaveQuestion.
  ///
  /// In en, this message translates to:
  /// **'Save question'**
  String get workspaceSaveQuestion;

  /// No description provided for @workspaceRemoveQuestion.
  ///
  /// In en, this message translates to:
  /// **'Remove saved question'**
  String get workspaceRemoveQuestion;

  /// No description provided for @workspaceSavedQuestion.
  ///
  /// In en, this message translates to:
  /// **'Question saved'**
  String get workspaceSavedQuestion;

  /// No description provided for @workspaceEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet.'**
  String get workspaceEmpty;

  /// No description provided for @workspaceLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get workspaceLoadMore;

  /// No description provided for @workspacePage.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String workspacePage(int page);

  /// No description provided for @workspaceAttachedContent.
  ///
  /// In en, this message translates to:
  /// **'Attached to content'**
  String get workspaceAttachedContent;

  /// No description provided for @workspaceAttachedPage.
  ///
  /// In en, this message translates to:
  /// **'Attached to PDF page {page}'**
  String workspaceAttachedPage(int page);

  /// No description provided for @workspaceActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save your change. Try again.'**
  String get workspaceActionFailed;

  /// No description provided for @workspaceLocalHistory.
  ///
  /// In en, this message translates to:
  /// **'Stored securely on this device for this account. Calculations are not sent to the server.'**
  String get workspaceLocalHistory;

  /// No description provided for @progressTitle.
  ///
  /// In en, this message translates to:
  /// **'My progress'**
  String get progressTitle;

  /// No description provided for @progressRealData.
  ///
  /// In en, this message translates to:
  /// **'Built from your saved learning activity — no estimated scores.'**
  String get progressRealData;

  /// No description provided for @progressOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get progressOverview;

  /// No description provided for @progressWeeklyStudy.
  ///
  /// In en, this message translates to:
  /// **'This week\'s study time (UTC)'**
  String get progressWeeklyStudy;

  /// No description provided for @progressWeeklyScale.
  ///
  /// In en, this message translates to:
  /// **'Bars compare days in this week; they are not a completion goal.'**
  String get progressWeeklyScale;

  /// No description provided for @progressSubjects.
  ///
  /// In en, this message translates to:
  /// **'Subject progress'**
  String get progressSubjects;

  /// No description provided for @progressSubjectsCount.
  ///
  /// In en, this message translates to:
  /// **'Showing {shown} of {total} subjects'**
  String progressSubjectsCount(int shown, int total);

  /// No description provided for @progressLoadMoreSubjects.
  ///
  /// In en, this message translates to:
  /// **'Load more subjects'**
  String get progressLoadMoreSubjects;

  /// No description provided for @progressQuizPerformance.
  ///
  /// In en, this message translates to:
  /// **'Recent quiz results'**
  String get progressQuizPerformance;

  /// No description provided for @progressWeakTopics.
  ///
  /// In en, this message translates to:
  /// **'Topics to revisit'**
  String get progressWeakTopics;

  /// No description provided for @progressNoSubjects.
  ///
  /// In en, this message translates to:
  /// **'No published subjects yet.'**
  String get progressNoSubjects;

  /// No description provided for @progressNoQuizzes.
  ///
  /// In en, this message translates to:
  /// **'No submitted quizzes yet.'**
  String get progressNoQuizzes;

  /// No description provided for @progressNoWeakTopics.
  ///
  /// In en, this message translates to:
  /// **'No topic has enough answers to identify a weak area yet.'**
  String get progressNoWeakTopics;

  /// No description provided for @progressLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your progress.'**
  String get progressLoadFailed;

  /// No description provided for @progressBooksOpened.
  ///
  /// In en, this message translates to:
  /// **'Books opened'**
  String get progressBooksOpened;

  /// No description provided for @progressReadingDocuments.
  ///
  /// In en, this message translates to:
  /// **'PDFs with reading progress'**
  String get progressReadingDocuments;

  /// No description provided for @progressReadingAverage.
  ///
  /// In en, this message translates to:
  /// **'Average PDF progress'**
  String get progressReadingAverage;

  /// No description provided for @progressReadingAverageLabel.
  ///
  /// In en, this message translates to:
  /// **'Average PDF progress: {value}'**
  String progressReadingAverageLabel(String value);

  /// No description provided for @progressCompletedLessons.
  ///
  /// In en, this message translates to:
  /// **'Lessons completed'**
  String get progressCompletedLessons;

  /// No description provided for @progressQuizAttempts.
  ///
  /// In en, this message translates to:
  /// **'Submitted quizzes'**
  String get progressQuizAttempts;

  /// No description provided for @progressQuizAverage.
  ///
  /// In en, this message translates to:
  /// **'Average quiz score'**
  String get progressQuizAverage;

  /// No description provided for @progressQuizAverageLabel.
  ///
  /// In en, this message translates to:
  /// **'Average quiz score: {value}'**
  String progressQuizAverageLabel(String value);

  /// No description provided for @progressQuestionsSolved.
  ///
  /// In en, this message translates to:
  /// **'Questions answered'**
  String get progressQuestionsSolved;

  /// No description provided for @progressCorrectAnswers.
  ///
  /// In en, this message translates to:
  /// **'Correct answers'**
  String get progressCorrectAnswers;

  /// No description provided for @progressWrongAnswers.
  ///
  /// In en, this message translates to:
  /// **'Wrong answers'**
  String get progressWrongAnswers;

  /// No description provided for @progressStudySessions.
  ///
  /// In en, this message translates to:
  /// **'Finished study sessions'**
  String get progressStudySessions;

  /// No description provided for @progressSessionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} sessions'**
  String progressSessionsCount(int count);

  /// No description provided for @progressStudyDuration.
  ///
  /// In en, this message translates to:
  /// **'Recorded study time'**
  String get progressStudyDuration;

  /// No description provided for @progressAiUsage.
  ///
  /// In en, this message translates to:
  /// **'AI responses'**
  String get progressAiUsage;

  /// No description provided for @progressCalculatorUsage.
  ///
  /// In en, this message translates to:
  /// **'Calculations here since update'**
  String get progressCalculatorUsage;

  /// No description provided for @progressUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get progressUnavailable;

  /// No description provided for @progressNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Not yet available'**
  String get progressNotAvailable;

  /// No description provided for @progressDuration.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m {seconds}s'**
  String progressDuration(int hours, int minutes, int seconds);

  /// No description provided for @progressLessonsOf.
  ///
  /// In en, this message translates to:
  /// **'{completed} of {available} published lessons completed'**
  String progressLessonsOf(int completed, int available);

  /// No description provided for @progressSubjectDetails.
  ///
  /// In en, this message translates to:
  /// **'{books} books · {quizzes} quizzes · {questions} answers'**
  String progressSubjectDetails(int books, int quizzes, int questions);

  /// No description provided for @progressSubjectAccuracy.
  ///
  /// In en, this message translates to:
  /// **'{correct} correct · {wrong} wrong'**
  String progressSubjectAccuracy(int correct, int wrong);

  /// No description provided for @progressStudyDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Study time: {duration}'**
  String progressStudyDurationLabel(String duration);

  /// No description provided for @progressWeakEvidence.
  ///
  /// In en, this message translates to:
  /// **'{solved} answered · {wrong} wrong'**
  String progressWeakEvidence(int solved, int wrong);

  /// No description provided for @progressMarkLessonComplete.
  ///
  /// In en, this message translates to:
  /// **'Mark lesson complete'**
  String get progressMarkLessonComplete;

  /// No description provided for @progressLessonCompleted.
  ///
  /// In en, this message translates to:
  /// **'Lesson completed — tap to undo'**
  String get progressLessonCompleted;

  /// No description provided for @progressLessonUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update lesson completion.'**
  String get progressLessonUpdateFailed;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @notificationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders and announcements'**
  String get notificationsSubtitle;

  /// No description provided for @notificationsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load notifications.'**
  String get notificationsLoadFailed;

  /// No description provided for @notificationsActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update notification.'**
  String get notificationsActionFailed;

  /// No description provided for @notificationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet.'**
  String get notificationsEmpty;

  /// No description provided for @notificationsReadAll.
  ///
  /// In en, this message translates to:
  /// **'Read all'**
  String get notificationsReadAll;

  /// No description provided for @notificationsMarkRead.
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get notificationsMarkRead;

  /// No description provided for @notificationsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get notificationsDelete;

  /// No description provided for @notificationsActions.
  ///
  /// In en, this message translates to:
  /// **'Notification actions'**
  String get notificationsActions;

  /// No description provided for @notificationsMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get notificationsMore;

  /// No description provided for @moreNavigation.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreNavigation;

  /// No description provided for @offlineDownloadAction.
  ///
  /// In en, this message translates to:
  /// **'Download for offline reading'**
  String get offlineDownloadAction;

  /// No description provided for @offlineRemoveAction.
  ///
  /// In en, this message translates to:
  /// **'Remove offline copy'**
  String get offlineRemoveAction;

  /// No description provided for @offlineDownloadedMessage.
  ///
  /// In en, this message translates to:
  /// **'Saved for offline reading.'**
  String get offlineDownloadedMessage;

  /// No description provided for @offlineRemovedMessage.
  ///
  /// In en, this message translates to:
  /// **'Removed offline copy.'**
  String get offlineRemovedMessage;

  /// No description provided for @offlineDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not download this PDF for offline reading.'**
  String get offlineDownloadFailed;

  /// No description provided for @offlineReadingBanner.
  ///
  /// In en, this message translates to:
  /// **'Reading offline copy'**
  String get offlineReadingBanner;

  /// No description provided for @offlinePendingSyncBanner.
  ///
  /// In en, this message translates to:
  /// **'Offline changes waiting to sync'**
  String get offlinePendingSyncBanner;

  /// No description provided for @offlineSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get offlineSyncNow;

  /// No description provided for @offlineSyncSuccess.
  ///
  /// In en, this message translates to:
  /// **'Reading progress and bookmarks synced.'**
  String get offlineSyncSuccess;

  /// No description provided for @offlineSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sync offline changes. Check your connection.'**
  String get offlineSyncFailed;

  /// No description provided for @workspaceOfflineDownloads.
  ///
  /// In en, this message translates to:
  /// **'Offline PDFs'**
  String get workspaceOfflineDownloads;

  /// No description provided for @workspaceOfflineEmpty.
  ///
  /// In en, this message translates to:
  /// **'No downloaded PDFs yet.'**
  String get workspaceOfflineEmpty;

  /// No description provided for @workspaceOfflineSyncAll.
  ///
  /// In en, this message translates to:
  /// **'Sync pending changes'**
  String get workspaceOfflineSyncAll;

  /// No description provided for @workspaceOfflineRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove this downloaded PDF from this device?'**
  String get workspaceOfflineRemoveConfirm;

  /// No description provided for @workspaceOfflineMeta.
  ///
  /// In en, this message translates to:
  /// **'{pages} pages · {size}'**
  String workspaceOfflineMeta(int pages, String size);

  /// No description provided for @deleteAccountAction.
  ///
  /// In en, this message translates to:
  /// **'Delete account permanently'**
  String get deleteAccountAction;

  /// No description provided for @deleteAccountWarning.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your account, notes, bookmarks, reading progress, study plan, and AI conversations. Enter your current password to confirm.'**
  String get deleteAccountWarning;

  /// No description provided for @deleteAccountWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'The password you entered is incorrect.'**
  String get deleteAccountWrongPassword;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete your account. Try again.'**
  String get deleteAccountFailed;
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
      'that was used.');
}

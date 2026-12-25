import 'dart:async';
import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_admin/app/admin_app.dart';
import 'package:student_admin/core/preferences/admin_locale_storage.dart';
import 'package:student_admin/features/auth/domain/admin_auth_repository.dart';
import 'package:student_admin/features/auth/presentation/admin_auth_controller.dart';
import 'package:student_admin/features/content/domain/admin_content_repository.dart';
import 'package:student_admin/features/content/presentation/admin_content_controller.dart';
import 'package:student_admin/features/management/domain/admin_operations_repository.dart';
import 'package:student_admin/features/management/presentation/admin_operations_controller.dart';

void main() {
  testWidgets(
    'admin restore error offers retry instead of a false login state',
    (tester) async {
      final auth = _AdminAuthFake(user: _admin(), restoreFailuresRemaining: 1);
      await tester.pumpWidget(
        _app(auth: auth, content: _AdminContentFake(), initialLocaleCode: 'en'),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('admin session could not be restored'),
        findsOneWidget,
      );
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Active students'), findsOneWidget);
    },
  );

  testWidgets('overview displays stored counts on a compact layout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(620, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      _app(
        auth: _AdminAuthFake(user: _admin()),
        content: _AdminContentFake(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Active students'), findsOneWidget);
    expect(find.text('Completed quizzes'), findsOneWidget);
    expect(find.text('Study hours'), findsOneWidget);
    expect(find.text('da7hee7 sources'), findsOneWidget);
    expect(find.text('Active students'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('Students'), findsWidgets);
    expect(find.text('Quizzes'), findsWidgets);
  });

  testWidgets('account deletion requires confirmation', (tester) async {
    _wide(tester);
    final operations = _AdminOperationsFake(userItems: [_student()]);
    await tester.pumpWidget(
      _app(
        auth: _AdminAuthFake(user: _admin()),
        content: _AdminContentFake(),
        operations: operations,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Students').first);
    await tester.pumpAndSettle();
    expect(find.text('Active'), findsWidgets);
    expect(find.text('student@example.com'), findsNothing);

    await tester.tap(find.byTooltip('Actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(operations.deleted, isFalse);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(operations.deleted, isTrue);
  });

  testWidgets('accounts use a table at 1440px and cards at 768px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      _app(
        auth: _AdminAuthFake(user: _admin()),
        content: _AdminContentFake(),
        operations: _AdminOperationsFake(userItems: [_student()]),
      ),
    );
    await tester.pumpAndSettle();
    await _openSection(tester, 'Students');
    expect(find.byKey(const Key('adminAccountsTable')), findsOneWidget);

    tester.view.physicalSize = const Size(768, 900);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('adminAccountsTable')), findsNothing);
    expect(find.byKey(const Key('admin-account-student-id')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('admin can inspect and revoke student sessions', (tester) async {
    _wide(tester);
    final operations = _AdminOperationsFake(
      userItems: [_student()],
      sessionItems: [
        ActiveSession(
          id: 'session-1',
          deviceName: 'Android device',
          platform: 'android',
          osVersion: '15',
          approxLocation: null,
          lastActiveAt: DateTime.utc(2026, 11, 14),
          expiresAt: DateTime.utc(2026, 12, 14),
          createdAt: DateTime.utc(2026, 11, 14),
          isCurrent: false,
        ),
      ],
    );
    await tester.pumpWidget(
      _app(
        auth: _AdminAuthFake(user: _admin()),
        content: _AdminContentFake(),
        operations: operations,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Students').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Active sessions').last);
    await tester.pumpAndSettle();

    expect(find.text('Active sessions: 1'), findsOneWidget);
    expect(find.text('Android device'), findsOneWidget);
    await tester.tap(find.byKey(const Key('forceLogoutStudentButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm').last);
    await tester.pumpAndSettle();

    expect(operations.sessionsRevoked, isTrue);
    expect(find.text('Active sessions: 0'), findsOneWidget);
  });

  testWidgets('catalog lists use the server cursor to load more records', (
    tester,
  ) async {
    _wide(tester);
    final content = _AdminContentFake(
      subjectsFuture: Future.value(
        const AdminNamedItemPage(
          items: [
            AdminNamedItem(
              id: 'math',
              status: 'published',
              sortOrder: 0,
              translations: [
                AdminNamedTranslation(
                  locale: 'en',
                  name: 'Mathematics',
                  description: null,
                ),
              ],
            ),
          ],
          nextCursor: 'page-2',
        ),
      ),
      secondSubjectsPage: const AdminNamedItemPage(
        items: [
          AdminNamedItem(
            id: 'physics',
            status: 'draft',
            sortOrder: 1,
            translations: [
              AdminNamedTranslation(
                locale: 'en',
                name: 'Physics',
                description: null,
              ),
            ],
          ),
        ],
        nextCursor: null,
      ),
    );
    await tester.pumpWidget(
      _app(
        auth: _AdminAuthFake(user: _admin()),
        content: content,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Subjects').first);
    await tester.pumpAndSettle();
    expect(find.text('Mathematics'), findsOneWidget);
    expect(find.text('Physics'), findsNothing);
    await tester.tap(find.text('Load more'));
    await tester.pumpAndSettle();
    expect(find.text('Physics'), findsOneWidget);
  });

  testWidgets('content search reuses editor lookups', (tester) async {
    _wide(tester);
    final content = _AdminContentFake();
    await tester.pumpWidget(
      _app(
        auth: _AdminAuthFake(user: _admin()),
        content: content,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Books').first);
    await tester.pumpAndSettle();
    expect(content.contentPageCalls, 1);
    expect(content.subjectsCalls, 1);
    expect(content.categoriesCalls, 1);
    expect(content.chaptersCalls, 1);

    await tester.enterText(find.byKey(const Key('adminContentSearch')), 'math');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(content.contentPageCalls, 2);
    expect(content.subjectsCalls, 1);
    expect(content.categoriesCalls, 1);
    expect(content.chaptersCalls, 1);
  });

  testWidgets('named lists fetch subjects only for chapters', (tester) async {
    _wide(tester);
    final content = _AdminContentFake();
    await tester.pumpWidget(
      _app(
        auth: _AdminAuthFake(user: _admin()),
        content: content,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Categories').first);
    await tester.pumpAndSettle();
    expect(content.subjectsCalls, 0);
    await tester.tap(find.text('Chapters').first);
    await tester.pumpAndSettle();
    expect(content.subjectsCalls, 1);
    await tester.enterText(find.byType(TextField).first, 'algebra');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(content.subjectsCalls, 1);
  });

  testWidgets('question editor creates a validated multiple-choice payload', (
    tester,
  ) async {
    _wide(tester);
    final operations = _AdminOperationsFake();
    await tester.pumpWidget(
      _app(
        auth: _AdminAuthFake(user: _admin()),
        content: _AdminContentFake(
          subjectsFuture: Future.value(_subjectPage()),
        ),
        operations: operations,
      ),
    );
    await tester.pumpAndSettle();
    await _openSection(tester, 'Questions');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Subject').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mathematics').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Question in English'),
      '2 + 2?',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Explanation in English'),
      'It is four.',
    );
    final dialogScroll = find
        .descendant(
          of: find.byKey(const Key('question-editor-list')),
          matching: find.byType(Scrollable),
        )
        .first;
    final firstOption = find.byKey(const Key('question-option-en-0'));
    await tester.scrollUntilVisible(firstOption, 250, scrollable: dialogScroll);
    await tester.enterText(firstOption, 'Three');
    final secondOption = find.byKey(const Key('question-option-en-1'));
    await tester.scrollUntilVisible(
      secondOption,
      250,
      scrollable: dialogScroll,
    );
    await tester.enterText(secondOption, 'Four');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(operations.createdQuestion?.subjectId, 'math');
    expect(operations.createdQuestion?.options.length, 2);
    expect(operations.createdQuestion?.correctAnswer, 'A');
  });

  testWidgets('quiz editor selects real published questions', (tester) async {
    _wide(tester);
    final operations = _AdminOperationsFake(questionItems: [_question()]);
    await tester.pumpWidget(
      _app(
        auth: _AdminAuthFake(user: _admin()),
        content: _AdminContentFake(
          subjectsFuture: Future.value(_subjectPage()),
        ),
        operations: operations,
      ),
    );
    await tester.pumpAndSettle();
    await _openSection(tester, 'Quizzes');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('addQuizButton')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Subject').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mathematics').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'English title'),
      'Quick math',
    );
    await tester.ensureVisible(find.byTooltip('Set start time'));
    await tester.tap(find.byTooltip('Set start time'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK').last);
    await tester.pumpAndSettle();
    final quizDialogScroll = find
        .descendant(
          of: find.byKey(const Key('quiz-editor-list')),
          matching: find.byType(Scrollable),
        )
        .first;
    final questionChoice = find.byKey(const Key('quiz-question-question-1'));
    await tester.scrollUntilVisible(
      questionChoice,
      250,
      scrollable: quizDialogScroll,
    );
    await tester.drag(quizDialogScroll, const Offset(0, -180));
    await tester.pumpAndSettle();
    await tester.tap(questionChoice);
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(operations.createdQuiz?.translations.first.title, 'Quick math');
    expect(operations.createdQuiz?.questionIds, ['question-1']);
    expect(operations.createdQuiz?.startsAt, isNotNull);
  });

  testWidgets('assessment studio matches the compact Arabic workflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      _app(
        auth: _AdminAuthFake(user: _admin(locale: 'ar')),
        content: _AdminContentFake(
          subjectsFuture: Future.value(_subjectPage()),
        ),
        operations: _AdminOperationsFake(
          questionItems: [_question()],
          quizItems: [_quiz()],
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('admin-nav-11')),
      260,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -80));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('admin-nav-11')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('assessmentManagementPanel')), findsOneWidget);
    expect(find.text('إدارة الأسئلة وبناء الاختبارات'), findsOneWidget);
    expect(find.byKey(const Key('importQuestionsButton')), findsOneWidget);
    expect(find.byKey(const Key('addQuizButton')), findsOneWidget);
    expect(find.byKey(const Key('admin-quiz-quiz-1')), findsOneWidget);
    expect(find.text('2 + 2?'), findsOneWidget);
    expect(find.byKey(const Key('quiz-publish-quiz-1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('admin login validates fields before making a request', (
    tester,
  ) async {
    final auth = _AdminAuthFake();
    await tester.pumpWidget(
      _app(auth: auth, content: _AdminContentFake(), initialLocaleCode: 'en'),
    );
    await tester.pumpAndSettle();

    final passwordField = find.descendant(
      of: find.byKey(const Key('adminPassword')),
      matching: find.byType(TextField),
    );

    expect(tester.widget<TextField>(passwordField).obscureText, isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(passwordField).obscureText, isFalse);
    await tester.tap(find.byTooltip('Hide password'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('adminEmail')), 'invalid');
    await tester.tap(find.byKey(const Key('adminLoginSubmit')));
    await tester.pump();

    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('This field is required.'), findsOneWidget);
    expect(auth.loginCalls, 0);
  });

  testWidgets('dashboard renders real loading, success, and empty states', (
    tester,
  ) async {
    _wide(tester);
    final pending = Completer<AdminNamedItemPage>();
    final content = _AdminContentFake(subjectsFuture: pending.future);
    await tester.pumpWidget(
      _app(
        auth: _AdminAuthFake(user: _admin()),
        content: content,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Subjects').first);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsWidgets);

    pending.complete(
      const AdminNamedItemPage(
        items: [
          AdminNamedItem(
            id: 'math',
            status: 'published',
            sortOrder: 0,
            translations: [
              AdminNamedTranslation(
                locale: 'en',
                name: 'Mathematics',
                description: null,
              ),
            ],
          ),
        ],
        nextCursor: null,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('subjects-math')), findsOneWidget);
    expect(find.text('Mathematics'), findsOneWidget);

    await tester.tap(find.text('Categories').first);
    await tester.pumpAndSettle();
    expect(find.text('There are no records in this section.'), findsOneWidget);
  });

  testWidgets('dashboard renders repository errors and Arabic RTL', (
    tester,
  ) async {
    _wide(tester);
    await tester.pumpWidget(
      _app(
        auth: _AdminAuthFake(user: _admin(locale: 'ar')),
        content: _AdminContentFake(failSubjects: true),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('المواد').first);
    await tester.pumpAndSettle();

    expect(find.text('تعذر تحميل الفهرس.'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    final directionality = tester.widget<Directionality>(
      find.byType(Directionality).first,
    );
    expect(directionality.textDirection, TextDirection.rtl);
  });

  testWidgets('admin can inspect, re-process, and remove RAG state', (
    tester,
  ) async {
    _wide(tester);
    final content = _AdminContentFake(
      contentItems: [_content()],
      ragStatusValue: _ragStatus(),
    );
    await tester.pumpWidget(
      _app(
        auth: _AdminAuthFake(user: _admin()),
        content: content,
      ),
    );
    await tester.pumpAndSettle();

    await _openSection(tester, 'AI sources');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('admin-content-actions-content-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage AI search').last);
    await tester.pumpAndSettle();

    expect(find.textContaining('Completed'), findsOneWidget);
    expect(find.text('2 searchable chunks'), findsOneWidget);
    await tester.tap(find.byKey(const Key('reprocessRagAction')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(content.processRagCalls, 1);
    expect(content.lastForce, isTrue);

    await tester.tap(find.byKey(const Key('removeRagAction')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(content.removeRagCalls, 1);
    expect(find.byKey(const Key('ragEmptyStatus')), findsOneWidget);
  });

  testWidgets('curriculum and PDF panel renders books and opens real editor', (
    tester,
  ) async {
    _wide(tester);
    final content = _AdminContentFake(
      subjectsFuture: Future.value(_subjectPage()),
      contentItems: [_pdfBook()],
    );
    await tester.pumpWidget(
      _app(
        auth: _AdminAuthFake(user: _admin()),
        content: content,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Curriculum & PDFs').first);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('curriculumPdfPanel')), findsOneWidget);
    expect(find.byKey(const Key('curriculumSubjectCard')), findsOneWidget);
    expect(find.byKey(const Key('curriculum-pdf-pdf-book-1')), findsOneWidget);
    expect(find.text('Physics textbook'), findsOneWidget);
    expect(find.textContaining('physics.pdf'), findsOneWidget);

    expect(find.byKey(const Key('pdfBookTitle')), findsOneWidget);
    expect(find.byKey(const Key('pdfBookSubject')), findsOneWidget);
    expect(find.byKey(const Key('pickPdfBookFile')), findsOneWidget);
    expect(find.byKey(const Key('publishPdfBookSwitch')), findsOneWidget);
    expect(find.byKey(const Key('savePdfBookButton')), findsOneWidget);
    await tester.tap(find.byKey(const Key('edit-curriculum-pdf-pdf-book-1')));
    await tester.pumpAndSettle();
    expect(find.text('Edit PDF book'), findsOneWidget);
  });

  testWidgets('curriculum and PDF panel supports compact Arabic layout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      _app(
        auth: _AdminAuthFake(user: _admin(locale: 'ar')),
        content: _AdminContentFake(
          subjectsFuture: Future.value(_subjectPage()),
          contentItems: [_pdfBook()],
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('admin-nav-9')),
      260,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('admin-nav-9')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('curriculumPdfPanel')), findsOneWidget);
    expect(find.text('إدارة المواد والكتب وملفات PDF'), findsOneWidget);
    expect(find.byKey(const Key('curriculumSubjectCard')), findsOneWidget);
    expect(find.byKey(const Key('curriculum-pdf-pdf-book-1')), findsOneWidget);
    expect(tester.takeException(), isNull);
    final directionality = tester.widget<Directionality>(
      find.byType(Directionality).first,
    );
    expect(directionality.textDirection, TextDirection.rtl);
  });

  testWidgets('wide admin layout uses a dark RTL sidebar', (tester) async {
    _wide(tester);
    tester.binding.platformDispatcher.platformBrightnessTestValue =
        Brightness.dark;
    addTearDown(
      () =>
          tester.binding.platformDispatcher.clearPlatformBrightnessTestValue(),
    );
    await tester.pumpWidget(
      _app(
        auth: _AdminAuthFake(user: _admin()),
        content: _AdminContentFake(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('admin-nav-0')), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(
      Theme.of(tester.element(find.byKey(const Key('admin-nav-0')))).brightness,
      Brightness.dark,
    );
  });

  testWidgets(
    'admin language switch mirrors the sidebar and is stored locally',
    (tester) async {
      _wide(tester);
      await tester.pumpWidget(
        _app(
          auth: _AdminAuthFake(user: _admin(locale: 'en')),
          content: _AdminContentFake(),
          initialLocaleCode: 'ar',
        ),
      );
      await tester.pumpAndSettle();
      final sidebar = find.byKey(const Key('adminSidebar'));
      expect(tester.getTopRight(sidebar).dx, 1280);
      expect(find.byKey(const Key('adminSearchButton')), findsOneWidget);

      await _openSection(tester, 'الإعدادات');
      await tester.tap(find.byKey(const Key('adminLanguageEnglish')));
      await tester.pumpAndSettle();
      expect(readAdminLocale(), 'en');
      expect(tester.getTopLeft(sidebar).dx, 0);
      expect(Directionality.of(tester.element(sidebar)), TextDirection.ltr);
    },
  );

  testWidgets('weekly chart and day labels follow the selected direction', (
    tester,
  ) async {
    _wide(tester);
    final days = [
      for (var index = 0; index < 7; index++)
        AdminDailyActivityDto(
          day: DateTime.utc(2026, 11, 23 + index),
          readingUpdates: index,
          quizSubmissions: index,
          aiResponses: 0,
          studyDurationSeconds: index * 600,
        ),
    ];
    for (final locale in ['en', 'ar']) {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        _app(
          auth: _AdminAuthFake(user: _admin(locale: locale)),
          content: _AdminContentFake(),
          operations: _AdminOperationsFake(dailyActivity: days),
          initialLocaleCode: locale,
        ),
      );
      await tester.pumpAndSettle();
      final first = tester.getCenter(find.byKey(const Key('adminChartDay0')));
      final last = tester.getCenter(find.byKey(const Key('adminChartDay6')));
      expect(first.dx < last.dx, locale == 'en');
      final painter =
          tester
                  .widget<CustomPaint>(
                    find.byKey(const Key('adminWeeklyActivityChart')),
                  )
                  .painter
              as dynamic;
      expect(
        painter.direction,
        locale == 'en' ? TextDirection.ltr : TextDirection.rtl,
      );
    }
  });

  for (final width in [1440.0, 768.0, 390.0]) {
    testWidgets('admin shell fits ${width.toInt()}px in light and dark', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(
        _app(
          auth: _AdminAuthFake(user: _admin(locale: 'ar')),
          content: _AdminContentFake(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('الطلاب النشطون'), findsOneWidget);
      if (width < 960) {
        expect(find.byType(NavigationBar), findsOneWidget);
        await tester.tap(find.byIcon(Icons.menu));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('admin-nav-0')), findsOneWidget);
        tester.state<ScaffoldState>(find.byType(Scaffold).first).closeDrawer();
        await tester.pumpAndSettle();
      } else {
        expect(find.byType(NavigationBar), findsNothing);
        expect(find.byKey(const Key('admin-nav-0')), findsOneWidget);
      }
      await tester.tap(find.byKey(const Key('adminThemeButton')));
      await tester.pumpAndSettle();
      expect(
        Theme.of(
          tester.element(find.byKey(const Key('adminThemeButton'))),
        ).brightness,
        Brightness.dark,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('non-admin session cannot open the dashboard', (tester) async {
    await tester.pumpWidget(
      _app(
        auth: _AdminAuthFake(user: _student()),
        content: _AdminContentFake(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('An administrator account is required.'), findsOneWidget);
    expect(find.byKey(const Key('admin-nav-0')), findsNothing);
  });
}

Widget _app({
  required _AdminAuthFake auth,
  required _AdminContentFake content,
  _AdminOperationsFake? operations,
  String? initialLocaleCode,
}) {
  return ProviderScope(
    overrides: [
      adminAuthRepositoryProvider.overrideWithValue(auth),
      adminContentRepositoryProvider.overrideWithValue(content),
      adminOperationsRepositoryProvider.overrideWithValue(
        operations ?? _AdminOperationsFake(),
      ),
    ],
    child: AdminApp(initialLocaleCode: initialLocaleCode),
  );
}

Future<void> _openSection(WidgetTester tester, String label) async {
  await tester.tap(find.byKey(const Key('adminSearchButton')));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).last, label);
  await tester.pumpAndSettle();
  await tester.tap(
    find
        .descendant(of: find.byType(AlertDialog), matching: find.text(label))
        .last,
  );
  await tester.pumpAndSettle();
}

void _wide(WidgetTester tester) {
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

final class _AdminOperationsFake implements AdminOperationsRepository {
  _AdminOperationsFake({
    this.userItems = const [],
    this.questionItems = const [],
    this.quizItems = const [],
    this.sessionItems = const [],
    this.dailyActivity = const [],
  });

  final List<AuthenticatedUser> userItems;
  final List<AdminQuestionDto> questionItems;
  final List<AdminQuizDto> quizItems;
  final List<ActiveSession> sessionItems;
  final List<AdminDailyActivityDto> dailyActivity;
  bool deleted = false;
  bool sessionsRevoked = false;
  QuestionMutationInputDto? createdQuestion;
  QuizMutationInputDto? createdQuiz;
  String? importedQuestionFormat;
  String? importedQuestionLocale;
  String? importedQuestionContent;

  @override
  Future<AdminDashboardDto> dashboard({
    String? stage,
    String? gradeLevelId,
    String? educationTrack,
    String? stream,
    String? term,
  }) async => AdminDashboardDto(
    generatedAt: DateTime.utc(2026),
    activeWindowStart: DateTime.utc(2025, 12),
    inventory: const AdminInventoryDto(
      totalStudents: 3,
      activeStudents: 2,
      subjects: 1,
      books: 0,
      summaries: 0,
      questions: 0,
      quizzes: 0,
      completedQuizzes: 0,
      studyDurationSeconds: 0,
      indexedAiSources: 0,
    ),
    dailyActivity: dailyActivity,
    recentActivity: const [],
    appliedFilters: AdminDashboardAppliedFiltersDto(
      stage: stage,
      gradeLevelId: gradeLevelId,
      educationTrack: educationTrack,
      stream: stream,
      term: term,
    ),
  );

  @override
  Future<AdminUserPageDto> users({
    String? role,
    String? status,
    String? query,
    String? stage,
    String? gradeLevelId,
    String? educationTrack,
    String? stream,
    String? academicYear,
    String? cursor,
    int limit = 25,
  }) async =>
      AdminUserPageDto(items: deleted ? const [] : userItems, nextCursor: null);

  @override
  Future<void> deleteUser(String id) async {
    deleted = true;
  }

  @override
  Future<ActiveSessionPage> studentSessions(String studentId) async =>
      ActiveSessionPage(
        items: sessionsRevoked ? const [] : sessionItems,
        activeCount: sessionsRevoked ? 0 : sessionItems.length,
      );

  @override
  Future<void> revokeStudentSessions(String studentId) async {
    sessionsRevoked = true;
  }

  @override
  Future<AdminQuestionPageDto> questions({
    String? query,
    String? subjectId,
    String? gradeLevelId,
    String? chapterId,
    String? lessonId,
    String? groupId,
    String? difficulty,
    String? questionType,
    String? cognitiveLevel,
    String? term,
    int? examYear,
    String? sourceTag,
    String? status,
    String? cursor,
    int limit = 25,
  }) async => AdminQuestionPageDto(items: questionItems, nextCursor: null);

  @override
  Future<AdminQuestionDto> createQuestion(
    QuestionMutationInputDto input,
  ) async {
    createdQuestion = input;
    return _question();
  }

  @override
  Future<AdminQuizPageDto> quizzes({
    String? query,
    String? subjectId,
    String? chapterId,
    String? assessmentKind,
    String? term,
    String? academicYear,
    String? gradeLevelId,
    String? educationTrack,
    String? stream,
    String? status,
    String? cursor,
    int limit = 25,
  }) async => AdminQuizPageDto(items: quizItems, nextCursor: null);

  @override
  Future<QuizBlueprintResponseDto> generateQuizBlueprint(
    QuizBlueprintRequestDto request,
  ) async => QuizBlueprintResponseDto(
    questionIds: questionItems.map((item) => item.id).toList(growable: false),
    totalQuestions: questionItems.length,
    totalMarks: questionItems.fold<double>(
      0,
      (sum, item) => sum + item.marks,
    ),
    difficultyCounts: const {},
    cognitiveLevelCounts: const {},
    questionTypeCounts: const {},
    passageGroupCount: 0,
    shortfalls: const [],
  );

  @override
  Future<QuestionImportResultDto> importQuestions({
    required String format,
    required String locale,
    required String content,
    String? defaultSubjectId,
    String? defaultChapterId,
    String? defaultLessonId,
    String? defaultGroupId,
    String? defaultTerm,
    String? defaultStatus,
  }) async {
    importedQuestionFormat = format;
    importedQuestionLocale = locale;
    importedQuestionContent = content;
    return const QuestionImportResultDto(createdCount: 0, questions: []);
  }

  @override
  Future<AdminQuestionGroupPageDto> questionGroups({
    String? subjectId,
    String? chapterId,
    String? lessonId,
    String? status,
    String? query,
    String? cursor,
    int limit = 100,
  }) async => const AdminQuestionGroupPageDto(items: [], nextCursor: null);

  @override
  Future<AssessmentMediaDto> uploadQuestionMedia({
    required String fileName,
    required List<int> bytes,
    required String contentType,
  }) async => AssessmentMediaDto(
    id: 'media-1',
    originalFilename: 'diagram.png',
    mimeType: 'image/png',
    sizeBytes: 128,
    width: 100,
    height: 100,
    url: '/v1/questions/media/media-1/content',
    createdAt: DateTime.utc(2026, 9, 5),
  );

  @override
  Future<List<int>> downloadQuestionMedia(String mediaId) async => const [];

  @override
  Future<AdminQuestionGroupDto> createQuestionGroup(
    QuestionGroupMutationInputDto input,
  ) => throw UnsupportedError('Not used by this widget test');

  @override
  Future<AdminQuestionGroupDto> updateQuestionGroup(
    String id,
    QuestionGroupMutationInputDto input,
  ) => throw UnsupportedError('Not used by this widget test');

  @override
  Future<void> deleteQuestionGroup(String id) =>
      throw UnsupportedError('Not used by this widget test');

  @override
  Future<AdminQuizDto> createQuiz(QuizMutationInputDto input) async {
    createdQuiz = input;
    return _quiz();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('Not used by this widget test');
}

AdminNamedItemPage _subjectPage() => const AdminNamedItemPage(
  items: [
    AdminNamedItem(
      id: 'math',
      status: 'published',
      sortOrder: 0,
      translations: [
        AdminNamedTranslation(
          locale: 'en',
          name: 'Mathematics',
          description: null,
        ),
      ],
    ),
  ],
  nextCursor: null,
);

AdminQuestionDto _question() => const AdminQuestionDto(
  id: 'question-1',
  subjectId: 'math',
  chapterId: null,
  lessonId: null,
  difficulty: 'easy',
  questionType: 'multiple_choice',
  status: 'published',
  currentRevisionId: 'revision-1',
  version: 1,
  translations: [
    QuestionTranslationDto(
      locale: 'en',
      questionText: '2 + 2?',
      explanation: 'It is four.',
    ),
  ],
  options: [],
  correctAnswer: 'B',
  marks: 1,
  createdBy: 'admin-id',
);

AdminQuizDto _quiz() => const AdminQuizDto(
  id: 'quiz-1',
  currentRevisionId: 'quiz-revision-1',
  version: 1,
  subjectId: 'math',
  chapterId: null,
  status: 'draft',
  translations: [
    QuizTranslationDto(locale: 'en', title: 'Quick math', description: ''),
  ],
  timeLimitMinutes: 20,
  numberOfQuestions: 1,
  randomizeQuestions: false,
  randomizeOptions: false,
  passingScorePercentage: 60,
  questions: [
    AdminQuizQuestionDto(
      questionId: 'question-1',
      questionRevisionId: 'revision-1',
      position: 0,
      marks: 1,
    ),
  ],
);

AuthenticatedUser _student() => AuthenticatedUser(
  id: 'student-id',
  email: 'student@example.com',
  displayName: 'Student',
  status: 'active',
  roles: const ['student'],
  preferredUiLocale: 'en',
  preferredContentLocale: 'en',
  avatarUpdatedAt: null,
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
);

AuthenticatedUser _admin({String locale = 'en'}) => AuthenticatedUser(
  id: 'admin-id',
  email: 'admin@example.com',
  displayName: 'Administrator',
  status: 'active',
  roles: const ['admin'],
  preferredUiLocale: locale,
  preferredContentLocale: locale,
  avatarUpdatedAt: null,
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
);

final class _AdminAuthFake implements AdminAuthRepository {
  _AdminAuthFake({this.user, this.restoreFailuresRemaining = 0});

  final AuthenticatedUser? user;
  int restoreFailuresRemaining;
  var loginCalls = 0;

  @override
  Future<AuthenticatedUser?> restore() async {
    if (restoreFailuresRemaining > 0) {
      restoreFailuresRemaining -= 1;
      throw ApiException.network('offline', StateError('offline'));
    }
    return user;
  }

  @override
  Future<AuthenticatedUser> login({
    required String email,
    required String password,
  }) async {
    loginCalls += 1;
    return _admin();
  }

  @override
  Future<void> logout() async {}

  @override
  void dispose() {}
}

final class _AdminContentFake implements AdminContentRepository {
  _AdminContentFake({
    this.subjectsFuture,
    this.secondSubjectsPage,
    this.failSubjects = false,
    this.contentItems = const [],
    this.ragStatusValue,
  });

  final Future<AdminNamedItemPage>? subjectsFuture;
  final AdminNamedItemPage? secondSubjectsPage;
  final bool failSubjects;
  final List<AdminEducationalContent> contentItems;
  final RAGContentStatusDto? ragStatusValue;
  int processRagCalls = 0;
  int removeRagCalls = 0;
  int subjectsCalls = 0;
  int categoriesCalls = 0;
  int chaptersCalls = 0;
  int contentPageCalls = 0;
  bool? lastForce;

  @override
  Future<AdminGradeLevelPageDto> gradeLevels({
    String? stage,
    String? query,
    String? status,
    String? cursor,
    int limit = 100,
  }) async => const AdminGradeLevelPageDto(items: [], nextCursor: null);

  @override
  Future<AdminGradeLevelDto> createGradeLevel({
    required String code,
    required String stage,
    required int gradeNumber,
    required String nameEn,
    required String nameAr,
    required String status,
    required int sortOrder,
  }) => throw UnsupportedError('Not used by this widget test');

  @override
  Future<AdminGradeLevelDto> updateGradeLevel(
    String id, {
    String? code,
    String? stage,
    int? gradeNumber,
    String? nameEn,
    String? nameAr,
    String? status,
    int? sortOrder,
  }) => throw UnsupportedError('Not used by this widget test');

  @override
  Future<void> deleteGradeLevel(String id) =>
      throw UnsupportedError('Not used by this widget test');

  @override
  Future<AdminNamedItemPage> subjects({
    String? stage,
    String? gradeLevelId,
    String? educationTrack,
    String? stream,
    String? term,
    String? academicYear,
  }) async {
    subjectsCalls++;
    if (failSubjects) throw StateError('database unavailable');
    return subjectsFuture ??
        const AdminNamedItemPage(items: [], nextCursor: null);
  }

  @override
  Future<AdminNamedItemPage> categories() async {
    categoriesCalls++;
    return const AdminNamedItemPage(items: [], nextCursor: null);
  }

  @override
  Future<AdminNamedItemPage> chapters() async {
    chaptersCalls++;
    return const AdminNamedItemPage(items: [], nextCursor: null);
  }

  @override
  Future<AdminContentPage> content({
    String? query,
    String? kind,
    String? resourceType,
  }) async => AdminContentPage(items: contentItems, nextCursor: null);

  @override
  Future<AdminNamedItemPage> namedPage({
    required String resource,
    String? query,
    String? status,
    String? subjectId,
    String? stage,
    String? gradeLevelId,
    String? educationTrack,
    String? stream,
    String? term,
    String? academicYear,
    String? cursor,
    int limit = 25,
  }) => switch (resource) {
    'subjects' =>
      cursor != null && secondSubjectsPage != null
          ? Future.value(secondSubjectsPage)
          : subjects(),
    'categories' => categories(),
    _ => chapters(),
  };

  @override
  Future<AdminContentPage> contentPage({
    String? query,
    String? kind,
    String? resourceType,
    String? status,
    String? subjectId,
    String? chapterId,
    String? categoryId,
    String? stage,
    String? gradeLevelId,
    String? educationTrack,
    String? stream,
    String? term,
    String? academicYear,
    bool? ragIndexed,
    String? cursor,
    int limit = 25,
  }) {
    contentPageCalls++;
    return content(query: query, kind: kind, resourceType: resourceType);
  }

  @override
  Future<AdminNamedItem> createNamed({
    required String resource,
    String? subjectId,
    required List<NamedTranslationInput> translations,
    required String status,
    required int sortOrder,
    List<SubjectAcademicMappingInput>? academicMappings,
    String? term,
  }) => throw UnsupportedError('Not used by this widget test');

  @override
  Future<AdminNamedItem> updateNamed({
    required String resource,
    required String id,
    String? subjectId,
    required List<NamedTranslationInput> translations,
    required String status,
    required int sortOrder,
    List<SubjectAcademicMappingInput>? academicMappings,
    String? term,
    bool clearTerm = false,
  }) => throw UnsupportedError('Not used by this widget test');

  @override
  Future<void> archiveNamed({required String resource, required String id}) =>
      throw UnsupportedError('Not used by this widget test');

  @override
  Future<AdminEducationalContent> createContent({
    required String kind,
    required String subjectId,
    String? chapterId,
    String? categoryId,
    String? resourceType,
    String? term,
    String? academicYear,
    String? authorOrSource,
    required List<ContentTranslationInput> translations,
    required String status,
    required int sortOrder,
  }) => throw UnsupportedError('Not used by this widget test');

  @override
  Future<AdminEducationalContent> updateContent({
    required AdminEducationalContent existing,
    required String subjectId,
    String? chapterId,
    String? categoryId,
    String? resourceType,
    String? term,
    String? academicYear,
    String? authorOrSource,
    required List<ContentTranslationInput> translations,
    required String status,
    required int sortOrder,
  }) => throw UnsupportedError('Not used by this widget test');

  @override
  Future<void> archiveContent(String id) =>
      throw UnsupportedError('Not used by this widget test');

  @override
  Future<ContentDocument> uploadPdf({
    required String contentId,
    required String filename,
    required Uint8List bytes,
    required String locale,
    String purpose = 'primary_pdf',
    int sortOrder = 0,
    int? startPage,
    int? endPage,
    String? label,
  }) => throw UnsupportedError('Not used by this widget test');

  @override
  Future<ContentDocument> replacePdf({
    required String contentId,
    required String associationId,
    required String filename,
    required Uint8List bytes,
    int? startPage,
    int? endPage,
    String? label,
  }) => throw UnsupportedError('Not used by this widget test');

  @override
  Future<ContentDocument> linkExistingPdf({
    required String contentId,
    required String fileId,
    required String locale,
    String purpose = 'primary_pdf',
    int sortOrder = 0,
    int? startPage,
    int? endPage,
    String? label,
  }) => throw UnsupportedError('Not used by this widget test');

  @override
  Future<ContentDocument> updatePdfAssociation({
    required String contentId,
    required String associationId,
    String? locale,
    String? purpose,
    int? sortOrder,
    int? startPage,
    int? endPage,
    bool clearPageRange = false,
    String? label,
    bool clearLabel = false,
  }) => throw UnsupportedError('Not used by this widget test');

  @override
  Future<void> deletePdf({
    required String contentId,
    required String associationId,
  }) => throw UnsupportedError('Not used by this widget test');

  @override
  Future<FileOcrStatusDto> triggerFileOcr(
    String fileId, {
    bool force = false,
  }) async => FileOcrStatusDto(
    fileId: fileId,
    textAvailable: false,
    ocrStatus: 'queued',
    ocrPageCount: 0,
  );

  @override
  Future<RAGContentStatusDto> ragStatus(String contentId) async {
    return ragStatusValue ??
        RAGContentStatusDto(contentId: contentId, items: const []);
  }

  @override
  Future<RAGContentStatusDto> processRag(
    String contentId, {
    required bool force,
  }) async {
    processRagCalls += 1;
    lastForce = force;
    return ragStatus(contentId);
  }

  @override
  Future<void> removeRag(String contentId) async {
    removeRagCalls += 1;
  }
}

AdminEducationalContent _content() => const AdminEducationalContent(
  id: 'content-1',
  kind: 'lesson',
  subjectId: 'subject-1',
  chapterId: null,
  categoryId: null,
  status: 'published',
  sortOrder: 0,
  translations: [
    AdminContentTranslation(
      locale: 'en',
      title: 'Differentiation',
      description: null,
      body: 'The chain rule differentiates composite functions.',
    ),
  ],
  files: [],
);

AdminEducationalContent _pdfBook() => const AdminEducationalContent(
  id: 'pdf-book-1',
  kind: 'book',
  subjectId: 'math',
  chapterId: null,
  categoryId: null,
  status: 'published',
  sortOrder: 0,
  translations: [
    AdminContentTranslation(
      locale: 'en',
      title: 'Physics textbook',
      description: null,
      body: null,
    ),
  ],
  files: [
    ContentDocument(
      associationId: 'association-1',
      fileId: 'file-1',
      locale: 'en',
      purpose: 'primary',
      sortOrder: 0,
      originalFilename: 'physics.pdf',
      mimeType: 'application/pdf',
      sizeBytes: 1048576,
      sha256: 'abc',
      pageCount: 42,
      textAvailable: true,
    ),
  ],
);

RAGContentStatusDto _ragStatus() => RAGContentStatusDto(
  contentId: 'content-1',
  items: [
    RAGIngestionDto(
      id: 'ingestion-1',
      contentId: 'content-1',
      sourceKind: 'body',
      sourceId: 'translation-1',
      locale: 'en',
      sourceSha256: 'abc',
      status: 'completed',
      chunkCount: 2,
      embeddingProviderName: 'ollama',
      embeddingModelName: 'nomic-embed-text',
      embeddingModelVersion: 'digest-v1',
      errorCode: null,
      errorDetail: null,
      createdAt: DateTime.utc(2026, 9, 5),
      startedAt: DateTime.utc(2026, 9, 5),
      completedAt: DateTime.utc(2026, 9, 5),
    ),
  ],
);

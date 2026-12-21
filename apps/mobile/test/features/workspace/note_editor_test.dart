import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_mobile/features/workspace/domain/workspace_entities.dart';
import 'package:student_mobile/features/workspace/domain/workspace_repository.dart';
import 'package:student_mobile/features/workspace/presentation/note_editor_screen.dart';
import 'package:student_mobile/features/workspace/presentation/workspace_providers.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('creates a note anchored to the current PDF page',
      (tester) async {
    final repository = _FakeWorkspaceRepository();
    await tester.pumpWidget(ProviderScope(
      overrides: [workspaceRepositoryProvider.overrideWithValue(repository)],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: NoteEditorScreen(contentFileId: 'file-1', pageNumber: 3),
      ),
    ));

    expect(find.text('Attached to PDF page 3'), findsOneWidget);
    await tester.enterText(
        find.byKey(const Key('workspaceNoteTitle')), 'Proof');
    await tester.enterText(
        find.byKey(const Key('workspaceNoteBody')), 'Check line 2');
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(repository.createdTitle, 'Proof');
    expect(repository.createdFileId, 'file-1');
    expect(repository.createdPage, 3);
  });

  testWidgets('note editor follows Arabic RTL and validates blank notes',
      (tester) async {
    final repository = _FakeWorkspaceRepository();
    await tester.pumpWidget(ProviderScope(
      overrides: [workspaceRepositoryProvider.overrideWithValue(repository)],
      child: const MaterialApp(
        locale: Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: NoteEditorScreen(),
      ),
    ));

    expect(find.text('إضافة ملاحظة'), findsOneWidget);
    expect(
        tester
            .widget<Directionality>(find.byType(Directionality).first)
            .textDirection,
        TextDirection.rtl);
    await tester.tap(find.text('حفظ'));
    await tester.pump();
    expect(repository.createdTitle, isNull);
  });
}

final class _FakeWorkspaceRepository implements WorkspaceRepository {
  String? createdTitle;
  String? createdFileId;
  int? createdPage;

  @override
  Future<PersonalNote> createNote({
    required String title,
    required String body,
    String? contentId,
    String? contentFileId,
    int? pageNumber,
  }) async {
    createdTitle = title;
    createdFileId = contentFileId;
    createdPage = pageNumber;
    return PersonalNote(
      id: 'note-1',
      title: title,
      body: body,
      contentId: contentId,
      contentFileId: contentFileId,
      pageNumber: pageNumber,
    );
  }

  @override
  Future<void> deleteNote(String noteId) async {}

  @override
  Future<WorkspacePage<WorkspaceBookmark>> listBookmarks({
    required String locale,
    String? cursor,
    int limit = 25,
  }) async =>
      const WorkspacePage(items: [], nextCursor: null);

  @override
  Future<WorkspacePage<PersonalNote>> listNotes({
    String? query,
    String? contentId,
    String? cursor,
    int limit = 25,
  }) async =>
      const WorkspacePage(items: [], nextCursor: null);

  @override
  Future<SavedQuestionPage> listSavedQuestions({
    required String locale,
    String? query,
    String? cursor,
    int limit = 25,
  }) async =>
      const WorkspacePage(items: [], nextCursor: null);

  @override
  Future<void> removeSavedQuestion(String questionId) async {}

  @override
  Future<void> saveQuestion(String questionId) async {}

  @override
  Future<PersonalNote> updateNote(
    String noteId, {
    required String title,
    required String body,
    String? contentId,
    String? contentFileId,
    int? pageNumber,
  }) async =>
      PersonalNote(
        id: noteId,
        title: title,
        body: body,
        contentId: contentId,
        contentFileId: contentFileId,
        pageNumber: pageNumber,
      );
}

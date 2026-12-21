import 'package:api_client/api_client.dart';
import 'package:student_mobile/features/questions/domain/question_entities.dart';
import 'package:student_mobile/features/workspace/domain/workspace_entities.dart';
import 'package:student_mobile/features/workspace/domain/workspace_repository.dart';

final class ApiWorkspaceRepository implements WorkspaceRepository {
  const ApiWorkspaceRepository(this._api);

  final ApiClient _api;

  @override
  Future<WorkspacePage<PersonalNote>> listNotes({
    String? query,
    String? contentId,
    String? cursor,
    int limit = 25,
  }) async {
    final page = await _api.listPersonalNotes(
      query: query,
      contentId: contentId,
      cursor: cursor,
      limit: limit,
    );
    return WorkspacePage(
      items: page.items.map(_note).toList(growable: false),
      nextCursor: page.nextCursor,
    );
  }

  @override
  Future<PersonalNote> createNote({
    required String title,
    required String body,
    String? contentId,
    String? contentFileId,
    int? pageNumber,
  }) async =>
      _note(await _api.createPersonalNote(
        title: title,
        body: body,
        contentId: contentId,
        contentFileId: contentFileId,
        pageNumber: pageNumber,
      ));

  @override
  Future<PersonalNote> updateNote(
    String noteId, {
    required String title,
    required String body,
    String? contentId,
    String? contentFileId,
    int? pageNumber,
  }) async =>
      _note(await _api.updatePersonalNote(
        noteId,
        title: title,
        body: body,
        contentId: contentId,
        contentFileId: contentFileId,
        pageNumber: pageNumber,
      ));

  @override
  Future<void> deleteNote(String noteId) => _api.deletePersonalNote(noteId);

  @override
  Future<WorkspacePage<WorkspaceBookmark>> listBookmarks({
    required String locale,
    String? cursor,
    int limit = 25,
  }) async {
    final page = await _api.listWorkspaceBookmarks(
      locale: locale,
      cursor: cursor,
      limit: limit,
    );
    return WorkspacePage(
      items: page.items
          .map((item) => WorkspaceBookmark(
                id: item.id,
                contentId: item.contentId,
                contentTitle: item.contentTitle,
                contentFileId: item.contentFileId,
                pageNumber: item.pageNumber,
              ))
          .toList(growable: false),
      nextCursor: page.nextCursor,
    );
  }

  @override
  Future<SavedQuestionPage> listSavedQuestions({
    required String locale,
    String? query,
    String? cursor,
    int limit = 25,
  }) async {
    final page = await _api.listSavedQuestions(
      locale: locale,
      query: query,
      cursor: cursor,
      limit: limit,
    );
    return WorkspacePage(
      items: page.items.map(_question).toList(growable: false),
      nextCursor: page.nextCursor,
    );
  }

  @override
  Future<void> saveQuestion(String questionId) => _api.saveQuestion(questionId);

  @override
  Future<void> removeSavedQuestion(String questionId) =>
      _api.removeSavedQuestion(questionId);

  PersonalNote _note(PersonalNoteDto item) => PersonalNote(
        id: item.id,
        title: item.title,
        body: item.body,
        contentId: item.contentId,
        contentFileId: item.contentFileId,
        pageNumber: item.pageNumber,
      );

  PracticeQuestion _question(QuestionDto item) => PracticeQuestion(
        id: item.id,
        revisionId: item.revisionId,
        subjectId: item.subjectId,
        chapterId: item.chapterId,
        lessonId: item.lessonId,
        difficulty: QuestionDifficulty.values.firstWhere(
          (value) => value.apiValue == item.difficulty,
        ),
        type: QuestionType.fromApi(item.questionType),
        text: item.questionText,
        options: item.options
            .map((option) => QuestionOption(
                  id: option.id,
                  key: option.key,
                  text: option.text,
                ))
            .toList(growable: false),
        marks: item.marks,
      );
}

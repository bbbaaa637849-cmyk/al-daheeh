import 'package:student_mobile/features/workspace/domain/workspace_entities.dart';

abstract interface class WorkspaceRepository {
  Future<WorkspacePage<PersonalNote>> listNotes({
    String? query,
    String? contentId,
    String? cursor,
    int limit = 25,
  });

  Future<PersonalNote> createNote({
    required String title,
    required String body,
    String? contentId,
    String? contentFileId,
    int? pageNumber,
  });

  Future<PersonalNote> updateNote(
    String noteId, {
    required String title,
    required String body,
    String? contentId,
    String? contentFileId,
    int? pageNumber,
  });

  Future<void> deleteNote(String noteId);

  Future<WorkspacePage<WorkspaceBookmark>> listBookmarks({
    required String locale,
    String? cursor,
    int limit = 25,
  });

  Future<SavedQuestionPage> listSavedQuestions({
    required String locale,
    String? query,
    String? cursor,
    int limit = 25,
  });

  Future<void> saveQuestion(String questionId);
  Future<void> removeSavedQuestion(String questionId);
}

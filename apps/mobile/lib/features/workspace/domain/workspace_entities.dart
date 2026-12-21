import 'package:student_mobile/features/questions/domain/question_entities.dart';

final class WorkspacePage<T> {
  const WorkspacePage({required this.items, required this.nextCursor});

  final List<T> items;
  final String? nextCursor;
}

final class PersonalNote {
  const PersonalNote({
    required this.id,
    required this.title,
    required this.body,
    required this.contentId,
    required this.contentFileId,
    required this.pageNumber,
  });

  final String id;
  final String title;
  final String body;
  final String? contentId;
  final String? contentFileId;
  final int? pageNumber;
}

final class WorkspaceBookmark {
  const WorkspaceBookmark({
    required this.id,
    required this.contentId,
    required this.contentTitle,
    required this.contentFileId,
    required this.pageNumber,
  });

  final String id;
  final String contentId;
  final String? contentTitle;
  final String contentFileId;
  final int pageNumber;
}

typedef SavedQuestionPage = WorkspacePage<PracticeQuestion>;

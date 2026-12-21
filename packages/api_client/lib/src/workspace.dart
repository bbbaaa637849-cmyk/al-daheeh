final class PersonalNoteDto {
  const PersonalNoteDto({
    required this.id,
    required this.title,
    required this.body,
    required this.contentId,
    required this.contentFileId,
    required this.pageNumber,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PersonalNoteDto.fromJson(Map<String, Object?> json) {
    return PersonalNoteDto(
      id: _string(json, 'id'),
      title: _string(json, 'title'),
      body: _string(json, 'body'),
      contentId: _optionalString(json, 'content_id'),
      contentFileId: _optionalString(json, 'content_file_id'),
      pageNumber: json['page_number'] as int?,
      createdAt: DateTime.parse(_string(json, 'created_at')),
      updatedAt: DateTime.parse(_string(json, 'updated_at')),
    );
  }

  final String id;
  final String title;
  final String body;
  final String? contentId;
  final String? contentFileId;
  final int? pageNumber;
  final DateTime createdAt;
  final DateTime updatedAt;
}

final class PersonalNotePageDto {
  const PersonalNotePageDto({required this.items, required this.nextCursor});

  factory PersonalNotePageDto.fromJson(Map<String, Object?> json) {
    return PersonalNotePageDto(
      items: _objects(json, 'items')
          .map(PersonalNoteDto.fromJson)
          .toList(growable: false),
      nextCursor: _optionalString(json, 'next_cursor'),
    );
  }

  final List<PersonalNoteDto> items;
  final String? nextCursor;
}

final class WorkspaceBookmarkDto {
  const WorkspaceBookmarkDto({
    required this.id,
    required this.contentId,
    required this.contentTitle,
    required this.contentFileId,
    required this.pageNumber,
  });

  factory WorkspaceBookmarkDto.fromJson(Map<String, Object?> json) {
    return WorkspaceBookmarkDto(
      id: _string(json, 'id'),
      contentId: _string(json, 'content_id'),
      contentTitle: _optionalString(json, 'content_title'),
      contentFileId: _string(json, 'content_file_id'),
      pageNumber: json['page_number'] as int,
    );
  }

  final String id;
  final String contentId;
  final String? contentTitle;
  final String contentFileId;
  final int pageNumber;
}

final class WorkspaceBookmarkPageDto {
  const WorkspaceBookmarkPageDto(
      {required this.items, required this.nextCursor});

  factory WorkspaceBookmarkPageDto.fromJson(Map<String, Object?> json) {
    return WorkspaceBookmarkPageDto(
      items: _objects(json, 'items')
          .map(WorkspaceBookmarkDto.fromJson)
          .toList(growable: false),
      nextCursor: _optionalString(json, 'next_cursor'),
    );
  }

  final List<WorkspaceBookmarkDto> items;
  final String? nextCursor;
}

String _string(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('Expected "$key" to be a string.');
  }
  return value;
}

String? _optionalString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String) {
    throw FormatException('Expected "$key" to be a string.');
  }
  return value;
}

List<Map<String, Object?>> _objects(Map<String, Object?> json, String key) {
  final values = json[key];
  if (values is! List<Object?>) {
    throw FormatException('Expected "$key" to be a list.');
  }
  return values.map((value) {
    if (value is! Map<String, Object?>) {
      throw const FormatException('Expected a JSON object.');
    }
    return value;
  }).toList(growable: false);
}

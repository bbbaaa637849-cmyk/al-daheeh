import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/features/workspace/domain/workspace_entities.dart';
import 'package:student_mobile/features/workspace/presentation/workspace_providers.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';

final class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({
    super.key,
    this.note,
    this.contentId,
    this.contentFileId,
    this.pageNumber,
  });

  final PersonalNote? note;
  final String? contentId;
  final String? contentFileId;
  final int? pageNumber;

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

final class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  late final TextEditingController _title;
  late final TextEditingController _body;
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.note?.title ?? '');
    _body = TextEditingController(text: widget.note?.body ?? '');
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      final note = widget.note;
      if (note == null) {
        await repository.createNote(
          title: _title.text.trim(),
          body: _body.text.trim(),
          contentId: widget.contentId,
          contentFileId: widget.contentFileId,
          pageNumber: widget.pageNumber,
        );
      } else {
        await repository.updateNote(
          note.id,
          title: _title.text.trim(),
          body: _body.text.trim(),
          contentId: note.contentId,
          contentFileId: note.contentFileId,
          pageNumber: note.pageNumber,
        );
      }
      ref.read(workspaceNotesRevisionProvider.notifier).state += 1;
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppLocalizations.of(context).workspaceActionFailed),
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final attachedPage = widget.note?.pageNumber ?? widget.pageNumber;
    final attachedContent = widget.note?.contentId ?? widget.contentId;
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.note == null
              ? l10n.workspaceAddNote
              : l10n.workspaceEditNote)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsetsDirectional.all(20),
          children: [
            if (attachedPage != null)
              Chip(label: Text(l10n.workspaceAttachedPage(attachedPage)))
            else if (attachedContent != null)
              Chip(label: Text(l10n.workspaceAttachedContent)),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('workspaceNoteTitle'),
              controller: _title,
              maxLength: 160,
              decoration: InputDecoration(
                labelText: l10n.workspaceNoteTitle,
                border: const OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? l10n.workspaceNoteTitle
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const Key('workspaceNoteBody'),
              controller: _body,
              minLines: 8,
              maxLines: 16,
              maxLength: 10000,
              decoration: InputDecoration(
                labelText: l10n.workspaceNoteBody,
                alignLabelWithHint: true,
                border: const OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? l10n.workspaceNoteBody
                  : null,
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save_outlined),
              label: Text(l10n.workspaceSave),
            ),
          ],
        ),
      ),
    );
  }
}

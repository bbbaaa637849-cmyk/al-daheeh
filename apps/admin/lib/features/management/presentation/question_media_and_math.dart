import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_admin/core/academic_structure.dart';
import 'package:student_admin/features/management/presentation/admin_operations_controller.dart';
import 'package:student_admin/l10n/generated/app_localizations.dart';

final _imageBytesCache = <String, Uint8List>{};

const _supportedImageTypes = <String, String>{
  'png': 'image/png',
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'webp': 'image/webp',
};

/// Picks and uploads a PNG/JPEG/WebP image via `POST /v1/admin/questions/media`
/// and caches its bytes locally for immediate preview.
Future<AssessmentMediaDto?> pickAndUploadQuestionImage({
  required BuildContext context,
  required WidgetRef ref,
}) async {
  final l = AppLocalizations.of(context);
  final file = await openFile(
    acceptedTypeGroups: const [
      XTypeGroup(
        label: 'Images (PNG / JPEG / WebP)',
        extensions: ['png', 'jpg', 'jpeg', 'webp'],
        mimeTypes: ['image/png', 'image/jpeg', 'image/webp'],
      ),
    ],
  );
  if (file == null || !context.mounted) return null;
  final extension = file.name.contains('.')
      ? file.name.split('.').last.toLowerCase()
      : '';
  final contentType = _supportedImageTypes[extension];
  if (contentType == null) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l.invalidImageFile)));
    return null;
  }
  final bytes = await file.readAsBytes();
  if (!context.mounted) return null;
  if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l.invalidImageFile)));
    return null;
  }
  final uploaded = await ref
      .read(adminOperationsRepositoryProvider)
      .uploadQuestionMedia(
        fileName: file.name,
        bytes: bytes,
        contentType: contentType,
      );
  _imageBytesCache[uploaded.id] = bytes;
  if (context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l.imageUploaded)));
  }
  return uploaded;
}

/// Fetches and renders an authenticated assessment image by `mediaId` without
/// leaking bearer tokens in query parameters.
final class AuthenticatedQuestionImage extends ConsumerStatefulWidget {
  const AuthenticatedQuestionImage({
    super.key,
    required this.mediaId,
    this.maxHeight = 180,
  });

  final String mediaId;
  final double maxHeight;

  @override
  ConsumerState<AuthenticatedQuestionImage> createState() =>
      _AuthenticatedQuestionImageState();
}

final class _AuthenticatedQuestionImageState
    extends ConsumerState<AuthenticatedQuestionImage> {
  Future<Uint8List>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AuthenticatedQuestionImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mediaId != widget.mediaId) {
      _load();
    }
  }

  void _load() {
    final cached = _imageBytesCache[widget.mediaId];
    if (cached != null) {
      _future = Future<Uint8List>.value(cached);
      return;
    }
    _future = ref
        .read(adminOperationsRepositoryProvider)
        .downloadQuestionMedia(widget.mediaId)
        .then((bytes) {
          final data = Uint8List.fromList(bytes);
          _imageBytesCache[widget.mediaId] = data;
          return data;
        });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FutureBuilder<Uint8List>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return SizedBox(
            height: 72,
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.broken_image_outlined, color: scheme.error),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    widget.mediaId,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          );
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: widget.maxHeight),
            child: Image.memory(
              snapshot.data!,
              fit: BoxFit.contain,
            ),
          ),
        );
      },
    );
  }
}

/// Reusable image upload / preview / replace / remove section used in both
/// `_QuestionEditor` and `_PassageEditor`.
final class AssessmentImagePickerField extends ConsumerStatefulWidget {
  const AssessmentImagePickerField({
    super.key,
    required this.label,
    required this.mediaId,
    required this.onChanged,
  });

  final String label;
  final String? mediaId;
  final ValueChanged<String?> onChanged;

  @override
  ConsumerState<AssessmentImagePickerField> createState() =>
      _AssessmentImagePickerFieldState();
}

final class _AssessmentImagePickerFieldState
    extends ConsumerState<AssessmentImagePickerField> {
  bool _uploading = false;

  Future<void> _upload() async {
    if (_uploading) return;
    setState(() => _uploading = true);
    try {
      final media = await pickAndUploadQuestionImage(
        context: context,
        ref: ref,
      );
      if (media != null && mounted) {
        widget.onChanged(media.id);
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).operationFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.image_outlined, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.label,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              if (_uploading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else ...[
                OutlinedButton.icon(
                  onPressed: _upload,
                  icon: const Icon(Icons.upload_outlined, size: 18),
                  label: Text(
                    widget.mediaId == null ? l.uploadImage : l.replaceImage,
                  ),
                ),
                if (widget.mediaId != null) ...[
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: l.removeImage,
                    onPressed: () => widget.onChanged(null),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l.imageUploadHint,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (widget.mediaId != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AuthenticatedQuestionImage(mediaId: widget.mediaId!),
            ),
          ],
        ],
      ),
    );
  }
}

const _mathSnippets = <({String label, String latex})>[
  (label: r'$…$', latex: r'$x$'),
  (label: r'$$…$$', latex: r'$$x = 0$$'),
  (label: 'a/b', latex: r'\frac{a}{b}'),
  (label: '√x', latex: r'\sqrt{x}'),
  (label: 'x²', latex: r'x^{2}'),
  (label: 'x₁', latex: r'x_{1}'),
  (label: '±', latex: r'\pm'),
  (label: '×', latex: r'\times'),
  (label: '÷', latex: r'\div'),
  (label: '≤', latex: r'\leq'),
  (label: '≥', latex: r'\geq'),
  (label: '≠', latex: r'\neq'),
  (label: 'π', latex: r'\pi'),
  (label: 'θ', latex: r'\theta'),
  (label: '°', latex: r'\degree'),
  (label: '→', latex: r'\rightarrow'),
  (label: '∑', latex: r'\sum_{i=1}^{n}'),
  (label: '∫', latex: r'\int_{a}^{b}'),
];

/// Collapsible LaTeX math authoring toolbar and live readable math preview.
final class MathAuthoringHelper extends StatefulWidget {
  const MathAuthoringHelper({
    super.key,
    required this.targetController,
    required this.previewControllers,
  });

  final TextEditingController Function() targetController;
  final List<TextEditingController> previewControllers;

  @override
  State<MathAuthoringHelper> createState() => _MathAuthoringHelperState();
}

final class _MathAuthoringHelperState extends State<MathAuthoringHelper> {
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    for (final controller in widget.previewControllers) {
      controller.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    for (final controller in widget.previewControllers) {
      controller.removeListener(_onTextChanged);
    }
    super.dispose();
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  void _insert(String snippet) {
    final controller = widget.targetController();
    final selection = controller.selection;
    final text = controller.text;
    final start = selection.isValid && selection.start >= 0
        ? selection.start
        : text.length;
    final end = selection.isValid && selection.end >= 0
        ? selection.end
        : text.length;
    final updated = text.replaceRange(start, end, snippet);
    controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + snippet.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final mathPreviews = <String>[
      for (final controller in widget.previewControllers)
        if (controller.text.trim().isNotEmpty &&
            containsMathMarkup(controller.text))
          renderReadableMathPreview(controller.text.trim()),
    ];
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.functions_rounded, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l.mathHelperTitle,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l.mathHelperHint,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final item in _mathSnippets)
                        ActionChip(
                          label: Text(item.label),
                          tooltip: item.latex,
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _insert(item.latex),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          if (mathPreviews.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: BoxDecoration(
                color: scheme.secondaryContainer.withValues(alpha: 0.35),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(10),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.mathPreview,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final preview in mathPreviews)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: SelectableText(
                        preview,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Safely renders plain text or inline/display LaTeX (`$...$` / `$$...$$`)
/// with Unicode math formatting and LTR Bidi isolation for math spans.
final class MathPreviewText extends StatelessWidget {
  const MathPreviewText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
    this.softWrap,
  });

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;

  @override
  Widget build(BuildContext context) {
    return Text(
      formatMathDisplayText(text),
      style: style,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
    );
  }
}

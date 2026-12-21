import 'package:flutter/material.dart';
import 'tokens.dart';

/// Reusable localized loading, empty, and error presentation.
final class StudyStateView extends StatelessWidget {
  const StudyStateView(
      {super.key,
      required this.icon,
      required this.title,
      this.message,
      this.actionLabel,
      this.onAction,
      this.loading = false});

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(StudySpace.lg),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ExcludeSemantics(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(StudyRadius.card),
                  ),
                  child: Center(
                    child: loading
                        ? const CircularProgressIndicator()
                        : Icon(icon,
                            color: scheme.onSecondaryContainer, size: 30),
                  ),
                ),
              ),
              const SizedBox(height: StudySpace.md),
              Text(title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium),
              if (message != null) ...[
                const SizedBox(height: StudySpace.xs),
                Text(message!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: scheme.onSurfaceVariant)),
              ],
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: StudySpace.md),
                OutlinedButton.icon(
                    onPressed: onAction,
                    icon: const Icon(Icons.refresh),
                    label: Text(actionLabel!)),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

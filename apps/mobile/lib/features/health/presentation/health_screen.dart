import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/core/config/app_config.dart';
import 'package:student_mobile/features/health/domain/service_health.dart';
import 'package:student_mobile/features/health/presentation/health_controller.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';

final class HealthScreen extends ConsumerWidget {
  const HealthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizations = AppLocalizations.of(context);
    final health = ref.watch(serviceHealthProvider);
    final endpoint = ref.watch(appConfigProvider).apiBaseUri;

    return Scaffold(
      appBar: AppBar(title: Text(localizations.appTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.school_outlined,
                    size: 64,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    localizations.foundationTitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    localizations.foundationDescription,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 32),
                  Card(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            localizations.backendStatus,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 16),
                          health.when(
                            data: (value) => _ConnectedStatus(health: value),
                            error: (error, stackTrace) =>
                                const _UnavailableStatus(),
                            loading: () => const _LoadingStatus(),
                          ),
                          const Divider(height: 32),
                          Text(
                            localizations.apiEndpoint,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const SizedBox(height: 4),
                          SelectableText(endpoint.toString()),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _ConnectedStatus extends StatelessWidget {
  const _ConnectedStatus({required this.health});

  final ServiceHealth health;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                localizations.connectedStatus,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                  localizations.serviceVersion(health.service, health.version)),
            ],
          ),
        ),
      ],
    );
  }
}

final class _UnavailableStatus extends ConsumerWidget {
  const _UnavailableStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizations = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline,
                color: Theme.of(context).colorScheme.error),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    localizations.unavailableStatus,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(localizations.connectionError),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          onPressed: () => ref.invalidate(serviceHealthProvider),
          icon: const Icon(Icons.refresh),
          label: Text(localizations.retry),
        ),
      ],
    );
  }
}

final class _LoadingStatus extends StatelessWidget {
  const _LoadingStatus();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox.square(
          dimension: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(AppLocalizations.of(context).checkingStatus)),
      ],
    );
  }
}

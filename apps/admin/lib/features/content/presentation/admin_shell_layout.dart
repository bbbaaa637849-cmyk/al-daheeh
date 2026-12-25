import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_admin/features/auth/presentation/admin_auth_controller.dart';
import 'package:student_admin/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

/// Layout only. The authenticated dashboard owns selection and API-backed pages.
final class AdminShellLayout extends ConsumerWidget {
  const AdminShellLayout({
    super.key,
    required this.user,
    required this.labels,
    required this.icons,
    required this.selectedIndex,
    required this.onSelected,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onLocaleChanged,
    required this.child,
  });

  final AuthenticatedUser user;
  final List<String> labels;
  final List<IconData> icons;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<Locale> onLocaleChanged;
  final Widget child;

  static const _quickIndices = [0, 1, 10, 12, 14];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 960;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final canvas = dark ? StudyColors.darkNavy : const Color(0xFFF8FAFC);
    final sidebarColor = dark ? StudyColors.darkSurface : Colors.white;
    void select(int index) {
      onSelected(index);
      if (compact && Scaffold.maybeOf(context)?.isDrawerOpen == true) {
        Navigator.of(context).pop();
      }
    }

    final sidebar = Container(
      key: const Key('adminSidebar'),
      width: 242,
      color: sidebarColor,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(18, 20, 18, 20),
              child: Row(
                children: [
                  Image.asset(
                    'assets/branding/al-daheeh-icon-v1.png',
                    width: 42,
                    height: 42,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l.appTitle,
                      maxLines: 2,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: dark ? Colors.white : StudyColors.royalBlue,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsetsDirectional.fromSTEB(10, 0, 10, 16),
                children: [
                  for (var index = 0; index < labels.length; index++) ...[
                    if (index == 1 ||
                        index == 3 ||
                        index == 11 ||
                        index == 13 ||
                        index == 14 ||
                        index == 15)
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          12,
                          14,
                          12,
                          4,
                        ),
                        child: Text(
                          switch (index) {
                            1 => l.peopleSection,
                            3 => l.curriculumSection,
                            11 => l.assessmentsSection,
                            13 => l.aiSources,
                            14 => l.announcementsSection,
                            _ => l.settingsTitle,
                          },
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(bottom: 2),
                      child: Material(
                        color: selectedIndex == index
                            ? dark
                                  ? StudyColors.royalBlue
                                  : StudyColors.royalBlue
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        child: ListTile(
                          key: Key('admin-nav-$index'),
                          dense: true,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          leading: Icon(icons[index], size: 21),
                          iconColor: selectedIndex == index
                              ? Colors.white
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                          textColor: selectedIndex == index
                              ? Colors.white
                              : Theme.of(context).colorScheme.onSurface,
                          title: Text(
                            labels[index],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: selectedIndex == index
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                          onTap: () {
                            onSelected(index);
                            if (compact) Navigator.of(context).pop();
                          },
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      backgroundColor: canvas,
      drawer: compact ? Drawer(width: 260, child: sidebar) : null,
      appBar: AppBar(
        backgroundColor: sidebarColor,
        title: compact
            ? Text(
                labels[selectedIndex],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              )
            : Align(
                alignment: AlignmentDirectional.centerStart,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: InkWell(
                    key: const Key('adminSearchButton'),
                    onTap: () =>
                        _searchSections(context, labels, icons, select),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 44,
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerLow,
                        border: Border.all(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.search_rounded, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              l.searchSections,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
        actions: [
          if (compact)
            IconButton(
              key: const Key('adminSearchButton'),
              tooltip: l.searchSections,
              onPressed: () => _searchSections(context, labels, icons, select),
              icon: const Icon(Icons.search_rounded),
            ),
          IconButton(
            key: const Key('adminNotificationsButton'),
            tooltip: l.notificationsTitle,
            onPressed: () => select(14),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          IconButton(
            key: const Key('adminThemeButton'),
            tooltip: l.appearanceTitle,
            onPressed: () =>
                onThemeModeChanged(dark ? ThemeMode.light : ThemeMode.dark),
            icon: Icon(
              dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
          PopupMenuButton<String>(
            key: const Key('adminProfileMenu'),
            tooltip: user.displayName,
            icon: CircleAvatar(
              radius: 16,
              child: Text(user.displayName.characters.first),
            ),
            onSelected: (value) {
              switch (value) {
                case 'settings':
                  select(15);
                case 'logout':
                  ref.read(adminAuthControllerProvider.notifier).logout();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(enabled: false, child: Text(user.displayName)),
              PopupMenuItem(value: 'settings', child: Text(l.settingsTitle)),
              PopupMenuItem(value: 'logout', child: Text(l.logout)),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Row(
        children: [
          if (!compact) sidebar,
          Expanded(
            child: KeyedSubtree(key: ValueKey(selectedIndex), child: child),
          ),
        ],
      ),
      bottomNavigationBar: compact
          ? SafeArea(
              top: false,
              child: NavigationBar(
                height: 70,
                selectedIndex: _quickIndices.contains(selectedIndex)
                    ? _quickIndices.indexOf(selectedIndex)
                    : 0,
                onDestinationSelected: (index) => select(_quickIndices[index]),
                destinations: [
                  for (final index in _quickIndices)
                    NavigationDestination(
                      icon: Icon(icons[index]),
                      label: labels[index],
                    ),
                ],
              ),
            )
          : null,
    );
  }

  Future<void> _searchSections(
    BuildContext context,
    List<String> labels,
    List<IconData> icons,
    ValueChanged<int> select,
  ) async {
    var query = '';
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final l = AppLocalizations.of(context);
          final matches = [
            for (var index = 0; index < labels.length; index++)
              if (query.isEmpty || labels[index].toLowerCase().contains(query))
                index,
          ];
          return AlertDialog(
            title: Text(l.searchSections),
            content: SizedBox(
              width: 450,
              height: 380,
              child: Column(
                children: [
                  TextField(
                    autofocus: true,
                    onChanged: (value) => setDialogState(
                      () => query = value.trim().toLowerCase(),
                    ),
                    decoration: InputDecoration(
                      hintText: l.searchSections,
                      prefixIcon: const Icon(Icons.search_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: matches.isEmpty
                        ? Center(child: Text(l.empty))
                        : ListView.builder(
                            itemCount: matches.length,
                            itemBuilder: (_, position) {
                              final index = matches[position];
                              return ListTile(
                                leading: Icon(icons[index]),
                                title: Text(labels[index]),
                                onTap: () {
                                  Navigator.pop(dialogContext);
                                  select(index);
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

final class AdminSettingsPanel extends StatelessWidget {
  const AdminSettingsPanel({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onLocaleChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<Locale> onLocaleChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsetsDirectional.all(24),
      children: [
        Text(l.settingsTitle, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsetsDirectional.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.appearanceTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                SegmentedButton<ThemeMode>(
                  selected: {themeMode},
                  onSelectionChanged: (values) =>
                      onThemeModeChanged(values.first),
                  segments: [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text(l.systemTheme),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text(l.lightTheme),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text(l.darkTheme),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  l.languageTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  selected: {Localizations.localeOf(context).languageCode},
                  onSelectionChanged: (values) =>
                      onLocaleChanged(Locale(values.first)),
                  segments: [
                    ButtonSegment(value: 'ar', label: Text(l.arabicLanguage)),
                    ButtonSegment(
                      value: 'en',
                      label: Text(
                        l.englishLanguage,
                        key: const Key('adminLanguageEnglish'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

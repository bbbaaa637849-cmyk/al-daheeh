import 'dart:async';

import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_admin/core/academic_structure.dart';
import 'package:student_admin/features/content/presentation/admin_content_controller.dart';
import 'package:student_admin/features/management/presentation/admin_operations_controller.dart';
import 'package:student_admin/l10n/generated/app_localizations.dart';

final class AdminAccountsScreen extends ConsumerStatefulWidget {
  const AdminAccountsScreen({super.key, required this.role});

  final String role;

  @override
  ConsumerState<AdminAccountsScreen> createState() =>
      _AdminAccountsScreenState();
}

final class _AdminAccountsScreenState
    extends ConsumerState<AdminAccountsScreen> {
  final _search = TextEditingController();
  final _academicYear = TextEditingController();
  late Future<AdminUserPageDto> _future;
  final _items = <AuthenticatedUser>[];
  List<AdminGradeLevelDto> _gradeLevels = const [];
  String? _cursor;
  String? _status;
  String? _stage;
  String? _gradeLevelId;
  String? _educationTrack;
  String? _stream;
  bool _loadingMore = false;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _future = _loadFirst();
    _loadGradeLevels();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _search.dispose();
    _academicYear.dispose();
    super.dispose();
  }

  Future<void> _loadGradeLevels() async {
    try {
      final page = await ref
          .read(adminContentRepositoryProvider)
          .gradeLevels(limit: 100);
      if (mounted) {
        setState(() => _gradeLevels = page.items);
      }
    } on Object {
      // Grade levels remain optional if the lookup fails.
    }
  }

  Future<AdminUserPageDto> _loadFirst() async {
    final page = await ref
        .read(adminOperationsRepositoryProvider)
        .users(
          role: widget.role,
          status: _status,
          query: _search.text,
          stage: widget.role == 'student' ? _stage : null,
          gradeLevelId: widget.role == 'student' ? _gradeLevelId : null,
          educationTrack: widget.role == 'student' ? _educationTrack : null,
          stream: widget.role == 'student' ? _stream : null,
          academicYear: widget.role == 'student'
              ? normalizeAcademicYear(_academicYear.text)
              : null,
        );
    _items
      ..clear()
      ..addAll(page.items);
    _cursor = page.nextCursor;
    return page;
  }

  void _refresh() => setState(() => _future = _loadFirst());

  Future<void> _loadMore() async {
    if (_cursor == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await ref
          .read(adminOperationsRepositoryProvider)
          .users(
            role: widget.role,
            status: _status,
            query: _search.text,
            stage: widget.role == 'student' ? _stage : null,
            gradeLevelId: widget.role == 'student' ? _gradeLevelId : null,
            educationTrack: widget.role == 'student' ? _educationTrack : null,
            stream: widget.role == 'student' ? _stream : null,
            academicYear: widget.role == 'student'
                ? normalizeAcademicYear(_academicYear.text)
                : null,
            cursor: _cursor,
          );
      if (mounted) {
        setState(() {
          _items.addAll(page.items);
          _cursor = page.nextCursor;
        });
      }
    } on Object {
      if (mounted) _showFailure();
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _edit(AuthenticatedUser? existing) async {
    final form = await showDialog<_UserForm>(
      context: context,
      builder: (_) => _UserDialog(
        existing: existing,
        defaultRole: widget.role,
        gradeLevels: _gradeLevels,
      ),
    );
    if (form == null || !mounted) return;
    final l = AppLocalizations.of(context);
    if (existing != null &&
        (form.status == 'disabled' ||
            (existing.roles.contains('admin') && form.role != 'admin'))) {
      if (!await _confirm(l.confirmDisableAccount) || !mounted) return;
    }
    try {
      final repository = ref.read(adminOperationsRepositoryProvider);
      if (existing == null) {
        await repository.createUser(
          email: form.email,
          displayName: form.displayName,
          password: form.password!,
          role: form.role,
          educationTrack: form.educationTrack,
          stage: form.stage,
          gradeLevelId: form.gradeLevelId,
          stream: form.stream,
          academicYear: form.academicYear,
        );
      } else {
        await repository.updateUser(
          existing.id,
          email: form.email,
          displayName: form.displayName,
          status: form.status,
          role: form.role,
          educationTrack: form.educationTrack,
          stage: form.stage,
          gradeLevelId: form.gradeLevelId,
          stream: form.stream,
          academicYear: form.academicYear,
          clearAcademicProfile: form.clearAcademicProfile,
        );
      }
      if (mounted) _refresh();
      if (mounted) _showSuccess();
    } on Object {
      if (mounted) _showFailure();
    }
  }

  Future<void> _delete(AuthenticatedUser account) async {
    if (!await _confirm(AppLocalizations.of(context).confirmDeleteAccount) ||
        !mounted) {
      return;
    }
    try {
      await ref.read(adminOperationsRepositoryProvider).deleteUser(account.id);
      if (mounted) {
        _refresh();
        _showSuccess();
      }
    } on Object {
      if (mounted) _showFailure();
    }
  }

  Future<bool> _confirm(String message) async {
    final l = AppLocalizations.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(l.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(l.confirm),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showFailure() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).operationFailed)),
    );
  }

  void _showSuccess() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).operationComplete)),
    );
  }

  Future<void> _openSessions(AuthenticatedUser account) async {
    final panel = _StudentSessionsDialog(student: account);
    if (MediaQuery.sizeOf(context).width < 760) {
      await showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => panel,
      );
    } else {
      await showGeneralDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierLabel: MaterialLocalizations.of(
          context,
        ).modalBarrierDismissLabel,
        barrierColor: Colors.black54,
        pageBuilder: (_, __, ___) =>
            Align(alignment: AlignmentDirectional.centerStart, child: panel),
      );
    }
  }

  Widget _actions(AuthenticatedUser account, AppLocalizations l) =>
      PopupMenuButton<String>(
        tooltip: l.actions,
        onSelected: (action) {
          switch (action) {
            case 'edit':
              _edit(account);
            case 'sessions':
              _openSessions(account);
            case 'delete':
              _delete(account);
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem(value: 'edit', child: Text(l.edit)),
          if (account.roles.contains('student'))
            PopupMenuItem(value: 'sessions', child: Text(l.activeSessions)),
          PopupMenuItem(value: 'delete', child: Text(l.delete)),
        ],
      );

  Widget _desktopTable(AppLocalizations l) {
    final languageCode = Localizations.localeOf(context).languageCode;
    final showAcademicColumn = widget.role == 'student';
    Widget cell(Widget child, {bool heading = false}) => Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 9, 12, 9),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          fontWeight: heading ? FontWeight.w800 : FontWeight.w500,
        ),
        maxLines: heading ? 1 : null,
        softWrap: heading ? false : null,
        overflow: heading ? TextOverflow.visible : null,
        child: child,
      ),
    );
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 24),
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: Table(
            key: const Key('adminAccountsTable'),
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            columnWidths: showAcademicColumn
                ? const {
                    0: FlexColumnWidth(2.5),
                    1: FlexColumnWidth(2.8),
                    2: FlexColumnWidth(1.2),
                    3: FlexColumnWidth(2.0),
                    4: FixedColumnWidth(112),
                  }
                : const {
                    0: FlexColumnWidth(3),
                    1: FlexColumnWidth(1.4),
                    2: FlexColumnWidth(1.4),
                    3: FlexColumnWidth(2.3),
                    4: FixedColumnWidth(112),
                  },
            border: TableBorder(
              horizontalInside: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            children: [
              TableRow(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerLow,
                ),
                children: [
                  cell(
                    Text(
                      l.displayName,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                    heading: true,
                  ),
                  cell(
                    Text(
                      showAcademicColumn ? l.academicProfile : l.role,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                    heading: true,
                  ),
                  cell(
                    Text(
                      l.accountStatus,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                    heading: true,
                  ),
                  cell(
                    Text(
                      l.activeSessions,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                    heading: true,
                  ),
                  cell(
                    Center(
                      child: Text(
                        l.actions,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                      ),
                    ),
                    heading: true,
                  ),
                ],
              ),
              for (final account in _items)
                TableRow(
                  key: ValueKey('admin-account-${account.id}'),
                  children: [
                    cell(
                      Text(
                        account.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    cell(
                      showAcademicColumn
                          ? Text(
                              formatStudentAcademicSummary(
                                l,
                                account,
                                _gradeLevels,
                                languageCode,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            )
                          : Text(account.isAdmin ? l.admin : l.student),
                    ),
                    cell(
                      Chip(
                        label: Text(
                          account.status == 'active' ? l.active : l.disabled,
                        ),
                      ),
                    ),
                    cell(
                      account.roles.contains('student')
                          ? TextButton.icon(
                              key: Key('student-sessions-${account.id}'),
                              onPressed: () => _openSessions(account),
                              icon: const Icon(Icons.devices_outlined),
                              label: Text(l.activeSessions),
                            )
                          : const SizedBox.shrink(),
                    ),
                    cell(Center(child: _actions(account, l))),
                  ],
                ),
            ],
          ),
        ),
        if (_cursor != null)
          Center(
            child: OutlinedButton(
              onPressed: _loadingMore ? null : _loadMore,
              child: Text(l.loadMore),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final filteredGrades = _stage == null
        ? _gradeLevels
        : _gradeLevels.where((item) => item.stage == _stage).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 8),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                widget.role == 'admin' ? l.admins : l.students,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              FilledButton.icon(
                onPressed: () => _edit(null),
                icon: const Icon(Icons.person_add_alt_1),
                label: Text(l.add),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 8),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 280,
                child: TextField(
                  key: const Key('adminAccountSearch'),
                  controller: _search,
                  onChanged: (_) {
                    _searchDebounce?.cancel();
                    _searchDebounce = Timer(
                      const Duration(milliseconds: 300),
                      _refresh,
                    );
                  },
                  onSubmitted: (_) {
                    _searchDebounce?.cancel();
                    _refresh();
                  },
                  decoration: InputDecoration(
                    labelText: l.searchAccounts,
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      tooltip: l.searchAccounts,
                      onPressed: _refresh,
                      icon: const Icon(Icons.arrow_forward),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 180,
                child: DropdownButtonFormField<String?>(
                  isExpanded: true,
                  initialValue: _status,
                  decoration: InputDecoration(labelText: l.status),
                  items: [
                    DropdownMenuItem(value: null, child: Text(l.allStatuses)),
                    DropdownMenuItem(value: 'active', child: Text(l.active)),
                    DropdownMenuItem(
                      value: 'disabled',
                      child: Text(l.disabled),
                    ),
                  ],
                  onChanged: (value) {
                    _status = value;
                    _refresh();
                  },
                ),
              ),
              if (widget.role == 'student') ...[
                SizedBox(
                  width: 170,
                  child: DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: _stage,
                    decoration: InputDecoration(labelText: l.stage),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.allStages)),
                      for (final stage in kEgyptianStages)
                        DropdownMenuItem(
                          value: stage,
                          child: Text(stageLabel(l, stage)),
                        ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _stage = value;
                        if (_gradeLevelId != null &&
                            value != null &&
                            !_gradeLevels.any(
                              (g) => g.id == _gradeLevelId && g.stage == value,
                            )) {
                          _gradeLevelId = null;
                        }
                      });
                      _refresh();
                    },
                  ),
                ),
                SizedBox(
                  width: 210,
                  child: DropdownButtonFormField<String?>(
                    key: ValueKey('student-grade-filter-$_stage'),
                    isExpanded: true,
                    initialValue: filteredGrades.any((g) => g.id == _gradeLevelId)
                        ? _gradeLevelId
                        : null,
                    decoration: InputDecoration(labelText: l.gradeLevel),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.allGrades)),
                      for (final grade in filteredGrades)
                        DropdownMenuItem(
                          value: grade.id,
                          child: Text(gradeLevelLabel(grade, languageCode)),
                        ),
                    ],
                    onChanged: (value) {
                      _gradeLevelId = value;
                      _refresh();
                    },
                  ),
                ),
                SizedBox(
                  width: 170,
                  child: DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: _educationTrack,
                    decoration: InputDecoration(labelText: l.educationTrack),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.allTracks)),
                      for (final track in kEgyptianTracks)
                        DropdownMenuItem(
                          value: track,
                          child: Text(trackLabel(l, track)),
                        ),
                    ],
                    onChanged: (value) {
                      _educationTrack = value;
                      _refresh();
                    },
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: _stream,
                    decoration: InputDecoration(labelText: l.stream),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.allStreams)),
                      for (final stream in kEgyptianStreams)
                        DropdownMenuItem(
                          value: stream,
                          child: Text(streamLabel(l, stream)),
                        ),
                    ],
                    onChanged: (value) {
                      _stream = value;
                      _refresh();
                    },
                  ),
                ),
                SizedBox(
                  width: 160,
                  child: TextField(
                    controller: _academicYear,
                    onSubmitted: (_) => _refresh(),
                    decoration: InputDecoration(
                      labelText: l.academicYear,
                      hintText: l.academicYearHint,
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        tooltip: l.search,
                        onPressed: _refresh,
                        icon: const Icon(Icons.arrow_forward),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => FutureBuilder<AdminUserPageDto>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return Center(
                    child: CircularProgressIndicator(semanticsLabel: l.loading),
                  );
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(l.loadFailed),
                        OutlinedButton(
                          onPressed: _refresh,
                          child: Text(l.retry),
                        ),
                      ],
                    ),
                  );
                }
                if (_items.isEmpty) return Center(child: Text(l.empty));
                if (constraints.maxWidth >= 1000) {
                  return _desktopTable(l);
                }
                return ListView.builder(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 20),
                  itemCount: _items.length + (_cursor == null ? 0 : 1),
                  itemBuilder: (context, index) {
                    if (index == _items.length) {
                      return Center(
                        child: OutlinedButton(
                          onPressed: _loadingMore ? null : _loadMore,
                          child: Text(l.loadMore),
                        ),
                      );
                    }
                    final account = _items[index];
                    return Card(
                      child: ListTile(
                        key: Key('admin-account-${account.id}'),
                        leading: CircleAvatar(
                          child: Text(account.displayName.characters.first),
                        ),
                        title: Text(account.displayName),
                        subtitle: Text(
                          widget.role == 'student'
                              ? '${account.status == 'active' ? l.active : l.disabled} • '
                                '${formatStudentAcademicSummary(l, account, _gradeLevels, languageCode)}'
                              : account.status == 'active'
                              ? l.active
                              : l.disabled,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (account.roles.contains('student'))
                              IconButton(
                                key: Key('student-sessions-${account.id}'),
                                tooltip: l.activeSessions,
                                onPressed: () => _openSessions(account),
                                icon: const Icon(Icons.devices_outlined),
                              ),
                            _actions(account, l),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

final class _StudentSessionsDialog extends ConsumerStatefulWidget {
  const _StudentSessionsDialog({required this.student});

  final AuthenticatedUser student;

  @override
  ConsumerState<_StudentSessionsDialog> createState() =>
      _StudentSessionsDialogState();
}

final class _StudentSessionsDialogState
    extends ConsumerState<_StudentSessionsDialog> {
  late Future<ActiveSessionPage> _future = _load();
  var _busy = false;

  Future<ActiveSessionPage> _load() => ref
      .read(adminOperationsRepositoryProvider)
      .studentSessions(widget.student.id);

  Future<void> _revokeAll() async {
    final l = AppLocalizations.of(context);
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            content: Text(l.confirmForceLogout(widget.student.displayName)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(l.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(l.confirm),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(adminOperationsRepositoryProvider)
          .revokeStudentSessions(widget.student.id);
      if (mounted) {
        setState(() => _future = _load());
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.forceLogoutComplete)));
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.operationFailed)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: SizedBox(
          width: MediaQuery.sizeOf(context).width < 760 ? double.infinity : 390,
          height: MediaQuery.sizeOf(context).width < 760
              ? MediaQuery.sizeOf(context).height * .72
              : double.infinity,
          child: Padding(
            padding: const EdgeInsetsDirectional.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.studentSessions(widget.student.displayName),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: l.cancel,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const Divider(),
                Expanded(
                  child: FutureBuilder<ActiveSessionPage>(
                    future: _future,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const SizedBox(
                          height: 180,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      if (snapshot.hasError) {
                        return SizedBox(
                          height: 180,
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(l.loadFailed),
                                OutlinedButton(
                                  onPressed: () =>
                                      setState(() => _future = _load()),
                                  child: Text(l.retry),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      final page = snapshot.requireData;
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l.activeSessionCount(page.activeCount),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          if (page.items.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Text(l.noActiveSessions),
                            )
                          else
                            Flexible(
                              child: ListView.separated(
                                shrinkWrap: true,
                                itemCount: page.items.length,
                                separatorBuilder: (_, __) => const Divider(),
                                itemBuilder: (_, index) {
                                  final session = page.items[index];
                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(Icons.devices_outlined),
                                    title: Text(session.deviceName),
                                    subtitle: Text(
                                      '${session.platform} • ${session.osVersion}\n'
                                      '${MaterialLocalizations.of(context).formatFullDate(session.lastActiveAt.toLocal())}',
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('forceLogoutStudentButton'),
                  onPressed: _busy ? null : _revokeAll,
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.error,
                    foregroundColor: Theme.of(context).colorScheme.onError,
                  ),
                  icon: const Icon(Icons.logout),
                  label: Text(l.forceLogout),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _UserForm {
  const _UserForm({
    required this.email,
    required this.displayName,
    required this.password,
    required this.role,
    required this.status,
    this.educationTrack,
    this.stage,
    this.gradeLevelId,
    this.stream,
    this.academicYear,
    this.clearAcademicProfile = false,
  });

  final String email;
  final String displayName;
  final String? password;
  final String role;
  final String status;
  final String? educationTrack;
  final String? stage;
  final String? gradeLevelId;
  final String? stream;
  final String? academicYear;
  final bool clearAcademicProfile;
}

final class _UserDialog extends StatefulWidget {
  const _UserDialog({
    required this.existing,
    required this.defaultRole,
    required this.gradeLevels,
  });

  final AuthenticatedUser? existing;
  final String defaultRole;
  final List<AdminGradeLevelDto> gradeLevels;

  @override
  State<_UserDialog> createState() => _UserDialogState();
}

final class _UserDialogState extends State<_UserDialog> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.existing?.email);
  late final _name = TextEditingController(text: widget.existing?.displayName);
  final _password = TextEditingController();
  late final _academicYear = TextEditingController(
    text: widget.existing?.academicYear ?? '',
  );
  late String _role = widget.existing?.isAdmin == true
      ? 'admin'
      : widget.defaultRole;
  late String _status = widget.existing?.status ?? 'active';
  late String? _stage = widget.existing?.stage;
  late String? _gradeLevelId = widget.existing?.gradeLevelId;
  late String? _educationTrack = widget.existing?.educationTrack;
  late String? _stream = widget.existing?.stream;

  @override
  void dispose() {
    _email.dispose();
    _name.dispose();
    _password.dispose();
    _academicYear.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final normalizedYear = normalizeAcademicYear(_academicYear.text);
    final isStudent = _role == 'student';
    final existingHadProfile =
        widget.existing?.educationTrack != null ||
        widget.existing?.stage != null ||
        widget.existing?.gradeLevelId != null ||
        widget.existing?.stream != null ||
        widget.existing?.academicYear != null;
    final allCleared =
        _educationTrack == null &&
        _stage == null &&
        _gradeLevelId == null &&
        _stream == null &&
        normalizedYear == null;
    Navigator.pop(
      context,
      _UserForm(
        email: _email.text.trim(),
        displayName: _name.text.trim(),
        password: widget.existing == null ? _password.text : null,
        role: _role,
        status: _status,
        educationTrack: isStudent ? _educationTrack : null,
        stage: isStudent ? _stage : null,
        gradeLevelId: isStudent ? _gradeLevelId : null,
        stream: isStudent ? _stream : null,
        academicYear: isStudent ? normalizedYear : null,
        clearAcademicProfile:
            widget.existing != null &&
            existingHadProfile &&
            (!isStudent || allCleared),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final filteredGrades = _stage == null
        ? widget.gradeLevels
        : widget.gradeLevels.where((item) => item.stage == _stage).toList();
    return AlertDialog(
      title: Text(widget.existing == null ? l.addAccount : l.editAccount),
      content: SizedBox(
        width: 500,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _email,
                  decoration: InputDecoration(labelText: l.email),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) =>
                      value != null &&
                          RegExp(
                            r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                          ).hasMatch(value.trim())
                      ? null
                      : l.invalidEmail,
                ),
                TextFormField(
                  controller: _name,
                  decoration: InputDecoration(labelText: l.displayName),
                  validator: (value) => value == null || value.trim().length < 2
                      ? l.requiredField
                      : null,
                ),
                if (widget.existing == null)
                  TextFormField(
                    controller: _password,
                    decoration: InputDecoration(labelText: l.initialPassword),
                    obscureText: true,
                    validator: (value) => value == null || value.length < 12
                        ? l.passwordMinLength
                        : null,
                  ),
                DropdownButtonFormField<String>(
                  initialValue: _role,
                  decoration: InputDecoration(labelText: l.role),
                  items: [
                    DropdownMenuItem(value: 'student', child: Text(l.student)),
                    DropdownMenuItem(value: 'admin', child: Text(l.admin)),
                  ],
                  onChanged: (value) => setState(() => _role = value!),
                ),
                if (widget.existing != null)
                  DropdownButtonFormField<String>(
                    initialValue: _status,
                    decoration: InputDecoration(labelText: l.status),
                    items: [
                      DropdownMenuItem(value: 'active', child: Text(l.active)),
                      DropdownMenuItem(
                        value: 'disabled',
                        child: Text(l.disabled),
                      ),
                    ],
                    onChanged: (value) => setState(() => _status = value!),
                  ),
                if (_role == 'student') ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.academicProfile,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      TextButton(
                        onPressed: () => setState(() {
                          _stage = null;
                          _gradeLevelId = null;
                          _educationTrack = null;
                          _stream = null;
                          _academicYear.clear();
                        }),
                        child: Text(l.clearAcademicProfile),
                      ),
                    ],
                  ),
                  DropdownButtonFormField<String?>(
                    initialValue: _stage,
                    decoration: InputDecoration(labelText: l.stage),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(l.notSpecified),
                      ),
                      for (final stage in kEgyptianStages)
                        DropdownMenuItem(
                          value: stage,
                          child: Text(stageLabel(l, stage)),
                        ),
                    ],
                    onChanged: (value) => setState(() {
                      _stage = value;
                      if (_gradeLevelId != null &&
                          value != null &&
                          !widget.gradeLevels.any(
                            (g) => g.id == _gradeLevelId && g.stage == value,
                          )) {
                        _gradeLevelId = null;
                      }
                    }),
                  ),
                  DropdownButtonFormField<String?>(
                    key: ValueKey('dialog-grade-$_stage'),
                    initialValue:
                        filteredGrades.any((g) => g.id == _gradeLevelId)
                        ? _gradeLevelId
                        : null,
                    decoration: InputDecoration(labelText: l.gradeLevel),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(l.notSpecified),
                      ),
                      for (final grade in filteredGrades)
                        DropdownMenuItem(
                          value: grade.id,
                          child: Text(gradeLevelLabel(grade, languageCode)),
                        ),
                    ],
                    onChanged: (value) => setState(() {
                      _gradeLevelId = value;
                      if (value != null) {
                        final matched = widget.gradeLevels
                            .where((g) => g.id == value)
                            .firstOrNull;
                        if (matched != null) {
                          _stage = matched.stage;
                        }
                      }
                    }),
                  ),
                  DropdownButtonFormField<String?>(
                    initialValue: _educationTrack,
                    decoration: InputDecoration(labelText: l.educationTrack),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(l.notSpecified),
                      ),
                      for (final track in kEgyptianTracks)
                        DropdownMenuItem(
                          value: track,
                          child: Text(trackLabel(l, track)),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _educationTrack = value),
                  ),
                  DropdownButtonFormField<String?>(
                    initialValue: _stream,
                    decoration: InputDecoration(labelText: l.stream),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(l.notSpecified),
                      ),
                      for (final stream in kEgyptianStreams)
                        DropdownMenuItem(
                          value: stream,
                          child: Text(streamLabel(l, stream)),
                        ),
                    ],
                    onChanged: (value) => setState(() => _stream = value),
                  ),
                  TextFormField(
                    controller: _academicYear,
                    decoration: InputDecoration(
                      labelText: l.academicYear,
                      hintText: l.academicYearHint,
                    ),
                    validator: (value) => isValidAcademicYear(value)
                        ? null
                        : l.invalidAcademicYear,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l.save)),
      ],
    );
  }
}

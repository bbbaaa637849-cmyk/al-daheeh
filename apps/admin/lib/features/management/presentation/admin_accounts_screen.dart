import 'dart:async';

import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  late Future<AdminUserPageDto> _future;
  final _items = <AuthenticatedUser>[];
  String? _cursor;
  String? _status;
  bool _loadingMore = false;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _future = _loadFirst();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<AdminUserPageDto> _loadFirst() async {
    final page = await ref
        .read(adminOperationsRepositoryProvider)
        .users(role: widget.role, status: _status, query: _search.text);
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
      builder: (_) => _UserDialog(existing: existing, defaultRole: widget.role),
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
        );
      } else {
        await repository.updateUser(
          existing.id,
          email: form.email,
          displayName: form.displayName,
          status: form.status,
          role: form.role,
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
    Widget cell(Widget child, {bool heading = false}) => Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 9, 12, 9),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          fontWeight: heading ? FontWeight.w800 : FontWeight.w500,
        ),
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
            columnWidths: const {
              0: FlexColumnWidth(3),
              1: FlexColumnWidth(1.4),
              2: FlexColumnWidth(1.4),
              3: FlexColumnWidth(2.3),
              4: FixedColumnWidth(72),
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
                  cell(Text(l.displayName), heading: true),
                  cell(Text(l.role), heading: true),
                  cell(Text(l.accountStatus), heading: true),
                  cell(Text(l.activeSessions), heading: true),
                  cell(Text(l.actions), heading: true),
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
                    cell(Text(account.isAdmin ? l.admin : l.student)),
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
                    cell(_actions(account, l)),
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
                          account.status == 'active' ? l.active : l.disabled,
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
  });

  final String email;
  final String displayName;
  final String? password;
  final String role;
  final String status;
}

final class _UserDialog extends StatefulWidget {
  const _UserDialog({required this.existing, required this.defaultRole});

  final AuthenticatedUser? existing;
  final String defaultRole;

  @override
  State<_UserDialog> createState() => _UserDialogState();
}

final class _UserDialogState extends State<_UserDialog> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.existing?.email);
  late final _name = TextEditingController(text: widget.existing?.displayName);
  final _password = TextEditingController();
  late String _role = widget.existing?.isAdmin == true
      ? 'admin'
      : widget.defaultRole;
  late String _status = widget.existing?.status ?? 'active';

  @override
  void dispose() {
    _email.dispose();
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      _UserForm(
        email: _email.text.trim(),
        displayName: _name.text.trim(),
        password: widget.existing == null ? _password.text : null,
        role: _role,
        status: _status,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.existing == null ? l.addAccount : l.editAccount),
      content: SizedBox(
        width: 450,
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

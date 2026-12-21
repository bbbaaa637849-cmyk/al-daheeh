import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_admin/features/notifications/data/api_admin_notification_repository.dart';
import 'package:student_admin/features/notifications/domain/admin_notification_repository.dart';
import 'package:student_admin/l10n/generated/app_localizations.dart';

final class AdminNotificationsScreen extends ConsumerStatefulWidget {
  const AdminNotificationsScreen({super.key});

  @override
  ConsumerState<AdminNotificationsScreen> createState() =>
      _AdminNotificationsScreenState();
}

final class _AdminNotificationsScreenState
    extends ConsumerState<AdminNotificationsScreen> {
  var _tab = 0;
  var _offset = 0;
  var _total = 0;
  var _loading = false;
  String? _error;
  final _campaigns = <NotificationCampaignDto>[];
  final _groups = <NotificationGroupDto>[];

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _load(reset: true));
  }

  AdminNotificationRepository get _repository =>
      ref.read(adminNotificationRepositoryProvider);

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_tab == 0) {
        final page = await _repository.campaigns(offset: reset ? 0 : _offset);
        if (!mounted) return;
        setState(() {
          if (reset) _campaigns.clear();
          _campaigns.addAll(page.items);
          _offset = _campaigns.length;
          _total = page.total;
        });
      } else {
        final page = await _repository.groups(offset: reset ? 0 : _offset);
        if (!mounted) return;
        setState(() {
          if (reset) _groups.clear();
          _groups.addAll(page.items);
          _offset = _groups.length;
          _total = page.total;
        });
      }
    } on Object {
      if (mounted) {
        setState(
          () => _error = AppLocalizations.of(context).notificationsLoadFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _switch(int value) {
    setState(() {
      _tab = value;
      _offset = 0;
      _total = 0;
    });
    _load(reset: true);
  }

  Future<void> _create() async {
    if (_tab == 1) {
      final changed = await showDialog<bool>(
        context: context,
        builder: (_) => _GroupEditor(repository: _repository),
      );
      if (changed == true) _load(reset: true);
    } else {
      try {
        final groups = <NotificationGroupDto>[];
        while (true) {
          final page = await _repository.groups(offset: groups.length);
          if (page.items.isEmpty) break;
          groups.addAll(page.items);
          if (groups.length >= page.total || groups.length >= 10000) break;
        }
        if (!mounted) return;
        final changed = await showDialog<bool>(
          context: context,
          builder: (_) =>
              _CampaignEditor(repository: _repository, groups: groups),
        );
        if (changed == true) _load(reset: true);
      } on Object {
        if (mounted) {
          setState(
            () => _error = AppLocalizations.of(context).notificationsLoadFailed,
          );
        }
      }
    }
  }

  Future<void> _cancel(NotificationCampaignDto campaign) async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.notificationsCancel),
        content: Text(l.notificationsConfirmCancel),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.notificationsBack),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.notificationsCancel),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repository.cancelCampaign(campaign.id);
      if (mounted) _load(reset: true);
    } on Object {
      if (mounted) setState(() => _error = l.notificationsActionFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final count = _tab == 0 ? _campaigns.length : _groups.length;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              Text(
                l.notificationsTitle,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              FilledButton.icon(
                onPressed: _create,
                icon: const Icon(Icons.add),
                label: Text(
                  _tab == 0
                      ? l.notificationsNewAnnouncement
                      : l.notificationsNewGroup,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SegmentedButton<int>(
            segments: [
              ButtonSegment(
                value: 0,
                label: Text(l.notificationsAnnouncements),
                icon: const Icon(Icons.campaign_outlined),
              ),
              ButtonSegment(
                value: 1,
                label: Text(l.notificationsGroups),
                icon: const Icon(Icons.groups_outlined),
              ),
            ],
            selected: {_tab},
            onSelectionChanged: (selected) => _switch(selected.first),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Card(
              child: ListTile(
                title: Text(_error!),
                trailing: TextButton(
                  onPressed: () => _load(reset: true),
                  child: Text(l.refresh),
                ),
              ),
            ),
          if (!_loading && count == 0 && _error == null)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(child: Text(l.notificationsEmpty)),
            ),
          if (_tab == 0)
            for (final item in _campaigns)
              Card(
                child: ListTile(
                  key: Key('campaign-${item.id}'),
                  leading: const Icon(Icons.notifications_outlined),
                  title: Text(item.titleEn),
                  subtitle: Text(
                    '${item.bodyEn}\n${item.audience == 'all' ? l.notificationsAllStudents : l.notificationsGroups} • ${MaterialLocalizations.of(context).formatMediumDate(item.scheduledAt.toLocal())} ${TimeOfDay.fromDateTime(item.scheduledAt.toLocal()).format(context)}',
                  ),
                  isThreeLine: true,
                  trailing: item.cancelledAt != null
                      ? Text(l.notificationsCancelled)
                      : item.scheduledAt.isAfter(DateTime.now())
                      ? IconButton(
                          tooltip: l.notificationsCancel,
                          icon: const Icon(Icons.cancel_outlined),
                          onPressed: () => _cancel(item),
                        )
                      : Text(l.notificationsSent),
                ),
              ),
          if (_tab == 1)
            for (final item in _groups)
              Card(
                child: ListTile(
                  key: Key('group-${item.id}'),
                  leading: const Icon(Icons.groups_outlined),
                  title: Text(item.name),
                  subtitle: Text(
                    l.notificationsMemberCount(item.memberIds.length),
                  ),
                  trailing: IconButton(
                    tooltip: l.notificationsEditGroup,
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () async {
                      final changed = await showDialog<bool>(
                        context: context,
                        builder: (_) => _GroupEditor(
                          repository: _repository,
                          existing: item,
                        ),
                      );
                      if (changed == true) _load(reset: true);
                    },
                  ),
                ),
              ),
          if (count < _total)
            Center(
              child: OutlinedButton(
                onPressed: _loading ? null : () => _load(),
                child: Text(l.notificationsMore),
              ),
            ),
        ],
      ),
    );
  }
}

final class _GroupEditor extends StatefulWidget {
  const _GroupEditor({required this.repository, this.existing});
  final AdminNotificationRepository repository;
  final NotificationGroupDto? existing;

  @override
  State<_GroupEditor> createState() => _GroupEditorState();
}

final class _GroupEditorState extends State<_GroupEditor> {
  late final _name = TextEditingController(text: widget.existing?.name);
  final _search = TextEditingController();
  late final _selected = <String>{...?widget.existing?.memberIds};
  List<AuthenticatedUser> _students = [];
  String? _cursor;
  var _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _loadStudents(reset: true));
  }

  @override
  void dispose() {
    _name.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadStudents({bool reset = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final page = await widget.repository.students(
        query: _search.text,
        cursor: reset ? null : _cursor,
      );
      if (mounted) {
        setState(() {
          if (reset) _students = [];
          _students.addAll(page.items.where((user) => user.status == 'active'));
          _cursor = page.nextCursor;
          _error = null;
        });
      }
    } on Object {
      if (mounted) {
        setState(
          () => _error = AppLocalizations.of(context).notificationsLoadFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (_name.text.trim().length < 2 || _selected.isEmpty) {
      setState(() => _error = l.notificationsGroupRequired);
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.repository.saveGroup(
        id: widget.existing?.id,
        name: _name.text.trim(),
        memberIds: _selected.toList(),
      );
      if (mounted) Navigator.pop(context, true);
    } on Object {
      if (mounted) setState(() => _error = l.notificationsActionFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(
        widget.existing == null
            ? l.notificationsNewGroup
            : l.notificationsEditGroup,
      ),
      content: SizedBox(
        width: 480,
        height: 430,
        child: Column(
          children: [
            TextField(
              controller: _name,
              decoration: InputDecoration(labelText: l.notificationsGroupName),
            ),
            TextField(
              controller: _search,
              decoration: InputDecoration(
                labelText: l.notificationsSearchStudents,
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () => _loadStudents(reset: true),
                ),
              ),
              onSubmitted: (_) => _loadStudents(reset: true),
            ),
            Text(l.notificationsMemberCount(_selected.length)),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (_busy) const LinearProgressIndicator(),
            Expanded(
              child: ListView(
                children: [
                  for (final student in _students)
                    CheckboxListTile(
                      title: Text(student.displayName),
                      subtitle: Text(student.email),
                      value: _selected.contains(student.id),
                      onChanged: (value) => setState(
                        () => value == true
                            ? _selected.add(student.id)
                            : _selected.remove(student.id),
                      ),
                    ),
                  if (_cursor != null)
                    TextButton(
                      onPressed: _busy ? null : () => _loadStudents(),
                      child: Text(l.notificationsMore),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.notificationsBack),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(l.notificationsSave),
        ),
      ],
    );
  }
}

final class _CampaignEditor extends StatefulWidget {
  const _CampaignEditor({required this.repository, required this.groups});
  final AdminNotificationRepository repository;
  final List<NotificationGroupDto> groups;
  @override
  State<_CampaignEditor> createState() => _CampaignEditorState();
}

final class _CampaignEditorState extends State<_CampaignEditor> {
  final _titleEn = TextEditingController();
  final _titleAr = TextEditingController();
  final _bodyEn = TextEditingController();
  final _bodyAr = TextEditingController();
  var _type = 'admin_announcement';
  var _audience = 'all';
  String? _groupId;
  var _schedule = DateTime.now().add(const Duration(minutes: 1));
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [_titleEn, _titleAr, _bodyEn, _bodyAr]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickSchedule() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _schedule,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_schedule),
    );
    if (time == null || !mounted) return;
    setState(
      () => _schedule = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (_titleEn.text.trim().length < 2 ||
        _bodyEn.text.trim().length < 2 ||
        (_audience == 'group' && _groupId == null)) {
      setState(() => _error = l.notificationsRequired);
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.repository.createCampaign(
        type: _type,
        audience: _audience,
        groupId: _audience == 'group' ? _groupId : null,
        titleEn: _titleEn.text.trim(),
        titleAr: _titleAr.text.trim().isEmpty ? null : _titleAr.text.trim(),
        bodyEn: _bodyEn.text.trim(),
        bodyAr: _bodyAr.text.trim().isEmpty ? null : _bodyAr.text.trim(),
        scheduledAt: _schedule,
      );
      if (mounted) Navigator.pop(context, true);
    } on Object {
      if (mounted) setState(() => _error = l.notificationsActionFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.notificationsNewAnnouncement),
      content: SizedBox(
        width: 500,
        height: 520,
        child: ListView(
          children: [
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: InputDecoration(labelText: l.notificationsType),
              items: [
                DropdownMenuItem(
                  value: 'admin_announcement',
                  child: Text(l.notificationsAnnouncementType),
                ),
                DropdownMenuItem(
                  value: 'system',
                  child: Text(l.notificationsSystemType),
                ),
                DropdownMenuItem(
                  value: 'quiz_reminder',
                  child: Text(l.notificationsQuizType),
                ),
              ],
              onChanged: (value) => setState(() => _type = value!),
            ),
            DropdownButtonFormField<String>(
              initialValue: _audience,
              decoration: InputDecoration(labelText: l.notificationsAudience),
              items: [
                DropdownMenuItem(
                  value: 'all',
                  child: Text(l.notificationsAllStudents),
                ),
                DropdownMenuItem(
                  value: 'group',
                  child: Text(l.notificationsGroups),
                ),
              ],
              onChanged: (value) => setState(() => _audience = value!),
            ),
            if (_audience == 'group')
              DropdownButtonFormField<String>(
                initialValue: _groupId,
                decoration: InputDecoration(labelText: l.notificationsGroups),
                items: widget.groups
                    .map(
                      (group) => DropdownMenuItem(
                        value: group.id,
                        child: Text(group.name),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _groupId = value),
              ),
            TextField(
              controller: _titleEn,
              decoration: InputDecoration(labelText: l.notificationsTitleEn),
            ),
            TextField(
              controller: _titleAr,
              decoration: InputDecoration(labelText: l.notificationsTitleAr),
            ),
            TextField(
              controller: _bodyEn,
              maxLines: 3,
              decoration: InputDecoration(labelText: l.notificationsBodyEn),
            ),
            TextField(
              controller: _bodyAr,
              maxLines: 3,
              decoration: InputDecoration(labelText: l.notificationsBodyAr),
            ),
            ListTile(
              title: Text(l.notificationsSchedule),
              subtitle: Text(
                '${MaterialLocalizations.of(context).formatMediumDate(_schedule)} ${TimeOfDay.fromDateTime(_schedule).format(context)}',
              ),
              trailing: const Icon(Icons.event),
              onTap: _pickSchedule,
            ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (_busy) const LinearProgressIndicator(),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.notificationsBack),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(l.notificationsSend),
        ),
      ],
    );
  }
}

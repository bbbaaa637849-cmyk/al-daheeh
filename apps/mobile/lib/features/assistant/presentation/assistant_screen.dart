import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/features/assistant/domain/ai_entities.dart';
import 'package:student_mobile/features/assistant/presentation/assistant_providers.dart';
import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';
import 'package:student_mobile/features/catalog/presentation/catalog_controller.dart';
import 'package:student_mobile/features/reader/presentation/pdf_reader_screen.dart';
import 'package:student_mobile/features/workspace/presentation/workspace_providers.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

final class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  bool _creating = false;
  final _draft = TextEditingController();

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final availability = ref.watch(aiAvailabilityProvider);
    return Scaffold(
      backgroundColor: _DaheehColors.canvas(context),
      appBar: AppBar(
        backgroundColor: _DaheehColors.canvas(context),
        title: IconButton(
          key: const Key('assistantHistoryButton'),
          tooltip: l10n.assistantHistory,
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) =>
                Da7hee7HistoryScreen(onNewConversation: _newConversation),
          )),
          icon: const Icon(Icons.menu_rounded),
        ),
        actions: [
          TextButton.icon(
            key: const Key('newConversationButton'),
            onPressed: _creating ? null : _newConversation,
            icon: const Icon(Icons.add),
            label: Text(l10n.newConversation),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          if (_creating) const LinearProgressIndicator(),
          availability.when(
            data: (value) => value.available
                ? const SizedBox.shrink()
                : const _ProviderUnavailable(),
            loading: () => const LinearProgressIndicator(),
            error: (_, __) => const _ProviderUnavailable(),
          ),
          Expanded(
              child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 40, 24, 20),
              child: Column(children: [
                const _DaheehMark(size: 136),
                const SizedBox(height: 24),
                Text(l10n.assistantWelcome,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Text(l10n.assistantWelcomeDescription,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
                const SizedBox(height: 42),
                LayoutBuilder(builder: (context, constraints) {
                  final prompts = [
                    (
                      l10n.assistantExplainPrompt,
                      Icons.menu_book_outlined,
                      AIPurpose.explainConcept
                    ),
                    (
                      l10n.assistantSummarizePrompt,
                      Icons.format_list_bulleted_rounded,
                      AIPurpose.summarizeContent
                    ),
                    (
                      l10n.assistantSolvePrompt,
                      Icons.calculate_outlined,
                      AIPurpose.mathSteps
                    ),
                    (
                      l10n.assistantReviewPrompt,
                      Icons.bolt_outlined,
                      AIPurpose.practiceQuestions
                    ),
                  ];
                  final width = (constraints.maxWidth - 12) / 2;
                  return Wrap(spacing: 12, runSpacing: 12, children: [
                    for (var i = 0; i < prompts.length; i++)
                      SizedBox(
                          width: width,
                          height: 102,
                          child: OutlinedButton(
                            key: Key('assistantPrompt-$i'),
                            onPressed: () => _startConversation(
                                purpose: prompts[i].$3, message: prompts[i].$1),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: _DaheehColors.card(context),
                              side: BorderSide(
                                  color: _DaheehColors.border(context)),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(17)),
                            ),
                            child: Row(children: [
                              Icon(prompts[i].$2, color: _DaheehColors.cyan),
                              const SizedBox(width: 8),
                              Expanded(
                                  child: Text(prompts[i].$1,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700))),
                            ]),
                          )),
                  ]);
                }),
              ]),
            ),
          )),
          _WelcomeComposer(
              controller: _draft,
              onSend: () => _startConversation(
                  purpose: AIPurpose.general, message: _draft.text.trim()),
              onAttach: () => _startConversation(
                  purpose: AIPurpose.general, openContext: true),
              enabled:
                  availability.valueOrNull?.available == true && !_creating),
        ]),
      ),
    );
  }

  Future<void> _startConversation(
      {required AIPurpose purpose,
      String? message,
      bool openContext = false}) async {
    if (_creating || (message != null && message.isEmpty)) return;
    setState(() => _creating = true);
    try {
      final conversation = await ref
          .read(aiRepositoryProvider)
          .createConversation(purpose: purpose);
      ref.invalidate(aiConversationsProvider);
      if (!mounted) return;
      _draft.clear();
      await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => AIChatScreen(
                conversationId: conversation.conversation.id,
                initialTitle: conversation.conversation.title,
                initialMessage: message,
                initialShowContext: openContext,
              )));
      ref.invalidate(aiConversationsProvider);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content:
                Text(AppLocalizations.of(context).conversationHistoryFailed)));
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _newConversation() async {
    await _startConversation(purpose: AIPurpose.general);
  }
}

final class _DaheehColors {
  static const primary = StudyColors.royalBlue;
  static const cyan = StudyColors.cyan;
  static const turquoise = StudyColors.turquoise;
  static bool dark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;
  static Color canvas(BuildContext context) =>
      dark(context) ? StudyColors.darkNavy : StudyColors.lightCanvas;
  static Color card(BuildContext context) =>
      dark(context) ? StudyColors.darkSurface : StudyColors.lightSurface;
  static Color border(BuildContext context) =>
      dark(context) ? StudyColors.darkBorder : StudyColors.assistantLightBorder;
}

final class _DaheehMark extends StatelessWidget {
  const _DaheehMark({required this.size});
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: Image.asset('assets/branding/da7hee7-owl-v1.png',
            fit: BoxFit.contain,
            semanticLabel: AppLocalizations.of(context).assistantTitle),
      );
}

final class _WelcomeComposer extends StatelessWidget {
  const _WelcomeComposer(
      {required this.controller,
      required this.onSend,
      required this.onAttach,
      required this.enabled});
  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback onAttach;
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 12),
          padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 10, 8),
          decoration: BoxDecoration(
              color: _DaheehColors.card(context),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _DaheehColors.border(context)),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: .08),
                    blurRadius: 14,
                    offset: const Offset(0, 5))
              ]),
          child: Row(children: [
            Expanded(
                child: TextField(
                    key: const Key('aiWelcomeMessageField'),
                    controller: controller,
                    enabled: enabled,
                    minLines: 1,
                    maxLines: 3,
                    maxLength: 4000,
                    buildCounter: (_,
                            {required currentLength,
                            required isFocused,
                            maxLength}) =>
                        null,
                    decoration: InputDecoration(
                        hintText: l.assistantMessageHintNew,
                        border: InputBorder.none))),
            IconButton(
                tooltip: l.addContext,
                onPressed: enabled ? onAttach : null,
                icon: const Icon(Icons.attach_file_outlined)),
            IconButton.filled(
                key: const Key('sendWelcomeMessage'),
                tooltip: l.sendMessage,
                onPressed: enabled ? onSend : null,
                icon: const Icon(Icons.send_rounded)),
          ]),
        ));
  }
}

final class Da7hee7HistoryScreen extends ConsumerStatefulWidget {
  const Da7hee7HistoryScreen({super.key, this.onNewConversation});
  final Future<void> Function()? onNewConversation;
  @override
  ConsumerState<Da7hee7HistoryScreen> createState() =>
      _Da7hee7HistoryScreenState();
}

final class _Da7hee7HistoryScreenState
    extends ConsumerState<Da7hee7HistoryScreen> {
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final conversations = ref.watch(aiConversationsProvider);
    return Scaffold(
      backgroundColor: _DaheehColors.canvas(context),
      appBar: AppBar(
          title: Text(l.assistantHistory),
          backgroundColor: _DaheehColors.canvas(context),
          actions: [
            IconButton(
                tooltip: l.newConversation,
                icon: const Icon(Icons.add),
                onPressed: () async {
                  Navigator.pop(context);
                  await widget.onNewConversation?.call();
                }),
          ]),
      body: Column(children: [
        Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 10),
            child: TextField(
              key: const Key('aiHistorySearch'),
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                  hintText: l.assistantHistorySearch,
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: _DaheehColors.card(context),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14))),
            )),
        Expanded(
            child: conversations.when(
          loading: () => _LoadingState(label: l.loadingConversations),
          error: (_, __) => _ErrorState(
              message: l.conversationHistoryFailed,
              onRetry: () => ref.invalidate(aiConversationsProvider)),
          data: (items) {
            final query = _search.text.trim().toLowerCase();
            final visible = items
                .where((item) =>
                    query.isEmpty ||
                    item.title.toLowerCase().contains(query) ||
                    (item.lastMessagePreview?.toLowerCase().contains(query) ??
                        false))
                .toList()
              ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
            if (visible.isEmpty) {
              return _EmptyState(
                  icon: Icons.forum_outlined, message: l.noConversations);
            }
            final today = DateTime.now();
            String group(AIConversation item) {
              final delta = DateTime(today.year, today.month, today.day)
                  .difference(DateTime(
                      item.updatedAt.toLocal().year,
                      item.updatedAt.toLocal().month,
                      item.updatedAt.toLocal().day))
                  .inDays;
              return delta <= 0
                  ? l.assistantToday
                  : delta < 7
                      ? l.assistantThisWeek
                      : l.assistantEarlier;
            }

            return RefreshIndicator(
                onRefresh: () async {
                  final _ = await ref.refresh(aiConversationsProvider.future);
                },
                child: ListView.builder(
                    padding:
                        const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 24),
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final item = visible[index];
                      final section = group(item);
                      return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (index == 0 ||
                                group(visible[index - 1]) != section)
                              Padding(
                                  padding: const EdgeInsetsDirectional.fromSTEB(
                                      4, 18, 4, 8),
                                  child: Text(section,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                              fontWeight: FontWeight.w800))),
                            Card(
                                color: _DaheehColors.card(context),
                                child: ListTile(
                                  key: Key('ai-conversation-${item.id}'),
                                  leading: const CircleAvatar(
                                      child: Icon(Icons.chat_bubble_outline)),
                                  title: Text(item.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800)),
                                  subtitle: Text(
                                      item.lastMessagePreview ??
                                          l.messageCountLabel(
                                              item.messageCount),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () async {
                                    await Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                            builder: (_) => AIChatScreen(
                                                conversationId: item.id,
                                                initialTitle: item.title)));
                                    ref.invalidate(aiConversationsProvider);
                                  },
                                )),
                          ]);
                    }));
          },
        )),
      ]),
    );
  }
}

final class _ProviderUnavailable extends StatelessWidget {
  const _ProviderUnavailable();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      key: const Key('aiUnavailableState'),
      margin: const EdgeInsetsDirectional.fromSTEB(12, 4, 12, 8),
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsetsDirectional.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.computer_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.aiProviderUnavailable,
                      style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text(l10n.aiProviderUnavailableDetail),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class AIChatScreen extends ConsumerStatefulWidget {
  const AIChatScreen({
    super.key,
    required this.conversationId,
    required this.initialTitle,
    this.initialRagScope,
    this.initialMessage,
    this.initialShowContext = false,
  });

  final String conversationId;
  final String initialTitle;
  final RAGScope? initialRagScope;
  final String? initialMessage;
  final bool initialShowContext;

  @override
  ConsumerState<AIChatScreen> createState() => _AIChatScreenState();
}

final class _AIChatScreenState extends ConsumerState<AIChatScreen> {
  final _message = TextEditingController();
  final _context = TextEditingController();
  final _scroll = ScrollController();
  AIConversationDetail? _detail;
  bool _loading = true;
  bool _sending = false;
  bool _creatingConversation = false;
  bool _showContext = false;
  RAGScope? _ragScope;
  String? _loadError;
  String? _sendError;

  @override
  void initState() {
    super.initState();
    _ragScope = widget.initialRagScope;
    _showContext = widget.initialShowContext;
    _load();
  }

  @override
  void dispose() {
    _message.dispose();
    _context.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final detail = await ref
          .read(aiRepositoryProvider)
          .getConversation(widget.conversationId);
      if (!mounted) return;
      setState(() => _detail = detail);
      _scrollToEnd();
      if (widget.initialMessage != null && widget.initialMessage!.isNotEmpty) {
        _message.text = widget.initialMessage!;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _send();
        });
      }
    } on Object {
      if (mounted) {
        setState(() =>
            _loadError = AppLocalizations.of(context).conversationLoadFailed);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final availability = ref.watch(aiAvailabilityProvider);
    final canGenerate = availability.valueOrNull?.available == true;
    return Scaffold(
      backgroundColor: _DaheehColors.canvas(context),
      appBar: AppBar(
        backgroundColor: _DaheehColors.canvas(context),
        title: Row(children: [
          const _DaheehMark(size: 36),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(l10n.assistantTitle,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: _DaheehColors.dark(context)
                            ? _DaheehColors.cyan
                            : _DaheehColors.primary,
                        fontWeight: FontWeight.w900)),
                Text(l10n.assistantWelcomeDescription,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall),
              ])),
        ]),
        actions: [
          IconButton(
            key: const Key('chatHistoryButton'),
            tooltip: l10n.assistantHistory,
            onPressed: _openHistory,
            icon: const Icon(Icons.history_rounded),
          ),
          IconButton(
            key: const Key('clearConversationButton'),
            tooltip: l10n.clearConversation,
            onPressed: _detail == null ? null : _clear,
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          availability.when(
            data: (value) => value.available
                ? const SizedBox.shrink()
                : const _ProviderUnavailable(),
            loading: () => const LinearProgressIndicator(),
            error: (_, __) => const _ProviderUnavailable(),
          ),
          Expanded(child: _conversationBody()),
          if (_sendError != null)
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
              child: Row(children: [
                Expanded(
                    child: Text(_sendError!,
                        key: const Key('aiSendError'),
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error))),
                TextButton(
                    key: const Key('retryAiMessage'),
                    onPressed: _sending ? null : _send,
                    child: Text(l10n.retry)),
              ]),
            ),
          if (_showContext)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 0),
              child: TextField(
                key: const Key('aiContextField'),
                controller: _context,
                minLines: 2,
                maxLines: 4,
                maxLength: 4000,
                decoration: InputDecoration(
                  labelText: l10n.contextLabel,
                  hintText: l10n.contextHint,
                  helperText: l10n.contextOneMessageNotice,
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
          if (_ragScope != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 0),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: InputChip(
                  key: const Key('ragScopeChip'),
                  avatar: const Icon(Icons.auto_stories_outlined, size: 18),
                  label: Text(_ragScope!.label),
                  onDeleted:
                      _sending ? null : () => setState(() => _ragScope = null),
                ),
              ),
            ),
          _Composer(
            controller: _message,
            sending: _sending,
            enabled: canGenerate && !_loading,
            showContext: _showContext,
            ragAvailable: availability.valueOrNull?.ragAvailable == true,
            onToggleContext: () => setState(() {
              _showContext = !_showContext;
              if (_showContext) _ragScope = null;
              if (!_showContext) _context.clear();
            }),
            onChooseRagScope: _chooseRagScope,
            onSend: _send,
          ),
        ],
      ),
    );
  }

  Future<void> _openHistory() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Da7hee7HistoryScreen(onNewConversation: _newConversation),
    ));
    ref.invalidate(aiConversationsProvider);
  }

  Future<void> _newConversation() async {
    if (_creatingConversation) return;
    setState(() => _creatingConversation = true);
    try {
      final conversation = await ref
          .read(aiRepositoryProvider)
          .createConversation(purpose: AIPurpose.general);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
          builder: (_) => AIChatScreen(
              conversationId: conversation.conversation.id,
              initialTitle: conversation.conversation.title)));
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content:
                Text(AppLocalizations.of(context).conversationHistoryFailed)));
      }
    } finally {
      if (mounted) setState(() => _creatingConversation = false);
    }
  }

  Widget _conversationBody() {
    final l10n = AppLocalizations.of(context);
    if (_loading) return _LoadingState(label: l10n.loadingConversations);
    if (_loadError != null) {
      return _ErrorState(message: _loadError!, onRetry: _load);
    }
    final messages = _detail!.messages;
    if (messages.isEmpty) {
      return _EmptyState(
        icon: Icons.question_answer_outlined,
        message: l10n.noConversationMessages,
      );
    }
    return ListView.builder(
      key: const Key('aiMessageList'),
      controller: _scroll,
      padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 20),
      itemCount: messages.length + (_sending ? 1 : 0),
      itemBuilder: (_, index) {
        if (index == messages.length) {
          return _GeneratingBubble(label: l10n.assistantThinking);
        }
        return _MessageBubble(
            message: messages[index],
            onFollowup: (text) {
              _message.text = text;
            });
      },
    );
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    final content = _message.text.trim();
    if (content.isEmpty) {
      setState(() => _sendError = l10n.aiMessageRequired);
      return;
    }
    if (content.length > 4000) {
      setState(() => _sendError = l10n.aiMessageTooLong);
      return;
    }
    setState(() {
      _sending = true;
      _sendError = null;
    });
    _scrollToEnd();
    try {
      final contextText = _context.text.trim();
      final exchange = await ref.read(aiRepositoryProvider).sendMessage(
            widget.conversationId,
            content: content,
            context: contextText.isEmpty
                ? const []
                : [
                    AIContextInput(
                      label: l10n.studentContextLabel,
                      content: contextText,
                    ),
                  ],
            ragScope: _ragScope,
          );
      if (!mounted) return;
      setState(() {
        _detail = _detail!.copyWith(
          messages: [
            ..._detail!.messages,
            exchange.userMessage,
            exchange.assistantMessage,
          ],
        );
        _message.clear();
        _context.clear();
        _showContext = false;
        _ragScope = null;
      });
      ref.invalidate(aiConversationsProvider);
      _scrollToEnd();
    } on AIRequestFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _sendError = switch (error.code) {
          'rag_context_insufficient' => l10n.ragInsufficientContext,
          'embedding_provider_unavailable' => l10n.ragUnavailable,
          _ => l10n.aiMessageSendFailed,
        };
      });
    } on Object {
      if (mounted) setState(() => _sendError = l10n.aiMessageSendFailed);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _chooseRagScope() async {
    final l10n = AppLocalizations.of(context);
    try {
      final repository = ref.read(catalogRepositoryProvider);
      final locale = ref.read(contentLocaleProvider);
      final subjects = await repository.listSubjects(locale: locale);
      final content = await repository.listContent(locale: locale);
      if (!mounted) return;
      final selected = await showDialog<RAGScope>(
        context: context,
        builder: (_) => _RagScopeDialog(
          subjects: subjects.items,
          content: content.items,
        ),
      );
      if (selected != null && mounted) {
        setState(() {
          _ragScope = selected;
          _showContext = false;
          _context.clear();
        });
      }
    } on Object {
      if (mounted) setState(() => _sendError = l10n.ragScopeLoadFailed);
    }
  }

  Future<void> _clear() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.clearConversation),
        content: Text(l10n.clearConversationQuestion),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.keepConversation),
          ),
          FilledButton(
            key: const Key('confirmClearConversation'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.clearAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref
          .read(aiRepositoryProvider)
          .clearConversation(widget.conversationId);
      if (!mounted) return;
      setState(() => _detail = _detail!.copyWith(messages: const []));
      ref.invalidate(aiConversationsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.conversationCleared)),
      );
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.conversationClearFailed)),
        );
      }
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }
}

final class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.sending,
    required this.enabled,
    required this.showContext,
    required this.ragAvailable,
    required this.onToggleContext,
    required this.onChooseRagScope,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final bool enabled;
  final bool showContext;
  final bool ragAvailable;
  final VoidCallback onToggleContext;
  final VoidCallback onChooseRagScope;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 8, 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            IconButton(
              key: const Key('toggleAiContext'),
              tooltip: showContext ? l10n.removeContext : l10n.addContext,
              onPressed: sending ? null : onToggleContext,
              icon: Icon(showContext ? Icons.link_off : Icons.attach_file),
            ),
            IconButton(
              key: const Key('chooseRagScope'),
              tooltip: ragAvailable
                  ? l10n.chooseEducationalSources
                  : l10n.ragUnavailable,
              onPressed: sending || !ragAvailable ? null : onChooseRagScope,
              icon: const Icon(Icons.auto_stories_outlined),
            ),
            Expanded(
              child: TextField(
                key: const Key('aiMessageField'),
                controller: controller,
                enabled: enabled && !sending,
                minLines: 1,
                maxLines: 5,
                maxLength: 4000,
                buildCounter: (_,
                        {required currentLength,
                        required isFocused,
                        maxLength}) =>
                    null,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  hintText: l10n.aiMessageHint,
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 6),
            IconButton.filled(
              key: const Key('sendAiMessage'),
              tooltip: l10n.sendMessage,
              onPressed: enabled && !sending ? onSend : null,
              icon: sending
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }
}

final class _MessageBubble extends ConsumerWidget {
  const _MessageBubble({required this.message, required this.onFollowup});
  final AIMessage message;
  final ValueChanged<String> onFollowup;

  Future<void> _save(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    try {
      final citation = message.citations.firstOrNull;
      await ref.read(workspaceRepositoryProvider).createNote(
            title: citation?.sourceTitle ?? l.assistantTitle,
            body: message.content,
            contentId: citation?.contentId,
            contentFileId: citation?.contentFileId,
            pageNumber:
                citation?.contentFileId == null ? null : citation?.pageStart,
          );
      ref.read(workspaceNotesRevisionProvider.notifier).state += 1;
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.assistantSaved)));
      }
    } on Object {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.workspaceActionFailed)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final dark = _DaheehColors.dark(context);
    return Align(
      alignment: message.isAssistant
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      child: Container(
        key: Key('ai-message-${message.id}'),
        constraints: const BoxConstraints(maxWidth: 620),
        margin: const EdgeInsetsDirectional.only(bottom: 14),
        padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 12),
        decoration: BoxDecoration(
          color: message.isAssistant
              ? _DaheehColors.card(context)
              : dark
                  ? StudyColors.assistantDarkBubble
                  : StudyColors.assistantLightBubble,
          border: message.isAssistant
              ? Border.all(color: _DaheehColors.cyan, width: 1.4)
              : null,
          borderRadius: BorderRadius.circular(17),
          boxShadow: message.isAssistant
              ? [
                  BoxShadow(
                      color: _DaheehColors.cyan.withValues(alpha: .12),
                      blurRadius: 12)
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.isAssistant) ...[
              Row(children: [
                const _DaheehMark(size: 28),
                const SizedBox(width: 8),
                Text(l10n.assistantTitle,
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, color: _DaheehColors.cyan))
              ]),
              const SizedBox(height: 10),
              _FormattedAnswer(content: message.content),
            ] else
              SelectableText(message.content,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            if (message.citations.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(l10n.sourceReferences,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              for (final citation in message.citations)
                Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 6),
                  child: OutlinedButton.icon(
                    key: Key('ai-citation-${citation.sourceOrder}'),
                    onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        showDragHandle: true,
                        builder: (_) =>
                            SourceCitationBottomSheet(citation: citation)),
                    icon: const Icon(Icons.menu_book_outlined),
                    label: Text(
                        '[S${citation.sourceOrder}] ${citation.sourceTitle}'
                        '${citation.pageStart == null ? '' : ' • ${l10n.pageLabel(citation.pageStart!)}'}'),
                  ),
                ),
            ],
            if (message.isAssistant) ...[
              Wrap(spacing: 8, children: [
                TextButton.icon(
                    key: Key('ai-save-${message.id}'),
                    onPressed: () => _save(context, ref),
                    icon: const Icon(Icons.bookmark_add_outlined),
                    label: Text(l10n.assistantSaveNote)),
                IconButton(
                  tooltip: l10n.copyResponse,
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    await Clipboard.setData(
                        ClipboardData(text: message.content));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.responseCopied)),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy_outlined, size: 18),
                ),
              ]),
              Wrap(spacing: 8, children: [
                ActionChip(
                    label: Text(l10n.assistantFollowupPractice),
                    onPressed: () =>
                        onFollowup(l10n.assistantFollowupPractice)),
                ActionChip(
                    label: Text(l10n.assistantFollowupSimpler),
                    onPressed: () => onFollowup(l10n.assistantFollowupSimpler)),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}

final class _FormattedAnswer extends StatelessWidget {
  const _FormattedAnswer({required this.content});
  final String content;
  @override
  Widget build(BuildContext context) {
    final lines = content.split('\n');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final line in lines)
        if (line.trim().isEmpty)
          const SizedBox(height: 8)
        else
          Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 5),
              child: Container(
                padding: RegExp(r'^\s*\d+[.)]').hasMatch(line)
                    ? const EdgeInsetsDirectional.all(9)
                    : EdgeInsets.zero,
                decoration: RegExp(r'^\s*\d+[.)]').hasMatch(line)
                    ? BoxDecoration(
                        color: _DaheehColors.cyan.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(9))
                    : null,
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (RegExp(r'^\s*[-*•]').hasMatch(line)) ...[
                        const Icon(Icons.check_circle_rounded,
                            size: 18, color: _DaheehColors.turquoise),
                        const SizedBox(width: 6),
                      ],
                      Expanded(
                          child: SelectableText.rich(
                              TextSpan(
                                  children: _boldSpans(line.replaceFirst(
                                      RegExp(r'^\s*[-*•]\s*'), ''))),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(height: 1.5))),
                    ]),
              )),
    ]);
  }

  List<InlineSpan> _boldSpans(String source) {
    final spans = <InlineSpan>[];
    final expression = RegExp(r'\*\*(.+?)\*\*');
    var start = 0;
    for (final match in expression.allMatches(source)) {
      if (match.start > start) {
        spans.add(TextSpan(text: source.substring(start, match.start)));
      }
      spans.add(TextSpan(
          text: match.group(1),
          style: const TextStyle(fontWeight: FontWeight.w800)));
      start = match.end;
    }
    if (start < source.length) {
      spans.add(TextSpan(text: source.substring(start)));
    }
    return spans;
  }
}

final class SourceCitationBottomSheet extends ConsumerStatefulWidget {
  const SourceCitationBottomSheet({super.key, required this.citation});
  final AICitation citation;
  @override
  ConsumerState<SourceCitationBottomSheet> createState() =>
      _SourceCitationBottomSheetState();
}

final class _SourceCitationBottomSheetState
    extends ConsumerState<SourceCitationBottomSheet> {
  bool _busy = false;

  Future<void> _openPdf() async {
    final l = AppLocalizations.of(context);
    final citation = widget.citation;
    if (citation.contentId == null ||
        citation.contentFileId == null ||
        citation.pageStart == null) {
      return;
    }
    setState(() => _busy = true);
    try {
      final content = await ref.read(catalogRepositoryProvider).getContent(
          contentId: citation.contentId!,
          locale: ref.read(contentLocaleProvider));
      final files = content.files
          .where((file) => file.associationId == citation.contentFileId);
      if (files.isEmpty) {
        throw StateError('PDF association is no longer available');
      }
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => PdfReaderScreen(
              document: files.first,
              title: content.title,
              initialPage: citation.pageStart)));
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l.assistantSourceUnavailable)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final citation = widget.citation;
      await ref.read(workspaceRepositoryProvider).createNote(
            title: citation.sourceTitle,
            body: citation.excerpt,
            contentId: citation.contentId,
            contentFileId: citation.contentFileId,
            pageNumber:
                citation.contentFileId == null ? null : citation.pageStart,
          );
      ref.read(workspaceNotesRevisionProvider.notifier).state += 1;
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.assistantSaved)));
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.workspaceActionFailed)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final citation = widget.citation;
    return SafeArea(
        child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
                20, 12, 20, MediaQuery.viewInsetsOf(context).bottom + 24),
            child: SingleChildScrollView(
                child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  const Icon(Icons.menu_book_rounded,
                      color: _DaheehColors.turquoise),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(l.assistantSourceTitle,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w900)))
                ]),
                const SizedBox(height: 18),
                Row(children: [
                  Container(
                      width: 64,
                      height: 82,
                      decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [
                            _DaheehColors.primary,
                            _DaheehColors.cyan
                          ]),
                          borderRadius: BorderRadius.circular(8)),
                      child:
                          const Icon(Icons.auto_stories, color: Colors.white)),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(citation.sourceTitle,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800)),
                        if (citation.pageStart != null)
                          Chip(label: Text(l.pageLabel(citation.pageStart!))),
                      ]))
                ]),
                const SizedBox(height: 16),
                Container(
                    padding: const EdgeInsetsDirectional.all(16),
                    decoration: BoxDecoration(
                        color: _DaheehColors.cyan.withValues(alpha: .08),
                        borderRadius: BorderRadius.circular(12)),
                    child: SelectableText(citation.excerpt,
                        style: Theme.of(context).textTheme.bodyLarge)),
                const SizedBox(height: 20),
                if (citation.contentFileId != null &&
                    citation.pageStart != null)
                  FilledButton.icon(
                      key: const Key('openCitationPdf'),
                      onPressed: _busy ? null : _openPdf,
                      icon: const Icon(Icons.menu_book_outlined),
                      label: Text(l.assistantOpenPage(citation.pageStart!))),
                OutlinedButton.icon(
                    key: const Key('saveCitation'),
                    onPressed: _busy ? null : _save,
                    icon: const Icon(Icons.bookmark_border),
                    label: Text(l.assistantSaveWorkspace)),
              ],
            ))));
  }
}

final class _RagScopeDialog extends StatefulWidget {
  const _RagScopeDialog({required this.subjects, required this.content});

  final List<CatalogNamedItem> subjects;
  final List<CatalogContent> content;

  @override
  State<_RagScopeDialog> createState() => _RagScopeDialogState();
}

final class _RagScopeDialogState extends State<_RagScopeDialog> {
  final Set<String> _selectedContent = {};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: AlertDialog(
        title: Text(l10n.chooseEducationalSources),
        content: SizedBox(
          width: 520,
          height: 420,
          child: Column(
            children: [
              TabBar(
                tabs: [
                  Tab(text: l10n.wholeSubject),
                  Tab(text: l10n.selectedContent),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    widget.subjects.isEmpty
                        ? Center(child: Text(l10n.noSubjects))
                        : ListView.builder(
                            itemCount: widget.subjects.length,
                            itemBuilder: (_, index) {
                              final subject = widget.subjects[index];
                              return ListTile(
                                key: Key('rag-subject-${subject.id}'),
                                leading: const Icon(Icons.school_outlined),
                                title: Text(subject.name),
                                onTap: () => Navigator.pop(
                                  context,
                                  RAGScope.subject(
                                    subjectId: subject.id,
                                    label: l10n.subjectScopeLabel(subject.name),
                                  ),
                                ),
                              );
                            },
                          ),
                    widget.content.isEmpty
                        ? Center(child: Text(l10n.noContent))
                        : ListView.builder(
                            itemCount: widget.content.length,
                            itemBuilder: (_, index) {
                              final item = widget.content[index];
                              final selected =
                                  _selectedContent.contains(item.id);
                              return CheckboxListTile(
                                key: Key('rag-content-${item.id}'),
                                value: selected,
                                title: Text(item.title),
                                subtitle:
                                    Text(_contentTypeLabel(l10n, item.kind)),
                                onChanged: (value) {
                                  setState(() {
                                    if (value == true &&
                                        _selectedContent.length < 10) {
                                      _selectedContent.add(item.id);
                                    } else if (value != true) {
                                      _selectedContent.remove(item.id);
                                    }
                                  });
                                },
                              );
                            },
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
            child: Text(l10n.cancelAction),
          ),
          FilledButton(
            key: const Key('applyRagContentScope'),
            onPressed: _selectedContent.isEmpty
                ? null
                : () => Navigator.pop(
                      context,
                      RAGScope.content(
                        contentIds: _selectedContent.toList(growable: false),
                        label: l10n.contentScopeLabel(_selectedContent.length),
                      ),
                    ),
            child: Text(l10n.useSources),
          ),
        ],
      ),
    );
  }
}

String _contentTypeLabel(AppLocalizations l10n, String kind) {
  return switch (kind) {
    'book' => l10n.bookType,
    'summary' => l10n.summaryType,
    'lesson' => l10n.lessonType,
    _ => kind,
  };
}

final class _GeneratingBubble extends StatelessWidget {
  const _GeneratingBubble({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Semantics(
        liveRegion: true,
        label: label,
        child: const Card(
          child: Padding(
            padding: EdgeInsetsDirectional.all(14),
            child: SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
      ),
    );
  }
}

final class _LoadingState extends StatelessWidget {
  const _LoadingState({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        label: label,
        child: const CircularProgressIndicator(),
      ),
    );
  }
}

final class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.message});
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

final class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline,
                size: 44, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: onRetry,
              child: Text(AppLocalizations.of(context).retry),
            ),
          ],
        ),
      ),
    );
  }
}

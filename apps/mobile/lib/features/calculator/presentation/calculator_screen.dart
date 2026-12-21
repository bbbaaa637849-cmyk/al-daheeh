import 'dart:async';

import 'package:calculator_engine/calculator_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/features/calculator/domain/calculation_history_entry.dart';
import 'package:student_mobile/features/calculator/domain/calculator_repository.dart';
import 'package:student_mobile/features/calculator/presentation/calculator_providers.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

typedef AddHistory = void Function(String expression, String result);

final class CalculatorScreen extends ConsumerStatefulWidget {
  const CalculatorScreen({super.key, this.userId});

  final String? userId;

  @override
  ConsumerState<CalculatorScreen> createState() => _CalculatorScreenState();
}

final class _CalculatorScreenState extends ConsumerState<CalculatorScreen> {
  CalculatorMode _mode = CalculatorMode.scientific;
  final _history = <CalculationHistoryEntry>[];

  @override
  void initState() {
    super.initState();
    if (widget.userId != null) {
      unawaited(_loadHistory(widget.userId!));
    }
  }

  Future<void> _loadHistory(String userId) async {
    try {
      final entries =
          await ref.read(calculationHistoryStoreProvider).read(userId);
      if (mounted) setState(() => _history.addAll(entries));
    } catch (_) {
      // The calculator remains usable when device storage is unavailable.
    }
  }

  void _addHistory(String expression, String result) {
    setState(() {
      _history.insert(
        0,
        CalculationHistoryEntry(expression: expression, result: result),
      );
      if (_history.length > 100) _history.removeLast();
    });
    if (widget.userId != null) {
      unawaited(_persistHistory(widget.userId!, expression, result));
    }
  }

  Future<void> _persistHistory(
      String userId, String expression, String result) async {
    try {
      await ref
          .read(calculationHistoryStoreProvider)
          .add(userId, expression, result);
      ref.invalidate(calculationHistoryProvider(userId));
    } catch (_) {
      // Keep the current session's history even if secure storage fails.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFF0D1219),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 8, 8),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: [Color(0xFF202A36), Color(0xFF111821)],
                ),
                border: Border(
                  bottom: BorderSide(color: Color(0xFF334155)),
                ),
              ),
              child: Row(
                children: [
                  if (Navigator.of(context).canPop())
                    IconButton(
                      tooltip:
                          MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () => Navigator.of(context).pop(),
                      color: const Color(0xFFE2E8F0),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                  Container(
                    width: 40,
                    height: 40,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Image.asset(
                      'assets/branding/al-daheeh-icon-v1.png',
                      semanticLabel: l10n.appTitle,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.calculatorTitle,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: const Color(0xFFF8FAFC),
                                    fontWeight: FontWeight.w900,
                                  ),
                        ),
                        Text(
                          _modeLabel(l10n, _mode),
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: const Color(0xFF67E8F9),
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    key: const Key('calculatorModeSelector'),
                    onPressed: _showModePicker,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFE2E8F0),
                      side: const BorderSide(color: Color(0xFF475569)),
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 10,
                      ),
                    ),
                    icon: const Icon(Icons.tune_rounded, size: 18),
                    label: Text(l10n.calculatorMode),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    key: const Key('calculatorHistoryButton'),
                    tooltip: l10n.historyTitle,
                    onPressed: _showHistory,
                    color: const Color(0xFFE2E8F0),
                    icon: const Icon(Icons.history_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: KeyedSubtree(
                  key: ValueKey(_mode),
                  child: _body(l10n),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(AppLocalizations l10n) {
    return switch (_mode) {
      CalculatorMode.basic ||
      CalculatorMode.scientific ||
      CalculatorMode.fractions ||
      CalculatorMode.complex =>
        ExpressionCalculatorPane(
          key: ValueKey(_mode),
          mode: _mode,
          addHistory: _addHistory,
          onModeRequested: _showModePicker,
        ),
      CalculatorMode.statistics => StatisticsPane(addHistory: _addHistory),
      CalculatorMode.equations => EquationPane(
          repository: ref.watch(calculatorRepositoryProvider),
          addHistory: _addHistory,
        ),
      CalculatorMode.polynomial => PolynomialPane(
          repository: ref.watch(calculatorRepositoryProvider),
          addHistory: _addHistory,
        ),
      CalculatorMode.matrices => MatrixPane(addHistory: _addHistory),
      CalculatorMode.vectors => VectorPane(addHistory: _addHistory),
      CalculatorMode.numerical => NumericalPane(addHistory: _addHistory),
    };
  }

  Future<void> _showModePicker() async {
    final l10n = AppLocalizations.of(context);
    final selected = await showModalBottomSheet<CalculatorMode>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 16),
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 8),
              child: Text(
                l10n.calculatorMode,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            for (final mode in CalculatorMode.values.where(
              const CalculatorCapabilityRegistry().supportsMode,
            ))
              ListTile(
                leading: Icon(
                  mode == _mode
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                ),
                title: Text(_modeLabel(l10n, mode)),
                selected: mode == _mode,
                onTap: () => Navigator.of(context).pop(mode),
              ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) setState(() => _mode = selected);
  }

  Future<void> _showHistory() async {
    final l10n = AppLocalizations.of(context);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
          child: Column(
            children: [
              Text(l10n.historyTitle,
                  style: Theme.of(context).textTheme.titleLarge),
              Text(
                  widget.userId == null
                      ? l10n.sessionHistoryNotice
                      : l10n.workspaceLocalHistory,
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 12),
              Expanded(
                child: _history.isEmpty
                    ? Center(child: Text(l10n.emptyHistory))
                    : ListView.separated(
                        itemCount: _history.length,
                        separatorBuilder: (_, __) => const Divider(),
                        itemBuilder: (_, index) {
                          final entry = _history[index];
                          return ListTile(
                            title: Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(entry.expression),
                            ),
                            subtitle: Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(entry.result),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class ExpressionCalculatorPane extends StatefulWidget {
  const ExpressionCalculatorPane({
    super.key,
    required this.mode,
    required this.addHistory,
    required this.onModeRequested,
  });

  final CalculatorMode mode;
  final AddHistory addHistory;
  final VoidCallback onModeRequested;

  @override
  State<ExpressionCalculatorPane> createState() =>
      _ExpressionCalculatorPaneState();
}

final class _ExpressionCalculatorPaneState
    extends State<ExpressionCalculatorPane> {
  final _controller = TextEditingController();
  final _calculator = const ScientificCalculator();
  AngleUnit _angleUnit = AngleUnit.degrees;
  DisplayMode _displayMode = DisplayMode.automatic;
  FractionDisplay _fractionDisplay = FractionDisplay.improper;
  String? _result;
  String? _lastAnswer;
  CalculationErrorCode? _error;
  var _shiftActive = false;
  var _alphaActive = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final errorText = _error == null ? null : _errorText(l10n, _error!);
    final functionKeys = _functionKeys(widget.mode);
    return ColoredBox(
      key: const Key('physicalCalculatorBody'),
      color: const Color(0xFF0D1219),
      child: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 10, 18),
        children: [
          Container(
            key: const Key('calculatorLcdDisplay'),
            constraints: const BoxConstraints(minHeight: 150),
            padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 12),
            decoration: BoxDecoration(
              color: const Color(0xFFDCE8E8),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: const Color(0xFF71818C), width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.48),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.functions_rounded,
                        color: const Color(0xFF334E5C), size: 17),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        _modeLabel(l10n, widget.mode),
                        style: TextStyle(
                          color: const Color(0xFF334E5C),
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    Text(
                      _angleUnit == AngleUnit.degrees
                          ? l10n.degreesLabel
                          : l10n.radiansLabel,
                      style: const TextStyle(
                        color: Color(0xFF173B48),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: TextField(
                    key: const Key('calculatorExpressionField'),
                    controller: _controller,
                    minLines: 1,
                    maxLines: 3,
                    textAlign: TextAlign.end,
                    keyboardType: TextInputType.text,
                    cursorColor: const Color(0xFF0F4C5C),
                    style: const TextStyle(
                      color: Color(0xFF102F3B),
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'monospace',
                    ),
                    decoration: InputDecoration(
                      hintText: l10n.expressionLabel,
                      hintStyle: const TextStyle(color: Color(0xFF647C83)),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 6),
                      border: InputBorder.none,
                    ),
                    onSubmitted: (_) => _calculate(),
                  ),
                ),
                const Divider(color: Color(0x66334E5C), height: 14),
                Semantics(
                  liveRegion: true,
                  label: errorText ?? l10n.resultLabel,
                  child: Container(
                    key: const Key('calculatorResult'),
                    constraints: const BoxConstraints(minHeight: 45),
                    alignment: AlignmentDirectional.centerEnd,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: SelectableText(
                        errorText ?? _result ?? '—',
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          color: errorText == null
                              ? const Color(0xFF0B3442)
                              : const Color(0xFF9F1D20),
                          fontSize: errorText == null ? 28 : 15,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'monospace',
                          height: 1.15,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _controlRow(l10n),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                if (widget.mode == CalculatorMode.scientific ||
                    widget.mode == CalculatorMode.complex) ...[
                  _optionChip(
                    l10n.degreesLabel,
                    selected: _angleUnit == AngleUnit.degrees,
                    onSelected: () =>
                        setState(() => _angleUnit = AngleUnit.degrees),
                  ),
                  _optionChip(
                    l10n.radiansLabel,
                    selected: _angleUnit == AngleUnit.radians,
                    onSelected: () =>
                        setState(() => _angleUnit = AngleUnit.radians),
                  ),
                ],
                if (widget.mode == CalculatorMode.fractions) ...[
                  _optionChip(
                    l10n.improperFraction,
                    selected: _fractionDisplay == FractionDisplay.improper,
                    onSelected: () => setState(
                      () => _fractionDisplay = FractionDisplay.improper,
                    ),
                  ),
                  _optionChip(
                    l10n.mixedFraction,
                    selected: _fractionDisplay == FractionDisplay.mixed,
                    onSelected: () => setState(
                      () => _fractionDisplay = FractionDisplay.mixed,
                    ),
                  ),
                ],
                _optionChip(
                  l10n.automaticDisplay,
                  selected: _displayMode == DisplayMode.automatic,
                  onSelected: () =>
                      setState(() => _displayMode = DisplayMode.automatic),
                ),
                _optionChip(
                  l10n.decimalDisplay,
                  selected: _displayMode == DisplayMode.decimal,
                  onSelected: () =>
                      setState(() => _displayMode = DisplayMode.decimal),
                ),
                _optionChip(
                  l10n.scientificDisplay,
                  selected: _displayMode == DisplayMode.scientific,
                  onSelected: () =>
                      setState(() => _displayMode = DisplayMode.scientific),
                ),
              ],
            ),
          ),
          const SizedBox(height: 7),
          if (functionKeys.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: const Color(0xFF151B24),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: const Color(0xFF303B4B)),
              ),
              child: _keyGrid(functionKeys),
            ),
            const SizedBox(height: 7),
          ],
          _keyGrid(_commonKeys),
        ],
      ),
    );
  }

  static const _commonKeys = [
    '7',
    '8',
    '9',
    'DEL',
    'AC',
    '4',
    '5',
    '6',
    '×',
    '÷',
    '1',
    '2',
    '3',
    '+',
    '−',
    '0',
    '.',
    'EXP',
    'Ans',
    '=',
  ];

  List<String> _functionKeys(CalculatorMode mode) {
    if (_alphaActive) {
      return switch (mode) {
        CalculatorMode.complex => const [
            'i',
            're(',
            'im(',
            'arg(',
            'conj(',
            'pi',
            'e',
            'phi',
            '(',
            ')',
          ],
        CalculatorMode.fractions => const [
            'frac(',
            'mixed(',
            'pi',
            'e',
            'phi',
            '(',
            ')',
            '^',
            '%',
            '!',
          ],
        _ => const [
            'pi',
            'e',
            'phi',
            'c',
            'g',
            'na',
            'nCr(',
            'nPr(',
            'sinh(',
            'cosh(',
            'tanh(',
            'asinh(',
            'acosh(',
            'atanh(',
            '!',
          ],
      };
    }
    if (_shiftActive) {
      return switch (mode) {
        CalculatorMode.complex => const [
            'sqrt(',
            'conj(',
            'arg(',
            're(',
            'im(',
            '^2',
            '^3',
            '(',
            ')',
            '!',
          ],
        CalculatorMode.fractions => const [
            'mixed(',
            'frac(',
            '^2',
            '^3',
            '(',
            ')',
            '%',
            '!',
          ],
        CalculatorMode.basic => const [
            '^2',
            '^3',
            '(',
            ')',
            '^',
            '%',
          ],
        _ => const [
            'asin(',
            'acos(',
            'atan(',
            'asinh(',
            'acosh(',
            'atanh(',
            'cbrt(',
            'root(',
            '^2',
            '^3',
            '10^(',
            'e^(',
            'nCr(',
            'nPr(',
            '!',
          ],
      };
    }
    return switch (mode) {
      CalculatorMode.basic => const ['(', ')', '^', '%'],
      CalculatorMode.fractions => const [
          'frac(',
          'mixed(',
          '(',
          ')',
          '^',
          '%',
        ],
      CalculatorMode.complex => const [
          'i',
          'sqrt(',
          're(',
          'im(',
          'arg(',
          'conj(',
        ],
      _ => const [
          'sin(',
          'cos(',
          'tan(',
          'sinh(',
          'cosh(',
          'tanh(',
          'ln(',
          'log(',
          'sqrt(',
          'cbrt(',
          'root(',
          'nCr(',
          'nPr(',
          'pi',
          'e',
          'phi',
          '(',
          ')',
          '^',
          '!',
        ],
    };
  }

  Widget _controlRow(AppLocalizations l10n) {
    return SizedBox(
      height: 43,
      child: Row(
        children: [
          Expanded(
            child: _CalculatorKeyButton(
              key: const Key('calculatorShiftKey'),
              label: l10n.calculatorShiftKey,
              tone: _shiftActive
                  ? _CalculatorKeyTone.activeModifier
                  : _CalculatorKeyTone.shift,
              onPressed: () => setState(() {
                _shiftActive = !_shiftActive;
                if (_shiftActive) _alphaActive = false;
              }),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _CalculatorKeyButton(
              key: const Key('calculatorAlphaKey'),
              label: l10n.calculatorAlphaKey,
              tone: _alphaActive
                  ? _CalculatorKeyTone.activeModifier
                  : _CalculatorKeyTone.alpha,
              onPressed: () => setState(() {
                _alphaActive = !_alphaActive;
                if (_alphaActive) _shiftActive = false;
              }),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _CalculatorKeyButton(
              label: '←',
              tone: _CalculatorKeyTone.navigation,
              onPressed: () => _moveCursor(-1),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _CalculatorKeyButton(
              label: '→',
              tone: _CalculatorKeyTone.navigation,
              onPressed: () => _moveCursor(1),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _CalculatorKeyButton(
              key: const Key('calculatorPhysicalModeKey'),
              label: l10n.calculatorMode.toUpperCase(),
              tone: _CalculatorKeyTone.navigation,
              onPressed: widget.onModeRequested,
            ),
          ),
        ],
      ),
    );
  }

  Widget _optionChip(
    String label, {
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 7),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onSelected(),
        labelStyle: TextStyle(
          color: selected ? const Color(0xFF062A32) : const Color(0xFFC5D1DE),
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
        selectedColor: const Color(0xFF47D7D3),
        backgroundColor: const Color(0xFF202A36),
        side: const BorderSide(color: Color(0xFF445164)),
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Widget _keyGrid(List<String> values) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: values.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        crossAxisSpacing: 6,
        mainAxisSpacing: 6,
        childAspectRatio: 1.42,
      ),
      itemBuilder: (context, index) {
        final value = values[index];
        return _CalculatorKeyButton(
          key: value == '='
              ? const Key('calculatorEvaluate')
              : Key('calculatorKey-$value'),
          label: _keyLabel(value),
          tone: _keyTone(value),
          onPressed: () {
            Feedback.forTap(context);
            switch (value) {
              case 'DEL':
                _backspace();
                break;
              case 'AC':
                _clear();
                break;
              case '=':
                _calculate();
                break;
              case 'Ans':
                final result = _lastAnswer;
                if (result != null) _insert('($result)');
                break;
              case 'EXP':
                _insert('*10^(');
                break;
              default:
                _insert(value);
                break;
            }
          },
        );
      },
    );
  }

  _CalculatorKeyTone _keyTone(String value) {
    if (value == '=') return _CalculatorKeyTone.equals;
    if (const {'DEL', 'AC'}.contains(value)) {
      return _CalculatorKeyTone.danger;
    }
    if (const {'Ans', 'EXP'}.contains(value)) {
      return _CalculatorKeyTone.constant;
    }
    if (const {'÷', '×', '−', '+', '^', '%', '^2', '^3'}.contains(value)) {
      return _CalculatorKeyTone.operator;
    }
    if (const {'pi', 'e', 'phi', 'c', 'g', 'na', 'i'}.contains(value)) {
      return _CalculatorKeyTone.constant;
    }
    if (value.endsWith('(')) return _CalculatorKeyTone.function;
    return _CalculatorKeyTone.number;
  }

  String _keyLabel(String value) => switch (value) {
        'sqrt(' => '√',
        'cbrt(' => '∛',
        'root(' => 'ⁿ√',
        'asin(' => 'sin⁻¹',
        'acos(' => 'cos⁻¹',
        'atan(' => 'tan⁻¹',
        'pi' => 'π',
        'phi' => 'φ',
        'frac(' => 'a/b',
        'mixed(' => 'a b/c',
        '^2' => 'x²',
        '^3' => 'x³',
        '10^(' => '10ˣ',
        'e^(' => 'eˣ',
        'EXP' => '×10ˣ',
        _ => value.endsWith('(') ? value.substring(0, value.length - 1) : value,
      };

  void _insert(String value) {
    final selection = _controller.selection;
    final start = selection.isValid ? selection.start : _controller.text.length;
    final end = selection.isValid ? selection.end : start;
    final normalized =
        switch (value) { '×' => '*', '÷' => '/', '−' => '-', _ => value };
    final text = _controller.text.replaceRange(start, end, normalized);
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: start + normalized.length),
    );
    if (_shiftActive || _alphaActive) {
      setState(() {
        _shiftActive = false;
        _alphaActive = false;
      });
    }
  }

  void _moveCursor(int delta) {
    final current = _controller.selection.isValid
        ? _controller.selection.extentOffset
        : _controller.text.length;
    final target = (current + delta).clamp(0, _controller.text.length);
    _controller.selection = TextSelection.collapsed(offset: target);
  }

  void _clear() => setState(() {
        _controller.clear();
        _result = null;
        _error = null;
        _shiftActive = false;
        _alphaActive = false;
      });

  void _backspace() {
    final selection = _controller.selection;
    final end = selection.isValid ? selection.end : _controller.text.length;
    final start = selection.isValid && selection.start != selection.end
        ? selection.start
        : end - 1;
    if (start < 0 || end <= 0) return;
    _controller.value = TextEditingValue(
      text: _controller.text.replaceRange(start, end, ''),
      selection: TextSelection.collapsed(offset: start),
    );
  }

  void _calculate() {
    try {
      final result = _calculator.evaluate(
        _controller.text,
        config: CalculationConfig(
          angleUnit: _angleUnit,
          displayMode: _displayMode,
          fractionDisplay: _fractionDisplay,
          allowComplex: widget.mode == CalculatorMode.complex,
        ),
      );
      setState(() {
        _result = result.display;
        _lastAnswer = result.display;
        _error = null;
      });
      widget.addHistory(_controller.text, result.display);
    } on CalculationException catch (error) {
      setState(() {
        _result = null;
        _error = error.code;
      });
    }
  }
}

enum _CalculatorKeyTone {
  number,
  function,
  constant,
  operator,
  danger,
  equals,
  shift,
  alpha,
  activeModifier,
  navigation,
}

final class _CalculatorKeyButton extends StatelessWidget {
  const _CalculatorKeyButton({
    super.key,
    required this.label,
    required this.tone,
    required this.onPressed,
  });

  final String label;
  final _CalculatorKeyTone tone;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (tone) {
      _CalculatorKeyTone.number => (
          const Color(0xFF2A313C),
          const Color(0xFFF8FAFC),
        ),
      _CalculatorKeyTone.function => (
          const Color(0xFF181E27),
          const Color(0xFFDCE7F3),
        ),
      _CalculatorKeyTone.constant => (
          const Color(0xFF253149),
          const Color(0xFFBDEFF3),
        ),
      _CalculatorKeyTone.operator => (
          const Color(0xFF3A4658),
          const Color(0xFFF8FAFC),
        ),
      _CalculatorKeyTone.danger => (
          const Color(0xFFE68A52),
          const Color(0xFF2B1208),
        ),
      _CalculatorKeyTone.equals => (
          const Color(0xFF36D5D0),
          const Color(0xFF062A32),
        ),
      _CalculatorKeyTone.shift => (
          const Color(0xFFF2C94C),
          const Color(0xFF2E2400),
        ),
      _CalculatorKeyTone.alpha => (
          const Color(0xFF9B8AFB),
          const Color(0xFF17102E),
        ),
      _CalculatorKeyTone.activeModifier => (
          const Color(0xFF37E0D5),
          const Color(0xFF052D32),
        ),
      _CalculatorKeyTone.navigation => (
          const Color(0xFF364153),
          const Color(0xFFE2E8F0),
        ),
    };
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
        backgroundColor: background,
        foregroundColor: foreground,
        elevation: 3,
        shadowColor: Colors.black,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(7),
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.09),
          ),
        ),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(label, textDirection: TextDirection.ltr),
      ),
    );
  }
}

final class StatisticsPane extends StatefulWidget {
  const StatisticsPane({super.key, required this.addHistory});
  final AddHistory addHistory;

  @override
  State<StatisticsPane> createState() => _StatisticsPaneState();
}

final class _StatisticsPaneState extends State<StatisticsPane> {
  final _x = TextEditingController();
  final _y = TextEditingController();
  final _engine = const StatisticsEngine();
  String? _result;
  CalculationErrorCode? _error;

  @override
  void dispose() {
    _x.dispose();
    _y.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _workbench(
      context,
      fields: [
        _input(_x, l10n.datasetXLabel, l10n.datasetHint,
            key: const Key('statisticsXField')),
        _input(_y, l10n.datasetYLabel, l10n.datasetHint),
      ],
      result: _result,
      error: _error,
      actions: [
        FilledButton(
          onPressed: _oneVariable,
          child: Text(l10n.oneVariableStats),
        ),
        FilledButton.tonal(
          onPressed: _regression,
          child: Text(l10n.linearRegressionAction),
        ),
      ],
    );
  }

  void _oneVariable() {
    _run(() {
      final l10n = AppLocalizations.of(context);
      final value = _engine.oneVariable(_engine.parseDataset(_x.text));
      return [
        '${l10n.countLabel}: ${value.count}',
        '${l10n.sumLabel}: ${_number(value.sum)}',
        '${l10n.meanLabel}: ${_number(value.mean)}',
        '${l10n.medianLabel}: ${_number(value.median)}',
        '${l10n.populationVarianceLabel}: ${_number(value.populationVariance)}',
        '${l10n.populationDeviationLabel}: ${_number(value.populationStandardDeviation)}',
        '${l10n.sampleVarianceLabel}: ${_nullableNumber(value.sampleVariance)}',
        '${l10n.sampleDeviationLabel}: ${_nullableNumber(value.sampleStandardDeviation)}',
        '${l10n.minimumLabel}: ${_number(value.minimum)}',
        '${l10n.maximumLabel}: ${_number(value.maximum)}',
      ].join('\n');
    }, 'stats(${_x.text})');
  }

  void _regression() {
    _run(() {
      final l10n = AppLocalizations.of(context);
      final value = _engine.linearRegression(
        _engine.parseDataset(_x.text),
        _engine.parseDataset(_y.text),
      );
      return [
        '${l10n.slopeLabel}: ${_number(value.slope)}',
        '${l10n.interceptLabel}: ${_number(value.intercept)}',
        '${l10n.correlationLabel}: ${_number(value.correlation)}',
      ].join('\n');
    }, 'regression(${_x.text}; ${_y.text})');
  }

  void _run(String Function() action, String expression) {
    try {
      final result = action();
      setState(() {
        _result = result;
        _error = null;
      });
      widget.addHistory(expression, result);
    } on CalculationException catch (error) {
      setState(() {
        _result = null;
        _error = error.code;
      });
    }
  }
}

enum _MatrixOperation {
  add,
  subtract,
  multiply,
  determinant,
  inverse,
  transpose
}

final class MatrixPane extends StatefulWidget {
  const MatrixPane({super.key, required this.addHistory});
  final AddHistory addHistory;

  @override
  State<MatrixPane> createState() => _MatrixPaneState();
}

final class _MatrixPaneState extends State<MatrixPane> {
  final _a = TextEditingController();
  final _b = TextEditingController();
  _MatrixOperation _operation = _MatrixOperation.add;
  String? _result;
  CalculationErrorCode? _error;

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _workbench(
      context,
      fields: [
        _input(_a, l10n.matrixALabel, l10n.matrixHint,
            key: const Key('matrixAField')),
        if (_operation == _MatrixOperation.add ||
            _operation == _MatrixOperation.subtract ||
            _operation == _MatrixOperation.multiply)
          _input(_b, l10n.matrixBLabel, l10n.matrixHint),
        DropdownButtonFormField<_MatrixOperation>(
          initialValue: _operation,
          decoration: InputDecoration(
            labelText: l10n.operationLabel,
            border: const OutlineInputBorder(),
          ),
          items: _MatrixOperation.values
              .map(
                (operation) => DropdownMenuItem(
                  value: operation,
                  child: Text(_matrixOperationLabel(l10n, operation)),
                ),
              )
              .toList(growable: false),
          onChanged: (value) {
            if (value != null) setState(() => _operation = value);
          },
        ),
      ],
      result: _result,
      error: _error,
      actions: [
        FilledButton(
          key: const Key('matrixCalculate'),
          onPressed: _calculate,
          child: Text(l10n.calculateAction),
        ),
      ],
    );
  }

  void _calculate() {
    try {
      final a = Matrix.parse(_a.text);
      final result = switch (_operation) {
        _MatrixOperation.add => (a + Matrix.parse(_b.text)).format(),
        _MatrixOperation.subtract => (a - Matrix.parse(_b.text)).format(),
        _MatrixOperation.multiply => (a * Matrix.parse(_b.text)).format(),
        _MatrixOperation.determinant => _number(a.determinant()),
        _MatrixOperation.inverse => a.inverse().format(),
        _MatrixOperation.transpose => a.transpose().format(),
      };
      setState(() {
        _result = result;
        _error = null;
      });
      widget.addHistory('${_operation.name}(A, B)', result);
    } on CalculationException catch (error) {
      setState(() {
        _result = null;
        _error = error.code;
      });
    }
  }
}

enum _VectorOperation { add, subtract, dot, cross, magnitude }

final class VectorPane extends StatefulWidget {
  const VectorPane({super.key, required this.addHistory});
  final AddHistory addHistory;

  @override
  State<VectorPane> createState() => _VectorPaneState();
}

final class _VectorPaneState extends State<VectorPane> {
  final _a = TextEditingController();
  final _b = TextEditingController();
  _VectorOperation _operation = _VectorOperation.add;
  String? _result;
  CalculationErrorCode? _error;

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _workbench(
      context,
      fields: [
        _input(_a, l10n.vectorALabel, l10n.vectorHint),
        if (_operation != _VectorOperation.magnitude)
          _input(_b, l10n.vectorBLabel, l10n.vectorHint),
        DropdownButtonFormField<_VectorOperation>(
          initialValue: _operation,
          decoration: InputDecoration(
            labelText: l10n.operationLabel,
            border: const OutlineInputBorder(),
          ),
          items: _VectorOperation.values
              .map(
                (operation) => DropdownMenuItem(
                  value: operation,
                  child: Text(_vectorOperationLabel(l10n, operation)),
                ),
              )
              .toList(growable: false),
          onChanged: (value) {
            if (value != null) setState(() => _operation = value);
          },
        ),
      ],
      result: _result,
      error: _error,
      actions: [
        FilledButton(
          onPressed: _calculate,
          child: Text(l10n.calculateAction),
        ),
      ],
    );
  }

  void _calculate() {
    try {
      final a = MathVector.parse(_a.text);
      final result = switch (_operation) {
        _VectorOperation.add => (a + MathVector.parse(_b.text)).format(),
        _VectorOperation.subtract => (a - MathVector.parse(_b.text)).format(),
        _VectorOperation.dot => _number(a.dot(MathVector.parse(_b.text))),
        _VectorOperation.cross => a.cross(MathVector.parse(_b.text)).format(),
        _VectorOperation.magnitude => _number(a.magnitude),
      };
      setState(() {
        _result = result;
        _error = null;
      });
      widget.addHistory('${_operation.name}(A, B)', result);
    } on CalculationException catch (error) {
      setState(() {
        _result = null;
        _error = error.code;
      });
    }
  }
}

final class PolynomialPane extends StatefulWidget {
  const PolynomialPane({
    super.key,
    required this.repository,
    required this.addHistory,
  });

  final CalculatorRepository repository;
  final AddHistory addHistory;

  @override
  State<PolynomialPane> createState() => _PolynomialPaneState();
}

final class _PolynomialPaneState extends State<PolynomialPane> {
  final _coefficients = TextEditingController();
  final _variable = TextEditingController(text: 'x');
  String? _result;
  CalculationErrorCode? _error;
  bool _loading = false;

  @override
  void dispose() {
    _coefficients.dispose();
    _variable.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _workbench(
      context,
      fields: [
        _input(
          _coefficients,
          l10n.polynomialCoefficientsLabel,
          l10n.polynomialCoefficientsHint,
          key: const Key('polynomialCoefficientsField'),
        ),
        _input(_variable, l10n.variableLabel, l10n.variablesHint),
        Text(l10n.exactSolverNotice,
            style: Theme.of(context).textTheme.bodySmall),
      ],
      result: _result,
      error: _error,
      loading: _loading,
      actions: [
        FilledButton(
          key: const Key('polynomialSolve'),
          onPressed: _loading ? null : _solve,
          child: Text(l10n.calculateAction),
        ),
      ],
    );
  }

  Future<void> _solve() async {
    try {
      final coefficients =
          _exactList(_coefficients.text, minimum: 2, maximum: 6);
      final variable = _latinVariable(_variable.text);
      setState(() {
        _loading = true;
        _error = null;
      });
      final values = await widget.repository.solvePolynomial(
        coefficients: coefficients,
        variable: variable,
      );
      if (!mounted) return;
      final result = [
        for (var index = 0; index < values.length; index += 1)
          '$variable${index + 1} = ${values[index].exact}',
      ].join('\n');
      setState(() => _result = result);
      widget.addHistory('poly(${coefficients.join(',')})', result);
    } on CalculationException catch (error) {
      if (mounted) setState(() => _error = error.code);
    } on Object {
      if (mounted) {
        setState(() => _error = CalculationErrorCode.invalidEquation);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

final class EquationPane extends StatefulWidget {
  const EquationPane({
    super.key,
    required this.repository,
    required this.addHistory,
  });

  final CalculatorRepository repository;
  final AddHistory addHistory;

  @override
  State<EquationPane> createState() => _EquationPaneState();
}

final class _EquationPaneState extends State<EquationPane> {
  final _rows = TextEditingController();
  final _variables = TextEditingController(text: 'x,y');
  String? _result;
  CalculationErrorCode? _error;
  bool _loading = false;

  @override
  void dispose() {
    _rows.dispose();
    _variables.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _workbench(
      context,
      fields: [
        _input(_rows, l10n.equationRowsLabel, l10n.equationRowsHint,
            key: const Key('equationRowsField')),
        _input(_variables, l10n.variablesLabel, l10n.variablesHint),
        Text(l10n.exactSolverNotice,
            style: Theme.of(context).textTheme.bodySmall),
      ],
      result: _result,
      error: _error,
      loading: _loading,
      actions: [
        FilledButton(
          key: const Key('equationSolve'),
          onPressed: _loading ? null : _solve,
          child: Text(l10n.calculateAction),
        ),
      ],
    );
  }

  Future<void> _solve() async {
    try {
      final rows = _rows.text
          .split(';')
          .map((row) => _exactList(row, minimum: 2, maximum: 7))
          .toList(growable: false);
      final variables = _variables.text
          .split(',')
          .map(_latinVariable)
          .toList(growable: false);
      if (rows.isEmpty ||
          rows.length > 6 ||
          variables.length != rows.length ||
          variables.toSet().length != variables.length ||
          rows.any((row) => row.length != rows.length + 1)) {
        throw const CalculationException(
          CalculationErrorCode.invalidEquation,
          'Invalid linear system dimensions.',
        );
      }
      setState(() {
        _loading = true;
        _error = null;
      });
      final values = await widget.repository.solveLinearSystem(
        coefficients: [for (final row in rows) row.sublist(0, rows.length)],
        constants: [for (final row in rows) row.last],
        variables: variables,
      );
      if (!mounted) return;
      final result = values
          .map((item) => '${item.variable} = ${item.value.exact}')
          .join('\n');
      setState(() => _result = result);
      widget.addHistory('solve(${_rows.text})', result);
    } on CalculationException catch (error) {
      if (mounted) setState(() => _error = error.code);
    } on Object {
      if (mounted) {
        setState(() => _error = CalculationErrorCode.invalidEquation);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

enum _NumericalOperation { derivative, integral, root }

final class NumericalPane extends StatefulWidget {
  const NumericalPane({super.key, required this.addHistory});
  final AddHistory addHistory;

  @override
  State<NumericalPane> createState() => _NumericalPaneState();
}

final class _NumericalPaneState extends State<NumericalPane> {
  final _expression = TextEditingController();
  final _point = TextEditingController();
  final _lower = TextEditingController();
  final _upper = TextEditingController();
  final _engine = const NumericalCalculator();
  _NumericalOperation _operation = _NumericalOperation.derivative;
  AngleUnit _angleUnit = AngleUnit.radians;
  String? _result;
  CalculationErrorCode? _error;

  @override
  void dispose() {
    _expression.dispose();
    _point.dispose();
    _lower.dispose();
    _upper.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _workbench(
      context,
      fields: [
        _input(_expression, l10n.expressionLabel, l10n.numericalExpressionHint),
        DropdownButtonFormField<_NumericalOperation>(
          initialValue: _operation,
          decoration: InputDecoration(
            labelText: l10n.operationLabel,
            border: const OutlineInputBorder(),
          ),
          items: _NumericalOperation.values
              .map(
                (operation) => DropdownMenuItem(
                  value: operation,
                  child: Text(_numericalOperationLabel(l10n, operation)),
                ),
              )
              .toList(growable: false),
          onChanged: (value) {
            if (value != null) setState(() => _operation = value);
          },
        ),
        if (_operation == _NumericalOperation.derivative)
          _input(_point, l10n.pointLabel, '0'),
        if (_operation != _NumericalOperation.derivative) ...[
          _input(_lower, l10n.lowerBoundLabel, '0'),
          _input(_upper, l10n.upperBoundLabel, '1'),
        ],
        SegmentedButton<AngleUnit>(
          segments: [
            ButtonSegment(
              value: AngleUnit.degrees,
              label: Text(l10n.degreesLabel),
            ),
            ButtonSegment(
              value: AngleUnit.radians,
              label: Text(l10n.radiansLabel),
            ),
          ],
          selected: {_angleUnit},
          onSelectionChanged: (values) {
            setState(() => _angleUnit = values.single);
          },
        ),
      ],
      result: _result,
      error: _error,
      actions: [
        FilledButton(
          onPressed: _calculate,
          child: Text(l10n.calculateAction),
        ),
      ],
    );
  }

  void _calculate() {
    try {
      final result = switch (_operation) {
        _NumericalOperation.derivative => _engine.derivative(
            _expression.text,
            at: _finiteDouble(_point.text),
            angleUnit: _angleUnit,
          ),
        _NumericalOperation.integral => _engine.integrate(
            _expression.text,
            lower: _finiteDouble(_lower.text),
            upper: _finiteDouble(_upper.text),
            angleUnit: _angleUnit,
          ),
        _NumericalOperation.root => _engine.findRoot(
            _expression.text,
            lower: _finiteDouble(_lower.text),
            upper: _finiteDouble(_upper.text),
            angleUnit: _angleUnit,
          ),
      };
      final display = _number(result);
      setState(() {
        _result = display;
        _error = null;
      });
      widget.addHistory('${_operation.name}(${_expression.text})', display);
    } on CalculationException catch (error) {
      setState(() {
        _result = null;
        _error = error.code;
      });
    }
  }
}

final class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result, required this.error});

  final String? result;
  final CalculationErrorCode? error;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final errorText = error == null ? null : _errorText(l10n, error!);
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      label: errorText ?? l10n.resultLabel,
      child: Container(
        key: const Key('calculatorResult'),
        constraints: const BoxConstraints(minHeight: 118),
        padding: const EdgeInsetsDirectional.fromSTEB(18, 16, 18, 18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: error == null
                ? const [StudyColors.darkNavy, StudyColors.darkSurface]
                : [colors.error, colors.errorContainer],
          ),
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: colors.shadow.withValues(alpha: 0.14),
              blurRadius: 16,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.resultLabel,
              style: const TextStyle(
                color: Color(0xFFBAE6FD),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Directionality(
              textDirection: TextDirection.ltr,
              child: SelectableText(
                errorText ?? result ?? '—',
                textAlign: TextAlign.end,
                style: TextStyle(
                  color: error == null ? Colors.white : colors.onErrorContainer,
                  fontSize: error == null ? 24 : 16,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _workbench(
  BuildContext context, {
  required List<Widget> fields,
  required String? result,
  required CalculationErrorCode? error,
  required List<Widget> actions,
  bool loading = false,
}) {
  final colors = Theme.of(context).colorScheme;
  return ListView(
    padding: const EdgeInsetsDirectional.fromSTEB(12, 2, 12, 28),
    children: [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: colors.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < fields.length; index++) ...[
              fields[index],
              if (index != fields.length - 1) const SizedBox(height: 12),
            ],
          ],
        ),
      ),
      const SizedBox(height: 12),
      if (loading) const LinearProgressIndicator(),
      if (loading) const SizedBox(height: 12),
      _ResultCard(result: result, error: error),
      const SizedBox(height: 16),
      Wrap(spacing: 8, runSpacing: 8, children: actions),
    ],
  );
}

Widget _input(
  TextEditingController controller,
  String label,
  String hint, {
  Key? key,
}) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: TextField(
      key: key,
      controller: controller,
      minLines: 1,
      maxLines: 3,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
    ),
  );
}

String _modeLabel(AppLocalizations l10n, CalculatorMode mode) => switch (mode) {
      CalculatorMode.basic => l10n.basicMode,
      CalculatorMode.scientific => l10n.scientificMode,
      CalculatorMode.fractions => l10n.fractionsMode,
      CalculatorMode.complex => l10n.complexMode,
      CalculatorMode.statistics => l10n.statisticsMode,
      CalculatorMode.equations => l10n.equationsMode,
      CalculatorMode.polynomial => l10n.polynomialMode,
      CalculatorMode.matrices => l10n.matricesMode,
      CalculatorMode.vectors => l10n.vectorsMode,
      CalculatorMode.numerical => l10n.numericalMode,
    };

String _matrixOperationLabel(AppLocalizations l10n, _MatrixOperation value) =>
    switch (value) {
      _MatrixOperation.add => l10n.addOperation,
      _MatrixOperation.subtract => l10n.subtractOperation,
      _MatrixOperation.multiply => l10n.multiplyOperation,
      _MatrixOperation.determinant => l10n.determinantOperation,
      _MatrixOperation.inverse => l10n.inverseOperation,
      _MatrixOperation.transpose => l10n.transposeOperation,
    };

String _vectorOperationLabel(AppLocalizations l10n, _VectorOperation value) =>
    switch (value) {
      _VectorOperation.add => l10n.addOperation,
      _VectorOperation.subtract => l10n.subtractOperation,
      _VectorOperation.dot => l10n.dotProductOperation,
      _VectorOperation.cross => l10n.crossProductOperation,
      _VectorOperation.magnitude => l10n.magnitudeOperation,
    };

String _numericalOperationLabel(
  AppLocalizations l10n,
  _NumericalOperation value,
) =>
    switch (value) {
      _NumericalOperation.derivative => l10n.derivativeOperation,
      _NumericalOperation.integral => l10n.integralOperation,
      _NumericalOperation.root => l10n.rootOperation,
    };

String _errorText(AppLocalizations l10n, CalculationErrorCode error) =>
    switch (error) {
      CalculationErrorCode.invalidExpression ||
      CalculationErrorCode.invalidArgument =>
        l10n.calculatorInvalidExpression,
      CalculationErrorCode.divisionByZero => l10n.calculatorDivisionByZero,
      CalculationErrorCode.domain => l10n.calculatorDomainError,
      CalculationErrorCode.overflow => l10n.calculatorOverflow,
      CalculationErrorCode.invalidDimensions =>
        l10n.calculatorInvalidDimensions,
      CalculationErrorCode.singularMatrix => l10n.calculatorSingularMatrix,
      CalculationErrorCode.invalidEquation => l10n.calculatorInvalidEquation,
      CalculationErrorCode.convergence => l10n.calculatorConvergenceError,
      CalculationErrorCode.unsupported => l10n.calculatorUnsupported,
    };

List<String> _exactList(String source,
    {required int minimum, required int maximum}) {
  final values = source
      .split(RegExp(r'[,\s]+'))
      .where((value) => value.isNotEmpty)
      .map((value) => _normalizeDigits(value.trim()))
      .toList(growable: false);
  final pattern = RegExp(r'^-?(?:0|[1-9][0-9]*)(?:/[1-9][0-9]*)?$');
  if (values.length < minimum ||
      values.length > maximum ||
      values.any((value) => !pattern.hasMatch(value))) {
    throw const CalculationException(
      CalculationErrorCode.invalidEquation,
      'Expected bounded integer or rational values.',
    );
  }
  return values;
}

String _latinVariable(String source) {
  final value = source.trim();
  if (!RegExp(r'^[A-Za-z][A-Za-z0-9_]{0,15}$').hasMatch(value)) {
    throw const CalculationException(
      CalculationErrorCode.invalidEquation,
      'Expected a short Latin variable name.',
    );
  }
  return value;
}

String _normalizeDigits(String value) {
  const source = '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹';
  const target = '01234567890123456789';
  final output = StringBuffer();
  for (final unit in value.codeUnits) {
    final character = String.fromCharCode(unit);
    final index = source.indexOf(character);
    output.write(index < 0 ? character : target[index]);
  }
  return output.toString();
}

double _finiteDouble(String source) {
  final value = double.tryParse(_normalizeDigits(source.trim()));
  if (value == null || !value.isFinite) {
    throw const CalculationException(
      CalculationErrorCode.invalidArgument,
      'Expected a finite number.',
    );
  }
  return value;
}

String _number(double value) {
  return const ValueFormatter().formatReal(value, significantDigits: 10);
}

String _nullableNumber(double? value) => value == null ? '—' : _number(value);

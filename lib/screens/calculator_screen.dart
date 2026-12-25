import 'package:material_ui/material_ui.dart';

import '../models/calculation.dart';
import '../state/calculator_store.dart';
import '../widgets/calculation_tile.dart';
import 'detail_screen.dart';
import 'history_screen.dart';

/// Main calculator screen (Tasks 1, 2, 3, 4, 5, 6, 7).
/// - Nested Scaffold/Column/Row/Expanded/TextField/ElevatedButton UI
/// - Validation for empty, non-numeric, non-finite, division/modulo by zero
/// - Static list of supported operations using ListView(children: ...)
/// - Dynamic recent history list using ListView.builder + CalculationTile
/// - Direct navigation to DetailScreen and navigation to HistoryScreen
/// - Synchronized shared state via CalculatorStore (ChangeNotifier)
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({
    super.key,
    required this.store,
    this.onShareOverride,
    this.onLaunchUrlOverride,
  });

  final CalculatorStore store;
  final ShareCallback? onShareOverride;
  final LaunchUrlCallback? onLaunchUrlOverride;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  final TextEditingController _controllerA = TextEditingController();
  final TextEditingController _controllerB = TextEditingController();

  MathOperation _selectedOperation = MathOperation.add;
  Calculation? _latestCalculation;
  String? _errorMessage;

  @override
  void dispose() {
    _controllerA.dispose();
    _controllerB.dispose();
    super.dispose();
  }

  void _calculate() {
    FocusScope.of(context).unfocus();
    final outcome = CalculatorEngine.evaluate(
      rawA: _controllerA.text,
      rawB: _controllerB.text,
      operation: _selectedOperation,
    );

    if (!outcome.isSuccess) {
      setState(() {
        _errorMessage = outcome.errorMessage;
        _latestCalculation = null;
      });
      return;
    }

    final calc = outcome.calculation!;
    setState(() {
      _errorMessage = null;
      _latestCalculation = calc;
    });
    widget.store.addCalculation(calc);
  }

  /// Clears inputs, error state, and displayed result ONLY — keeps history intact (Task 4).
  void _resetInputs() {
    FocusScope.of(context).unfocus();
    _controllerA.clear();
    _controllerB.clear();
    setState(() {
      _errorMessage = null;
      _latestCalculation = null;
    });
  }

  /// Restores inputs and selected operator from a previous record WITHOUT adding history (Task 6).
  void _applyReuse(Calculation item) {
    _controllerA.text = item.formattedA;
    _controllerB.text = item.formattedB;
    setState(() {
      _selectedOperation = item.operation;
      _errorMessage = null;
      _latestCalculation = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Reused "${item.expression}". Press Calculate to compute again.',
        ),
      ),
    );
  }

  Future<void> _openHistory() async {
    final result = await Navigator.push<DetailScreenResult>(
      context,
      MaterialPageRoute(
        builder: (_) => HistoryScreen(
          store: widget.store,
          onShareOverride: widget.onShareOverride,
          onLaunchUrlOverride: widget.onLaunchUrlOverride,
        ),
      ),
    );
    if (!mounted || result == null) return;
    if (result.action == DetailActionType.reuse && result.calculation != null) {
      _applyReuse(result.calculation!);
    }
  }

  Future<void> _openDetailDirectly(Calculation item) async {
    final result = await Navigator.push<DetailScreenResult>(
      context,
      MaterialPageRoute(
        builder: (_) => DetailScreen(
          id: item.id,
          store: widget.store,
          onShareOverride: widget.onShareOverride,
          onLaunchUrlOverride: widget.onLaunchUrlOverride,
        ),
      ),
    );
    if (!mounted || result == null) return;

    if (result.action == DetailActionType.reuse && result.calculation != null) {
      _applyReuse(result.calculation!);
    } else if (result.action == DetailActionType.delete) {
      if (_latestCalculation?.id == result.deletedId) {
        setState(() => _latestCalculation = null);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Calculation deleted from history.')),
      );
    }
  }

  Future<void> _confirmDeleteItem(Calculation item) async {
    final confirmed = await showDeleteCalculationDialog(context, item);
    if (!confirmed || !mounted) return;
    widget.store.deleteCalculation(item.id);
    if (_latestCalculation?.id == item.id) {
      setState(() => _latestCalculation = null);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Deleted "${item.fullEquation}".')),
    );
  }

  Future<void> _confirmClearHistory() async {
    final count = widget.store.history.length;
    if (count == 0) return;

    final confirmed = await showClearHistoryDialog(context, count);
    if (!confirmed || !mounted) return;
    widget.store.clearHistory();
    setState(() => _latestCalculation = null);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All calculation history cleared.')),
    );
  }

  void _showSupportedOperationsSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Text(
                  'Supported Operations',
                  style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: MathOperation.values
                      .map(
                        (op) => ListTile(
                          leading: CircleAvatar(
                            backgroundColor: op.color.withValues(alpha: 0.14),
                            child: Icon(op.icon, color: op.color),
                          ),
                          title: Text('${op.label} (${op.symbol})'),
                          subtitle: Text('${op.description}\nEx: ${op.example}'),
                          isThreeLine: true,
                          trailing: op.isExtension
                              ? const Chip(label: Text('Ext'))
                              : null,
                          onTap: () {
                            setState(() => _selectedOperation = op);
                            Navigator.pop(sheetContext);
                          },
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final history = widget.store.history;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Smart Calculator'),
            actions: [
              IconButton(
                key: const Key('theme_toggle_button'),
                tooltip: widget.store.isDarkMode ? 'Light mode' : 'Dark mode',
                icon: Icon(
                  widget.store.isDarkMode ? Icons.light_mode : Icons.dark_mode,
                ),
                onPressed: widget.store.toggleThemeMode,
              ),
              IconButton(
                key: const Key('open_history_button'),
                tooltip: 'History',
                onPressed: _openHistory,
                icon: Badge(
                  isLabelVisible: history.isNotEmpty,
                  label: Text('${history.length}'),
                  child: const Icon(Icons.history),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompactHeight = constraints.maxHeight < 560;
                if (isCompactHeight) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildCalculatorPanel(context),
                        _buildSupportedOperationsSection(context),
                        _buildRecentHistoryHeader(context, history.length),
                        _buildRecentHistoryList(
                          context,
                          history,
                          shrinkWrap: true,
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildCalculatorPanel(context),
                    _buildSupportedOperationsSection(context),
                    _buildRecentHistoryHeader(context, history.length),
                    Expanded(
                      child: _buildRecentHistoryList(
                        context,
                        history,
                        shrinkWrap: false,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildCalculatorPanel(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildResultDisplay(context),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('input_number_a'),
                      controller: _controllerA,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Number A',
                        hintText: 'e.g. 10',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        isDense: true,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _selectedOperation.color.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        _selectedOperation.symbol,
                        key: const Key('selected_operator_badge'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: _selectedOperation.color,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      key: const Key('input_number_b'),
                      controller: _controllerB,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _calculate(),
                      decoration: InputDecoration(
                        labelText: 'Number B',
                        hintText: 'e.g. 5',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: MathOperation.values.map((op) {
                  final isSelected = op == _selectedOperation;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.5),
                      child: ElevatedButton(
                        key: Key('op_${op.key}'),
                        onPressed: () =>
                            setState(() => _selectedOperation = op),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          minimumSize: const Size(0, 42),
                          elevation: isSelected ? 2 : 0,
                          backgroundColor: isSelected
                              ? op.color
                              : colorScheme.surfaceContainerHighest,
                          foregroundColor: isSelected
                              ? Colors.white
                              : colorScheme.onSurface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          op.symbol,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      key: const Key('calculate_button'),
                      onPressed: _calculate,
                      icon: const Icon(Icons.calculate),
                      label: const Text('Calculate'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 1,
                    child: ElevatedButton.icon(
                      key: const Key('reset_button'),
                      onPressed: _resetInputs,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reset'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.secondaryContainer,
                        foregroundColor: colorScheme.onSecondaryContainer,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultDisplay(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_errorMessage != null) {
      return Container(
        key: const Key('error_banner'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: colorScheme.onErrorContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _errorMessage!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onErrorContainer,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ],
        ),
      );
    }

    if (_latestCalculation != null) {
      final calc = _latestCalculation!;
      return Container(
        key: const Key('result_banner'),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    calc.expression,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onPrimaryContainer,
                        ),
                  ),
                  Text(
                    '= ${calc.formattedResult}',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Inspect detail',
              icon: Icon(
                Icons.open_in_new,
                color: colorScheme.onPrimaryContainer,
              ),
              onPressed: () => _openDetailDirectly(calc),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.calculate_outlined,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Enter two numbers, choose an operator, and tap Calculate.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  /// Static list displaying fixed supported operations via ListView(children: ...) (Task 3).
  Widget _buildSupportedOperationsSection(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
          child: Row(
            children: [
              Text(
                'Supported Operations',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _showSupportedOperationsSheet,
                icon: const Icon(Icons.info_outline, size: 16),
                label: const Text('Guide'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 60,
          child: ListView(
            key: const Key('static_operations_list'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: MathOperation.values.map((op) {
              final isSelected = op == _selectedOperation;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _selectedOperation = op),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? op.color.withValues(alpha: 0.16)
                          : colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? op.color
                            : colorScheme.outlineVariant,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(op.icon, size: 18, color: op.color),
                        const SizedBox(width: 8),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${op.label} (${op.symbol})',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              op.example,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentHistoryHeader(BuildContext context, int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 2),
      child: Row(
        children: [
          Text(
            'Recent History ($count)',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const Spacer(),
          if (count > 0)
            TextButton(
              key: const Key('calculator_clear_history_button'),
              onPressed: _confirmClearHistory,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              child: const Text('Clear'),
            ),
          TextButton(
            key: const Key('calculator_view_all_history_button'),
            onPressed: _openHistory,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
            ),
            child: const Text('View All'),
          ),
        ],
      ),
    );
  }

  /// Dynamic recent history list using ListView.builder + CalculationTile (Tasks 3 & 4).
  Widget _buildRecentHistoryList(
    BuildContext context,
    List<Calculation> history, {
    required bool shrinkWrap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    if (history.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: 40,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 8),
              Text(
                'No recent calculations yet.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                'Tap any item to view details, or long press to delete.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      key: const Key('recent_history_list'),
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      padding: const EdgeInsets.only(bottom: 12),
      itemCount: history.length,
      itemBuilder: (context, index) {
        final item = history[index];
        return CalculationTile(
          item: item,
          onTap: () => _openDetailDirectly(item),
          onLongPress: () => _confirmDeleteItem(item),
        );
      },
    );
  }
}

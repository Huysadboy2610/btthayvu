import 'package:material_ui/material_ui.dart';

import '../models/calculation.dart';
import '../state/calculator_store.dart';
import '../widgets/calculation_tile.dart';
import 'detail_screen.dart';

/// Displays full calculation history synchronized with CalculatorStore (Tasks 1, 3, 4, 5, 6).
/// Includes Task 7 extensions: Search/Filter, Sort, and Statistics summary.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.store,
    this.onShareOverride,
    this.onLaunchUrlOverride,
  });

  final CalculatorStore store;
  final ShareCallback? onShareOverride;
  final LaunchUrlCallback? onLaunchUrlOverride;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  MathOperation? _selectedFilter;
  HistorySortOrder _sortOrder = HistorySortOrder.newestFirst;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openDetail(Calculation item) async {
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

    if (result.action == DetailActionType.reuse) {
      // Propagate reuse result back to CalculatorScreen without creating a new record.
      Navigator.pop(context, result);
    } else if (result.action == DetailActionType.delete) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Calculation deleted from history.')),
      );
    }
  }

  Future<void> _confirmDeleteItem(Calculation item) async {
    final confirmed = await showDeleteCalculationDialog(context, item);
    if (!confirmed || !mounted) return;
    widget.store.deleteCalculation(item.id);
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
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All calculation history cleared.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final visibleItems = widget.store.queryHistory(
          searchQuery: _searchQuery,
          filterOperation: _selectedFilter,
          sortOrder: _sortOrder,
        );
        final stats = widget.store.computeStatistics(visibleItems);
        final hasAnyHistory = widget.store.history.isNotEmpty;

        return Scaffold(
          appBar: AppBar(
            title: Text('History (${widget.store.history.length})'),
            actions: [
              PopupMenuButton<HistorySortOrder>(
                key: const Key('history_sort_menu'),
                tooltip: 'Sort history',
                icon: const Icon(Icons.sort),
                initialValue: _sortOrder,
                onSelected: (value) => setState(() => _sortOrder = value),
                itemBuilder: (_) => HistorySortOrder.values
                    .map(
                      (order) => PopupMenuItem<HistorySortOrder>(
                        value: order,
                        child: Row(
                          children: [
                            Icon(
                              order == _sortOrder
                                  ? Icons.check_circle
                                  : Icons.circle_outlined,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(order.label),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
              IconButton(
                tooltip: widget.store.isDarkMode ? 'Light mode' : 'Dark mode',
                icon: Icon(
                  widget.store.isDarkMode ? Icons.light_mode : Icons.dark_mode,
                ),
                onPressed: widget.store.toggleThemeMode,
              ),
              IconButton(
                key: const Key('history_clear_all_button'),
                tooltip: 'Clear History',
                icon: const Icon(Icons.delete_sweep),
                onPressed: hasAnyHistory ? _confirmClearHistory : null,
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                if (hasAnyHistory) _buildStatisticsCard(context, stats),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: TextField(
                    key: const Key('history_search_field'),
                    controller: _searchController,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    decoration: InputDecoration(
                      hintText: 'Search expression, result, or operation...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      isDense: true,
                    ),
                  ),
                ),
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: const Text('All'),
                          selected: _selectedFilter == null,
                          onSelected: (_) =>
                              setState(() => _selectedFilter = null),
                        ),
                      ),
                      ...MathOperation.values.map(
                        (op) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            avatar: Icon(op.icon, size: 16, color: op.color),
                            label: Text('${op.symbol} ${op.label}'),
                            selected: _selectedFilter == op,
                            onSelected: (selected) => setState(
                              () => _selectedFilter = selected ? op : null,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: visibleItems.isEmpty
                      ? _buildEmptyState(context, hasAnyHistory)
                      : ListView.builder(
                          key: const Key('history_list_view'),
                          padding: const EdgeInsets.only(bottom: 16),
                          itemCount: visibleItems.length,
                          itemBuilder: (context, index) {
                            final item = visibleItems[index];
                            return CalculationTile(
                              item: item,
                              onTap: () => _openDetail(item),
                              onLongPress: () => _confirmDeleteItem(item),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatisticsCard(BuildContext context, HistoryStatistics stats) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      elevation: 0,
      color: colorScheme.secondaryContainer.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            _StatMetric(label: 'Count', value: '${stats.totalCount}'),
            _StatMetric(
              label: 'Avg',
              value: stats.averageResult == null
                  ? '—'
                  : formatNumber(stats.averageResult!),
            ),
            _StatMetric(
              label: 'Max',
              value:
                  stats.maxResult == null ? '—' : formatNumber(stats.maxResult!),
            ),
            _StatMetric(
              label: 'Top Op',
              value: stats.mostUsedOperation?.symbol ?? '—',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool hasAnyHistory) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasAnyHistory ? Icons.filter_list_off : Icons.history,
              size: 52,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              hasAnyHistory
                  ? 'No matching calculations found.'
                  : 'No calculation history yet.',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              hasAnyHistory
                  ? 'Try clearing your search query or operation filter.'
                  : 'Perform a calculation on the main screen to see it here.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatMetric extends StatelessWidget {
  const _StatMetric({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}

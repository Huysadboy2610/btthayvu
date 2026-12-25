import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/calculation.dart';
import '../state/calculator_store.dart';
import '../widgets/calculation_tile.dart';

typedef ShareCallback = Future<void> Function(String text, String subject);
typedef LaunchUrlCallback = Future<bool> Function(Uri uri);

/// Displays full details of a selected calculation by its actual [id] (Tasks 1, 5, 6).
/// Supports Reuse, Delete (synchronized with shared state), Share (share_plus),
/// and Open Reference (url_launcher).
class DetailScreen extends StatelessWidget {
  const DetailScreen({
    super.key,
    required this.id,
    required this.store,
    this.onShareOverride,
    this.onLaunchUrlOverride,
  });

  final String id;
  final CalculatorStore store;
  final ShareCallback? onShareOverride;
  final LaunchUrlCallback? onLaunchUrlOverride;

  Future<void> _handleShare(BuildContext context, Calculation item) async {
    final shareText = 'Smart Calculator Result\n'
        'Expression: ${item.expression}\n'
        'Result: ${item.formattedResult}\n'
        'Operation: ${item.operation.label}\n'
        'Time: ${item.formattedDateTime}';
    final subject = 'Calculation: ${item.fullEquation}';

    try {
      if (onShareOverride != null) {
        await onShareOverride!(shareText, subject);
      } else {
        final shareResult = await SharePlus.instance.share(
          ShareParams(text: shareText, subject: subject),
        );
        if (shareResult.status == ShareResultStatus.unavailable &&
            context.mounted) {
          _showMessage(
            context,
            'Sharing is unavailable on this device right now.',
            isError: true,
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        _showMessage(
          context,
          'Could not share this calculation: $e',
          isError: true,
        );
      }
    }
  }

  Future<void> _handleOpenReference(
    BuildContext context,
    Calculation item,
  ) async {
    final uri = Uri.parse(item.operation.referenceUrl);
    try {
      final launched = onLaunchUrlOverride != null
          ? await onLaunchUrlOverride!(uri)
          : await launchUrl(uri, mode: LaunchMode.externalApplication);

      if (!launched && context.mounted) {
        _showMessage(
          context,
          'No browser app available to open ${uri.toString()}.',
          isError: true,
        );
      }
    } catch (e) {
      if (context.mounted) {
        _showMessage(
          context,
          'Failed to open learning reference: $e',
          isError: true,
        );
      }
    }
  }

  Future<void> _handleDelete(BuildContext context, Calculation item) async {
    final confirmed = await showDeleteCalculationDialog(context, item);
    if (!confirmed || !context.mounted) return;

    store.deleteCalculation(item.id);
    Navigator.pop(context, DetailScreenResult.delete(item.id));
  }

  void _handleReuse(BuildContext context, Calculation item) {
    Navigator.pop(context, DetailScreenResult.reuse(item));
  }

  void _showMessage(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? colorScheme.error : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final item = store.findById(id);
        final colorScheme = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Calculation Detail'),
            actions: [
              IconButton(
                tooltip: store.isDarkMode ? 'Light mode' : 'Dark mode',
                icon: Icon(
                  store.isDarkMode ? Icons.light_mode : Icons.dark_mode,
                ),
                onPressed: store.toggleThemeMode,
              ),
            ],
          ),
          body: item == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 48,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'This calculation record is no longer available.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back),
                          label: const Text('Go Back'),
                        ),
                      ],
                    ),
                  ),
                )
              : SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHeroCard(context, item),
                        const SizedBox(height: 16),
                        _buildBreakdownCard(context, item),
                        const SizedBox(height: 20),
                        Text(
                          'Record Actions',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                key: const Key('detail_reuse_button'),
                                onPressed: () => _handleReuse(context, item),
                                icon: const Icon(Icons.replay),
                                label: const Text('Reuse'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: colorScheme.primary,
                                  foregroundColor: colorScheme.onPrimary,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton.icon(
                                key: const Key('detail_delete_button'),
                                onPressed: () => _handleDelete(context, item),
                                icon: const Icon(Icons.delete_outline),
                                label: const Text('Delete'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: colorScheme.errorContainer,
                                  foregroundColor: colorScheme.onErrorContainer,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Share & Learn',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                key: const Key('detail_share_button'),
                                onPressed: () => _handleShare(context, item),
                                icon: const Icon(Icons.share),
                                label: const Text('Share'),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton.icon(
                                key: const Key('detail_reference_button'),
                                onPressed: () =>
                                    _handleOpenReference(context, item),
                                icon: const Icon(Icons.open_in_browser),
                                label: const Text('Reference'),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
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
      },
    );
  }

  Widget _buildHeroCard(BuildContext context, Calculation item) {
    final colorScheme = Theme.of(context).colorScheme;
    final op = item.operation;

    return Card(
      elevation: 0,
      color: colorScheme.primaryContainer.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: colorScheme.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: op.color.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: Icon(op.icon, color: op.color, size: 28),
            ),
            const SizedBox(height: 12),
            Text(
              op.label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: op.color,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              item.expression,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              '= ${item.formattedResult}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBreakdownCard(BuildContext context, Calculation item) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Details',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const Divider(height: 20),
            _DetailRow(label: 'Number A', value: item.formattedA),
            _DetailRow(
              label: 'Operation',
              value: '${item.operation.label} (${item.operation.symbol})',
            ),
            _DetailRow(label: 'Number B', value: item.formattedB),
            _DetailRow(label: 'Result', value: item.formattedResult),
            _DetailRow(label: 'Timestamp', value: item.formattedDateTime),
            _DetailRow(label: 'Record ID', value: item.id),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

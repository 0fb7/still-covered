import 'package:flutter/material.dart';

import '../models/warranty.dart';
import '../providers/app_scope.dart';
import '../providers/warranty_store.dart';
import '../repositories/warranty_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/coverage_dial.dart';
import '../widgets/display_format.dart';
import 'warranty_form_screen.dart';

/// Everything about one warranty, with edit and delete.
class WarrantyDetailScreen extends StatefulWidget {
  const WarrantyDetailScreen({super.key, required this.warranty});

  final Warranty warranty;

  @override
  State<WarrantyDetailScreen> createState() => _WarrantyDetailScreenState();
}

class _WarrantyDetailScreenState extends State<WarrantyDetailScreen> {
  /// The version on screen. It follows the store, and stays visible during
  /// the closing animation after the warranty has been deleted.
  late Warranty _warranty = widget.warranty;
  late WarrantyStore _warrantyStore;
  bool _hasRequestedLatest = false;
  bool _isDeleting = false;
  String? _refreshError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _warrantyStore = AppScope.of(context).warrantyStore;
    if (!_hasRequestedLatest) {
      _hasRequestedLatest = true;
      _loadLatest();
    }
  }

  /// Reads this warranty from the server (GET one) while the copy from the
  /// list is already on screen.
  Future<void> _loadLatest() async {
    try {
      await _warrantyStore.refreshOne(_warranty.id!);
    } on RepositoryException catch (error) {
      if (!mounted) return;
      setState(() => _refreshError = error.message);
    }
  }

  void _openEditForm() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => WarrantyFormScreen(existingWarranty: _warranty),
      ),
    );
  }

  Future<void> _confirmAndDelete() async {
    final colorScheme = Theme.of(context).colorScheme;
    final isConfirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this warranty?'),
        content: Text(
          '${_warranty.productName} will be removed from your warranties. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (isConfirmed == true && mounted) await _delete();
  }

  Future<void> _delete() async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    setState(() => _isDeleting = true);
    try {
      await _warrantyStore.delete(_warranty.id!);
      if (mounted) Navigator.pop(context);
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text('${_warranty.productName} deleted')),
      );
    } on RepositoryException catch (error) {
      if (mounted) setState(() => _isDeleting = false);
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text('Not deleted. ${error.message}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _warrantyStore,
      builder: (context, _) {
        _warranty = _warrantyStore.findById(_warranty.id!) ?? _warranty;
        return Scaffold(
          appBar: AppBar(title: const Text('Warranty details')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                if (_refreshError != null) _RefreshNotice(_refreshError!),
                _CoverageHeader(warranty: _warranty),
                const SizedBox(height: 16),
                _DetailCard(warranty: _warranty),
              ],
            ),
          ),
          // Below the scrolling part, so edit and delete are always in reach.
          bottomNavigationBar: SafeArea(
            minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: _buildActions(context),
          ),
        );
      },
    );
  }

  Widget _buildActions(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: errorColor,
              side: BorderSide(color: errorColor),
            ),
            onPressed: _isDeleting ? null : _confirmAndDelete,
            icon: const Icon(Icons.delete_outline),
            label: Text(_isDeleting ? 'Deleting' : 'Delete'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton.icon(
            onPressed: _isDeleting ? null : _openEditForm,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit'),
          ),
        ),
      ],
    );
  }
}

/// Shown when the latest version could not be read from the server.
class _RefreshNotice extends StatelessWidget {
  const _RefreshNotice(this.errorMessage);

  final String errorMessage;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        'You may be looking at an older version. $errorMessage',
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: colorScheme.error),
      ),
    );
  }
}

/// The large dial and the answer to "is it still covered?".
class _CoverageHeader extends StatelessWidget {
  const _CoverageHeader({required this.warranty});

  final Warranty warranty;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final today = DateTime.now();
    final status = warranty.statusOn(today);
    final statusColor = AppTheme.coverageColor(status, colorScheme);

    return Column(
      children: [
        CoverageDial(warranty: warranty, today: today, size: 136),
        const SizedBox(height: 16),
        Text(
          warranty.productName,
          textAlign: TextAlign.center,
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(coverageIcon(status), size: 20, color: statusColor),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                describeCoverage(warranty, today),
                style: textTheme.titleSmall?.copyWith(color: statusColor),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.warranty});

  final Warranty warranty;

  @override
  Widget build(BuildContext context) {
    final details = [
      ('Covered until', formatDate(context, warranty.expiryDate)),
      ('Purchased', formatDate(context, warranty.purchaseDate)),
      ('Warranty length', '${warranty.warrantyMonths} months'),
      ('Brand', warranty.brandName),
      ('Category', warranty.category.label),
      ('Store', warranty.storeName),
      ('Price', formatPrice(warranty.purchasePrice)),
      if (warranty.serialNumber.isNotEmpty)
        ('Serial number', warranty.serialNumber),
      if (warranty.receiptNote.isNotEmpty)
        ('Receipt and notes', warranty.receiptNote),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(
          children: [
            for (final (position, (label, value)) in details.indexed) ...[
              if (position > 0) const Divider(height: 1),
              _DetailRow(label: label, value: value),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

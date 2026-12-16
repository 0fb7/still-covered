import 'package:flutter/material.dart';

import '../models/sort_order.dart';
import '../models/warranty.dart';
import '../providers/app_scope.dart';
import '../providers/warranty_store.dart';
import '../repositories/warranty_repository.dart';
import '../widgets/app_drawer.dart';
import '../widgets/display_format.dart';
import '../widgets/message_view.dart';
import '../widgets/warranty_card.dart';
import 'warranty_detail_screen.dart';
import 'warranty_form_screen.dart';

/// Home screen: every warranty, with one tab for each coverage status.
class WarrantyListScreen extends StatelessWidget {
  const WarrantyListScreen({super.key});

  /// The tabs in order. Null is the "All" tab.
  static const List<CoverageStatus?> _tabStatuses = [
    null,
    ...CoverageStatus.values,
  ];

  void _openForm(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const WarrantyFormScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appScope = AppScope.of(context);
    final warrantyStore = appScope.warrantyStore;
    final appSettings = appScope.appSettings;

    return DefaultTabController(
      length: _tabStatuses.length,
      // Rebuilds after every create, update, delete, reload and sort change.
      child: ListenableBuilder(
        listenable: Listenable.merge([warrantyStore, appSettings]),
        builder: (context, _) => FutureBuilder<void>(
          future: warrantyStore.loadRequest,
          builder: (context, snapshot) {
            final isLoading = snapshot.connectionState != ConnectionState.done;
            final isLoaded = !isLoading && !snapshot.hasError;
            final hasWarranties =
                isLoaded && warrantyStore.warranties.isNotEmpty;
            final today = DateTime.now();

            return Scaffold(
              appBar: AppBar(
                title: const Text('Still Covered'),
                actions: [
                  if (hasWarranties) const _SortMenuButton(),
                  const SizedBox(width: 4),
                ],
                bottom: hasWarranties
                    ? _buildTabBar(warrantyStore.warranties, today)
                    : null,
              ),
              drawer: const AppDrawer(current: DrawerDestination.warranties),
              floatingActionButton: hasWarranties
                  ? FloatingActionButton.extended(
                      onPressed: () => _openForm(context),
                      icon: const Icon(Icons.add),
                      label: const Text('Add warranty'),
                    )
                  : null,
              body: SafeArea(
                child: switch ((isLoading, snapshot.error)) {
                  (true, _) => const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Loading warranties',
                    ),
                  ),
                  (false, final Object error) => MessageView(
                    icon: Icons.cloud_off_outlined,
                    title: 'Warranties could not be loaded',
                    message: '$error',
                    action: FilledButton.icon(
                      onPressed: warrantyStore.load,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ),
                  _ when !hasWarranties => MessageView(
                    icon: Icons.receipt_long_outlined,
                    title: 'No warranties yet',
                    message:
                        'Add something you bought recently, and the app will '
                        'tell you how long it is still covered.',
                    action: FilledButton.icon(
                      onPressed: () => _openForm(context),
                      icon: const Icon(Icons.add),
                      label: const Text('Add warranty'),
                    ),
                  ),
                  _ => TabBarView(
                    children: [
                      for (final status in _tabStatuses)
                        _WarrantyTab(
                          warranties: appSettings.sortOrder.apply(
                            _filterByStatus(
                              warrantyStore.warranties,
                              status,
                              today,
                            ),
                            today,
                          ),
                          status: status,
                          today: today,
                        ),
                    ],
                  ),
                },
              ),
            );
          },
        ),
      ),
    );
  }

  static TabBar _buildTabBar(List<Warranty> warranties, DateTime today) {
    return TabBar(
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      tabs: [
        for (final status in _tabStatuses)
          Tab(
            text:
                '${status?.label ?? 'All'} '
                '(${_filterByStatus(warranties, status, today).length})',
          ),
      ],
    );
  }

  static List<Warranty> _filterByStatus(
    List<Warranty> warranties,
    CoverageStatus? status,
    DateTime today,
  ) {
    return [
      for (final warranty in warranties)
        if (status == null || warranty.statusOn(today) == status) warranty,
    ];
  }
}

/// Changes the sort order. The choice is saved on the device.
class _SortMenuButton extends StatelessWidget {
  const _SortMenuButton();

  @override
  Widget build(BuildContext context) {
    final appSettings = AppScope.of(context).appSettings;

    return PopupMenuButton<SortOrder>(
      tooltip: 'Sort',
      icon: const Icon(Icons.swap_vert),
      onSelected: appSettings.changeSortOrder,
      itemBuilder: (_) => [
        for (final sortOrder in SortOrder.values)
          CheckedPopupMenuItem(
            value: sortOrder,
            checked: sortOrder == appSettings.sortOrder,
            child: Text(sortOrder.label),
          ),
      ],
    );
  }
}

/// The cards of one tab. Pull down to read the list from the server again.
class _WarrantyTab extends StatelessWidget {
  const _WarrantyTab({
    required this.warranties,
    required this.status,
    required this.today,
  });

  final List<Warranty> warranties;
  final CoverageStatus? status;
  final DateTime today;

  Future<void> _refresh(BuildContext context, WarrantyStore store) async {
    try {
      await store.refresh();
    } on RepositoryException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  void _openDetail(BuildContext context, Warranty warranty) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => WarrantyDetailScreen(warranty: warranty),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (warranties.isEmpty) {
      return MessageView(
        icon: Icons.filter_alt_off_outlined,
        title: 'Nothing here',
        message: switch (status) {
          CoverageStatus.endingSoon =>
            'No warranty ends in the next ${Warranty.endingSoonDays} days.',
          CoverageStatus.expired => 'None of your warranties have expired.',
          _ =>
            'No warranty has more than ${Warranty.endingSoonDays} days left.',
        },
      );
    }

    return RefreshIndicator(
      onRefresh: () => _refresh(context, AppScope.of(context).warrantyStore),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        // Space at the bottom keeps the last card clear of the button.
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          if (status == null) ...[
            _CoverageSummary(warranties: warranties, today: today),
            const SizedBox(height: 16),
          ],
          for (final warranty in warranties)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: WarrantyCard(
                key: ValueKey(warranty.id),
                warranty: warranty,
                today: today,
                onTap: () => _openDetail(context, warranty),
              ),
            ),
        ],
      ),
    );
  }
}

/// How many products are covered, and what they cost in total.
class _CoverageSummary extends StatelessWidget {
  const _CoverageSummary({required this.warranties, required this.today});

  final List<Warranty> warranties;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final coveredWarranties = [
      for (final warranty in warranties)
        if (warranty.statusOn(today) != CoverageStatus.expired) warranty,
    ];
    final coveredValue = coveredWarranties.fold<double>(
      0,
      (total, warranty) => total + warranty.purchasePrice,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${coveredWarranties.length} of ${warranties.length} '
          'still covered',
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        Text(
          '${formatPrice(coveredValue)} of purchases under warranty',
          style: textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

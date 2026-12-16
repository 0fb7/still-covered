import 'package:flutter/material.dart';

import '../models/sort_order.dart';
import '../providers/app_scope.dart';
import '../repositories/api_address.dart';
import '../widgets/app_drawer.dart';

/// Theme and sort order. Both are saved on the device.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// Waits for the result of saving a setting and reports a failure.
  Future<void> _reportFailure(BuildContext context, Future<bool> save) async {
    final isSaved = await save;
    if (isSaved || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'This choice works now, but it could not be saved for next time.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appSettings = AppScope.of(context).appSettings;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      drawer: const AppDrawer(current: DrawerDestination.settings),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: appSettings,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const _SettingTitle('Theme'),
              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(value: ThemeMode.system, label: Text('System')),
                  ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                ],
                selected: {appSettings.themeMode},
                onSelectionChanged: (selection) => _reportFailure(
                  context,
                  appSettings.changeThemeMode(selection.first),
                ),
              ),
              const SizedBox(height: 28),
              const _SettingTitle('Sort warranties by'),
              RadioGroup<SortOrder>(
                groupValue: appSettings.sortOrder,
                onChanged: (sortOrder) => _reportFailure(
                  context,
                  appSettings.changeSortOrder(sortOrder!),
                ),
                child: Card(
                  child: Column(
                    children: [
                      for (final sortOrder in SortOrder.values)
                        RadioListTile(
                          value: sortOrder,
                          title: Text(sortOrder.label),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
              const _SettingTitle('Server'),
              Text(apiBaseUrl),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingTitle extends StatelessWidget {
  const _SettingTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../screens/settings_screen.dart';

/// The top-level screens that the drawer can open.
enum DrawerDestination { warranties, settings }

/// Navigation drawer shared by the top-level screens, as in Assignment 3.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key, required this.current});

  final DrawerDestination current;

  /// The warranty list is the first route, so the back stack is always the
  /// list with at most one other top-level screen above it.
  void _open(BuildContext context, DrawerDestination destination) {
    final navigator = Navigator.of(context);
    navigator.pop(); // Close the drawer.
    if (destination == current) return;

    navigator.popUntil((route) => route.isFirst);
    if (destination == DrawerDestination.settings) {
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: colorScheme.primary),
            // Shrinks the content when the phone uses a very large text size.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.bottomLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 40,
                    color: colorScheme.onPrimary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Still Covered',
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onPrimary,
                    ),
                  ),
                  Text(
                    'Every warranty in one place',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: const Text('My warranties'),
            selected: current == DrawerDestination.warranties,
            onTap: () => _open(context, DrawerDestination.warranties),
          ),
          ListTile(
            leading: const Icon(Icons.tune),
            title: const Text('Settings'),
            selected: current == DrawerDestination.settings,
            onTap: () => _open(context, DrawerDestination.settings),
          ),
        ],
      ),
    );
  }
}

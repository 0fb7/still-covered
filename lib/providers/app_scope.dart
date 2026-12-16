import 'package:flutter/widgets.dart';

import 'app_settings.dart';
import 'warranty_store.dart';

/// Gives every screen the same [WarrantyStore] and [AppSettings].
///
/// It sits above MaterialApp, so pushed routes can reach it too. This is the
/// same InheritedWidget and ChangeNotifier pattern used in Assignment 3.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.warrantyStore,
    required this.appSettings,
    required super.child,
  });

  final WarrantyStore warrantyStore;
  final AppSettings appSettings;

  static AppScope of(BuildContext context) {
    final appScope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(appScope != null, 'No AppScope above this widget');
    return appScope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      warrantyStore != oldWidget.warrantyStore ||
      appSettings != oldWidget.appSettings;
}

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/sort_order.dart';

/// Settings kept on the device with shared_preferences.
///
/// If storage fails, the app keeps working with the defaults or with the
/// value chosen for this session.
class AppSettings extends ChangeNotifier {
  static const String _themeModeKey = 'theme_mode';
  static const String _sortOrderKey = 'sort_order';

  ThemeMode _themeMode = ThemeMode.system;
  SortOrder _sortOrder = SortOrder.endingFirst;

  ThemeMode get themeMode => _themeMode;
  SortOrder get sortOrder => _sortOrder;

  /// Reads the saved settings. Called once, before the first screen is shown.
  Future<void> load() async {
    try {
      final savedPreferences = await SharedPreferences.getInstance();
      final savedThemeMode = savedPreferences.getString(_themeModeKey);
      final savedSortOrder = savedPreferences.getString(_sortOrderKey);
      _themeMode =
          ThemeMode.values.asNameMap()[savedThemeMode] ?? ThemeMode.system;
      _sortOrder =
          SortOrder.values.asNameMap()[savedSortOrder] ?? SortOrder.endingFirst;
      notifyListeners();
    } catch (error) {
      debugPrint('Could not read the settings: $error');
    }
  }

  /// Returns false when the choice could not be saved for the next start.
  Future<bool> changeThemeMode(ThemeMode newThemeMode) {
    _themeMode = newThemeMode;
    notifyListeners();
    return _save(_themeModeKey, newThemeMode.name);
  }

  /// Returns false when the choice could not be saved for the next start.
  Future<bool> changeSortOrder(SortOrder newSortOrder) {
    _sortOrder = newSortOrder;
    notifyListeners();
    return _save(_sortOrderKey, newSortOrder.name);
  }

  Future<bool> _save(String key, String value) async {
    try {
      final savedPreferences = await SharedPreferences.getInstance();
      return await savedPreferences.setString(key, value);
    } catch (error) {
      debugPrint('Could not save $key: $error');
      return false;
    }
  }
}

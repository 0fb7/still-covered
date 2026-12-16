import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:still_covered/models/sort_order.dart';
import 'package:still_covered/providers/app_settings.dart';
import 'package:still_covered/providers/warranty_store.dart';
import 'package:still_covered/repositories/warranty_repository.dart';

import 'fake_warranty_api.dart';

/// Storage that always fails, to test the try/catch blocks.
class _BrokenPreferencesStore extends InMemorySharedPreferencesStore {
  _BrokenPreferencesStore() : super.empty();

  @override
  Future<bool> setValue(String valueType, String key, Object value) {
    throw Exception('Disk is full');
  }
}

void main() {
  group('WarrantyStore', () {
    late FakeWarrantyApi api;
    late WarrantyStore store;
    late int notificationCount;

    setUp(() async {
      api = FakeWarrantyApi([createWarranty(id: 1), createWarranty(id: 2)]);
      store = WarrantyStore(api.repository);
      await store.loadRequest;
      notificationCount = 0;
      store.addListener(() => notificationCount++);
    });

    tearDown(() => store.dispose());

    test('create, update and delete change the list and notify', () async {
      await store.create(createWarranty(productName: 'Kettle'));
      expect(store.warranties.last.productName, 'Kettle');
      expect(store.warranties.last.id, isNotNull);

      await store.update(createWarranty(id: 1, productName: 'New drill'));
      expect(store.findById(1)!.productName, 'New drill');

      await store.delete(2);
      expect(store.findById(2), isNull);
      expect(store.warranties, hasLength(2));
      expect(notificationCount, 3);
    });

    test('a failed change leaves the list as it was', () async {
      api.isOffline = true;
      await expectLater(store.delete(1), throwsA(isA<RepositoryException>()));
      await expectLater(
        store.update(createWarranty(id: 1, productName: 'Changed')),
        throwsA(isA<RepositoryException>()),
      );
      expect(store.warranties, hasLength(2));
      expect(store.findById(1)!.productName, 'Cordless drill');
      expect(notificationCount, 0);
    });

    test('a warranty already gone from the server leaves the list', () async {
      api.savedWarranties.removeWhere((warranty) => warranty['id'] == 1);
      await store.delete(1);
      expect(store.findById(1), isNull);
    });

    test('load works again after a failure', () async {
      api.isOffline = true;
      store.load();
      await expectLater(store.loadRequest, throwsA(isA<RepositoryException>()));
      api.isOffline = false;
      store.load();
      await store.loadRequest;
      expect(store.warranties, hasLength(2));
    });

    test('the list cannot be changed from outside', () {
      expect(() => store.warranties.clear(), throwsUnsupportedError);
    });
  });

  group('AppSettings', () {
    test('choices are still there for a new instance', () async {
      SharedPreferences.setMockInitialValues({});
      final firstRun = AppSettings();
      await firstRun.load();
      expect(firstRun.themeMode, ThemeMode.system);
      expect(firstRun.sortOrder, SortOrder.endingFirst);

      expect(await firstRun.changeThemeMode(ThemeMode.dark), isTrue);
      expect(await firstRun.changeSortOrder(SortOrder.productName), isTrue);

      // Drops the cached values, as closing the app does.
      SharedPreferences.resetStatic();
      final secondRun = AppSettings();
      await secondRun.load();
      expect(secondRun.themeMode, ThemeMode.dark);
      expect(secondRun.sortOrder, SortOrder.productName);
    });

    test('an unknown saved value falls back to the default', () async {
      SharedPreferences.setMockInitialValues({'sort_order': 'by_colour'});
      final appSettings = AppSettings();
      await appSettings.load();
      expect(appSettings.sortOrder, SortOrder.endingFirst);
    });

    test(
      'a storage failure is reported and the choice still applies',
      () async {
        SharedPreferences.resetStatic();
        SharedPreferencesStorePlatform.instance = _BrokenPreferencesStore();
        final appSettings = AppSettings();
        expect(await appSettings.changeThemeMode(ThemeMode.dark), isFalse);
        expect(appSettings.themeMode, ThemeMode.dark);
      },
    );
  });
}

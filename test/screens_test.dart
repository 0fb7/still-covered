import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:still_covered/main.dart';
import 'package:still_covered/providers/app_settings.dart';
import 'package:still_covered/widgets/warranty_card.dart';

import 'fake_warranty_api.dart';

void main() {
  late FakeWarrantyApi api;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    api = FakeWarrantyApi([
      createWarranty(id: 1, productName: 'Cordless drill', daysLeft: 400),
      createWarranty(id: 2, productName: 'Headphones', daysLeft: 12),
      createWarranty(id: 3, productName: 'Laptop', daysLeft: -90),
    ]);
  });

  Future<void> startApp(
    WidgetTester tester, {
    Size screenSize = const Size(400, 860),
    bool waitUntilSettled = true,
  }) async {
    tester.view.physicalSize = screenSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final appSettings = AppSettings();
    await appSettings.load();
    await tester.pumpWidget(
      StillCoveredApp(
        // A new key starts a new app, as a restart does.
        key: UniqueKey(),
        warrantyRepository: api.repository,
        appSettings: appSettings,
      ),
    );
    if (waitUntilSettled) await tester.pumpAndSettle();
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.pumpAndSettle();
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Scrolls the list until a row that is not built yet comes into view.
  Future<void> dragTo(WidgetTester tester, Finder finder) {
    return tester.dragUntilVisible(
      finder,
      find.byType(ListView).last,
      const Offset(0, -100),
    );
  }

  Finder fieldWithLabel(String label) => find.widgetWithText(TextField, label);

  group('List screen states', () {
    testWidgets('loading, then the warranties', (tester) async {
      api.pendingAnswer = Completer<void>();
      await startApp(tester, waitUntilSettled: false);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      api.pendingAnswer!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(WarrantyCard), findsNWidgets(3));
      expect(find.text('2 of 3 still covered'), findsOneWidget);
    });

    testWidgets('error message, then Retry loads the list', (tester) async {
      api.isOffline = true;
      await startApp(tester);
      expect(find.text('Warranties could not be loaded'), findsOneWidget);
      expect(find.textContaining('Could not reach the server'), findsOneWidget);

      api.isOffline = false;
      await tapAndSettle(tester, find.text('Retry'));
      expect(find.byType(WarrantyCard), findsNWidgets(3));
    });

    testWidgets('empty message when there are no warranties', (tester) async {
      api.savedWarranties.clear();
      await startApp(tester);
      expect(find.text('No warranties yet'), findsOneWidget);

      await tapAndSettle(tester, find.text('Add warranty'));
      expect(fieldWithLabel('Product name'), findsOneWidget);
    });

    testWidgets('tabs show only the matching warranties', (tester) async {
      await startApp(tester);
      await tapAndSettle(tester, find.text('Ending soon (1)'));
      expect(find.byType(WarrantyCard), findsOneWidget);
      expect(find.text('Headphones'), findsOneWidget);

      await tapAndSettle(tester, find.text('Expired (1)'));
      expect(find.text('Laptop'), findsOneWidget);
    });
  });

  group('Create, update and delete', () {
    testWidgets('an empty form shows messages and sends nothing', (
      tester,
    ) async {
      await startApp(tester);
      await tapAndSettle(tester, find.text('Add warranty'));
      expect(find.text('Enter the product name.'), findsNothing);

      await tapAndSettle(
        tester,
        find.widgetWithText(FilledButton, 'Add warranty'),
      );
      expect(find.text('Enter the product name.'), findsOneWidget);
      expect(find.text('Enter the brand.'), findsOneWidget);
      expect(find.text('Choose the purchase date.'), findsOneWidget);
      expect(find.text('Enter the warranty length.'), findsOneWidget);
      expect(find.text('Enter the price.'), findsOneWidget);
      expect(api.requests, isNot(contains('POST /warranties')));
    });

    testWidgets('a valid form adds the warranty to the list once', (
      tester,
    ) async {
      await startApp(tester);
      await tapAndSettle(tester, find.text('Add warranty'));
      await tester.enterText(fieldWithLabel('Product name'), 'Air fryer');
      await tester.enterText(fieldWithLabel('Brand'), 'Philips');
      await tapAndSettle(tester, find.text('Purchase date'));
      await tapAndSettle(tester, find.text('OK'));
      await tapAndSettle(tester, find.text('24 months'));
      expect(find.textContaining('Last day of cover'), findsOneWidget);
      await tester.enterText(fieldWithLabel('Store'), 'eXtra');
      await tester.enterText(fieldWithLabel('Price'), '349.50');

      // Two quick presses must create only one warranty.
      api.pendingAnswer = Completer<void>();
      final saveButton = find.widgetWithText(FilledButton, 'Add warranty');
      await tester.ensureVisible(saveButton);
      await tester.pumpAndSettle();
      final saveButtonPosition = tester.getCenter(saveButton);
      await tester.tapAt(saveButtonPosition);
      await tester.pump();
      expect(find.text('Saving'), findsOneWidget);
      await tester.tapAt(saveButtonPosition);
      api.pendingAnswer!.complete();
      await tester.pumpAndSettle();

      expect(
        api.requests.where((request) => request == 'POST /warranties'),
        hasLength(1),
      );
      expect(find.text('Air fryer added'), findsOneWidget);
      expect(find.text('3 of 4 still covered'), findsOneWidget);
      expect(api.savedWarranties.last['purchasePrice'], 349.5);
    });

    testWidgets('an edit appears on the detail and the list', (tester) async {
      await startApp(tester);
      await tapAndSettle(tester, find.text('Cordless drill'));
      expect(api.requests, contains('GET /warranties/1'));
      expect(find.text('Warranty details'), findsOneWidget);
      expect(find.text('GSR-120'), findsOneWidget);

      await tapAndSettle(tester, find.text('Edit'));
      final productNameField = fieldWithLabel('Product name');
      expect(
        tester.widget<TextField>(productNameField).controller!.text,
        'Cordless drill',
      );
      await tester.enterText(productNameField, 'Impact drill');
      await tapAndSettle(tester, find.text('Save changes'));

      expect(find.text('Warranty details'), findsOneWidget);
      expect(find.text('Impact drill'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Impact drill'), findsOneWidget);
      expect(find.text('Cordless drill'), findsNothing);
    });

    testWidgets('a failed save keeps the form and what was typed', (
      tester,
    ) async {
      await startApp(tester);
      await tapAndSettle(tester, find.text('Cordless drill'));
      await tapAndSettle(tester, find.text('Edit'));
      await tester.enterText(fieldWithLabel('Product name'), 'Impact drill');
      api.isOffline = true;
      await tapAndSettle(tester, find.text('Save changes'));
      expect(find.textContaining('Not saved.'), findsOneWidget);
      expect(find.text('Impact drill'), findsOneWidget);
      expect(find.text('Save changes'), findsOneWidget);
    });

    testWidgets('Cancel keeps the warranty and Delete removes it', (
      tester,
    ) async {
      await startApp(tester);
      await tapAndSettle(tester, find.text('Cordless drill'));
      await tapAndSettle(tester, find.text('Delete'));
      expect(find.text('Delete this warranty?'), findsOneWidget);
      await tapAndSettle(tester, find.text('Cancel'));
      expect(find.text('Warranty details'), findsOneWidget);
      expect(api.savedWarranties, hasLength(3));

      await tapAndSettle(tester, find.text('Delete'));
      await tapAndSettle(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Delete'),
        ),
      );
      expect(find.text('Cordless drill deleted'), findsOneWidget);
      expect(find.byType(WarrantyCard), findsNWidgets(2));
      expect(api.savedWarranties, hasLength(2));
    });
  });

  testWidgets('settings open from the drawer and survive a restart', (
    tester,
  ) async {
    await startApp(tester);
    await tapAndSettle(tester, find.byTooltip('Open navigation menu'));
    await tapAndSettle(tester, find.text('Settings'));
    await tapAndSettle(tester, find.text('Dark'));
    await tapAndSettle(tester, find.text('Product name'));

    await startApp(tester);
    final listContext = tester.element(find.byType(WarrantyCard).first);
    expect(Theme.of(listContext).brightness, Brightness.dark);
    final shownNames = [
      for (final card in tester.widgetList<WarrantyCard>(
        find.byType(WarrantyCard),
      ))
        card.warranty.productName,
    ];
    expect(shownNames, ['Cordless drill', 'Headphones', 'Laptop']);
  });

  // A layout overflow throws, so reaching the end means there was none.
  for (final screenSize in const [Size(320, 568), Size(412, 915)]) {
    testWidgets('no overflow at $screenSize with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      api.savedWarranties.first['productName'] =
          'Front-load washing machine with a very long product name';
      await startApp(tester, screenSize: screenSize);
      await dragTo(tester, find.textContaining('very long product'));
      await tapAndSettle(tester, find.textContaining('very long product'));
      await dragTo(tester, find.text('Edit'));
      await tapAndSettle(tester, find.text('Edit'));
      await tapAndSettle(tester, find.text('Save changes'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.byTooltip('Open navigation menu'));
      await tapAndSettle(tester, find.text('Settings'));
      expect(find.text('Theme'), findsOneWidget);
    });
  }
}

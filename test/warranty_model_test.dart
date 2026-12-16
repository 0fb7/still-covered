import 'package:flutter_test/flutter_test.dart';
import 'package:still_covered/models/sort_order.dart';
import 'package:still_covered/models/warranty.dart';
import 'package:still_covered/models/warranty_validator.dart';
import 'package:still_covered/widgets/display_format.dart';

import 'fake_warranty_api.dart';

void main() {
  group('JSON', () {
    test('toJson and fromJson keep every field', () {
      final original = createWarranty(id: 7);
      final restored = Warranty.fromJson(original.toJson());
      expect(restored.toJson(), original.toJson());
      expect(restored.id, 7);
      expect(restored.category, ProductCategory.tools);
      expect(restored.purchaseDate, original.purchaseDate);
    });

    test('a new warranty is sent without an id', () {
      expect(createWarranty().toJson().containsKey('id'), isFalse);
    });

    test(
      'optional fields, whole prices and unknown categories are accepted',
      () {
        final json = createWarranty(id: 1).toJson()
          ..remove('serialNumber')
          ..remove('receiptNote')
          ..['purchasePrice'] = 100
          ..['category'] = 'spaceship';
        final warranty = Warranty.fromJson(json);
        expect(warranty.serialNumber, isEmpty);
        expect(warranty.receiptNote, isEmpty);
        expect(warranty.purchasePrice, 100.0);
        expect(warranty.category, ProductCategory.other);
      },
    );
  });

  group('Coverage', () {
    test('expiry uses the last day when the target month is shorter', () {
      expect(
        Warranty.calculateExpiryDate(DateTime(2026, 1, 31), 1),
        DateTime(2026, 2, 28),
      );
      expect(
        Warranty.calculateExpiryDate(DateTime(2024, 2, 29), 12),
        DateTime(2025, 2, 28),
      );
      expect(
        Warranty.calculateExpiryDate(DateTime(2026, 11, 15), 14),
        DateTime(2028, 1, 15),
      );
    });

    test('status changes at 30 days left and after the last day', () {
      final today = DateTime.now();
      CoverageStatus statusWith(int daysLeft) =>
          createWarranty(daysLeft: daysLeft).statusOn(today);

      expect(statusWith(31), CoverageStatus.active);
      expect(statusWith(30), CoverageStatus.endingSoon);
      expect(statusWith(0), CoverageStatus.endingSoon);
      expect(statusWith(-1), CoverageStatus.expired);
    });

    test('the share of cover left stays between 0 and 1', () {
      final today = DateTime.now();
      expect(createWarranty(daysLeft: -50).coverageLeft(today), 0);
      expect(
        createWarranty(daysLeft: 365).coverageLeft(today),
        closeTo(.5, .01),
      );
    });
  });

  test('sorting puts the soonest to end first and expired ones last', () {
    final warranties = [
      createWarranty(id: 1, productName: 'b long', daysLeft: 300),
      createWarranty(id: 2, productName: 'C expired', daysLeft: -10),
      createWarranty(id: 3, productName: 'a short', daysLeft: 5),
    ];
    List<int?> idsSortedBy(SortOrder sortOrder) => [
      for (final warranty in sortOrder.apply(warranties, DateTime.now()))
        warranty.id,
    ];
    expect(idsSortedBy(SortOrder.endingFirst), [3, 1, 2]);
    expect(idsSortedBy(SortOrder.newestPurchase), [1, 3, 2]);
    expect(idsSortedBy(SortOrder.productName), [3, 1, 2]);
  });

  group('Validation', () {
    test('rejects empty and incorrect values', () {
      expect(WarrantyValidator.productName('  '), isNotNull);
      expect(WarrantyValidator.productName('TV'), isNotNull);
      expect(WarrantyValidator.brandName(''), isNotNull);
      expect(WarrantyValidator.storeName(null), isNotNull);
      expect(WarrantyValidator.purchaseDate(null), isNotNull);
      for (final monthCount in ['', '0', '241', 'abc']) {
        expect(WarrantyValidator.warrantyMonths(monthCount), isNotNull);
      }
      for (final price in ['', '0', '1.2.3', '9999999']) {
        expect(WarrantyValidator.purchasePrice(price), isNotNull);
      }
    });

    test('accepts correct values', () {
      expect(WarrantyValidator.productName('Cordless drill'), isNull);
      expect(WarrantyValidator.brandName('LG'), isNull);
      expect(WarrantyValidator.purchaseDate(DateTime(2026)), isNull);
      expect(WarrantyValidator.warrantyMonths('240'), isNull);
      expect(WarrantyValidator.purchasePrice('49.50'), isNull);
    });
  });

  test('prices and time left are easy to read', () {
    expect(formatPrice(2199), 'SAR 2,199');
    expect(formatPrice(1234567.5), 'SAR 1,234,567.50');
    expect(formatPrice(385), 'SAR 385');

    final today = DateTime(2026, 12, 16);
    expect(describePeriod(today, DateTime(2026, 12, 17)), (
      amount: 1,
      unit: 'day',
    ));
    expect(describePeriod(today, DateTime(2028, 4, 16)), (
      amount: 16,
      unit: 'months',
    ));
    expect(describePeriod(today, DateTime(2028, 4, 15)), (
      amount: 15,
      unit: 'months',
    ));
    expect(describePeriod(today, DateTime(2036, 4, 16)), (
      amount: 9,
      unit: 'years',
    ));
  });
}

import 'warranty.dart';

/// The ways the warranty list can be ordered.
enum SortOrder {
  endingFirst('Ending first'),
  newestPurchase('Newest purchase'),
  productName('Product name');

  const SortOrder(this.label);

  final String label;

  /// Returns a sorted copy and leaves the original list unchanged.
  List<Warranty> apply(List<Warranty> warranties, DateTime today) {
    return [...warranties]..sort(
      (first, second) => switch (this) {
        SortOrder.endingFirst => _compareByExpiry(first, second, today),
        SortOrder.newestPurchase => second.purchaseDate.compareTo(
          first.purchaseDate,
        ),
        SortOrder.productName => first.productName.toLowerCase().compareTo(
          second.productName.toLowerCase(),
        ),
      },
    );
  }

  /// Products that still have cover come first, the soonest to end on top.
  /// Expired ones follow, the most recent first.
  static int _compareByExpiry(Warranty first, Warranty second, DateTime today) {
    final firstIsExpired = first.daysLeft(today) < 0;
    final secondIsExpired = second.daysLeft(today) < 0;
    if (firstIsExpired != secondIsExpired) return firstIsExpired ? 1 : -1;
    return firstIsExpired
        ? second.expiryDate.compareTo(first.expiryDate)
        : first.expiryDate.compareTo(second.expiryDate);
  }
}

/// The kind of product a warranty belongs to.
enum ProductCategory {
  electronics('Electronics'),
  appliances('Appliances'),
  furniture('Furniture'),
  tools('Tools'),
  vehicle('Vehicle parts'),
  other('Other');

  const ProductCategory(this.label);

  final String label;

  /// Unknown names from the server become [other] instead of failing.
  static ProductCategory fromName(String? categoryName) {
    return values.firstWhere(
      (category) => category.name == categoryName,
      orElse: () => other,
    );
  }
}

/// Where a warranty stands on a given day.
enum CoverageStatus {
  active('Covered'),
  endingSoon('Ending soon'),
  expired('Expired');

  const CoverageStatus(this.label);

  final String label;
}

/// One product and the warranty that came with it.
///
/// The expiry date and status are calculated from the purchase date and the
/// warranty length, so they can never disagree with the saved data.
class Warranty {
  const Warranty({
    this.id,
    required this.productName,
    required this.brandName,
    required this.category,
    required this.storeName,
    required this.purchaseDate,
    required this.warrantyMonths,
    required this.purchasePrice,
    this.serialNumber = '',
    this.receiptNote = '',
  });

  factory Warranty.fromJson(Map<String, dynamic> json) {
    return Warranty(
      id: json['id'] as int,
      productName: json['productName'] as String,
      brandName: json['brandName'] as String,
      category: ProductCategory.fromName(json['category'] as String?),
      storeName: json['storeName'] as String,
      purchaseDate: DateTime.parse(json['purchaseDate'] as String),
      warrantyMonths: json['warrantyMonths'] as int,
      purchasePrice: (json['purchasePrice'] as num).toDouble(),
      serialNumber: json['serialNumber'] as String? ?? '',
      receiptNote: json['receiptNote'] as String? ?? '',
    );
  }

  /// A warranty in its last [endingSoonDays] days is "ending soon".
  static const int endingSoonDays = 30;

  /// Null until the server saves the warranty and assigns an id.
  final int? id;
  final String productName;
  final String brandName;
  final ProductCategory category;
  final String storeName;
  final DateTime purchaseDate;
  final int warrantyMonths;
  final double purchasePrice;
  final String serialNumber;

  /// Where the receipt is kept, or any other reminder.
  final String receiptNote;

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'productName': productName,
      'brandName': brandName,
      'category': category.name,
      'storeName': storeName,
      // Only the date part, for example 2026-03-12.
      'purchaseDate': purchaseDate.toIso8601String().split('T').first,
      'warrantyMonths': warrantyMonths,
      'purchasePrice': purchasePrice,
      'serialNumber': serialNumber,
      'receiptNote': receiptNote,
    };
  }

  DateTime get expiryDate => calculateExpiryDate(purchaseDate, warrantyMonths);

  /// Whole days of cover left after [today]. Negative once expired.
  int daysLeft(DateTime today) => _daysBetween(today, expiryDate);

  CoverageStatus statusOn(DateTime today) {
    final remainingDays = daysLeft(today);
    if (remainingDays < 0) return CoverageStatus.expired;
    if (remainingDays <= endingSoonDays) return CoverageStatus.endingSoon;
    return CoverageStatus.active;
  }

  /// Share of the warranty period still left, from 0.0 to 1.0.
  double coverageLeft(DateTime today) {
    final totalDays = _daysBetween(purchaseDate, expiryDate);
    if (totalDays <= 0) return 0;
    return (daysLeft(today) / totalDays).clamp(0.0, 1.0);
  }

  /// Adds months to a date. When the target month is shorter, its last day is
  /// used: 31 January plus one month is 28 or 29 February.
  static DateTime calculateExpiryDate(DateTime startDate, int monthCount) {
    final lastDayOfTargetMonth = DateTime(
      startDate.year,
      startDate.month + monthCount + 1,
      0,
    );
    final day = startDate.day > lastDayOfTargetMonth.day
        ? lastDayOfTargetMonth.day
        : startDate.day;
    return DateTime(lastDayOfTargetMonth.year, lastDayOfTargetMonth.month, day);
  }

  /// UTC dates keep daylight saving changes from producing a partial day.
  static int _daysBetween(DateTime startDate, DateTime endDate) {
    final start = DateTime.utc(startDate.year, startDate.month, startDate.day);
    final end = DateTime.utc(endDate.year, endDate.month, endDate.day);
    return end.difference(start).inDays;
  }
}

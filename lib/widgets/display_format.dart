import 'package:flutter/material.dart';

import '../models/warranty.dart';

/// For example: Mar 12, 2026.
String formatDate(BuildContext context, DateTime date) {
  return MaterialLocalizations.of(context).formatShortDate(date);
}

/// For example: SAR 2,199 or SAR 49.50.
String formatPrice(double price) {
  final hasDecimals = price != price.roundToDouble();
  final priceParts = price.toStringAsFixed(hasDecimals ? 2 : 0).split('.');
  final wholePart = priceParts.first.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => ',',
  );
  return ['SAR $wholePart', ...priceParts.skip(1)].join('.');
}

/// The time between two dates as an amount and a unit: 18 days, 14 months or
/// 9 years. Only complete months and years are counted.
({int amount, String unit}) describePeriod(DateTime start, DateTime end) {
  final dayCount = DateTime.utc(
    end.year,
    end.month,
    end.day,
  ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
  final isLastMonthComplete = end.day >= start.day;
  final monthCount =
      (end.year - start.year) * 12 +
      (end.month - start.month) -
      (isLastMonthComplete ? 0 : 1);

  final (amount, unit) = switch (monthCount) {
    < 2 => (dayCount, 'day'),
    < 24 => (monthCount, 'month'),
    _ => (monthCount ~/ 12, 'year'),
  };
  return (amount: amount, unit: amount == 1 ? unit : '${unit}s');
}

/// The sentence that answers the question in the app name.
String describeCoverage(Warranty warranty, DateTime today) {
  final daysLeft = warranty.daysLeft(today);
  if (daysLeft == 0) return 'Cover ends today';
  if (daysLeft < 0) {
    final period = describePeriod(warranty.expiryDate, today);
    return 'Cover ended ${period.amount} ${period.unit} ago';
  }
  final period = describePeriod(today, warranty.expiryDate);
  return '${period.amount} ${period.unit} of cover left';
}

IconData categoryIcon(ProductCategory category) {
  return switch (category) {
    ProductCategory.electronics => Icons.devices_outlined,
    ProductCategory.appliances => Icons.local_laundry_service_outlined,
    ProductCategory.furniture => Icons.chair_outlined,
    ProductCategory.tools => Icons.handyman_outlined,
    ProductCategory.vehicle => Icons.directions_car_outlined,
    ProductCategory.other => Icons.inventory_2_outlined,
  };
}

IconData coverageIcon(CoverageStatus status) {
  return switch (status) {
    CoverageStatus.active => Icons.verified_user_outlined,
    CoverageStatus.endingSoon => Icons.hourglass_bottom,
    CoverageStatus.expired => Icons.gpp_bad_outlined,
  };
}

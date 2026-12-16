import 'package:flutter/material.dart';

import '../models/warranty.dart';
import '../theme/app_theme.dart';
import 'coverage_dial.dart';
import 'display_format.dart';

/// One warranty in the list.
class WarrantyCard extends StatelessWidget {
  const WarrantyCard({
    super.key,
    required this.warranty,
    required this.today,
    required this.onTap,
  });

  final Warranty warranty;
  final DateTime today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final status = warranty.statusOn(today);
    final expiryDate = formatDate(context, warranty.expiryDate);

    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CoverageDial(warranty: warranty, today: today),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      warranty.productName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${warranty.brandName}, ${warranty.storeName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      status == CoverageStatus.expired
                          ? 'Expired $expiryDate'
                          : 'Covered until $expiryDate',
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: AppTheme.coverageColor(status, colorScheme),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                categoryIcon(warranty.category),
                color: colorScheme.onSurfaceVariant,
                semanticLabel: warranty.category.label,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

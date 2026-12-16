import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/user_model.dart';

/// Bottom sheet allowing users to sort/filter by age category.
class SortBottomSheet extends StatelessWidget {
  const SortBottomSheet({
    super.key,
    required this.currentFilter,
  });

  final AgeCategoryFilter currentFilter;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sort',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            RadioGroup<AgeCategoryFilter>(
              groupValue: currentFilter,
              onChanged: (value) {
                if (value != null) {
                  Navigator.of(context).pop(value);
                }
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: AgeCategoryFilter.values.map((filter) {
                  return RadioListTile<AgeCategoryFilter>(
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppTheme.primaryBlue,
                    value: filter,
                    title: Text(
                      filter.label,
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

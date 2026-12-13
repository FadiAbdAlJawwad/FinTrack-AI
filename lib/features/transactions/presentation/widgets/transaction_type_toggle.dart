import 'package:flutter/material.dart';

import '../../../../core/constant/color_manager.dart';
import '../../../../core/extension/app_sizes.dart';
import '../../../../core/extension/text_style_extension.dart';
import '../../../../domain/transactions/income_expense_validation.dart';

class TransactionTypeToggle extends StatelessWidget {
  final IncomeExpenseType? selectedType;
  final ValueChanged<IncomeExpenseType> onChanged;

  const TransactionTypeToggle({
    super.key,
    required this.selectedType,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _ToggleItem(
            label: context.loc.expense,
            isSelected: selectedType == IncomeExpenseType.expense,
            onTap: () => onChanged(IncomeExpenseType.expense),
          ),
          _ToggleItem(
            label: context.loc.income,
            isSelected: selectedType == IncomeExpenseType.income,
            onTap: () => onChanged(IncomeExpenseType.income),
          ),
        ],
      ),
    );
  }
}

class _ToggleItem extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ToggleItem({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: isSelected
                ? Theme.of(context).colorScheme.surfaceTint
                      .withValues(alpha: 0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: context.labelMedium.copyWith(
              color: isSelected
                  ? Theme.of(context).colorScheme.onSurface
                  : ColorManager.secondaryColor,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}

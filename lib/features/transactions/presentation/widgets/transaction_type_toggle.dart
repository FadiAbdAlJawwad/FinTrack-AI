import 'package:flutter/material.dart';

import '../../../../core/constant/color_manager.dart';
import '../../../../core/extension/app_sizes.dart';
import '../../../../core/extension/text_style_extension.dart';
import '../state/sheet_type.dart';

/// P-4, P-12, I-20: transfer offered only on manual entry.
class TransactionTypeToggle extends StatelessWidget {
  final SheetType? selectedType;
  final ValueChanged<SheetType> onChanged;
  final bool showTransfer;

  const TransactionTypeToggle({
    super.key,
    required this.selectedType,
    required this.onChanged,
    required this.showTransfer,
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
            key: const ValueKey('tx-type-expense'),
            label: context.loc.expense,
            isSelected: selectedType == SheetType.expense,
            onTap: () => onChanged(SheetType.expense),
          ),
          _ToggleItem(
            key: const ValueKey('tx-type-income'),
            label: context.loc.income,
            isSelected: selectedType == SheetType.income,
            onTap: () => onChanged(SheetType.income),
          ),
          if (showTransfer)
            _ToggleItem(
              key: const ValueKey('tx-type-transfer'),
              label: context.loc.transferType,
              isSelected: selectedType == SheetType.transfer,
              onTap: () => onChanged(SheetType.transfer),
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
    super.key,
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

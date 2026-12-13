import 'package:flutter/material.dart';

import '../../../../core/constant/color_manager.dart';
import '../../../../core/extension/app_sizes.dart';
import '../../../../core/extension/text_style_extension.dart';
import '../../../../domain/transactions/income_expense_validation.dart';

class AmountInputArea extends StatelessWidget {
  final TextEditingController controller;
  final IncomeExpenseType? type;
  final String? currencyCode;
  final String? errorText;

  const AmountInputArea({
    super.key,
    required this.controller,
    this.type,
    this.currencyCode,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    final prefixText = switch (type) {
      IncomeExpenseType.expense => '- ${currencyCode ?? ''}',
      IncomeExpenseType.income => '+ ${currencyCode ?? ''}',
      null => currencyCode ?? '',
    };

    final prefixColor = switch (type) {
      IncomeExpenseType.expense => ColorManager.errorColor,
      IncomeExpenseType.income => ColorManager.successColor,
      null => ColorManager.secondaryColor,
    };

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (prefixText.isNotEmpty) ...[
          Text(
            prefixText.trimRight(),
            style: context.headlineLarge.copyWith(
              color: prefixColor,
              fontWeight: FontWeight.bold,
              fontSize: 32,
            ),
          ),
          context.addHorizontalSpace(8),
        ],
        IntrinsicWidth(
          child: TextField(
            key: const ValueKey('tx-amount'),
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: context.displayLarge.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 48,
            ),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              fillColor: Colors.transparent,
              hintText: '0.00',
              hintStyle: const TextStyle(
                color: ColorManager.secondaryColor,
                fontSize: 48,
                fontWeight: FontWeight.bold,
                backgroundColor: Colors.transparent,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              errorText: errorText,
            ),
          ),
        ),
      ],
    );
  }
}

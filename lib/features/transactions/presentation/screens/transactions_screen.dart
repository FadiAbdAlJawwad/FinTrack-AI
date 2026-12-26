import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/constant/color_manager.dart';
import '../../../../core/extension/app_sizes.dart';
import '../../../../core/extension/text_style_extension.dart';
import '../../../../core/l10n/category_display_name.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../domain/categories/category.dart';
import '../../../../domain/transactions/income_expense_validation.dart';
import '../../../../domain/transactions/transaction.dart';
import '../../../currency/domain/models/app_currency.dart';
import '../../../currency/presentation/utils/money_format.dart';
import '../../../dashboard/presentation/state/dashboard_controller.dart';
import '../state/period_totals_provider.dart';
import '../state/sheet_options_providers.dart';
import '../state/transaction_filters_provider.dart';
import '../state/transaction_list_state.dart';
import '../utils/error_message.dart';
import '../utils/localized_date_format.dart';
import '../utils/transaction_texts.dart';
import '../widgets/date_range_bottom_sheet.dart';

class TransactionsScreen extends HookConsumerWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = context.loc;
    final dashboardState = ref.watch(dashboardControllerProvider);
    final selectedFilter = ref.watch(transactionKindFilterProvider);
    final selectedDateRange = ref.watch(transactionDateRangeFilterProvider);
    final effectivePeriod = ref.watch(transactionEffectivePeriodProvider);
    final periodTotals = ref.watch(periodTotalsProvider).valueOrNull;
    final groupsAsync = ref.watch(transactionGroupsProvider);

    final expenseCategories =
        ref.watch(activeCategoriesProvider(CategoryType.expense)).valueOrNull ??
        const [];
    final incomeCategories =
        ref.watch(activeCategoriesProvider(CategoryType.income)).valueOrNull ??
        const [];
    final categoryMap = <String, String>{
      for (final c in expenseCategories) c.id: categoryDisplayName(loc, c),
      for (final c in incomeCategories) c.id: categoryDisplayName(loc, c),
    };
    final wallets = ref.watch(activeWalletsProvider).valueOrNull ?? const [];
    final walletNames = <String, String>{
      for (final w in wallets) w.id: w.name.value,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(loc.transactions),
        centerTitle: true,
        actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.search))],
      ),
      body: dashboardState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) =>
            Center(child: Text(errorMessage(context, error))),
        data: (state) {
          return SafeArea(
            child: Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterCard(
                        label: loc.all,
                        isSelected: selectedFilter == null,
                        onTap: () =>
                            ref
                                    .read(
                                      transactionKindFilterProvider.notifier,
                                    )
                                    .state =
                                null,
                      ),
                      _FilterCard(
                        label: loc.income,
                        isSelected: selectedFilter == IncomeExpenseType.income,
                        onTap: () =>
                            ref
                                .read(transactionKindFilterProvider.notifier)
                                .state = IncomeExpenseType
                                .income,
                      ),
                      _FilterCard(
                        label: loc.expense,
                        isSelected: selectedFilter == IncomeExpenseType.expense,
                        onTap: () =>
                            ref
                                .read(transactionKindFilterProvider.notifier)
                                .state = IncomeExpenseType
                                .expense,
                      ),
                      GestureDetector(
                        onTap: () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            useSafeArea: true,
                            backgroundColor: ColorManager.darkBackground,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(32),
                              ),
                            ),
                            builder: (context) => DateRangeBottomSheet(
                              initialStartDate: effectivePeriod.start,
                              initialEndDate: effectivePeriod.end,
                              onApply: (start, end) {
                                ref
                                    .read(
                                      transactionDateRangeFilterProvider
                                          .notifier,
                                    )
                                    .state = DateTimeRange(
                                  start: start,
                                  end: end,
                                );
                              },
                            ),
                          );
                        },
                        child: Card(
                          color: selectedDateRange != null
                              ? ColorManager.primaryBlue
                              : null,
                          child: Row(
                            children: [
                              Text(
                                selectedDateRange == null
                                    ? formatLocalizedDate(
                                        context,
                                        'MMMM',
                                        effectivePeriod.start,
                                      )
                                    : '${formatLocalizedDate(context, 'dd MMM', selectedDateRange.start)} - ${formatLocalizedDate(context, 'dd MMM', selectedDateRange.end)}',
                                style: context.labelSmall.copyWith(
                                  color: selectedDateRange != null
                                      ? ColorManager.white
                                      : null,
                                ),
                              ).padEnd(4),
                              Icon(
                                Icons.calendar_month,
                                size: 20,
                                color: selectedDateRange != null
                                    ? ColorManager.white
                                    : null,
                              ),
                            ],
                          ).padSymmetric(16).padVerticalSymmetric(8),
                        ),
                      ),
                    ],
                  ).padStart(20),
                ),
                context.addVerticalSpace(8),
                IntrinsicHeight(
                  child: Card(
                    child: Row(
                      children: [
                        Expanded(
                          child: _SummaryColumn(
                            label: loc.totalIncome.toUpperCase(),
                            amountMinor: periodTotals?.incomeMinor,
                            currency: state.currency,
                            color: ColorManager.successColor,
                          ),
                        ),
                        const VerticalDivider(thickness: 1, width: 1),
                        Expanded(
                          child: _SummaryColumn(
                            label: loc.totalExpense.toUpperCase(),
                            amountMinor: periodTotals?.expenseMinor,
                            currency: state.currency,
                            color: ColorManager.errorColor,
                          ),
                        ),
                      ],
                    ).padVerticalSymmetric(8),
                  ),
                ),
                context.addVerticalSpace(24),
                Expanded(
                  child: groupsAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) =>
                        Center(child: Text(errorMessage(context, e))),
                    data: (groups) {
                      if (groups.isEmpty) {
                        return Center(child: Text(loc.emptyTransactions));
                      }
                      return ListView(
                        children: groups.entries.map((entry) {
                          final group = entry.key;
                          final transactions = entry.value;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                transactionDayGroupText(loc, group),
                                style: context.labelSmall.copyWith(
                                  color: ColorManager.secondaryColor,
                                ),
                              ),
                              context.addVerticalSpace(8),
                              ListView.separated(
                                itemCount: transactions.length,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                separatorBuilder: (context, index) =>
                                    context.addVerticalSpace(8),
                                itemBuilder: (context, index) {
                                  final tx = transactions[index];
                                  return _TransactionRow(
                                    transaction: tx,
                                    title: transactionRowTitle(
                                      loc,
                                      tx,
                                      categoryNames: categoryMap,
                                      walletNames: walletNames,
                                    ),
                                  );
                                },
                              ),
                              context.addVerticalSpace(16),
                            ],
                          );
                        }).toList(),
                      );
                    },
                  ),
                ),
                context.addVerticalSpace(15),
              ],
            ).padSymmetric(20),
          );
        },
      ),
    );
  }
}

class _FilterCard extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterCard({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        color: isSelected ? ColorManager.primaryBlue : null,
        child: Text(
          label,
          style: context.labelSmall.copyWith(
            color: isSelected ? ColorManager.white : null,
          ),
        ).padSymmetric(16).padVerticalSymmetric(8),
      ),
    );
  }
}

class _SummaryColumn extends StatelessWidget {
  final String label;

  /// `null` when the total is unknown (rates unavailable).
  final int? amountMinor;
  final AppCurrency currency;
  final Color color;

  const _SummaryColumn({
    required this.label,
    required this.amountMinor,
    required this.currency,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: context.labelSmall.copyWith(
            color: ColorManager.secondaryColor,
          ),
        ),
        context.addVerticalSpace(4),
        Text(
          amountMinor == null ? '—' : formatMoney(amountMinor!, currency),
          style: context.headlineMedium.copyWith(
            fontSize: 20,
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    ).padSymmetric(16);
  }
}

class _TransactionRow extends StatelessWidget {
  final Transaction transaction;
  final String title;

  const _TransactionRow({required this.transaction, required this.title});

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return Card(
      child: ListTile(
        onTap: () {
          context.pushNamed(
            AppRoutes.transactionDetailsName,
            pathParameters: {'id': transaction.id},
          );
        },
        leading: Card(
          color: ColorManager.primaryBlue.withValues(alpha: 0.1),
          shape: const StadiumBorder(),
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Icon(switch (transaction) {
              Income() => Icons.arrow_downward,
              Expense() => Icons.arrow_upward,
              Transfer() => Icons.swap_horiz,
            }, color: ColorManager.primaryBlue),
          ),
        ),
        title: Text(title, style: context.labelMedium),
        subtitle: Text(
          transactionDateText(loc, transaction.date),
          style: context.labelSmall.copyWith(
            color: ColorManager.secondaryColor,
          ),
        ),
        trailing: Text(
          transactionAmountText(transaction),
          textDirection: TextDirection.ltr,
          style: context.labelMedium.copyWith(
            color: switch (transaction) {
              Income() => ColorManager.successColor,
              Expense() => ColorManager.errorColor,
              Transfer() => Theme.of(context).colorScheme.onSurface,
            },
          ),
        ),
      ),
    );
  }
}

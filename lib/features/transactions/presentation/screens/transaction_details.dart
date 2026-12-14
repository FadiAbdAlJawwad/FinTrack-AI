import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/constant/color_manager.dart';
import '../../../../core/extension/app_sizes.dart';
import '../../../../core/extension/text_style_extension.dart';
import '../../../../core/l10n/category_display_name.dart';
import '../../../../core/services/share_service.dart';
import '../../../../domain/categories/category.dart';
import '../../../../domain/transactions/transaction.dart';
import '../state/sheet_options_providers.dart';
import '../state/transactions_list_provider.dart';
import '../utils/error_message.dart';
import '../utils/transaction_texts.dart';

class TransactionDetails extends HookConsumerWidget {
  final String transactionId;
  const TransactionDetails({super.key, required this.transactionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSharing = useState<bool>(false);
    final receiptKey = useMemoized(() => GlobalKey());

    final loc = context.loc;
    final transactionsAsyncValue = ref.watch(transactionsListProvider);

    return transactionsAsyncValue.when(
      data: (transactions) {
        final transaction = transactions
            .where((tx) => tx.id == transactionId)
            .firstOrNull;

        if (transaction == null) {
          return Scaffold(body: Center(child: Text(loc.transactionDeleted)));
        }

        final isIncome = transaction is Income;

        final categoryType = isIncome
            ? CategoryType.income
            : CategoryType.expense;
        final categories =
            ref.watch(activeCategoriesProvider(categoryType)).valueOrNull ??
            const [];
        final categoryId = switch (transaction) {
          Income(:final categoryId) => categoryId,
          Expense(:final categoryId) => categoryId,
          Transfer() => throw UnimplementedError('B10-9'),
        };
        final category = categories
            .where((c) => c.id == categoryId)
            .firstOrNull;
        final categoryText = category != null
            ? categoryDisplayName(loc, category)
            : '';

        final walletId = switch (transaction) {
          Income(:final walletId) => walletId,
          Expense(:final walletId) => walletId,
          Transfer() => throw UnimplementedError('B10-9'),
        };
        final wallets =
            ref.watch(activeWalletsProvider).valueOrNull ?? const [];
        final wallet = wallets.where((w) => w.id == walletId).firstOrNull;
        final walletText = wallet != null
            ? wallet.name.value
            : loc.unknownWallet;

        Future<void> shareTransactionImage(String title) async {
          isSharing.value = true;
          try {
            await ShareService.shareWidgetAsImage(
              key: receiptKey,
              fileName: 'transaction_receipt.png',
              pixelRatio: MediaQuery.of(context).devicePixelRatio,
              text: '${loc.transactionDetails}: $title',
            );
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(loc.unknownError)));
            }
          } finally {
            if (context.mounted) isSharing.value = false;
          }
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(loc.transactionDetails),
            centerTitle: true,
            actions: [
              isSharing.value
                  ? const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    )
                  : IconButton(
                      onPressed: () => shareTransactionImage(categoryText),
                      icon: const Icon(Icons.share),
                    ),
            ],
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              child: RepaintBoundary(
                key: receiptKey,
                child: Container(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Card(
                        color: ColorManager.primaryBlue.withValues(alpha: 0.1),
                        shape: const StadiumBorder(),
                        elevation: 0,
                        child: Padding(
                          padding: const EdgeInsets.all(26.0),
                          child: Icon(
                            isIncome
                                ? Icons.arrow_downward
                                : Icons.arrow_upward,
                            size: 48,
                            color: ColorManager.primaryBlue,
                          ),
                        ),
                      ),
                      context.addVerticalSpace(24),
                      Text(categoryText, style: context.headlineMedium),
                      Text(
                        transactionAmountText(transaction),
                        textDirection: TextDirection.ltr,
                        style: context.headlineMedium.copyWith(
                          color: isIncome
                              ? ColorManager.successColor
                              : ColorManager.errorColor,
                        ),
                      ),
                      context.addVerticalSpace(8),
                      Text(
                        transactionDateText(loc, transaction.date),
                        style: context.bodyMedium,
                      ),
                      context.addVerticalSpace(40),
                      Card(
                        child: Column(
                          children: [
                            _DetailRow(label: loc.status, value: loc.completed),
                            const Divider(color: ColorManager.secondaryColor),
                            context.addVerticalSpace(16),
                            _DetailRow(
                              label: loc.category,
                              value: categoryText,
                            ),
                            const Divider(color: ColorManager.secondaryColor),
                            context.addVerticalSpace(16),
                            _DetailRow(
                              label: loc.paymentMethod,
                              value: walletText,
                            ),
                            const Divider(color: ColorManager.secondaryColor),
                            context.addVerticalSpace(16),
                            _DetailRow(
                              label: loc.type,
                              value: (isIncome ? loc.income : loc.expense)
                                  .toUpperCase(),
                            ),
                            if (transaction.note != null) ...[
                              const Divider(color: ColorManager.secondaryColor),
                              context.addVerticalSpace(16),
                              _DetailRow(
                                label: loc.notes,
                                value: transaction.note!.value,
                              ),
                            ],
                          ],
                        ).pad(24),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, st) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(errorMessage(context, e))),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: context.bodyMedium),
        Text(value, style: context.labelMedium),
      ],
    );
  }
}

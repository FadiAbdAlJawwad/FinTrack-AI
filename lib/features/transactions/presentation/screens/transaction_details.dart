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

IconData _iconOf(Transaction tx) => switch (tx) {
  Income() => Icons.arrow_downward,
  Expense() => Icons.arrow_upward,
  Transfer() => Icons.swap_horiz,
};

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
        final isTransfer = transaction is Transfer;

        final categoryType = isIncome
            ? CategoryType.income
            : CategoryType.expense;
        final categories = isTransfer
            ? const <Category>[]
            : ref.watch(activeCategoriesProvider(categoryType)).valueOrNull ??
                  const [];
        final categoryId = switch (transaction) {
          Income(:final categoryId) => categoryId,
          Expense(:final categoryId) => categoryId,
          Transfer() => null,
        };
        final category = categoryId == null
            ? null
            : categories.where((c) => c.id == categoryId).firstOrNull;
        final categoryText = category != null
            ? categoryDisplayName(loc, category)
            : '';
        final categoryNames = categoryId == null
            ? const <String, String>{}
            : {categoryId: categoryText};

        final wallets =
            ref.watch(activeWalletsProvider).valueOrNull ?? const [];
        final walletNames = {for (final w in wallets) w.id: w.name.value};
        String walletNameOf(String id) => walletNames[id] ?? loc.unknownWallet;

        final walletId = switch (transaction) {
          Income(:final walletId) => walletId,
          Expense(:final walletId) => walletId,
          Transfer() => null,
        };
        final walletText = walletId == null ? '' : walletNameOf(walletId);

        final title = transactionRowTitle(
          loc,
          transaction,
          categoryNames: categoryNames,
          walletNames: walletNames,
        );

        Future<void> shareTransactionImage(String shareTitle) async {
          isSharing.value = true;
          try {
            await ShareService.shareWidgetAsImage(
              key: receiptKey,
              fileName: 'transaction_receipt.png',
              pixelRatio: MediaQuery.of(context).devicePixelRatio,
              text: '${loc.transactionDetails}: $shareTitle',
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

        List<Widget> detailRows(List<_DetailRow> rows) {
          final children = <Widget>[];
          for (var i = 0; i < rows.length; i++) {
            if (i > 0) {
              children.add(const Divider(color: ColorManager.secondaryColor));
              children.add(context.addVerticalSpace(16));
            }
            children.add(rows[i]);
          }
          return children;
        }

        final rows = switch (transaction) {
          Transfer(
            :final fromWalletId,
            :final toWalletId,
            :final sent,
            :final received,
            :final fee,
          ) =>
            [
              _DetailRow(label: loc.status, value: loc.completed),
              _DetailRow(
                label: loc.transferDetailFrom,
                value: walletNameOf(fromWalletId),
              ),
              _DetailRow(
                label: loc.transferDetailTo,
                value: walletNameOf(toWalletId),
              ),
              if (received.currency != sent.currency)
                _DetailRow(
                  label: loc.transferDetailReceived,
                  value: moneyWithCodeText(received),
                  valueDirection: TextDirection.ltr,
                ),
              if (fee != null)
                _DetailRow(
                  label: loc.transferDetailFee,
                  value: moneyWithCodeText(fee),
                  valueDirection: TextDirection.ltr,
                ),
              _DetailRow(
                label: loc.type,
                value: loc.transferType.toUpperCase(),
              ),
              if (transaction.note != null)
                _DetailRow(label: loc.notes, value: transaction.note!.value),
            ],
          Income() || Expense() => [
            _DetailRow(label: loc.status, value: loc.completed),
            _DetailRow(label: loc.category, value: categoryText),
            _DetailRow(label: loc.paymentMethod, value: walletText),
            _DetailRow(
              label: loc.type,
              value: (isIncome ? loc.income : loc.expense).toUpperCase(),
            ),
            if (transaction.note != null)
              _DetailRow(label: loc.notes, value: transaction.note!.value),
          ],
        };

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
                      onPressed: () => shareTransactionImage(title),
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
                            _iconOf(transaction),
                            size: 48,
                            color: ColorManager.primaryBlue,
                          ),
                        ),
                      ),
                      context.addVerticalSpace(24),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: context.headlineMedium,
                      ),
                      Text(
                        transactionAmountText(transaction),
                        textDirection: TextDirection.ltr,
                        style: context.headlineMedium.copyWith(
                          color: switch (transaction) {
                            Income() => ColorManager.successColor,
                            Expense() => ColorManager.errorColor,
                            Transfer() => Theme.of(
                              context,
                            ).colorScheme.onSurface,
                          },
                        ),
                      ),
                      context.addVerticalSpace(8),
                      Text(
                        transactionDateText(loc, transaction.date),
                        style: context.bodyMedium,
                      ),
                      context.addVerticalSpace(40),
                      Card(child: Column(children: detailRows(rows)).pad(24)),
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
  final TextDirection? valueDirection;

  const _DetailRow({
    required this.label,
    required this.value,
    this.valueDirection,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: context.bodyMedium),
        context.addHorizontalSpace(8),
        Flexible(
          child: Text(
            value,
            textDirection: valueDirection,
            textAlign: TextAlign.end,
            style: context.labelMedium,
          ),
        ),
      ],
    );
  }
}

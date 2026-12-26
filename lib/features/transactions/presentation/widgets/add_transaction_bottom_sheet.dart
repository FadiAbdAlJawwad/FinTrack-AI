import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/constant/color_manager.dart';
import '../../../../core/extension/app_sizes.dart';
import '../../../../core/extension/text_style_extension.dart';
import '../../../../core/format/date_text.dart';
import '../../../../core/l10n/message_id.dart';
import '../../../../core/providers/clock_provider.dart';
import '../../../../core/widgets/bottom_sheet_drag_handle.dart';
import '../../../../core/widgets/loading_overlay.dart';
import '../../../../domain/categories/category.dart';
import '../../../../domain/time/local_date.dart';
import '../../../../domain/transactions/income_expense_validation.dart';
import '../../domain/models/transaction_model.dart';
import '../state/record_transaction.dart';
import '../state/record_transfer.dart';
import '../state/sheet_options_providers.dart';
import '../state/sheet_type.dart';
import '../state/voice_prefill.dart';
import '../utils/transaction_field_error_text.dart';
import 'amount_input_area.dart';
import 'category_selector.dart';
import 'confirm_overdraft.dart';
import 'transaction_metadata_row.dart';
import 'transaction_type_toggle.dart';
import 'wallet_selector.dart';

IncomeExpenseType? _toIncomeExpenseType(SheetType? type) => switch (type) {
  SheetType.expense => IncomeExpenseType.expense,
  SheetType.income => IncomeExpenseType.income,
  SheetType.transfer => null,
  null => null,
};

class AddTransactionBottomSheet extends HookConsumerWidget {
  final TransactionDraft? prefillDraft;

  const AddTransactionBottomSheet({super.key, this.prefillDraft});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(recordTransactionProvider);
    ref.watch(recordTransferProvider);

    final walletsAsync = ref.watch(activeWalletsProvider);
    final expenseCategoriesAsync = ref.watch(
      activeCategoriesProvider(CategoryType.expense),
    );
    final incomeCategoriesAsync = ref.watch(
      activeCategoriesProvider(CategoryType.income),
    );

    final wallets = walletsAsync.valueOrNull ?? const [];
    final expenseCategories = expenseCategoriesAsync.valueOrNull ?? const [];
    final incomeCategories = incomeCategoriesAsync.valueOrNull ?? const [];

    final isDraft = prefillDraft != null;
    final selectedType = useState<SheetType?>(
      isDraft ? null : SheetType.expense,
    );
    final selectedWalletId = useState<String?>(null);
    final selectedCategoryId = useState<String?>(null);
    final toWalletId = useState<String?>(null);
    final today = useMemoized(() => ref.read(domainClockProvider).localToday());
    final selectedDate = useState<LocalDate>(today);
    final amountController = useTextEditingController(text: '');
    final notesController = useTextEditingController(text: '');
    final receivedController = useTextEditingController(text: '');
    final feeController = useTextEditingController(text: '');
    final errorsState = useState<Map<TransactionField, TransactionFieldError>>(
      {},
    );
    final isPending = useState<bool>(false);
    final prefillApplied = useState<bool>(false);

    // BR-07, AC-07.4, P-12: a draft never sets the type; amount, category, date and note still prefill.
    useEffect(() {
      if (walletsAsync.hasValue && !prefillApplied.value) {
        if (wallets.isNotEmpty) selectedWalletId.value ??= wallets.first.id;
        if (prefillDraft != null) {
          final selectedWallet = wallets
              .where((w) => w.id == selectedWalletId.value)
              .firstOrNull;
          final decimals =
              selectedWallet?.openingBalance.currency.decimals ?? 2;
          final p = prefillFromDraft(prefillDraft!, decimals: decimals);
          amountController.text = p.amountText;
          selectedCategoryId.value = p.categoryId;
          selectedDate.value = p.date ?? today;
          notesController.text = p.noteText;
        }
        prefillApplied.value = true;
      }
      return null;
    }, [walletsAsync.hasValue]);

    final selectedWallet = wallets
        .where((w) => w.id == selectedWalletId.value)
        .firstOrNull;
    final allCategories = [...expenseCategories, ...incomeCategories];

    final isTransfer = selectedType.value == SheetType.transfer;
    final toWallet = wallets.where((w) => w.id == toWalletId.value).firstOrNull;
    final showReceived =
        selectedWallet != null &&
        toWallet != null &&
        selectedWallet.openingBalance.currency !=
            toWallet.openingBalance.currency;

    final chipsCategories = switch (selectedType.value) {
      SheetType.expense => expenseCategories,
      SheetType.income => incomeCategories,
      SheetType.transfer => const <Category>[],
      null => const <Category>[],
    };

    final typeError = errorsState.value[TransactionField.type];
    final amountError = errorsState.value[TransactionField.amount];
    final walletError = errorsState.value[TransactionField.wallet];
    final categoryError = errorsState.value[TransactionField.category];
    final dateError = errorsState.value[TransactionField.date];
    final noteError = errorsState.value[TransactionField.note];
    final toWalletError = errorsState.value[TransactionField.toWallet];
    final amountReceivedError =
        errorsState.value[TransactionField.amountReceived];
    final feeError = errorsState.value[TransactionField.fee];

    final typeErrorText = typeError != null
        ? transactionFieldErrorText(
            context.loc,
            TransactionField.type,
            typeError,
          )
        : null;
    final amountErrorText = amountError != null
        ? transactionFieldErrorText(
            context.loc,
            TransactionField.amount,
            amountError,
          )
        : null;
    final walletErrorText = walletError != null
        ? transactionFieldErrorText(
            context.loc,
            TransactionField.wallet,
            walletError,
          )
        : null;
    final categoryErrorText = categoryError != null
        ? transactionFieldErrorText(
            context.loc,
            TransactionField.category,
            categoryError,
          )
        : null;
    final dateErrorText = dateError != null
        ? transactionFieldErrorText(
            context.loc,
            TransactionField.date,
            dateError,
          )
        : null;
    final noteErrorText = noteError != null
        ? transactionFieldErrorText(
            context.loc,
            TransactionField.note,
            noteError,
          )
        : null;
    final toWalletErrorText = toWalletError != null
        ? transactionFieldErrorText(
            context.loc,
            TransactionField.toWallet,
            toWalletError,
          )
        : null;
    final amountReceivedErrorText = amountReceivedError != null
        ? transactionFieldErrorText(
            context.loc,
            TransactionField.amountReceived,
            amountReceivedError,
          )
        : null;
    final feeErrorText = feeError != null
        ? transactionFieldErrorText(context.loc, TransactionField.fee, feeError)
        : null;

    // P-8, P-9, AC-06.8: transfers go through RecordTransfer; MSG-06 and errors use the shared flow.
    Future<RecordResult> save({bool overdraftConfirmed = false}) async {
      final currentWallet = wallets
          .where((w) => w.id == selectedWalletId.value)
          .firstOrNull;
      final currentCategory = allCategories
          .where((c) => c.id == selectedCategoryId.value)
          .firstOrNull;

      if (selectedType.value == SheetType.transfer) {
        final recordTransfer = await ref.read(recordTransferProvider.future);
        return recordTransfer(
          from: currentWallet,
          to: toWallet,
          amountText: amountController.text,
          receivedText: showReceived ? receivedController.text : null,
          feeText: feeController.text,
          date: selectedDate.value,
          noteText: notesController.text,
          overdraftConfirmed: overdraftConfirmed,
        );
      }

      final record = await ref.read(recordTransactionProvider.future);
      return record(
        type: _toIncomeExpenseType(selectedType.value),
        amountText: amountController.text,
        wallet: currentWallet,
        category: currentCategory,
        date: selectedDate.value,
        noteText: notesController.text,
        overdraftConfirmed: overdraftConfirmed,
      );
    }

    Future<void> handleSave() async {
      if (isPending.value) return;
      isPending.value = true;
      var saved = false;
      try {
        var result = await save();
        if (result is RecordNeedsConfirmation) {
          if (!context.mounted) return;
          isPending.value = false;
          final confirmed = await confirmOverdraft(context);
          if (!confirmed) return;
          isPending.value = true;
          result = await save(overdraftConfirmed: true);
        }
        switch (result) {
          case RecordSaved():
            saved = true;
            if (context.mounted) {
              Navigator.pop(context);
            }
          case RecordRejected(:final errors):
            errorsState.value = errors;
          case RecordNeedsConfirmation():
            break;
        }
      } catch (e) {
        debugPrint(e.runtimeType.toString());
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(messageText(context.loc, MessageId.msg16))),
          );
        }
      } finally {
        if (!saved && context.mounted) {
          isPending.value = false;
        }
      }
    }

    Future<void> handleDateTap() async {
      final pickerDate = selectedDate.value.compareTo(today) > 0
          ? today
          : selectedDate.value;
      final initialDateTime = DateTime(
        pickerDate.year,
        pickerDate.month,
        pickerDate.day,
      );
      final todayDateTime = DateTime(today.year, today.month, today.day);
      final picked = await showDatePicker(
        context: context,
        initialDate: initialDateTime,
        firstDate: DateTime(2000),
        lastDate: todayDateTime,
      );
      if (picked != null) {
        selectedDate.value = LocalDate(picked.year, picked.month, picked.day);
      }
    }

    void handleTypeChange(SheetType type) {
      selectedType.value = type;
      final expectedCategoryType = switch (type) {
        SheetType.expense => CategoryType.expense,
        SheetType.income => CategoryType.income,
        SheetType.transfer => null,
      };
      final currentCategory = allCategories
          .where((c) => c.id == selectedCategoryId.value)
          .firstOrNull;
      if (expectedCategoryType == null ||
          currentCategory?.type != expectedCategoryType) {
        selectedCategoryId.value = null;
      }
    }

    final dateText = formatLocalDate(
      selectedDate.value,
      (m) => monthNameOf(context.loc, m),
    );

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BottomSheetDragHandle(),
                context.addVerticalSpace(20),
                TransactionTypeToggle(
                  selectedType: selectedType.value,
                  onChanged: handleTypeChange,
                  showTransfer: !isDraft,
                ),
                if (typeErrorText != null) ...[
                  context.addVerticalSpace(4),
                  Text(
                    typeErrorText,
                    style: context.labelSmall.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                context.addVerticalSpace(32),
                if (isTransfer) ...[
                  Text(
                    context.loc.transferAmountSent,
                    style: context.labelSmall.copyWith(
                      color: ColorManager.secondaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  context.addVerticalSpace(12),
                ],
                AmountInputArea(
                  controller: amountController,
                  type: _toIncomeExpenseType(selectedType.value),
                  currencyCode: selectedWallet?.openingBalance.currency.isoCode,
                  errorText: amountErrorText,
                ),
                context.addVerticalSpace(24),
                TransactionMetadataRow(
                  dateText: dateText,
                  dateErrorText: dateErrorText,
                  notesController: notesController,
                  noteErrorText: noteErrorText,
                  onDateTap: handleDateTap,
                ),
                context.addVerticalSpace(24),
                Text(
                  isTransfer
                      ? context.loc.transferFromWallet
                      : context.loc.selectWallet,
                  style: context.labelSmall.copyWith(
                    color: ColorManager.secondaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                context.addVerticalSpace(12),
                WalletSelector(
                  key: isTransfer ? const ValueKey('tx-from-wallet') : null,
                  wallets: wallets,
                  selectedWalletId: selectedWalletId.value,
                  onSelect: (val) => selectedWalletId.value = val,
                ),
                if (walletErrorText != null) ...[
                  context.addVerticalSpace(4),
                  Text(
                    walletErrorText,
                    style: context.labelSmall.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                if (isTransfer) ...[
                  const SizedBox(height: 24),
                  Text(
                    context.loc.transferToWallet,
                    style: context.labelSmall.copyWith(
                      color: ColorManager.secondaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  WalletSelector(
                    key: const ValueKey('tx-to-wallet'),
                    wallets: wallets,
                    selectedWalletId: toWalletId.value,
                    onSelect: (val) => toWalletId.value = val,
                  ),
                  if (toWalletErrorText != null) ...[
                    context.addVerticalSpace(4),
                    Text(
                      toWalletErrorText,
                      style: context.labelSmall.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  if (showReceived) ...[
                    const SizedBox(height: 24),
                    Text(
                      context.loc.transferAmountReceived,
                      style: context.labelSmall.copyWith(
                        color: ColorManager.secondaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const ValueKey('tx-received'),
                      controller: receivedController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        errorText: amountReceivedErrorText,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    context.loc.transferFee,
                    style: context.labelSmall.copyWith(
                      color: ColorManager.secondaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const ValueKey('tx-fee'),
                    controller: feeController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(errorText: feeErrorText),
                  ),
                ],
                if (!isTransfer) ...[
                  const SizedBox(height: 24),
                  Text(
                    context.loc.category,
                    style: context.labelSmall.copyWith(
                      color: ColorManager.secondaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  CategorySelector(
                    categories: chipsCategories,
                    selectedCategoryId: selectedCategoryId.value,
                    onSelect: (cat) => selectedCategoryId.value = cat,
                  ),
                  if (categoryErrorText != null) ...[
                    context.addVerticalSpace(4),
                    Text(
                      categoryErrorText,
                      style: context.labelSmall.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    key: const ValueKey('tx-save'),
                    onPressed: isPending.value ? null : handleSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ColorManager.primaryBlue,
                      disabledBackgroundColor: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.05),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Opacity(
                          opacity: isPending.value ? 0.0 : 1.0,
                          child: Text(
                            context.loc.saveTransaction,
                            style: context.labelLarge.copyWith(
                              color: ColorManager.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (isPending.value)
                          const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              color: ColorManager.white,
                              strokeWidth: 2.5,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ).padSymmetric(20).padTop(16),
          ),
          if (isPending.value) const LoadingOverlay(),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/constant/color_manager.dart';
import '../../../../core/extension/app_sizes.dart';
import '../../../../core/extension/text_style_extension.dart';
import '../../../../core/l10n/message_id.dart';
import '../../../../core/widgets/app_chip_selector.dart';
import '../../../../core/widgets/bottom_sheet_drag_handle.dart';
import '../../../../core/widgets/loading_overlay.dart';
import '../../../../domain/money/currency_code.dart';
import '../../../../domain/wallets/new_wallet_validation.dart';
import '../../../../domain/wallets/wallet.dart';
import '../../../currency/domain/models/app_currency.dart';
// ignore: unused_import
import '../../../currency/domain/usecases/money.dart';
// ignore: unused_import
import '../../../currency/presentation/state/currency_controller.dart';
// ignore: unused_import
import '../../../transactions/domain/transaction_limits.dart';
// ignore: unused_import
import '../../../transactions/presentation/state/transaction_controller.dart';
// ignore: unused_import
import '../../../transactions/presentation/utils/error_message.dart';
import '../../domain/usecases/create_wallet_usecase.dart';
import '../state/create_wallet_provider.dart';
import '../utils/wallet_field_error_text.dart';
import '../utils/wallet_type_label.dart';

Future<void> showAddWalletSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const AddWalletSheet(),
  );
}

class AddWalletSheet extends HookConsumerWidget {
  const AddWalletSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(createWalletUseCaseProvider);

    final nameController = useTextEditingController(text: '');
    final balanceController = useTextEditingController(text: '');
    final selectedKind = useState<WalletKind?>(null);
    final selectedCurrency = useState<CurrencyCode?>(null);
    final isPending = useState(false);
    final errorsMap = useState<Map<WalletField, WalletFieldError>>({});

    Future<void> handleSave() async {
      if (isPending.value) return;
      isPending.value = true;
      try {
        final useCase = await ref.read(createWalletUseCaseProvider.future);
        final result = await useCase(
          name: nameController.text,
          kind: selectedKind.value,
          currency: selectedCurrency.value,
          openingBalanceText: balanceController.text,
        );
        switch (result) {
          case WalletCreated():
            if (context.mounted) Navigator.pop(context);
          case WalletRejected(:final errors):
            errorsMap.value = errors;
        }
      } catch (e) {
        debugPrint(e.runtimeType.toString());
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(messageText(context.loc, MessageId.msg16))),
          );
        }
      } finally {
        if (context.mounted) {
          isPending.value = false;
        }
      }
    }

    final outlineColor = Theme.of(context).colorScheme.outlineVariant;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: outlineColor),
    );

    final nameError = errorsMap.value[WalletField.name];
    final kindError = errorsMap.value[WalletField.kind];
    final balanceError = errorsMap.value[WalletField.openingBalance];
    final currencyError = errorsMap.value[WalletField.currency];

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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      context.loc.addWalletTitle,
                      style: context.labelLarge.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                context.addVerticalSpace(20),
                Text(
                  context.loc.walletNameLabel,
                  style: context.labelSmall.copyWith(
                    color: ColorManager.secondaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                context.addVerticalSpace(8),
                TextField(
                  controller: nameController,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    hintText: context.loc.walletNameHint,
                    hintStyle: context.labelMedium.copyWith(
                      color: ColorManager.secondaryColor,
                    ),
                    filled: true,
                    fillColor: Theme.of(context).scaffoldBackgroundColor,
                    counterText: '',
                    border: border,
                    enabledBorder: border,
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: ColorManager.primaryBlue,
                        width: 1.5,
                      ),
                    ),
                    errorText: nameError != null
                        ? walletFieldErrorText(context.loc, nameError)
                        : null,
                  ),
                ),
                context.addVerticalSpace(16),
                Text(
                  context.loc.walletTypeLabel,
                  style: context.labelSmall.copyWith(
                    color: ColorManager.secondaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                context.addVerticalSpace(12),
                AppChipSelector<WalletKind>(
                  items: const [
                    WalletKind.cash,
                    WalletKind.bank,
                    WalletKind.eWallet,
                  ],
                  isSelected: (kind) => kind == selectedKind.value,
                  labelBuilder: (kind) => walletKindLabel(context.loc, kind),
                  onSelect: (kind) => selectedKind.value = kind,
                ),
                if (kindError != null) ...[
                  context.addVerticalSpace(4),
                  Text(
                    walletFieldErrorText(context.loc, kindError),
                    style: context.labelSmall.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                context.addVerticalSpace(16),
                Text(
                  context.loc.openingBalanceLabel,
                  style: context.labelSmall.copyWith(
                    color: ColorManager.secondaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                context.addVerticalSpace(8),
                TextField(
                  controller: balanceController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    hintText: '0.00',
                    hintStyle: context.labelMedium.copyWith(
                      color: ColorManager.secondaryColor,
                    ),
                    filled: true,
                    fillColor: Theme.of(context).scaffoldBackgroundColor,
                    counterText: '',
                    border: border,
                    enabledBorder: border,
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: ColorManager.primaryBlue,
                        width: 1.5,
                      ),
                    ),
                    errorText: balanceError != null
                        ? walletFieldErrorText(context.loc, balanceError)
                        : null,
                  ),
                ),
                context.addVerticalSpace(12),
                AppChipSelector<CurrencyCode>(
                  items: CurrencyCode.values,
                  isSelected: (code) => code == selectedCurrency.value,
                  labelBuilder: (code) {
                    final appCurrency = appCurrencyTryFromCode(code.isoCode);
                    return appCurrency != null
                        ? '${appCurrency.code} (${appCurrency.symbol})'
                        : code.isoCode;
                  },
                  onSelect: (code) => selectedCurrency.value = code,
                ),
                if (currencyError != null) ...[
                  context.addVerticalSpace(4),
                  Text(
                    walletFieldErrorText(context.loc, currencyError),
                    style: context.labelSmall.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                context.addVerticalSpace(32),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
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
                            context.loc.createWallet,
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
                context.addVerticalSpace(16),
              ],
            ).padSymmetric(20).padTop(16),
          ),
          if (isPending.value) const LoadingOverlay(),
        ],
      ),
    );
  }
}

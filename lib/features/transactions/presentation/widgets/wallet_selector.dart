import 'package:flutter/material.dart';

import '../../../../core/widgets/app_chip_selector.dart';
import '../../../../domain/wallets/wallet.dart';

class WalletSelector extends StatelessWidget {
  final List<Wallet> wallets;
  final String? selectedWalletId;
  final ValueChanged<String> onSelect;

  const WalletSelector({
    super.key,
    this.selectedWalletId,
    required this.wallets,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return AppChipSelector<Wallet>(
      items: wallets,
      isSelected: (wallet) => selectedWalletId == wallet.id,
      labelBuilder: (wallet) => wallet.name.value,
      onSelect: (wallet) => onSelect(wallet.id),
    );
  }
}

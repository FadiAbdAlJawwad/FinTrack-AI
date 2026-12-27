import '../money/currency_code.dart';
import '../money/money.dart';
import '../money/parse_money.dart';
import '../time/local_date.dart';
import '../wallets/wallet.dart';
import 'income_expense_validation.dart';
import 'note.dart';
import 'transaction.dart';

sealed class TransferValidation {
  const TransferValidation();
}

final class ValidTransfer extends TransferValidation {
  const ValidTransfer(this.value);

  final Transfer value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ValidTransfer &&
          runtimeType == other.runtimeType &&
          value == other.value;

  @override
  int get hashCode => value.hashCode;
}

final class InvalidTransfer extends TransferValidation {
  const InvalidTransfer(this.errors);

  final Map<TransactionField, TransactionFieldError> errors;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvalidTransfer &&
          runtimeType == other.runtimeType &&
          _mapEquals(errors, other.errors);

  @override
  int get hashCode => Object.hashAllUnordered(
    errors.entries.map((e) => Object.hash(e.key, e.value)),
  );
}

bool _mapEquals(Map a, Map b) {
  if (a.length != b.length) return false;
  for (final key in a.keys) {
    if (!b.containsKey(key) || a[key] != b[key]) return false;
  }
  return true;
}

({Money? money, TransactionFieldError? error}) _parseAmount(
  String? text,
  CurrencyCode currency,
) {
  if (text == null) {
    return (money: null, error: TransactionFieldError.empty);
  }
  final trimmed = text.trim();
  if (trimmed.isEmpty) {
    return (money: null, error: TransactionFieldError.empty);
  }
  if (trimmed.startsWith('-')) {
    return (money: null, error: TransactionFieldError.notPositive);
  }
  final parseResult = parseMoney(text, currency);
  return switch (parseResult) {
    ParsedMoney(:final money) =>
      money.minor == 0
          ? (money: null, error: TransactionFieldError.notPositive)
          : (money: money, error: null),
    InvalidAmount(:final error) => (
      money: null,
      error: switch (error) {
        AmountError.empty => TransactionFieldError.empty,
        AmountError.malformed => TransactionFieldError.malformed,
        AmountError.tooManyDecimals => TransactionFieldError.tooManyDecimals,
        AmountError.aboveMaximum => TransactionFieldError.aboveMaximum,
      },
    ),
  };
}

/// Returns every field error at once (P-8, BR-06). Source wallet errors use TransactionField.wallet.
/// from null → wallet: empty; from archived → wallet: archived (I-13).
/// to null → toWallet: empty; to.id == from?.id → toWallet: sameAsSource (AC-06.6, I-04; checked before archived); to archived → toWallet: archived (I-13).
/// amountText → amount, same rules and error mapping as validateIncomeExpense, parsed in from's currency only when from is given (AC-05.4, AC-05.12).
/// Received, checked only when from and to are given: same currency → receivedText ignored, received = sent (I-05); different currency → null or blank → amountReceived: empty (AC-06.7, MSE 33 Q1), otherwise the amount rules parsed in to's currency → amountReceived errors.
/// feeText → fee, checked only when from is given: null, blank, or parses to 0 → no fee; starts with '-' → notPositive; otherwise parsed in from's currency with the same error mapping (AC-06.4).
/// date null → date: empty; after today → date: inFuture (I-09). Note.parse(noteText): InvalidNote → note: tooLong.
/// Valid → ValidTransfer(Transfer(id, from.id, to.id, sent, received, fee, date, note)).
TransferValidation validateTransfer({
  required String id,
  Wallet? from,
  Wallet? to,
  String? amountText,
  String? receivedText,
  String? feeText,
  LocalDate? date,
  String noteText = '',
  required LocalDate today,
}) {
  final errors = <TransactionField, TransactionFieldError>{};

  if (from == null) {
    errors[TransactionField.wallet] = TransactionFieldError.empty;
  } else if (from.status == WalletStatus.archived) {
    errors[TransactionField.wallet] = TransactionFieldError.archived;
  }

  if (to == null) {
    errors[TransactionField.toWallet] = TransactionFieldError.empty;
  } else if (to.id == from?.id) {
    errors[TransactionField.toWallet] = TransactionFieldError.sameAsSource;
  } else if (to.status == WalletStatus.archived) {
    errors[TransactionField.toWallet] = TransactionFieldError.archived;
  }

  Money? validSent;
  if (from != null) {
    final result = _parseAmount(amountText, from.openingBalance.currency);
    if (result.error != null) {
      errors[TransactionField.amount] = result.error!;
    } else {
      validSent = result.money;
    }
  } else {
    if (amountText == null || amountText.trim().isEmpty) {
      errors[TransactionField.amount] = TransactionFieldError.empty;
    }
  }

  Money? validReceived;
  if (from != null && to != null) {
    final sameCurrency =
        from.openingBalance.currency == to.openingBalance.currency;
    if (sameCurrency) {
      if (validSent != null) {
        validReceived = validSent;
      }
    } else {
      final result = _parseAmount(receivedText, to.openingBalance.currency);
      if (result.error != null) {
        errors[TransactionField.amountReceived] = result.error!;
      } else {
        validReceived = result.money;
      }
    }
  }

  Money? validFee;
  if (from != null) {
    if (feeText != null) {
      final trimmedFee = feeText.trim();
      if (trimmedFee.isNotEmpty) {
        if (trimmedFee.startsWith('-')) {
          errors[TransactionField.fee] = TransactionFieldError.notPositive;
        } else {
          final parseResult = parseMoney(feeText, from.openingBalance.currency);
          switch (parseResult) {
            case ParsedMoney(:final money):
              if (money.minor > 0) {
                validFee = money;
              }
            case InvalidAmount(:final error):
              errors[TransactionField.fee] = switch (error) {
                AmountError.empty => TransactionFieldError.empty,
                AmountError.malformed => TransactionFieldError.malformed,
                AmountError.tooManyDecimals =>
                  TransactionFieldError.tooManyDecimals,
                AmountError.aboveMaximum => TransactionFieldError.aboveMaximum,
              };
          }
        }
      }
    }
  }

  if (date == null) {
    errors[TransactionField.date] = TransactionFieldError.empty;
  } else if (date.isAfter(today)) {
    errors[TransactionField.date] = TransactionFieldError.inFuture;
  }

  Note? validNote;
  final noteResult = Note.parse(noteText);
  switch (noteResult) {
    case ValidNote(:final value):
      validNote = value;
    case NoNote():
      validNote = null;
    case InvalidNote():
      errors[TransactionField.note] = TransactionFieldError.tooLong;
  }

  if (errors.isEmpty &&
      from != null &&
      to != null &&
      validSent != null &&
      validReceived != null &&
      date != null) {
    return ValidTransfer(
      Transfer(
        id: id,
        fromWalletId: from.id,
        toWalletId: to.id,
        sent: validSent,
        received: validReceived,
        fee: validFee,
        date: date,
        note: validNote,
      ),
    );
  }

  return InvalidTransfer(Map.unmodifiable(errors));
}

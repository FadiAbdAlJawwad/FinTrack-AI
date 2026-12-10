import '../money/money.dart';
import 'transaction.dart';

/// R-11 result. needsConfirmation → the UI shows MSG-06; a confirmed save does not check again (P-9).
enum OverdraftCheck { clear, needsConfirmation }

/// R-11, AC-05.6: Income → clear; Expense → needsConfirmation when amount.minor > balance.minor, else clear (equal is clear).
/// balance is the current wallet balance (R-01, may be negative). Currency mismatch between amount and balance → ArgumentError.
/// Exhaustive switch over Transaction with no default, so Transfer (B-10) must be added here.
OverdraftCheck checkOverdraft(Transaction transaction, Money balance) =>
    throw UnimplementedError('B09-4');

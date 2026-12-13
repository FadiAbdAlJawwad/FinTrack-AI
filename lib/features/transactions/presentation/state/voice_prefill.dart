import '../../../../domain/time/local_date.dart';
import '../../../../domain/transactions/income_expense_validation.dart';
import '../../domain/models/transaction_model.dart';

final class SheetPrefill {
  const SheetPrefill({
    required this.type,
    required this.amountText,
    required this.categoryId,
    this.date,
    required this.noteText,
  });

  final IncomeExpenseType type;
  final String amountText;
  final String categoryId;
  final LocalDate? date;
  final String noteText;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SheetPrefill &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          amountText == other.amountText &&
          categoryId == other.categoryId &&
          date == other.date &&
          noteText == other.noteText;

  @override
  int get hashCode => Object.hash(type, amountText, categoryId, date, noteText);
}

/// P-11, MSE 31 Q3: TransactionType → IncomeExpenseType; category food→def-food, transport→def-transport, shopping→def-shopping, entertainment→def-entertainment, salary→def-salary, other→sys-other-expense (expense) or sys-other-income (income);
/// amount → toStringAsFixed(decimals), '' when not finite (C-13 debt until B-16); date → LocalDate of its year, month, day, null stays null; title → noteText as is (Note.parse trims at save).
SheetPrefill prefillFromDraft(
  TransactionDraft draft, {
  required int decimals,
}) => throw UnimplementedError('B09-12a');

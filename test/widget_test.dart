import 'package:flutter_test/flutter_test.dart';

import 'package:expense_tracker/models/expense.dart';

void main() {
  test('Expense model maps and parses correctly', () {
    final Expense expense = Expense(
      id: 7,
      name: 'Dinner',
      amount: 19.5,
      date: DateTime(2026, 4, 7),
      category: ExpenseCategory.food,
    );

    final Map<String, Object?> map = expense.toMap();
    final Expense parsed = Expense.fromMap(map);

    expect(parsed.id, 7);
    expect(parsed.name, 'Dinner');
    expect(parsed.amount, 19.5);
    expect(parsed.category, ExpenseCategory.food);
  });
}

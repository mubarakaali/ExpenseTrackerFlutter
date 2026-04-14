import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/expense.dart';
import '../widgets/expense_list_item.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.expenses,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Expense> expenses;
  final ValueChanged<Expense> onEdit;
  final ValueChanged<Expense> onDelete;

  @override
  Widget build(BuildContext context) {
    final NumberFormat currency = NumberFormat.currency(symbol: '\$');
    final DateTime now = DateTime.now();
    final DateTime weekStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final DateTime monthStart = DateTime(now.year, now.month, 1);

    final double todayTotal = expenses
        .where((Expense e) => _isSameDate(e.date, now))
        .fold(0, (double sum, Expense e) => sum + e.amount);
    final double weekTotal = expenses
        .where((Expense e) => !e.date.isBefore(weekStart))
        .fold(0, (double sum, Expense e) => sum + e.amount);
    final double monthTotal = expenses
        .where((Expense e) => !e.date.isBefore(monthStart))
        .fold(0, (double sum, Expense e) => sum + e.amount);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
      children: <Widget>[
        Text('Dashboard', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        _DashboardSummaryCard(
          todayValue: currency.format(todayTotal),
          weekValue: currency.format(weekTotal),
          monthValue: currency.format(monthTotal),
        ),
        const SizedBox(height: 16),
        if (expenses.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No expenses yet.\nTap the Add tab below to create your first expense.',
              textAlign: TextAlign.center,
            ),
          )
        else
          ...expenses.map((Expense expense) {
            return ExpenseListItem(
              expense: expense,
              onEdit: () => onEdit(expense),
              onDelete: () => onDelete(expense),
            );
          }),
      ],
    );
  }

  bool _isSameDate(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

class _DashboardSummaryCard extends StatelessWidget {
  const _DashboardSummaryCard({
    required this.todayValue,
    required this.weekValue,
    required this.monthValue,
  });

  final String todayValue;
  final String weekValue;
  final String monthValue;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.blue.shade700,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: <Widget>[
            Expanded(
              child: _SummaryColumn(
                title: "Today's total",
                value: todayValue,
              ),
            ),
            const SizedBox(
              height: 46,
              child: VerticalDivider(color: Colors.white38, thickness: 1),
            ),
            Expanded(
              child: _SummaryColumn(
                title: "This week's total",
                value: weekValue,
              ),
            ),
            const SizedBox(
              height: 46,
              child: VerticalDivider(color: Colors.white38, thickness: 1),
            ),
            Expanded(
              child: _SummaryColumn(
                title: "This month's total",
                value: monthValue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryColumn extends StatelessWidget {
  const _SummaryColumn({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.white70,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}

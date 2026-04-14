import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/expense.dart';

/// Shows monthly budget summary and lets user update budget.
class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key, required this.expenses});

  final List<Expense> expenses;

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  static const String _monthlyBudgetStorageKey = 'monthly_budget_amount';

  final NumberFormat _currency = NumberFormat.currency(symbol: '\$');
  final DateFormat _monthFormat = DateFormat.yMMMM();

  bool _isLoading = true;
  double _monthlyBudget = 0;

  @override
  void initState() {
    super.initState();
    _loadMonthlyBudget();
  }

  Future<void> _loadMonthlyBudget() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final double savedBudget = prefs.getDouble(_monthlyBudgetStorageKey) ?? 0;

    if (!mounted) {
      return;
    }

    setState(() {
      _monthlyBudget = savedBudget;
      _isLoading = false;
    });
  }

  Future<void> _saveMonthlyBudget(double value) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_monthlyBudgetStorageKey, value);

    if (!mounted) {
      return;
    }

    setState(() {
      _monthlyBudget = value;
    });
  }

  Future<void> _showBudgetInputDialog() async {
    // Use a local controller for each dialog open.
    // This avoids reusing a disposed controller on the next open.
    final TextEditingController controller = TextEditingController(
      text: _monthlyBudget > 0 ? _monthlyBudget.toStringAsFixed(2) : '',
    );

    final GlobalKey<FormState> formKey = GlobalKey<FormState>();

    final double? value = await showDialog<double>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Set monthly budget'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Budget amount',
                prefixText: '\$ ',
                hintText: '1000',
              ),
              validator: (String? text) {
                final double? number = double.tryParse(text?.trim() ?? '');
                if (number == null || number <= 0) {
                  return 'Enter an amount greater than 0';
                }
                return null;
              },
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) {
                  return;
                }
                Navigator.of(context).pop(
                  double.parse(controller.text.trim()),
                );
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (value == null) {
      return;
    }

    await _saveMonthlyBudget(value);
  }

  double _calculateCurrentMonthExpenses() {
    final DateTime now = DateTime.now();
    return widget.expenses.where((Expense expense) {
      return expense.date.year == now.year && expense.date.month == now.month;
    }).fold(0, (double total, Expense expense) => total + expense.amount);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final DateTime now = DateTime.now();
    final double spent = _calculateCurrentMonthExpenses();
    final double remaining = _monthlyBudget - spent;
    final double progress = _monthlyBudget <= 0 ? 0 : (spent / _monthlyBudget);
    final bool isOverBudget = _monthlyBudget > 0 && spent > _monthlyBudget;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      children: <Widget>[
        Text('Budget', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          _monthFormat.format(now),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Monthly budget',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  _monthlyBudget > 0
                      ? _currency.format(_monthlyBudget)
                      : 'Not set yet',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                // Linear progress is beginner-friendly and easy to read.
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    minHeight: 12,
                    value: progress.clamp(0, 1),
                    color: isOverBudget
                        ? Theme.of(context).colorScheme.error
                        : Theme.of(context).colorScheme.primary,
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '${_currency.format(spent)} spent of ${_currency.format(_monthlyBudget)}',
                ),
                const SizedBox(height: 8),
                Text(
                  remaining >= 0
                      ? '${_currency.format(remaining)} remaining'
                      : '${_currency.format(remaining.abs())} over budget',
                  style: TextStyle(
                    color: isOverBudget
                        ? Theme.of(context).colorScheme.error
                        : Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (isOverBudget) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    'Warning: You have exceeded your monthly budget.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: _showBudgetInputDialog,
          icon: const Icon(Icons.edit_rounded),
          label: Text(_monthlyBudget > 0 ? 'Update Budget' : 'Set Budget'),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import 'data/expense_database.dart';
import 'models/expense.dart';
import 'screens/add_expense_screen.dart';
import 'screens/budget_screen.dart';
import 'screens/home_screen.dart';
import 'screens/reports_screen.dart';

/// Root app widget with Material 3 light/dark themes.
class SmartExpenseTrackerApp extends StatelessWidget {
  const SmartExpenseTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Expense Tracker',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.dark,
        ),
      ),
      home: const SmartExpenseShell(),
    );
  }
}

/// Hosts bottom navigation and keeps shared app state in one place.
class SmartExpenseShell extends StatefulWidget {
  const SmartExpenseShell({super.key});

  @override
  State<SmartExpenseShell> createState() => _SmartExpenseShellState();
}

class _SmartExpenseShellState extends State<SmartExpenseShell> {
  final ExpenseDatabase _database = ExpenseDatabase.instance;

  bool _isLoading = true;
  int _currentTabIndex = 0;
  List<Expense> _expenses = <Expense>[];

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  Future<void> _loadExpenses() async {
    setState(() {
      _isLoading = true;
    });

    await _database.seedSampleDataIfEmpty();
    final List<Expense> items = await _database.getAllExpenses();

    if (!mounted) {
      return;
    }

    setState(() {
      _expenses = items;
      _isLoading = false;
    });
  }

  Future<void> _openAddExpenseFromTab() async {
    final Expense? created = await Navigator.of(context).push<Expense>(
      MaterialPageRoute<Expense>(
        builder: (_) => const AddExpenseScreen(),
      ),
    );

    if (created == null) {
      return;
    }

    await _database.insertExpense(created);
    await _loadExpenses();

    if (!mounted) {
      return;
    }
    setState(() {
      _currentTabIndex = 0;
    });
  }

  Future<void> _editExpense(Expense expense) async {
    final Expense? updated = await Navigator.of(context).push<Expense>(
      MaterialPageRoute<Expense>(
        builder: (_) => AddExpenseScreen(initialExpense: expense),
      ),
    );

    if (updated == null) {
      return;
    }

    await _database.updateExpense(updated);
    await _loadExpenses();
  }

  Future<void> _deleteExpense(Expense expense) async {
    final int? id = expense.id;
    if (id == null) {
      return;
    }

    await _database.deleteExpense(id);
    await _loadExpenses();
  }

  void _onTabTapped(int index) {
    if (index == 1) {
      _openAddExpenseFromTab();
      return;
    }
    setState(() {
      _currentTabIndex = index;
    });
  }

  int get _activeContentIndex {
    switch (_currentTabIndex) {
      case 0:
        return 0; // Home
      case 2:
        return 1; // Budget
      case 3:
        return 2; // Reports
      default:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Expense Tracker'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : IndexedStack(
              index: _activeContentIndex,
              children: <Widget>[
                HomeScreen(
                  expenses: _expenses,
                  onEdit: _editExpense,
                  onDelete: _deleteExpense,
                ),
                BudgetScreen(expenses: _expenses),
                ReportsScreen(expenses: _expenses),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentTabIndex,
        destinations: const <Widget>[
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline_rounded),
            selectedIcon: Icon(Icons.add_circle_rounded),
            label: 'Add Expense',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet_rounded),
            label: 'Budget',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'Reports',
          ),
        ],
        onDestinationSelected: _onTabTapped,
      ),
    );
  }
}

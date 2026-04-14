import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/expense.dart';

/// Handles local SQLite storage for expense records.
class ExpenseDatabase {
  ExpenseDatabase._();

  static final ExpenseDatabase instance = ExpenseDatabase._();
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    final String dbPath = await getDatabasesPath();
    final String fullPath = p.join(dbPath, 'smart_expense_tracker.db');

    _database = await openDatabase(
      fullPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE expenses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            amount REAL NOT NULL,
            date TEXT NOT NULL,
            category TEXT NOT NULL
          )
        ''');
      },
    );

    return _database!;
  }

  Future<List<Expense>> getAllExpenses() async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      'expenses',
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(Expense.fromMap).toList();
  }

  Future<int> insertExpense(Expense expense) async {
    final Database db = await database;
    return db.insert('expenses', expense.toMap()..remove('id'));
  }

  Future<int> updateExpense(Expense expense) async {
    final Database db = await database;
    return db.update(
      'expenses',
      expense.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: <Object?>[expense.id],
    );
  }

  Future<int> deleteExpense(int id) async {
    final Database db = await database;
    return db.delete(
      'expenses',
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  /// Seeds a few entries when DB is empty, so charts are useful on first run.
  Future<void> seedSampleDataIfEmpty() async {
    final Database db = await database;
    final List<Map<String, Object?>> countRows = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM expenses',
    );
    final int count = (countRows.first['count'] as int?) ?? 0;

    if (count > 0) {
      return;
    }

    final DateTime now = DateTime.now();
    final List<Expense> samples = <Expense>[
      Expense(
        name: 'Lunch',
        amount: 12.5,
        date: now.subtract(const Duration(days: 0)),
        category: ExpenseCategory.food,
      ),
      Expense(
        name: 'Metro Pass',
        amount: 8.0,
        date: now.subtract(const Duration(days: 1)),
        category: ExpenseCategory.travel,
      ),
      Expense(
        name: 'Electricity Bill',
        amount: 42.75,
        date: now.subtract(const Duration(days: 3)),
        category: ExpenseCategory.bills,
      ),
      Expense(
        name: 'Shoes',
        amount: 59.99,
        date: now.subtract(const Duration(days: 9)),
        category: ExpenseCategory.shopping,
      ),
      Expense(
        name: 'Coffee',
        amount: 5.25,
        date: now.subtract(const Duration(days: 13)),
        category: ExpenseCategory.food,
      ),
      Expense(
        name: 'Parking',
        amount: 10.0,
        date: now.subtract(const Duration(days: 20)),
        category: ExpenseCategory.other,
      ),
    ];

    final Batch batch = db.batch();
    for (final Expense expense in samples) {
      batch.insert('expenses', expense.toMap()..remove('id'));
    }
    await batch.commit(noResult: true);
  }
}

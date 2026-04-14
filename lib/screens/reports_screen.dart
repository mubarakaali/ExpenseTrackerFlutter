import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/expense.dart';

enum TrendPeriod { weekly, monthly }

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key, required this.expenses});

  final List<Expense> expenses;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  TrendPeriod _trendPeriod = TrendPeriod.weekly;

  @override
  Widget build(BuildContext context) {
    final Map<ExpenseCategory, double> categoryTotals =
        _buildCategoryTotals(widget.expenses);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      children: <Widget>[
        Text('Reports', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        Text('Spending by category', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        SizedBox(height: 260, child: _buildPieChart(context, categoryTotals)),
        const SizedBox(height: 20),
        Row(
          children: <Widget>[
            Text('Spending trend', style: Theme.of(context).textTheme.titleMedium),
            const Spacer(),
            SegmentedButton<TrendPeriod>(
              segments: const <ButtonSegment<TrendPeriod>>[
                ButtonSegment<TrendPeriod>(
                  value: TrendPeriod.weekly,
                  label: Text('Weekly'),
                ),
                ButtonSegment<TrendPeriod>(
                  value: TrendPeriod.monthly,
                  label: Text('Monthly'),
                ),
              ],
              selected: <TrendPeriod>{_trendPeriod},
              onSelectionChanged: (Set<TrendPeriod> value) {
                setState(() {
                  _trendPeriod = value.first;
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 280,
          child: _buildTrendBarChart(context, widget.expenses, _trendPeriod),
        ),
      ],
    );
  }

  Map<ExpenseCategory, double> _buildCategoryTotals(List<Expense> expenses) {
    final Map<ExpenseCategory, double> totals = <ExpenseCategory, double>{};
    for (final ExpenseCategory category in ExpenseCategory.values) {
      totals[category] = 0;
    }
    for (final Expense expense in expenses) {
      totals[expense.category] = (totals[expense.category] ?? 0) + expense.amount;
    }
    return totals;
  }

  Widget _buildPieChart(
    BuildContext context,
    Map<ExpenseCategory, double> categoryTotals,
  ) {
    final List<MapEntry<ExpenseCategory, double>> nonZero = categoryTotals.entries
        .where((MapEntry<ExpenseCategory, double> entry) => entry.value > 0)
        .toList();

    if (nonZero.isEmpty) {
      return const Center(child: Text('Add expenses to see category distribution.'));
    }

    final double sum = nonZero.fold(0, (double acc, entry) => acc + entry.value);
    final NumberFormat compact = NumberFormat.compactCurrency(symbol: '\$');

    return Row(
      children: <Widget>[
        Expanded(
          flex: 5,
          child: PieChart(
            PieChartData(
              centerSpaceRadius: 34,
              sectionsSpace: 2,
              sections: nonZero.map((MapEntry<ExpenseCategory, double> entry) {
                final double percentage = (entry.value / max(sum, 0.001)) * 100;
                return PieChartSectionData(
                  color: entry.key.color,
                  value: entry.value,
                  title: '${percentage.toStringAsFixed(0)}%',
                  radius: 82,
                  titleStyle: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        Expanded(
          flex: 4,
          child: ListView(
            physics: const NeverScrollableScrollPhysics(),
            children: nonZero.map((MapEntry<ExpenseCategory, double> entry) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: <Widget>[
                    Icon(entry.key.icon, size: 18, color: entry.key.color),
                    const SizedBox(width: 6),
                    Expanded(child: Text(entry.key.label)),
                    Text(compact.format(entry.value)),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildTrendBarChart(
    BuildContext context,
    List<Expense> expenses,
    TrendPeriod period,
  ) {
    final List<_TrendPoint> points = period == TrendPeriod.weekly
        ? _buildWeeklyPoints(expenses)
        : _buildMonthlyPoints(expenses);

    if (points.every((point) => point.total == 0)) {
      return const Center(child: Text('Add expenses to see spending trend.'));
    }

    final double maxY = points
            .map((point) => point.total)
            .reduce((double a, double b) => a > b ? a : b) *
        1.2;

    return BarChart(
      BarChartData(
        maxY: max(maxY, 10),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 42,
              getTitlesWidget: (double value, TitleMeta meta) {
                return Text(value.toStringAsFixed(0));
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (double value, TitleMeta meta) {
                final int index = value.toInt();
                if (index < 0 || index >= points.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(points[index].label),
                );
              },
            ),
          ),
        ),
        gridData: const FlGridData(show: true),
        borderData: FlBorderData(show: false),
        barGroups: points.asMap().entries.map((entry) {
          return BarChartGroupData(
            x: entry.key,
            barRods: <BarChartRodData>[
              BarChartRodData(
                toY: entry.value.total,
                color: Theme.of(context).colorScheme.primary,
                width: 16,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  List<_TrendPoint> _buildWeeklyPoints(List<Expense> expenses) {
    final DateTime now = DateTime.now();
    final DateTime weekStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));

    return List<_TrendPoint>.generate(7, (int index) {
      final DateTime day = weekStart.add(Duration(days: index));
      final double total = expenses
          .where((Expense e) => _isSameDate(e.date, day))
          .fold(0, (double sum, Expense e) => sum + e.amount);
      final String label = DateFormat.E().format(day).substring(0, 1);
      return _TrendPoint(label: label, total: total);
    });
  }

  List<_TrendPoint> _buildMonthlyPoints(List<Expense> expenses) {
    final DateTime now = DateTime.now();
    return List<_TrendPoint>.generate(6, (int index) {
      final DateTime monthDate = DateTime(now.year, now.month - (5 - index), 1);
      final double total = expenses.where((Expense e) {
        return e.date.year == monthDate.year && e.date.month == monthDate.month;
      }).fold(0, (double sum, Expense e) => sum + e.amount);

      final String label = DateFormat.MMM().format(monthDate);
      return _TrendPoint(label: label, total: total);
    });
  }

  bool _isSameDate(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

class _TrendPoint {
  const _TrendPoint({required this.label, required this.total});

  final String label;
  final double total;
}

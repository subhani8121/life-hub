import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

import '../../../core/models/expense_item.dart';
import '../../../core/storage/local_storage.dart';
import '../../../core/widgets/feature_header_card.dart';
import '../../quick_add/presentation/quick_add_sheets.dart';

enum _SpendingBulkAction { clearToday, clearAll }

class SpendingScreen extends StatelessWidget {
  const SpendingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AnimatedBuilder(
      animation: LocalStorage.expensesBox.listenable(),
      builder: (context, _) {
        final DateTime now = DateTime.now();
        final DateTime monthStart = DateTime(now.year, now.month, 1);
        final DateTime todayStart = DateTime(now.year, now.month, now.day);
        final DateTime tomorrowStart = todayStart.add(const Duration(days: 1));

        final expenses = LocalStorage.readExpenses();
        final double monthTotal = expenses
            .where((expense) => !expense.createdAt.isBefore(monthStart))
            .fold<double>(0, (sum, expense) => sum + expense.amount);
        final double todayTotal = expenses
            .where(
              (expense) =>
                  !expense.createdAt.isBefore(todayStart) &&
                  expense.createdAt.isBefore(tomorrowStart),
            )
            .fold<double>(0, (sum, expense) => sum + expense.amount);

        return Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: FeatureHeaderCard(
                icon: Icons.account_balance_wallet_rounded,
                title: 'Spending',
                subtitle: 'Log daily spend and watch your trend.',
                stats: <FeatureStatItem>[
                  FeatureStatItem(
                    label: 'Today',
                    value: 'Rs ${todayTotal.toStringAsFixed(0)}',
                  ),
                  FeatureStatItem(
                    label: 'This Month',
                    value: 'Rs ${monthTotal.toStringAsFixed(0)}',
                  ),
                  FeatureStatItem(
                    label: 'Entries',
                    value: '${expenses.length}',
                  ),
                ],
                primaryActionLabel: 'Add expense',
                primaryActionIcon: Icons.add_card_rounded,
                onPrimaryAction: () => showAddExpenseSheet(context),
                secondaryAction: PopupMenuButton<_SpendingBulkAction>(
                  tooltip: 'Spending actions',
                  icon: const Icon(Icons.more_horiz_rounded),
                  onSelected: (action) =>
                      _handleBulkAction(context, action, expenses),
                  itemBuilder: (context) =>
                      const <PopupMenuEntry<_SpendingBulkAction>>[
                        PopupMenuItem<_SpendingBulkAction>(
                          value: _SpendingBulkAction.clearToday,
                          child: Text('Clear today expenses'),
                        ),
                        PopupMenuItem<_SpendingBulkAction>(
                          value: _SpendingBulkAction.clearAll,
                          child: Text('Clear all expenses'),
                        ),
                      ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _SpendingSummaryCard(
                      label: 'Today',
                      subtitle: 'Current day total',
                      value: 'Rs ${todayTotal.toStringAsFixed(0)}',
                      icon: Icons.today_rounded,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SpendingSummaryCard(
                      label: 'This month',
                      subtitle: 'Month-to-date spend',
                      value: 'Rs ${monthTotal.toStringAsFixed(0)}',
                      icon: Icons.calendar_month_rounded,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: expenses.isEmpty
                  ? const Center(
                      child: Text('No expenses yet. Add your first entry.'),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      itemCount: expenses.length,
                      separatorBuilder: (_, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final expense = expenses[index];
                        final colorScheme = Theme.of(context).colorScheme;
                        final Color tone = expense.amount >= 1000
                            ? colorScheme.secondary
                            : colorScheme.primary;
                        return Dismissible(
                          key: ValueKey(expense.id),
                          direction: DismissDirection.endToStart,
                          background: const _DeleteBackground(),
                          onDismissed: (_) => _deleteExpense(context, expense),
                          child: Card(
                            clipBehavior: Clip.antiAlias,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: <Color>[
                                    colorScheme.surface,
                                    tone.withValues(alpha: 0.12),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.fromLTRB(
                                  12,
                                  6,
                                  8,
                                  6,
                                ),
                                leading: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    color: colorScheme.primaryContainer
                                        .withValues(alpha: 0.85),
                                  ),
                                  child: Icon(
                                    Icons.receipt_long_outlined,
                                    color: colorScheme.onPrimaryContainer,
                                  ),
                                ),
                                title: Text(
                                  expense.category,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  '${DateFormat('EEE, d MMM').format(expense.createdAt)} ${expense.note.isEmpty ? '' : '- ${expense.note}'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Text(
                                      'Rs ${expense.amount.toStringAsFixed(0)}',
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Edit expense',
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () => showEditExpenseSheet(
                                        context,
                                        expense,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteExpense(BuildContext context, ExpenseItem expense) async {
    final messenger = ScaffoldMessenger.of(context);
    await LocalStorage.deleteExpense(expense.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Deleted ${expense.category} (Rs ${expense.amount.toStringAsFixed(0)})',
          ),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => LocalStorage.upsertExpense(expense),
          ),
        ),
      );
  }

  Future<void> _handleBulkAction(
    BuildContext context,
    _SpendingBulkAction action,
    List<ExpenseItem> expenses,
  ) async {
    switch (action) {
      case _SpendingBulkAction.clearToday:
        return _clearToday(context, expenses);
      case _SpendingBulkAction.clearAll:
        return _clearAll(context, expenses);
    }
  }

  Future<void> _clearToday(
    BuildContext context,
    List<ExpenseItem> expenses,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final DateTime now = DateTime.now();
    final DateTime todayStart = DateTime(now.year, now.month, now.day);
    final DateTime tomorrowStart = todayStart.add(const Duration(days: 1));

    final todayExpenses = expenses
        .where(
          (expense) =>
              !expense.createdAt.isBefore(todayStart) &&
              expense.createdAt.isBefore(tomorrowStart),
        )
        .toList();

    if (todayExpenses.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No expenses found for today.')),
      );
      return;
    }

    await Future.wait(
      todayExpenses.map((expense) => LocalStorage.deleteExpense(expense.id)),
    );

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Cleared ${todayExpenses.length} expenses from today'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              for (final expense in todayExpenses) {
                LocalStorage.upsertExpense(expense);
              }
            },
          ),
        ),
      );
  }

  Future<void> _clearAll(
    BuildContext context,
    List<ExpenseItem> expenses,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    if (expenses.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No expenses to clear.')),
      );
      return;
    }

    final shouldDelete =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: const Text('Clear all expenses?'),
              content: Text('This will remove ${expenses.length} entries.'),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('Clear'),
                ),
              ],
            );
          },
        ) ??
        false;
    if (!shouldDelete) return;

    final removedExpenses = List<ExpenseItem>.from(expenses);
    await Future.wait(
      removedExpenses.map((expense) => LocalStorage.deleteExpense(expense.id)),
    );

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Cleared ${removedExpenses.length} expenses'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              for (final expense in removedExpenses) {
                LocalStorage.upsertExpense(expense);
              }
            },
          ),
        ),
      );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[
            colorScheme.errorContainer,
            colorScheme.error.withValues(alpha: 0.6),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        Icons.delete_outline_rounded,
        color: colorScheme.onErrorContainer,
      ),
    );
  }
}

class _SpendingSummaryCard extends StatelessWidget {
  const _SpendingSummaryCard({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.icon,
  });

  final String label;
  final String subtitle;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[
              colorScheme.surface,
              colorScheme.tertiaryContainer.withValues(alpha: 0.2),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(icon, size: 18, color: colorScheme.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

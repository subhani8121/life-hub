import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

import '../../../core/storage/local_storage.dart';
import '../widgets/life_progress_card.dart';
import '../widgets/today_section_card.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final Listenable dashboardListenable = Listenable.merge(<Listenable>[
      LocalStorage.tasksBox.listenable(),
      LocalStorage.habitsBox.listenable(),
      LocalStorage.expensesBox.listenable(),
      LocalStorage.remindersBox.listenable(),
    ]);

    return AnimatedBuilder(
      animation: dashboardListenable,
      builder: (context, _) {
        final DateTime now = DateTime.now();
        final DateTime todayStart = DateTime(now.year, now.month, now.day);
        final DateTime tomorrowStart = todayStart.add(const Duration(days: 1));

        final tasks = LocalStorage.readTasks();
        final habits = LocalStorage.readHabits();
        final expenses = LocalStorage.readExpenses();
        final reminders = LocalStorage.readReminders();

        final int completedTasks = tasks
            .where((task) => task.isCompleted)
            .length;
        final int activeTasks = tasks.length - completedTasks;
        final int tasksDueToday = tasks
            .where(
              (task) =>
                  !task.isCompleted &&
                  !task.dueDate.isBefore(todayStart) &&
                  task.dueDate.isBefore(tomorrowStart),
            )
            .length;
        final int overdueTasks = tasks
            .where(
              (task) => !task.isCompleted && task.dueDate.isBefore(todayStart),
            )
            .length;

        final int completedHabits = habits
            .where((habit) => habit.completedToday)
            .length;
        final int totalHabits = habits.length;
        final int bestStreak = habits.fold<int>(
          0,
          (maxValue, habit) => math.max(maxValue, habit.currentStreak),
        );
        final int streakTotal = habits.fold<int>(
          0,
          (sum, habit) => sum + habit.currentStreak,
        );

        final double todaySpending = expenses
            .where(
              (expense) =>
                  !expense.createdAt.isBefore(todayStart) &&
                  expense.createdAt.isBefore(tomorrowStart),
            )
            .fold<double>(0, (sum, expense) => sum + expense.amount);

        final pendingReminders = reminders.where(
          (reminder) => !reminder.isDone,
        );
        final int pendingCount = pendingReminders.length;
        final DateTime? nextReminderTime = pendingReminders.isEmpty
            ? null
            : pendingReminders.first.scheduledAt;
        final int completedReminders = reminders
            .where((reminder) => reminder.isDone)
            .length;

        final int tasksScore = _ratioScore(completedTasks, tasks.length);
        final int habitsScore = _ratioScore(completedHabits, totalHabits);
        final remindersInScope = reminders.where(
          (reminder) => !reminder.scheduledAt.isAfter(tomorrowStart),
        );
        final int remindersDoneInScope = remindersInScope
            .where((reminder) => reminder.isDone)
            .length;
        final int remindersScore = _ratioScore(
          remindersDoneInScope,
          remindersInScope.length,
          neutral: 80,
        );
        final int spendingScore = _spendingHealthScore(todaySpending);

        final int lifeScore = _lifeScore(
          tasksScore: tasksScore,
          habitsScore: habitsScore,
          remindersScore: remindersScore,
          spendingScore: spendingScore,
        );

        final int totalXp =
            (completedTasks * 20) +
            (completedReminders * 15) +
            (streakTotal * 3) +
            (completedHabits * 10);

        const int xpPerLevel = 120;
        final int level = (totalXp ~/ xpPerLevel) + 1;
        final int xpIntoLevel = totalXp % xpPerLevel;
        final ColorScheme colorScheme = Theme.of(context).colorScheme;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          children: <Widget>[
            _StaggeredReveal(
              delayMs: 0,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                  ),
                  gradient: LinearGradient(
                    colors: <Color>[
                      colorScheme.primaryContainer.withValues(alpha: 0.42),
                      colorScheme.secondaryContainer.withValues(alpha: 0.25),
                      colorScheme.surface.withValues(alpha: 0.95),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Today Dashboard',
                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('EEEE, d MMM').format(now),
                      style: textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        _HeroStatPill(
                          label: 'Active Tasks',
                          value: '$activeTasks',
                        ),
                        _HeroStatPill(
                          label: 'Habit Checks',
                          value: '$completedHabits/$totalHabits',
                        ),
                        _HeroStatPill(
                          label: 'Pending Reminders',
                          value: '$pendingCount',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            _StaggeredReveal(
              delayMs: 90,
              child: LifeProgressCard(
                lifeScore: lifeScore,
                level: level,
                levelTitle: _levelTitle(level),
                totalXp: totalXp,
                xpIntoLevel: xpIntoLevel,
                xpPerLevel: xpPerLevel,
                tasksScore: tasksScore,
                habitsScore: habitsScore,
                remindersScore: remindersScore,
                spendingScore: spendingScore,
              ),
            ),
            const SizedBox(height: 12),
            _StaggeredReveal(
              delayMs: 140,
              child: TodaySectionCard(
                icon: Icons.checklist_rounded,
                title: 'Tasks',
                subtitle: '$tasksDueToday due today - $overdueTasks overdue',
                value: '$activeTasks',
              ),
            ),
            const SizedBox(height: 12),
            _StaggeredReveal(
              delayMs: 190,
              child: TodaySectionCard(
                icon: Icons.local_fire_department_rounded,
                title: 'Habits',
                subtitle:
                    '$completedHabits/$totalHabits completed - best $bestStreak',
                value: totalHabits == 0
                    ? '0%'
                    : '${((completedHabits / totalHabits) * 100).round()}%',
              ),
            ),
            const SizedBox(height: 12),
            _StaggeredReveal(
              delayMs: 240,
              child: TodaySectionCard(
                icon: Icons.account_balance_wallet_rounded,
                title: 'Spending',
                subtitle: 'Today total across all categories',
                value: 'Rs ${todaySpending.toStringAsFixed(0)}',
              ),
            ),
            const SizedBox(height: 12),
            _StaggeredReveal(
              delayMs: 290,
              child: TodaySectionCard(
                icon: Icons.notifications_active_rounded,
                title: 'Reminders',
                subtitle: nextReminderTime == null
                    ? 'No pending reminders'
                    : 'Next ${DateFormat('EEE hh:mm a').format(nextReminderTime)}',
                value: '$pendingCount',
              ),
            ),
            const SizedBox(height: 16),
            _StaggeredReveal(
              delayMs: 340,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'This week focus',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Push your Life Score above 80 to level up faster.',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

int _ratioScore(int done, int total, {int neutral = 75}) {
  if (total <= 0) {
    return neutral;
  }
  final int score = ((done / total) * 100).round();
  return score.clamp(0, 100).toInt();
}

int _spendingHealthScore(double todaySpending, {double dailyBudget = 800}) {
  if (todaySpending <= dailyBudget) {
    return 100;
  }

  final overRatio = (todaySpending - dailyBudget) / dailyBudget;
  final penalty = (overRatio * 100).round();
  final score = 100 - penalty;
  return score.clamp(0, 100).toInt();
}

int _lifeScore({
  required int tasksScore,
  required int habitsScore,
  required int remindersScore,
  required int spendingScore,
}) {
  final weighted =
      (tasksScore * 0.40) +
      (habitsScore * 0.25) +
      (remindersScore * 0.20) +
      (spendingScore * 0.15);
  return weighted.round().clamp(0, 100).toInt();
}

String _levelTitle(int level) {
  if (level >= 10) return 'Legend';
  if (level >= 6) return 'Focused';
  if (level >= 3) return 'Consistent';
  return 'Starter';
}

class _HeroStatPill extends StatelessWidget {
  const _HeroStatPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: colorScheme.surface.withValues(alpha: 0.82),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            '$label: ',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _StaggeredReveal extends StatelessWidget {
  const _StaggeredReveal({required this.delayMs, required this.child});

  final int delayMs;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const int totalMs = 900;
    final double begin = (delayMs / totalMs).clamp(0.0, 0.8);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: totalMs),
      curve: Interval(begin, 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, (1 - value) * 24),
          child: Opacity(opacity: value.clamp(0, 1).toDouble(), child: child),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/models/habit_item.dart';
import '../../../core/storage/local_storage.dart';
import '../../../core/widgets/feature_header_card.dart';
import '../../quick_add/presentation/quick_add_sheets.dart';

enum _HabitBulkAction { markAllDoneToday, resetTodayChecks }

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: LocalStorage.habitsBox.listenable(),
      builder: (context, _) {
        final habits = LocalStorage.readHabits();
        final int completedTodayCount = habits
            .where((habit) => habit.completedToday)
            .length;
        final int bestStreak = habits.fold<int>(
          0,
          (currentMax, habit) => habit.currentStreak > currentMax
              ? habit.currentStreak
              : currentMax,
        );

        return Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: FeatureHeaderCard(
                icon: Icons.local_fire_department_rounded,
                title: 'Habits',
                subtitle: 'Build consistency one check-in at a time.',
                stats: <FeatureStatItem>[
                  FeatureStatItem(
                    label: 'Checked',
                    value: '$completedTodayCount/${habits.length}',
                  ),
                  FeatureStatItem(label: 'Best Streak', value: '$bestStreak'),
                  FeatureStatItem(label: 'Habits', value: '${habits.length}'),
                ],
                primaryActionLabel: 'Add habit',
                primaryActionIcon: Icons.add_circle_outline_rounded,
                onPrimaryAction: () => showAddHabitSheet(context),
                secondaryAction: PopupMenuButton<_HabitBulkAction>(
                  tooltip: 'Habit actions',
                  icon: const Icon(Icons.more_horiz_rounded),
                  onSelected: (action) =>
                      _handleBulkAction(context, action, habits),
                  itemBuilder: (context) =>
                      const <PopupMenuEntry<_HabitBulkAction>>[
                        PopupMenuItem<_HabitBulkAction>(
                          value: _HabitBulkAction.markAllDoneToday,
                          child: Text('Mark all done today'),
                        ),
                        PopupMenuItem<_HabitBulkAction>(
                          value: _HabitBulkAction.resetTodayChecks,
                          child: Text('Reset today checks'),
                        ),
                      ],
                ),
              ),
            ),
            Expanded(
              child: habits.isEmpty
                  ? const Center(
                      child: Text('No habits yet. Add your first habit.'),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      itemCount: habits.length,
                      separatorBuilder: (_, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final habit = habits[index];
                        final colorScheme = Theme.of(context).colorScheme;
                        final Color tone = habit.completedToday
                            ? colorScheme.tertiary
                            : colorScheme.primary;
                        return Dismissible(
                          key: ValueKey(habit.id),
                          direction: DismissDirection.endToStart,
                          background: const _DeleteBackground(),
                          onDismissed: (_) => _deleteHabit(context, habit),
                          child: Card(
                            clipBehavior: Clip.antiAlias,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: <Color>[
                                    colorScheme.surface,
                                    tone.withValues(alpha: 0.14),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              child: SwitchListTile(
                                value: habit.completedToday,
                                onChanged: (value) async {
                                  await LocalStorage.upsertHabit(
                                    _applyHabitCheckIn(habit, checked: value),
                                  );
                                },
                                contentPadding: const EdgeInsets.fromLTRB(
                                  12,
                                  4,
                                  8,
                                  4,
                                ),
                                title: Text(
                                  habit.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  'Target ${habit.targetPerWeek}/week - streak ${habit.currentStreak}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                secondary: IconButton(
                                  tooltip: 'Edit habit',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () =>
                                      showEditHabitSheet(context, habit),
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

  Future<void> _deleteHabit(BuildContext context, HabitItem habit) async {
    final messenger = ScaffoldMessenger.of(context);
    await LocalStorage.deleteHabit(habit.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted "${habit.name}"'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => LocalStorage.upsertHabit(habit),
          ),
        ),
      );
  }

  Future<void> _handleBulkAction(
    BuildContext context,
    _HabitBulkAction action,
    List<HabitItem> habits,
  ) async {
    switch (action) {
      case _HabitBulkAction.markAllDoneToday:
        return _markAllDoneToday(context, habits);
      case _HabitBulkAction.resetTodayChecks:
        return _resetTodayChecks(context, habits);
    }
  }

  Future<void> _markAllDoneToday(
    BuildContext context,
    List<HabitItem> habits,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final targetHabits = habits
        .where((habit) => !habit.completedToday)
        .toList();
    if (targetHabits.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('All habits are already done today.')),
      );
      return;
    }

    final previousValues = Map<String, HabitItem>.fromEntries(
      targetHabits.map((habit) => MapEntry(habit.id, habit)),
    );
    final DateTime now = DateTime.now();

    await Future.wait(
      targetHabits.map(
        (habit) => LocalStorage.upsertHabit(
          _applyHabitCheckIn(habit, checked: true, now: now),
        ),
      ),
    );

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${targetHabits.length} habits marked done'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              for (final oldHabit in previousValues.values) {
                LocalStorage.upsertHabit(oldHabit);
              }
            },
          ),
        ),
      );
  }

  Future<void> _resetTodayChecks(
    BuildContext context,
    List<HabitItem> habits,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final targetHabits = habits.where((habit) => habit.completedToday).toList();
    if (targetHabits.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No habit is checked today.')),
      );
      return;
    }

    final previousValues = Map<String, HabitItem>.fromEntries(
      targetHabits.map((habit) => MapEntry(habit.id, habit)),
    );

    await Future.wait(
      targetHabits.map(
        (habit) =>
            LocalStorage.upsertHabit(habit.copyWith(completedToday: false)),
      ),
    );

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Reset ${targetHabits.length} habit checks'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              for (final oldHabit in previousValues.values) {
                LocalStorage.upsertHabit(oldHabit);
              }
            },
          ),
        ),
      );
  }
}

HabitItem _applyHabitCheckIn(
  HabitItem habit, {
  required bool checked,
  DateTime? now,
}) {
  if (!checked) {
    return habit.copyWith(completedToday: false);
  }

  final DateTime currentNow = now ?? DateTime.now();
  final bool alreadyCountedToday = _isSameDay(habit.lastCheckInAt, currentNow);
  if (alreadyCountedToday) {
    return habit.copyWith(completedToday: true);
  }

  return habit.copyWith(
    completedToday: true,
    currentStreak: habit.currentStreak + 1,
    lastCheckInAt: currentNow,
  );
}

bool _isSameDay(DateTime? a, DateTime b) {
  if (a == null) return false;
  return a.year == b.year && a.month == b.month && a.day == b.day;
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

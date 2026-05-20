import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

import '../../../core/models/task_item.dart';
import '../../../core/storage/local_storage.dart';
import '../../../core/widgets/feature_header_card.dart';
import '../../quick_add/presentation/quick_add_sheets.dart';

enum _TaskFilter { all, active, completed }

enum _TaskBulkAction { markAllDone, clearCompleted }

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  _TaskFilter _filter = _TaskFilter.active;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AnimatedBuilder(
      animation: LocalStorage.tasksBox.listenable(),
      builder: (context, _) {
        final tasks = LocalStorage.readTasks();
        final activeTasks = tasks.where((task) => !task.isCompleted).toList();
        final completedTasks = tasks.where((task) => task.isCompleted).toList();
        final visibleTasks = _visibleTasks(tasks);
        final DateTime now = DateTime.now();
        final DateTime todayStart = DateTime(now.year, now.month, now.day);
        final DateTime tomorrowStart = todayStart.add(const Duration(days: 1));
        final int dueTodayCount = activeTasks
            .where(
              (task) =>
                  !task.dueDate.isBefore(todayStart) &&
                  task.dueDate.isBefore(tomorrowStart),
            )
            .length;

        return Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: FeatureHeaderCard(
                icon: Icons.checklist_rounded,
                title: 'Tasks',
                subtitle: 'Plan, complete, and clean up tasks quickly.',
                stats: <FeatureStatItem>[
                  FeatureStatItem(
                    label: 'Active',
                    value: '${activeTasks.length}',
                  ),
                  FeatureStatItem(
                    label: 'Done',
                    value: '${completedTasks.length}',
                  ),
                  FeatureStatItem(label: 'Due Today', value: '$dueTodayCount'),
                ],
                primaryActionLabel: 'Add task',
                primaryActionIcon: Icons.add_task_rounded,
                onPrimaryAction: () => showAddTaskSheet(context),
                secondaryAction: PopupMenuButton<_TaskBulkAction>(
                  tooltip: 'Task actions',
                  icon: const Icon(Icons.more_horiz_rounded),
                  onSelected: (action) =>
                      _handleBulkAction(action, activeTasks, completedTasks),
                  itemBuilder: (context) => <PopupMenuEntry<_TaskBulkAction>>[
                    const PopupMenuItem<_TaskBulkAction>(
                      value: _TaskBulkAction.markAllDone,
                      child: Text('Mark all active done'),
                    ),
                    const PopupMenuItem<_TaskBulkAction>(
                      value: _TaskBulkAction.clearCompleted,
                      child: Text('Clear completed tasks'),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.touch_app_rounded,
                      size: 16,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Tip: long-press a task for quick edit.',
                        style: textTheme.bodySmall,
                      ),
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
                    child: _CountCard(
                      label: 'Active',
                      value: '${activeTasks.length}',
                      icon: Icons.pending_actions_rounded,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _CountCard(
                      label: 'Done',
                      value: '${completedTasks.length}',
                      icon: Icons.verified_rounded,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: SegmentedButton<_TaskFilter>(
                segments: const <ButtonSegment<_TaskFilter>>[
                  ButtonSegment<_TaskFilter>(
                    value: _TaskFilter.active,
                    label: Text('Active'),
                    icon: Icon(Icons.pending_actions_rounded),
                  ),
                  ButtonSegment<_TaskFilter>(
                    value: _TaskFilter.completed,
                    label: Text('Done'),
                    icon: Icon(Icons.done_all_rounded),
                  ),
                  ButtonSegment<_TaskFilter>(
                    value: _TaskFilter.all,
                    label: Text('All'),
                    icon: Icon(Icons.view_list_rounded),
                  ),
                ],
                selected: <_TaskFilter>{_filter},
                onSelectionChanged: (selection) {
                  setState(() => _filter = selection.first);
                },
              ),
            ),
            Expanded(
              child: visibleTasks.isEmpty
                  ? _TaskEmptyState(filter: _filter)
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: visibleTasks.length,
                      separatorBuilder: (_, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final task = visibleTasks[index];
                        return Dismissible(
                          key: ValueKey(task.id),
                          direction: DismissDirection.endToStart,
                          background: const _DeleteBackground(),
                          confirmDismiss: (_) => _confirmDelete(context, task),
                          onDismissed: (_) => _deleteTask(task),
                          child: _TaskTile(
                            task: task,
                            onChanged: (value) => LocalStorage.upsertTask(
                              task.copyWith(isCompleted: value ?? false),
                            ),
                            onEdit: () => showEditTaskSheet(context, task),
                            onLongPress: () => showEditTaskSheet(context, task),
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

  List<TaskItem> _visibleTasks(List<TaskItem> tasks) {
    switch (_filter) {
      case _TaskFilter.active:
        return tasks.where((task) => !task.isCompleted).toList();
      case _TaskFilter.completed:
        return tasks.where((task) => task.isCompleted).toList();
      case _TaskFilter.all:
        return tasks;
    }
  }

  Future<bool?> _confirmDelete(BuildContext context, TaskItem task) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete task?'),
          content: Text('This will remove "${task.title}".'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteTask(TaskItem task) async {
    await LocalStorage.deleteTask(task.id);
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted "${task.title}"'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => LocalStorage.upsertTask(task),
          ),
        ),
      );
  }

  Future<void> _handleBulkAction(
    _TaskBulkAction action,
    List<TaskItem> activeTasks,
    List<TaskItem> completedTasks,
  ) async {
    switch (action) {
      case _TaskBulkAction.markAllDone:
        return _markAllActiveDone(activeTasks);
      case _TaskBulkAction.clearCompleted:
        return _clearCompletedTasks(completedTasks);
    }
  }

  Future<void> _markAllActiveDone(List<TaskItem> activeTasks) async {
    if (activeTasks.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No active tasks to mark.')));
      return;
    }

    await Future.wait(
      activeTasks.map(
        (task) => LocalStorage.upsertTask(task.copyWith(isCompleted: true)),
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${activeTasks.length} tasks marked as done')),
    );
  }

  Future<void> _clearCompletedTasks(List<TaskItem> completedTasks) async {
    if (completedTasks.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No completed tasks to clear.')),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final shouldDelete =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: const Text('Clear completed tasks?'),
              content: Text(
                'This will remove ${completedTasks.length} completed tasks.',
              ),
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

    final removedTasks = List<TaskItem>.from(completedTasks);
    await Future.wait(
      removedTasks.map((task) => LocalStorage.deleteTask(task.id)),
    );

    if (!mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Cleared ${removedTasks.length} completed tasks'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              for (final task in removedTasks) {
                LocalStorage.upsertTask(task);
              }
            },
          ),
        ),
      );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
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
              colorScheme.primaryContainer.withValues(alpha: 0.2),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(12),
        child: Row(
          children: <Widget>[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: colorScheme.primaryContainer.withValues(alpha: 0.85),
              ),
              child: Icon(
                icon,
                size: 18,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(label, style: textTheme.bodyMedium)),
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

class _TaskTile extends StatelessWidget {
  const _TaskTile({
    required this.task,
    required this.onChanged,
    required this.onEdit,
    required this.onLongPress,
  });

  final TaskItem task;
  final ValueChanged<bool?> onChanged;
  final VoidCallback onEdit;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final DateTime todayStart = DateTime.now();
    final DateTime dueDateOnly = DateTime(
      task.dueDate.year,
      task.dueDate.month,
      task.dueDate.day,
    );
    final DateTime nowDateOnly = DateTime(
      todayStart.year,
      todayStart.month,
      todayStart.day,
    );

    final bool isOverdue =
        !task.isCompleted && dueDateOnly.isBefore(nowDateOnly);
    final bool isToday = dueDateOnly == nowDateOnly;
    final bool hasCustomTime =
        task.dueDate.hour != 0 || task.dueDate.minute != 0;
    final String dueLabel = hasCustomTime
        ? DateFormat('EEE, d MMM hh:mm a').format(task.dueDate)
        : DateFormat('EEE, d MMM').format(task.dueDate);
    final Widget? statusChip = isOverdue
        ? _StatusChip(
            label: 'Overdue',
            color: Theme.of(context).colorScheme.errorContainer,
            textColor: Theme.of(context).colorScheme.onErrorContainer,
          )
        : isToday && !task.isCompleted
        ? _StatusChip(
            label: 'Today',
            color: Theme.of(context).colorScheme.secondaryContainer,
            textColor: Theme.of(context).colorScheme.onSecondaryContainer,
          )
        : task.isCompleted
        ? _StatusChip(
            label: 'Completed',
            color: Theme.of(context).colorScheme.tertiaryContainer,
            textColor: Theme.of(context).colorScheme.onTertiaryContainer,
          )
        : null;

    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final Color tone = isOverdue
        ? colorScheme.error
        : task.isCompleted
        ? colorScheme.tertiary
        : isToday
        ? colorScheme.secondary
        : colorScheme.primary;

    return GestureDetector(
      onLongPress: onLongPress,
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
          child: CheckboxListTile(
            value: task.isCompleted,
            onChanged: onChanged,
            contentPadding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
            title: Text(
              task.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleMedium?.copyWith(
                decoration: task.isCompleted
                    ? TextDecoration.lineThrough
                    : null,
                color: task.isCompleted ? colorScheme.onSurfaceVariant : null,
              ),
            ),
            subtitle: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Due $dueLabel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (statusChip != null) ...<Widget>[
                  const SizedBox(width: 8),
                  statusChip,
                ],
              ],
            ),
            secondary: IconButton(
              tooltip: 'Edit task',
              icon: const Icon(Icons.edit_outlined),
              onPressed: onEdit,
            ),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.color,
    required this.textColor,
  });

  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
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

class _TaskEmptyState extends StatelessWidget {
  const _TaskEmptyState({required this.filter});

  final _TaskFilter filter;

  @override
  Widget build(BuildContext context) {
    final String message;
    switch (filter) {
      case _TaskFilter.active:
        message = 'No active tasks. Nice work.';
      case _TaskFilter.completed:
        message = 'No completed tasks yet.';
      case _TaskFilter.all:
        message = 'No tasks yet. Add your first task.';
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

import '../../../core/models/reminder_item.dart';
import '../../../core/storage/local_storage.dart';
import '../../../core/widgets/feature_header_card.dart';
import '../../quick_add/presentation/quick_add_sheets.dart';

enum _ReminderBulkAction { markAllDone, clearDone }

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: LocalStorage.remindersBox.listenable(),
      builder: (context, _) {
        final reminders = LocalStorage.readReminders();
        final DateTime now = DateTime.now();
        final DateTime todayStart = DateTime(now.year, now.month, now.day);
        final DateTime tomorrowStart = todayStart.add(const Duration(days: 1));
        final int pendingCount = reminders.where((r) => !r.isDone).length;
        final int doneCount = reminders.where((r) => r.isDone).length;
        final int dueToday = reminders
            .where(
              (r) =>
                  !r.isDone &&
                  !r.scheduledAt.isBefore(todayStart) &&
                  r.scheduledAt.isBefore(tomorrowStart),
            )
            .length;

        return Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: FeatureHeaderCard(
                icon: Icons.notifications_active_rounded,
                title: 'Reminders',
                subtitle: 'Never miss important commitments.',
                stats: <FeatureStatItem>[
                  FeatureStatItem(label: 'Pending', value: '$pendingCount'),
                  FeatureStatItem(label: 'Due Today', value: '$dueToday'),
                  FeatureStatItem(label: 'Done', value: '$doneCount'),
                ],
                primaryActionLabel: 'Add reminder',
                primaryActionIcon: Icons.add_alert_rounded,
                onPrimaryAction: () => showAddReminderSheet(context),
                secondaryAction: PopupMenuButton<_ReminderBulkAction>(
                  tooltip: 'Reminder actions',
                  icon: const Icon(Icons.more_horiz_rounded),
                  onSelected: (action) =>
                      _handleBulkAction(context, action, reminders),
                  itemBuilder: (context) =>
                      const <PopupMenuEntry<_ReminderBulkAction>>[
                        PopupMenuItem<_ReminderBulkAction>(
                          value: _ReminderBulkAction.markAllDone,
                          child: Text('Mark all done'),
                        ),
                        PopupMenuItem<_ReminderBulkAction>(
                          value: _ReminderBulkAction.clearDone,
                          child: Text('Clear done reminders'),
                        ),
                      ],
                ),
              ),
            ),
            Expanded(
              child: reminders.isEmpty
                  ? const Center(
                      child: Text('No reminders yet. Add your first reminder.'),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      itemCount: reminders.length,
                      separatorBuilder: (_, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final reminder = reminders[index];
                        final colorScheme = Theme.of(context).colorScheme;
                        final bool isOverdue =
                            !reminder.isDone &&
                            reminder.scheduledAt.isBefore(now);
                        final Color tone = reminder.isDone
                            ? colorScheme.tertiary
                            : isOverdue
                            ? colorScheme.error
                            : colorScheme.primary;
                        final String statusLabel = reminder.isDone
                            ? 'Completed'
                            : isOverdue
                            ? 'Overdue'
                            : 'Upcoming';
                        return Dismissible(
                          key: ValueKey(reminder.id),
                          direction: DismissDirection.endToStart,
                          background: const _DeleteBackground(),
                          onDismissed: (_) =>
                              _deleteReminder(context, reminder),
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
                              child: CheckboxListTile(
                                value: reminder.isDone,
                                onChanged: (value) async {
                                  await LocalStorage.upsertReminder(
                                    reminder.copyWith(isDone: value ?? false),
                                  );
                                },
                                contentPadding: const EdgeInsets.fromLTRB(
                                  12,
                                  4,
                                  8,
                                  4,
                                ),
                                title: Text(
                                  reminder.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  '${DateFormat('EEE, d MMM - hh:mm a').format(reminder.scheduledAt)} - $statusLabel',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                secondary: IconButton(
                                  tooltip: 'Edit reminder',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () =>
                                      showEditReminderSheet(context, reminder),
                                ),
                                controlAffinity:
                                    ListTileControlAffinity.leading,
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

  Future<void> _deleteReminder(
    BuildContext context,
    ReminderItem reminder,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    await LocalStorage.deleteReminder(reminder.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted "${reminder.title}"'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => LocalStorage.upsertReminder(reminder),
          ),
        ),
      );
  }

  Future<void> _handleBulkAction(
    BuildContext context,
    _ReminderBulkAction action,
    List<ReminderItem> reminders,
  ) async {
    switch (action) {
      case _ReminderBulkAction.markAllDone:
        return _markAllDone(context, reminders);
      case _ReminderBulkAction.clearDone:
        return _clearDone(context, reminders);
    }
  }

  Future<void> _markAllDone(
    BuildContext context,
    List<ReminderItem> reminders,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final targetReminders = reminders
        .where((reminder) => !reminder.isDone)
        .toList();
    if (targetReminders.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('All reminders are already done.')),
      );
      return;
    }

    final previousValues = Map<String, ReminderItem>.fromEntries(
      targetReminders.map((reminder) => MapEntry(reminder.id, reminder)),
    );

    await Future.wait(
      targetReminders.map(
        (reminder) =>
            LocalStorage.upsertReminder(reminder.copyWith(isDone: true)),
      ),
    );

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${targetReminders.length} reminders marked done'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              for (final oldReminder in previousValues.values) {
                LocalStorage.upsertReminder(oldReminder);
              }
            },
          ),
        ),
      );
  }

  Future<void> _clearDone(
    BuildContext context,
    List<ReminderItem> reminders,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final doneReminders = reminders
        .where((reminder) => reminder.isDone)
        .toList();
    if (doneReminders.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No done reminders to clear.')),
      );
      return;
    }

    final shouldDelete =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: const Text('Clear done reminders?'),
              content: Text(
                'This will remove ${doneReminders.length} reminders.',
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

    await Future.wait(
      doneReminders.map((reminder) => LocalStorage.deleteReminder(reminder.id)),
    );

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Cleared ${doneReminders.length} done reminders'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              for (final reminder in doneReminders) {
                LocalStorage.upsertReminder(reminder);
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

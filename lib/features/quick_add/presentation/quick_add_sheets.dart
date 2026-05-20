import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/models/expense_item.dart';
import '../../../core/models/habit_item.dart';
import '../../../core/models/reminder_item.dart';
import '../../../core/models/task_item.dart';
import '../../../core/storage/local_storage.dart';

const Uuid _uuid = Uuid();

Future<void> showAddTaskSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _TaskFormSheet(),
  );
}

Future<void> showEditTaskSheet(BuildContext context, TaskItem task) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _TaskFormSheet(initialTask: task),
  );
}

Future<void> showAddHabitSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _HabitFormSheet(),
  );
}

Future<void> showEditHabitSheet(BuildContext context, HabitItem habit) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _HabitFormSheet(initialHabit: habit),
  );
}

Future<void> showAddExpenseSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _ExpenseFormSheet(),
  );
}

Future<void> showEditExpenseSheet(BuildContext context, ExpenseItem expense) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ExpenseFormSheet(initialExpense: expense),
  );
}

Future<void> showAddReminderSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _ReminderFormSheet(),
  );
}

Future<void> showEditReminderSheet(
  BuildContext context,
  ReminderItem reminder,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ReminderFormSheet(initialReminder: reminder),
  );
}

class _TaskFormSheet extends StatefulWidget {
  const _TaskFormSheet({this.initialTask});

  final TaskItem? initialTask;

  @override
  State<_TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends State<_TaskFormSheet> {
  final TextEditingController _titleController = TextEditingController();
  late DateTime _dueDate;
  bool _saving = false;
  String? _titleError;

  bool get _isEditMode => widget.initialTask != null;

  @override
  void initState() {
    super.initState();
    _titleController.text = widget.initialTask?.title ?? '';
    _dueDate = widget.initialTask?.dueDate ?? DateTime.now();
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dueDateLabel = DateFormat('EEE, d MMM').format(_dueDate);
    final dueTimeLabel = DateFormat('hh:mm a').format(_dueDate);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            _isEditMode ? 'Edit Task' : 'Add Task',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            onChanged: (_) {
              if (_titleError != null) {
                setState(() => _titleError = null);
              }
            },
            onSubmitted: (_) => _saveTask(),
            decoration: const InputDecoration(
              labelText: 'Task name',
              border: OutlineInputBorder(),
            ),
            autofocus: true,
            textInputAction: TextInputAction.done,
            enabled: !_saving,
          ),
          if (_titleError != null) ...[
            const SizedBox(height: 6),
            Text(
              _titleError!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Due date'),
            subtitle: Text(dueDateLabel),
            trailing: const Icon(Icons.calendar_today),
            onTap: _saving ? null : _pickDueDate,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Due time'),
            subtitle: Text(dueTimeLabel),
            trailing: const Icon(Icons.schedule),
            onTap: _saving ? null : _pickDueTime,
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _saveTask,
              child: Text(
                _saving
                    ? 'Saving...'
                    : _isEditMode
                    ? 'Update Task'
                    : 'Save Task',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDueDate() async {
    final DateTime now = DateTime.now();
    final DateTime? selected = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (selected != null) {
      setState(() {
        _dueDate = DateTime(
          selected.year,
          selected.month,
          selected.day,
          _dueDate.hour,
          _dueDate.minute,
        );
      });
    }
  }

  Future<void> _pickDueTime() async {
    final TimeOfDay? selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueDate),
    );
    if (selected != null) {
      setState(() {
        _dueDate = DateTime(
          _dueDate.year,
          _dueDate.month,
          _dueDate.day,
          selected.hour,
          selected.minute,
        );
      });
    }
  }

  Future<void> _saveTask() async {
    final String title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = 'Please enter a task title.');
      return;
    }

    setState(() => _saving = true);
    if (_isEditMode) {
      await LocalStorage.upsertTask(
        widget.initialTask!.copyWith(title: title, dueDate: _dueDate),
      );
    } else {
      await LocalStorage.upsertTask(
        TaskItem(
          id: _uuid.v4(),
          title: title,
          dueDate: _dueDate,
          createdAt: DateTime.now(),
        ),
      );
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_isEditMode ? 'Task updated' : 'Task added')),
    );
    Navigator.of(context).pop();
  }
}

class _HabitFormSheet extends StatefulWidget {
  const _HabitFormSheet({this.initialHabit});

  final HabitItem? initialHabit;

  @override
  State<_HabitFormSheet> createState() => _HabitFormSheetState();
}

class _HabitFormSheetState extends State<_HabitFormSheet> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _targetController = TextEditingController();
  bool _saving = false;
  bool get _isEditMode => widget.initialHabit != null;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.initialHabit?.name ?? '';
    _targetController.text = '${widget.initialHabit?.targetPerWeek ?? 5}';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            _isEditMode ? 'Edit Habit' : 'Add Habit',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Habit name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _targetController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Target per week',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _saveHabit,
              child: Text(
                _saving
                    ? 'Saving...'
                    : _isEditMode
                    ? 'Update Habit'
                    : 'Save Habit',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveHabit() async {
    final String name = _nameController.text.trim();
    if (name.isEmpty) {
      return;
    }

    final int target = int.tryParse(_targetController.text.trim()) ?? 5;

    setState(() => _saving = true);
    if (_isEditMode) {
      await LocalStorage.upsertHabit(
        widget.initialHabit!.copyWith(
          name: name,
          targetPerWeek: target <= 0 ? 5 : target,
        ),
      );
    } else {
      await LocalStorage.upsertHabit(
        HabitItem(
          id: _uuid.v4(),
          name: name,
          targetPerWeek: target <= 0 ? 5 : target,
          createdAt: DateTime.now(),
        ),
      );
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_isEditMode ? 'Habit updated' : 'Habit added')),
    );
    Navigator.of(context).pop();
  }
}

class _ExpenseFormSheet extends StatefulWidget {
  const _ExpenseFormSheet({this.initialExpense});

  final ExpenseItem? initialExpense;

  @override
  State<_ExpenseFormSheet> createState() => _ExpenseFormSheetState();
}

class _ExpenseFormSheetState extends State<_ExpenseFormSheet> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  bool _saving = false;
  bool get _isEditMode => widget.initialExpense != null;

  @override
  void initState() {
    super.initState();
    final expense = widget.initialExpense;
    _amountController.text = expense == null ? '' : expense.amount.toString();
    _categoryController.text = expense?.category ?? 'General';
    _noteController.text = expense?.note ?? '';
  }

  @override
  void dispose() {
    _amountController.dispose();
    _categoryController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            _isEditMode ? 'Edit Expense' : 'Add Expense',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Amount',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _categoryController,
            decoration: const InputDecoration(
              labelText: 'Category',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteController,
            decoration: const InputDecoration(
              labelText: 'Note (optional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _saveExpense,
              child: Text(
                _saving
                    ? 'Saving...'
                    : _isEditMode
                    ? 'Update Expense'
                    : 'Save Expense',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveExpense() async {
    final double? amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      return;
    }

    final category = _categoryController.text.trim().isEmpty
        ? 'General'
        : _categoryController.text.trim();

    setState(() => _saving = true);
    if (_isEditMode) {
      await LocalStorage.upsertExpense(
        widget.initialExpense!.copyWith(
          amount: amount,
          category: category,
          note: _noteController.text.trim(),
        ),
      );
    } else {
      await LocalStorage.upsertExpense(
        ExpenseItem(
          id: _uuid.v4(),
          amount: amount,
          category: category,
          note: _noteController.text.trim(),
          createdAt: DateTime.now(),
        ),
      );
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_isEditMode ? 'Expense updated' : 'Expense added'),
      ),
    );
    Navigator.of(context).pop();
  }
}

class _ReminderFormSheet extends StatefulWidget {
  const _ReminderFormSheet({this.initialReminder});

  final ReminderItem? initialReminder;

  @override
  State<_ReminderFormSheet> createState() => _ReminderFormSheetState();
}

class _ReminderFormSheetState extends State<_ReminderFormSheet> {
  final TextEditingController _titleController = TextEditingController();
  late DateTime _scheduledAt;
  bool _saving = false;
  bool get _isEditMode => widget.initialReminder != null;

  @override
  void initState() {
    super.initState();
    _titleController.text = widget.initialReminder?.title ?? '';
    _scheduledAt =
        widget.initialReminder?.scheduledAt ??
        DateTime.now().add(const Duration(hours: 1));
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            _isEditMode ? 'Edit Reminder' : 'Add Reminder',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Reminder title',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Date and time'),
            subtitle: Text(
              DateFormat('EEE, d MMM - hh:mm a').format(_scheduledAt),
            ),
            trailing: const Icon(Icons.schedule),
            onTap: _pickDateTime,
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _saveReminder,
              child: Text(
                _saving
                    ? 'Saving...'
                    : _isEditMode
                    ? 'Update Reminder'
                    : 'Save Reminder',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDateTime() async {
    final DateTime now = DateTime.now();
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: _scheduledAt,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (date == null) return;

    if (!mounted) return;
    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduledAt),
    );
    if (time == null) return;

    setState(() {
      _scheduledAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _saveReminder() async {
    final String title = _titleController.text.trim();
    if (title.isEmpty) {
      return;
    }

    setState(() => _saving = true);
    if (_isEditMode) {
      await LocalStorage.upsertReminder(
        widget.initialReminder!.copyWith(
          title: title,
          scheduledAt: _scheduledAt,
        ),
      );
    } else {
      await LocalStorage.upsertReminder(
        ReminderItem(
          id: _uuid.v4(),
          title: title,
          scheduledAt: _scheduledAt,
          createdAt: DateTime.now(),
        ),
      );
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_isEditMode ? 'Reminder updated' : 'Reminder added'),
      ),
    );
    Navigator.of(context).pop();
  }
}

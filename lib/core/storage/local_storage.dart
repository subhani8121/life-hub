import 'package:hive_flutter/hive_flutter.dart';

import '../models/expense_item.dart';
import '../models/habit_item.dart';
import '../models/reminder_item.dart';
import '../models/task_item.dart';

class LocalStorage {
  static const String _tasksBoxName = 'tasks_box';
  static const String _habitsBoxName = 'habits_box';
  static const String _expensesBoxName = 'expenses_box';
  static const String _remindersBoxName = 'reminders_box';

  static late final Box<Map> _tasksBox;
  static late final Box<Map> _habitsBox;
  static late final Box<Map> _expensesBox;
  static late final Box<Map> _remindersBox;
  static bool _initialized = false;

  static Future<void> init({String? testPath}) async {
    if (_initialized) return;

    if (testPath == null) {
      await Hive.initFlutter();
    } else {
      Hive.init(testPath);
    }

    _tasksBox = await _openBox(_tasksBoxName);
    _habitsBox = await _openBox(_habitsBoxName);
    _expensesBox = await _openBox(_expensesBoxName);
    _remindersBox = await _openBox(_remindersBoxName);
    _initialized = true;
  }

  static Box<Map> get tasksBox => _tasksBox;
  static Box<Map> get habitsBox => _habitsBox;
  static Box<Map> get expensesBox => _expensesBox;
  static Box<Map> get remindersBox => _remindersBox;

  static List<TaskItem> readTasks() {
    return _tasksBox.values.map(_toMap).map(TaskItem.fromMap).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  }

  static List<HabitItem> readHabits() {
    return _habitsBox.values.map(_toMap).map(HabitItem.fromMap).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  static List<ExpenseItem> readExpenses() {
    return _expensesBox.values.map(_toMap).map(ExpenseItem.fromMap).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  static List<ReminderItem> readReminders() {
    return _remindersBox.values.map(_toMap).map(ReminderItem.fromMap).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  }

  static Future<void> upsertTask(TaskItem task) async {
    await _tasksBox.put(task.id, task.toMap());
  }

  static Future<void> deleteTask(String taskId) async {
    await _tasksBox.delete(taskId);
  }

  static Future<void> upsertHabit(HabitItem habit) async {
    await _habitsBox.put(habit.id, habit.toMap());
  }

  static Future<void> deleteHabit(String habitId) async {
    await _habitsBox.delete(habitId);
  }

  static Future<void> upsertExpense(ExpenseItem expense) async {
    await _expensesBox.put(expense.id, expense.toMap());
  }

  static Future<void> deleteExpense(String expenseId) async {
    await _expensesBox.delete(expenseId);
  }

  static Future<void> upsertReminder(ReminderItem reminder) async {
    await _remindersBox.put(reminder.id, reminder.toMap());
  }

  static Future<void> deleteReminder(String reminderId) async {
    await _remindersBox.delete(reminderId);
  }

  static Future<Box<Map>> _openBox(String name) async {
    if (Hive.isBoxOpen(name)) {
      return Hive.box<Map>(name);
    }
    return Hive.openBox<Map>(name);
  }

  static Map<String, dynamic> _toMap(Map<dynamic, dynamic> map) {
    return map.map((key, value) => MapEntry(key.toString(), value));
  }
}

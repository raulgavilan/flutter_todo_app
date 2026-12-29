// ignore: unused_import

import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'My System';

  @override
  String get allTasks => 'All tasks';

  @override
  String get pendingTasks => 'Pending';

  @override
  String get completedTasks => 'Completed';

  @override
  String get overdueTasks => 'Overdue';

  @override
  String greeting(String name) {
    return 'Hello, $name';
  }

  @override
  // TODO: implement addTask
  String get addTask => 'Add task';

  @override
  // TODO: implement cancelSelected
  String get cancelSelected => 'Cancel selection';

  @override
  // TODO: implement complete
  String get complete => throw 'Completed';

  @override
  // TODO: implement deleteSelected
  String get deleteSelected => 'Delete selected';

  @override
  // TODO: implement due
  String get due => 'Due ';

  @override
  // TODO: implement noOverdueTask
  String get noCompletedTask =>
      'No completed tasks yet!\nComplete some tasks to see them here.';

  @override
  // TODO: implement noOverdueTask
  String get noOverdueTask => 'No overdue tasks!\nGreat job staying on track!';

  @override
  // TODO: implement noPendingTask
  String get noPendingTask => 'No pending tasks!\nYou\'re all caught up!';

  @override
  // TODO: implement noTaskFoundMatch
  String get noTaskFoundMatch => 'No task found matching ';

  @override
  // TODO: implement noTaskYet
  String get noTaskYet => 'No tasks yet!\nTap "Add Task" to get started.';

  @override
  // TODO: implement searchText
  String get searchText => 'Search task...';

  @override
  // TODO: implement selected
  String get selected => 'Selected';

  @override
  // TODO: implement taskAddedSuccessfully
  String get taskAddedSuccessfully => 'Task added successfully!';

  @override
  // TODO: implement taskUpdatedSuccessfully
  String get taskUpdatedSuccessfully => 'Task updated successfully';

  @override
  // TODO: implement taskDeleted
  String get taskDeleted => 'Task deleted';

  @override
  // TODO: implement tasksTotal
  String get tasksTotal => 'Task total';

  @override
  // TODO: implement today
  String get today => 'Today';

  @override
  // TODO: implement tomorrow
  String get tomorrow => 'Tomorrow';

  @override
  // TODO: implement yesterday
  String get yesterday => 'Yesterday';

  @override
  // TODO: implement taskCompleted
  String get taskCompleted => 'Task completed!';

  @override
  // TODO: implement taskMarkedPending
  String get taskMarkedPending => 'Task marked as pending';

  @override
  String errorMessage(String type, String e) {
    switch (type) {
      case 'failedToLoadTasks':
        return 'Failed to load tasks, $e';
      case 'failedToAddTasks':
        return 'Failed to add task, $e';
      case 'failedUpdateTask':
        return 'Failed to update task, $e';
      case 'failedDeleteTask':
        return 'Failed to delete task, $e';
      default:
        return e;
    }
  }

  @override
  String deletedTasks(int amount) {
    return '${amount} task(s) deleted.';
  }

  @override
  String selectedTasks(int amount) {
    return '${amount} selected.';
  }

  @override
  String noTaskMatching(String text) {
    return 'No task found matching "${text}"';
  }

  @override
  String dueDate(String text) {
    return 'Due: ${text}';
  }

  @override
  String completedDate(String text) {
    return 'Completed : ${text}';
  }

  @override
  String totalTasks(int amount) {
    return '${amount} tasks total';
  }
}

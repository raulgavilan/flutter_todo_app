import 'package:flutter/material.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'models/task.dart';
import 'services/database_helper.dart';
import 'widgets/add_edit_task_screen.dart';
import 'package:intl/intl.dart';
import 'services/notification_service.dart';
import 'widgets/task_chat_view.dart'; // NEW: Import TaskChatView
import 'l10n/app_localizations.dart';

// Create a global instance of the notification service
final NotificationService notificationService = NotificationService();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones(); // Call this to initialize timezone data
  // tz.local stays in UTC: timeZoneName can return names such as "-03" that the
  // timezone database does not know. TZDateTime.from keeps the exact moment.
  //Intl.defaultLocale = 'es';
  // getLocation('America/Argentina/Buenos_Aires')
  await notificationService.initializeNotifications();

  runApp(const TodoApp());
}

class TodoApp extends StatelessWidget {
  const TodoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      title: AppLocalizations.of(context)?.appTitle,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const TodoListScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class TodoListScreen extends StatefulWidget {
  const TodoListScreen({super.key});

  @override
  State<TodoListScreen> createState() => _TodoListScreenState();
}

class _TodoListScreenState extends State<TodoListScreen> {
  List<Task> _tasks = [];
  bool _isLoading = true;

  TaskFilter _currentFilter = TaskFilter.all;

  final TextEditingController _searchController = TextEditingController();
  final ValueNotifier<bool> _isSearching = ValueNotifier<bool>(false);

  final Set<Task> _selectedTasks = {};
  bool _isInSelectionMode = false;

  @override
  void initState() {
    super.initState();
    _loadTasks();

    _searchController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _isSearching.dispose();
    super.dispose();
  }

  Future<void> _loadTasks() async {
    try {
      final loadedTasks = await DatabaseHelper.instance.getTasks();
      setState(() {
        _tasks = loadedTasks;
        _isLoading = false;
      });
      _processRecurringTasks();
    } catch (e) {
      print('Error loading tasks: $e');
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(
                context,
              )!.errorMessage('failedToLoadTasks', e.toString()),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _processRecurringTasks() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    bool changed = false;
    for (var task in _tasks.toList()) {
      if (task.recurrenceType != RecurrenceType.none) {
        if (task.isCompleted &&
            task.dueDate != null &&
            task.dueDate!.isBefore(today)) {
          final nextDueDate = _calculateNextOccurrence(task);
          if (nextDueDate != null) {
            if (task.recurrenceEndsDate != null &&
                nextDueDate.isAfter(task.recurrenceEndsDate!)) {
              await DatabaseHelper.instance.deleteTask(task.id);
              _tasks.remove(task);
              changed = true;
            } else {
              task.dueDate = nextDueDate;
              task.status = TaskStatus.pending;
              task.completionDate = null;
              await DatabaseHelper.instance.updateTask(task);
              changed = true;
            }
          } else {
            print(
              'Could not calculate next occurrence for task: ${task.description}',
            );
          }
        }
      }
    }
    if (changed) {
      setState(() {});
    }
  }

  DateTime? _calculateNextOccurrence(Task task) {
    if (task.dueDate == null || task.recurrenceType == RecurrenceType.none)
      return null;

    DateTime currentDueDate = task.dueDate!;
    DateTime nextDate = currentDueDate;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    while (nextDate.isBefore(today)) {
      switch (task.recurrenceType) {
        case RecurrenceType.daily:
          nextDate = nextDate.add(const Duration(days: 1));
          break;
        case RecurrenceType.weekly:
          if (task.recurrenceValue == null || task.recurrenceValue == 0)
            return null;

          bool foundNextDay = false;
          for (int i = 1; i <= 7; i++) {
            final testDate = nextDate.add(Duration(days: i));
            final testWeekday = testDate.weekday;
            if ((task.recurrenceValue! & (1 << (testWeekday - 1))) != 0) {
              nextDate = testDate;
              foundNextDay = true;
              break;
            }
          }
          if (!foundNextDay) {
            nextDate = nextDate.add(const Duration(days: 7));
          }
          break;
        case RecurrenceType.monthly:
          if (task.recurrenceValue == null ||
              task.recurrenceValue! < 1 ||
              task.recurrenceValue! > 31)
            return null;
          int targetDay = task.recurrenceValue!;
          int currentMonth = nextDate.month;
          int currentYear = nextDate.year;

          DateTime potentialNextDate;
          try {
            potentialNextDate = DateTime(currentYear, currentMonth, targetDay);
          } catch (e) {
            potentialNextDate = DateTime(
              currentYear,
              currentMonth,
              _getDaysInMonth(currentYear, currentMonth),
            );
          }

          if (potentialNextDate.isBefore(today)) {
            currentMonth++;
            if (currentMonth > 12) {
              currentMonth = 1;
              currentYear++;
            }
            try {
              nextDate = DateTime(currentYear, currentMonth, targetDay);
            } catch (e) {
              nextDate = DateTime(
                currentYear,
                currentMonth,
                _getDaysInMonth(currentYear, currentMonth),
              );
            }
          } else {
            nextDate = potentialNextDate;
          }
          break;
        case RecurrenceType.yearly:
          nextDate = DateTime(
            currentDueDate.year + 1,
            currentDueDate.month,
            currentDueDate.day,
          );
          break;
        case RecurrenceType.none:
          return null;
      }

      if (task.recurrenceEndsDate != null &&
          nextDate.isAfter(task.recurrenceEndsDate!)) {
        return null;
      }
    }
    return nextDate;
  }

  int _getDaysInMonth(int year, int month) {
    if (month == DateTime.february) {
      final bool isLeapYear =
          (year % 4 == 0) && (year % 100 != 0) || (year % 400 == 0);
      return isLeapYear ? 29 : 28;
    }
    const List<int> daysInMonth = <int>[
      31,
      -1,
      31,
      30,
      31,
      30,
      31,
      31,
      30,
      31,
      30,
      31,
    ];
    return daysInMonth[month - 1];
  }

  void _toggleTaskSelection(Task task) {
    setState(() {
      if (_selectedTasks.contains(task)) {
        _selectedTasks.remove(task);
      } else {
        _selectedTasks.add(task);
      }

      if (_selectedTasks.isEmpty) {
        _isInSelectionMode = false;
      }
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _selectedTasks.clear();
      _isInSelectionMode = false;
    });
  }

  Future<void> _deleteSelectedTasks() async {
    if (_selectedTasks.isEmpty) return;

    final List<Task> tasksToDelete = List.from(_selectedTasks);
    _exitSelectionMode();

    setState(() {
      _isLoading = true;
    });

    try {
      for (final task in tasksToDelete) {
        await notificationService.cancelNotification(task.id);
        await DatabaseHelper.instance.deleteTask(task.id);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.deletedTasks(tasksToDelete.length),
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }

      // Text('${tasksToDelete.length} task(s) deleted.'),
      _loadTasks();
    } catch (e) {
      print('Error deleting selected tasks: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(
                context,
              )!.errorMessage('failedToLoadTasks', e.toString()),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredTasks = _getFilteredTasks();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: _isInSelectionMode
            ? Text(
                AppLocalizations.of(
                  context,
                )!.selectedTasks(_selectedTasks.length),
              )
            : ValueListenableBuilder<bool>(
                valueListenable: _isSearching,
                builder: (context, isSearching, child) {
                  return isSearching
                      ? TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: AppLocalizations.of(context)?.searchText,
                            border: InputBorder.none,
                            hintStyle: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                          ),
                          cursorColor: Colors.white,
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(AppLocalizations.of(context)!.appTitle),
                            Text(
                              _getSubtitleText(),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        );
                },
              ),
        actions: _isInSelectionMode
            ? [
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.white),
                  tooltip: AppLocalizations.of(context)?.deleteSelected,
                  onPressed: _deleteSelectedTasks,
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  tooltip: AppLocalizations.of(context)?.deleteSelected,
                  onPressed: _exitSelectionMode,
                ),
              ]
            : [
                ValueListenableBuilder<bool>(
                  valueListenable: _isSearching,
                  builder: (context, isSearching, child) {
                    return isSearching
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.white),
                            onPressed: () {
                              _searchController.clear();
                              _isSearching.value = false;
                            },
                          )
                        : IconButton(
                            icon: const Icon(Icons.search, color: Colors.white),
                            onPressed: () {
                              _isSearching.value = true;
                            },
                          );
                  },
                ),
              ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildBody(filteredTasks),

      /* floatingActionButton: _isInSelectionMode
          ? null
          : FloatingActionButton.extended(
              //  onPressed: _navigateToAddEditTaskScreen,
              onPressed: printNotificationList,
              tooltip: 'Add Task',
              icon: const Icon(Icons.add),
              label: const Text('Add Task'),
            ),*/
      floatingActionButton: _isInSelectionMode
          ? null
          : Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                FloatingActionButton.extended(
                  onPressed: _navigateToAddEditTaskScreen,
                  tooltip: AppLocalizations.of(context)?.addTask,
                  heroTag: 'addTask',
                  icon: const Icon(Icons.add),
                  label: Text(AppLocalizations.of(context)!.addTask),
                ),
                FloatingActionButton(
                  onPressed: printNotificationList,
                  heroTag: 'notificationList',
                  tooltip: 'Notif. List',
                  child: const Icon(Icons.notifications),
                ),
              ],
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: TaskFilter.values.indexOf(_currentFilter),
        onTap: (index) {
          setState(() {
            _currentFilter = TaskFilter.values[index];
            _exitSelectionMode();
          });
        },
        items: _getButtons(context),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Colors.grey,
      ),
    );
  }

  Widget _buildBody(List<Task> tasks) {
    if (tasks.isEmpty) {
      return _buildEmptyState();
    }

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: tasks.length,
            itemBuilder: (context, index) {
              final task = tasks[index];
              return _buildTaskItem(task);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    String message;
    IconData icon;

    if (_searchController.text.isNotEmpty) {
      message = AppLocalizations.of(
        context,
      )!.noTaskMatching(_searchController.text);
      icon = Icons.search_off;
    } else {
      switch (_currentFilter) {
        case TaskFilter.completed:
          message = AppLocalizations.of(context)!.noCompletedTask;
          icon = Icons.task_alt;
          break;
        case TaskFilter.pending:
          message = AppLocalizations.of(context)!.noPendingTask;
          icon = Icons.check_circle;
          break;
        case TaskFilter.overdue:
          message = AppLocalizations.of(context)!.noOverdueTask;
          icon = Icons.schedule;
          break;
        default:
          message = AppLocalizations.of(context)!.noTaskYet;
          icon = Icons.task;
      }
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskItem(Task task) {
    final bool isSelected = _selectedTasks.contains(task);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      elevation: task.isOverdue ? 3 : 1,
      color: task.isOverdue
          ? Colors.red.shade50
          : (isSelected ? Colors.blue.shade100 : null),
      child: ListTile(
        leading: _isInSelectionMode
            ? Checkbox(
                value: isSelected,
                onChanged: (bool? value) => _toggleTaskSelection(task),
              )
            : Checkbox(
                value: task.isCompleted,
                onChanged: (bool? value) => _toggleTaskCompletion(task),
              ),
        title: Text(
          task.description,
          style: TextStyle(
            decoration: task.isCompleted
                ? TextDecoration.lineThrough
                : TextDecoration.none,
            color: task.isCompleted ? Colors.grey : null,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (task.dueDate != null)
              Text(
                AppLocalizations.of(
                  context,
                )!.dueDate(_formatDate(task.dueDate!)),
                style: TextStyle(
                  color: task.isOverdue ? Colors.red : Colors.grey[600],
                  fontWeight: task.isOverdue
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            if (task.recurrenceType != RecurrenceType.none)
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Text(
                  _getRecurrenceDisplayString(task),
                  style: const TextStyle(fontSize: 12, color: Colors.blueGrey),
                ),
              ),
            if (task.isCompleted && task.completionDate != null)
              Text(
                AppLocalizations.of(
                  context,
                )!.completedDate(_formatDate(task.completionDate!)),
                style: const TextStyle(
                  color: Color.fromARGB(255, 28, 29, 28),
                  fontSize: 12,
                ),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (task.isDueToday)
              const Icon(Icons.today, color: Colors.orange, size: 20),
            if (task.isOverdue)
              const Icon(Icons.warning, color: Colors.red, size: 20),
          ],
        ),
        onTap: () {
          if (_isInSelectionMode) {
            _toggleTaskSelection(task);
          } else {
            // NEW: Navigate to TaskChatView on tap
            Navigator.of(context)
                .push(
                  MaterialPageRoute(
                    builder: (context) => TaskChatView(
                      task: task,
                      onTaskUpdated:
                          _loadTasks, // Pass callback to refresh main list
                    ),
                  ),
                )
                .then(
                  (_) => _loadTasks(),
                ); // Refresh tasks when returning from chat view
          }
        },
        onLongPress: () {
          if (!_isInSelectionMode) {
            setState(() {
              _isInSelectionMode = true;
              _selectedTasks.add(task);
            });
          } else {
            _toggleTaskSelection(task);
          }
        },
      ),
    );
  }

  String _getRecurrenceDisplayString(Task task) {
    String recurrenceText = 'Repeats: ';
    switch (task.recurrenceType) {
      case RecurrenceType.none:
        return '';
      case RecurrenceType.daily:
        recurrenceText += 'Daily';
        break;
      case RecurrenceType.weekly:
        final List<String> selectedDays = [];
        if (task.recurrenceValue != null) {
          for (int i = 1; i <= 7; i++) {
            if ((task.recurrenceValue! & (1 << (i - 1))) != 0) {
              selectedDays.add(
                DateFormat(
                  'EEE',
                ).format(DateTime(2023, 1, 1).add(Duration(days: i - 1))),
              );
            }
          }
        }
        recurrenceText +=
            'Weekly on ${selectedDays.isNotEmpty ? selectedDays.join(', ') : 'specific days'}';
        break;
      case RecurrenceType.monthly:
        recurrenceText += 'Monthly on day ${task.recurrenceValue ?? 'N/A'}';
        break;
      case RecurrenceType.yearly:
        recurrenceText += 'Yearly on ${_formatDate(task.dueDate!)}';
        break;
    }

    if (task.recurrenceEndsDate != null) {
      recurrenceText +=
          ' until ${DateFormat('d/M/yyyy').format(task.recurrenceEndsDate!)}';
    } else {
      recurrenceText += ' (Forever)';
    }
    return recurrenceText;
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final yesterday = today.subtract(const Duration(days: 1));
    final selectedDay = DateTime(date.year, date.month, date.day);

    if (selectedDay == today) {
      return AppLocalizations.of(context)!.today;
    } else if (selectedDay == tomorrow) {
      return AppLocalizations.of(context)!.tomorrow;
    } else if (selectedDay == yesterday) {
      return AppLocalizations.of(context)!.yesterday;
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  List<Task> _getFilteredTasks() {
    Iterable<Task> tasksToFilter = _tasks.where((task) {
      return task.dueDate != null || task.recurrenceType != RecurrenceType.none;
    });

    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      tasksToFilter = tasksToFilter.where(
        (task) => task.description.toLowerCase().contains(query),
      );
    }

    switch (_currentFilter) {
      case TaskFilter.completed:
        return tasksToFilter.where((task) => task.isCompleted).toList();
      case TaskFilter.pending:
        return tasksToFilter
            .where((task) => task.isPending && !task.isOverdue)
            .toList();
      case TaskFilter.overdue:
        return tasksToFilter.where((task) => task.isOverdue).toList();
      //case TaskFilter.all:
      default:
        List<Task> sortedTasks = tasksToFilter.toList();
        sortedTasks.sort((a, b) {
          if (a.dueDate != null && b.dueDate != null) {
            return a.dueDate!.compareTo(b.dueDate!);
          } else if (a.dueDate != null) {
            return -1;
          } else if (b.dueDate != null) {
            return 1;
          }
          return a.createdAt.compareTo(b.createdAt);
        });
        return sortedTasks;
    }
  }

  String _getSubtitleText() {
    final filtered = _getFilteredTasks();
    if (_currentFilter == TaskFilter.all) {
      return AppLocalizations.of(context)!.totalTasks(filtered.length);
    } else {
      return '${filtered.length} ${_getFilterLabel(_currentFilter, context).toLowerCase()}';
    }
  }

  Future<void> _toggleTaskCompletion(Task task) async {
    try {
      task.toggleCompletion();
      await DatabaseHelper.instance.updateTask(task);
      setState(() {});
      _showTaskStatusMessage(task);
      if (task.recurrenceType != RecurrenceType.none) {
        await _processRecurringTasks();
      }
    } catch (e) {
      print('Error toggling task completion: $e');
      task.toggleCompletion();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(
                context,
              )!.errorMessage('failedUpdateTask', e.toString()),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showTaskStatusMessage(Task task) {
    final message = task.isCompleted
        ? AppLocalizations.of(context)?.taskCompleted
        : AppLocalizations.of(context)?.taskMarkedPending;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message!), duration: const Duration(seconds: 1)),
    );
  }

  Future<void> _navigateToAddEditTaskScreen({Task? task}) async {
    if (_isInSelectionMode) {
      _exitSelectionMode();
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AddEditTaskScreen(
          task: task,
          onSave: (savedTask) async {
            if (task == null) {
              try {
                await DatabaseHelper.instance.insertTask(savedTask);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppLocalizations.of(context)!.taskAddedSuccessfully,
                      ),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              } catch (e) {
                print('Error adding task: $e');
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppLocalizations.of(
                          context,
                        )!.errorMessage('failedToAddTasks', e.toString()),
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            } else {
              try {
                await DatabaseHelper.instance.updateTask(savedTask);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppLocalizations.of(context)!.taskUpdatedSuccessfully,
                      ),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              } catch (e) {
                print('Error updating task: $e');
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppLocalizations.of(
                          context,
                        )!.errorMessage('failedUpdateTask', e.toString()),
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            }
            _loadTasks();
          },
        ),
      ),
    );
  }
}

enum TaskFilter { all, pending, completed, overdue }

String _getFilterLabel(TaskFilter filter, BuildContext context) {
  switch (filter) {
    case TaskFilter.all:
      return AppLocalizations.of(context)!.allTasks;
    case TaskFilter.pending:
      return AppLocalizations.of(context)!.pendingTasks;
    case TaskFilter.completed:
      return AppLocalizations.of(context)!.completedTasks;
    case TaskFilter.overdue:
      return AppLocalizations.of(context)!.overdueTasks;
  }
}

IconData _getFilterIcon(TaskFilter filter) {
  switch (filter) {
    case TaskFilter.all:
      return Icons.list;
    case TaskFilter.pending:
      return Icons.pending;
    case TaskFilter.completed:
      return Icons.check_circle;
    case TaskFilter.overdue:
      return Icons.warning;
  }
}

_getButtons(BuildContext context) {
  return TaskFilter.values.map((filter) {
    return BottomNavigationBarItem(
      icon: Icon(_getFilterIcon(filter)),
      label: _getFilterLabel(filter, context),
    );
  }).toList();
}

Future<void> printNotificationList() async {
  await notificationService.showInstantNotification();
  //await notificationService.printPendingNotifications();
}

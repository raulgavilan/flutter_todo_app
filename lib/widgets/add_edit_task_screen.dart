import 'package:flutter/material.dart';
import '../models/task.dart';
import 'package:intl/intl.dart'; // Add for date formatting
import '../services/notification_service.dart';

// Create a global instance of the notification service
final NotificationService notificationService = NotificationService();

class AddEditTaskScreen extends StatefulWidget {
  final Task? task; // Null for adding, not null for editing
  final Function(Task) onSave; // Callback when task is saved

  const AddEditTaskScreen({super.key, this.task, required this.onSave});

  @override
  State<AddEditTaskScreen> createState() => _AddEditTaskScreenState();
}

class _AddEditTaskScreenState extends State<AddEditTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _descriptionController;
  DateTime? _selectedDate; // Now nullable
  TimeOfDay? _selectedTime;
  bool _isLoading = false;

  // NEW: Recurrence state variables
  RecurrenceType _selectedRecurrenceType = RecurrenceType.none;
  int? _recurrenceValue; // Day of month for monthly, bitmask for weekly
  DateTime? _recurrenceEndsDate;

  // For weekly recurrence: a list to hold selected weekdays (1 for Monday, 7 for Sunday)
  final List<int> _selectedWeekdays = [];

  @override
  void initState() {
    super.initState();
    _descriptionController = TextEditingController(
      text: widget.task?.description ?? '',
    );
    _selectedDate = widget.task?.dueDate;
    _selectedTime = widget.task?.notificationTime;

    // NEW: Initialize recurrence fields if editing an existing task
    if (widget.task != null) {
      _selectedRecurrenceType = widget.task!.recurrenceType;
      _recurrenceValue = widget.task!.recurrenceValue;
      _recurrenceEndsDate = widget.task!.recurrenceEndsDate;

      // If weekly recurrence, initialize selected weekdays
      if (_selectedRecurrenceType == RecurrenceType.weekly &&
          _recurrenceValue != null) {
        for (int i = 1; i <= 7; i++) {
          if ((_recurrenceValue! & (1 << (i - 1))) != 0) {
            _selectedWeekdays.add(i);
          }
        }
      }
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.task == null ? 'Add New Task' : 'Edit Task'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          if (_selectedDate != null)
            IconButton(
              icon: const Icon(Icons.clear),
              tooltip: 'Clear Due Date',
              onPressed: () {
                setState(() {
                  _selectedDate = null;
                });
              },
            ),
          // NEW: Clear recurrence button
          if (_selectedRecurrenceType != RecurrenceType.none)
            IconButton(
              icon: const Icon(
                Icons.refresh_sharp,
              ), // Icon for recurrence reset
              tooltip: 'Clear Recurrence',
              onPressed: () {
                setState(() {
                  _selectedRecurrenceType = RecurrenceType.none;
                  _recurrenceValue = null;
                  _recurrenceEndsDate = null;
                  _selectedWeekdays.clear();
                });
              },
            ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: ConstrainedBox(
              // Garantiza que el contenido mida al menos el alto de la pantalla
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 32,
              ), // 32 es el padding vertical total
              child: IntrinsicHeight(
                // Permite que el Column se expanda correctamente
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Task Description Field
                      TextFormField(
                        controller: _descriptionController,
                        decoration: const InputDecoration(
                          labelText: 'Task Description',
                          hintText: 'Enter what you need to do...',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.task),
                        ),
                        maxLines: 3,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter a task description';
                          }
                          if (value.trim().length < 3) {
                            return 'Description must be at least 3 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Due Date Selection
                      Card(
                        margin: EdgeInsets.zero,
                        child: ListTile(
                          leading: const Icon(Icons.calendar_today),
                          title: const Text('Due Date'),
                          subtitle: Text(_formatDate(_selectedDate)),
                          trailing: const Icon(Icons.arrow_forward_ios),
                          onTap: _selectDate,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Date helper text
                      Text(
                        "Select time",
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 16),

                      // Time selection
                      Card(
                        margin: EdgeInsets.zero,
                        child: ListTile(
                          leading: const Icon(Icons.timeline),
                          title: const Text('Notification Time'),
                          subtitle: Text(_formatTime(_selectedTime)),
                          trailing: const Icon(Icons.arrow_forward_ios),
                          onTap: _selectTime,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Date helper text
                      Text(
                        _getDateHelperText(),
                        style: TextStyle(
                          fontSize: 12,
                          color: _isOverdue() ? Colors.red : Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // NEW: Recurrence Type Selection
                      Card(
                        margin: EdgeInsets.zero,
                        child: ExpansionTile(
                          leading: const Icon(Icons.repeat),
                          title: const Text('Recurrence'),
                          subtitle: Text(_getRecurrenceSummary()),
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16.0,
                                vertical: 8.0,
                              ),
                              child: DropdownButtonFormField<RecurrenceType>(
                                value: _selectedRecurrenceType,
                                decoration: const InputDecoration(
                                  labelText: 'Repeat',
                                  border: OutlineInputBorder(),
                                ),
                                items: RecurrenceType.values.map((type) {
                                  return DropdownMenuItem(
                                    value: type,
                                    child: Text(_getRecurrenceTypeLabel(type)),
                                  );
                                }).toList(),
                                onChanged: (newValue) {
                                  setState(() {
                                    _selectedRecurrenceType = newValue!;
                                    // Reset recurrence value and end date when type changes
                                    _recurrenceValue = null;
                                    _recurrenceEndsDate = null;
                                    _selectedWeekdays.clear();
                                    // If a specific date was set, it's generally cleared for recurring tasks
                                    // or it becomes the starting point of recurrence. For simplicity, we'll
                                    // keep it, but in a more complex app, you might auto-set it based on recurrence.
                                  });
                                },
                              ),
                            ),
                            // NEW: Conditional recurrence input fields
                            _buildRecurrenceOptions(),
                            // NEW: Recurrence Ends Date selection
                            if (_selectedRecurrenceType != RecurrenceType.none)
                              ListTile(
                                leading: const Icon(Icons.event_busy),
                                title: const Text('Recurrence Ends'),
                                subtitle: Text(
                                  _recurrenceEndsDate == null
                                      ? 'Never'
                                      : _formatDateWithYear(
                                          _recurrenceEndsDate!,
                                        ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (_recurrenceEndsDate != null)
                                      IconButton(
                                        icon: const Icon(Icons.clear),
                                        onPressed: () {
                                          setState(() {
                                            _recurrenceEndsDate = null;
                                          });
                                        },
                                      ),
                                    const Icon(Icons.arrow_forward_ios),
                                  ],
                                ),
                                onTap: _selectRecurrenceEndDate,
                              ),
                          ],
                        ),
                      ),

                      const Spacer(), // Pushes buttons to the bottom
                      // Action Buttons
                      ElevatedButton(
                        onPressed: _isLoading ? null : _saveTask,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                ),
                              )
                            : Text(
                                widget.task == null
                                    ? 'Add Task'
                                    : 'Save Changes',
                                style: const TextStyle(fontSize: 18),
                              ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: _isLoading
                            ? null
                            : () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(fontSize: 18),
                        ),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// NEW: Builds recurrence-specific input fields based on _selectedRecurrenceType.
  Widget _buildRecurrenceOptions() {
    switch (_selectedRecurrenceType) {
      case RecurrenceType.none:
        return const SizedBox.shrink(); // No options for no recurrence
      case RecurrenceType.daily:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Every day (or set value for every N days - advanced)'),
              // For simplicity, we'll assume every day for now.
              // You could add a TextField here for "Every N days"
              // TextFormField(
              //   initialValue: _recurrenceValue?.toString() ?? '1',
              //   keyboardType: TextInputType.number,
              //   decoration: const InputDecoration(labelText: 'Every N days'),
              //   onChanged: (value) {
              //     setState(() {
              //       _recurrenceValue = int.tryParse(value);
              //     });
              //   },
              // ),
            ],
          ),
        );
      case RecurrenceType.weekly:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Repeat on:'),
              Wrap(
                spacing: 8.0,
                children: List.generate(7, (index) {
                  final weekday = index + 1; // 1 for Monday, 7 for Sunday
                  final isSelected = _selectedWeekdays.contains(weekday);
                  return ChoiceChip(
                    label: Text(
                      DateFormat(
                        'EEE',
                      ).format(DateTime(2023, 1, 1).add(Duration(days: index))),
                    ), // Mon, Tue, etc.
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedWeekdays.add(weekday);
                        } else {
                          _selectedWeekdays.remove(weekday);
                        }
                        // Convert selected weekdays to a bitmask
                        _recurrenceValue = 0;
                        for (var day in _selectedWeekdays) {
                          _recurrenceValue =
                              _recurrenceValue! | (1 << (day - 1));
                        }
                      });
                    },
                  );
                }),
              ),
              if (_selectedWeekdays.isEmpty)
                const Text(
                  'Please select at least one day for weekly recurrence.',
                  style: TextStyle(color: Colors.red, fontSize: 12),
                ),
            ],
          ),
        );
      case RecurrenceType.monthly:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                initialValue: (_recurrenceValue ?? (_selectedDate?.day ?? 1))
                    .toString(),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Day of month (1-31)',
                ),
                validator: (value) {
                  final day = int.tryParse(value ?? '');
                  if (day == null || day < 1 || day > 31) {
                    return 'Please enter a valid day (1-31)';
                  }
                  return null;
                },
                onChanged: (value) {
                  setState(() {
                    _recurrenceValue = int.tryParse(value);
                  });
                },
              ),
            ],
          ),
        );
      case RecurrenceType.yearly:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Repeats every year on ${_formatDateWithYear(_selectedDate ?? DateTime.now())}',
              ),
              // For yearly, recurrenceValue could be the month+day combination if needed,
              // but often the original dueDate's month/day is enough.
            ],
          ),
        );
    }
  }

  /// NEW: Helper to get the label for recurrence type.
  String _getRecurrenceTypeLabel(RecurrenceType type) {
    switch (type) {
      case RecurrenceType.none:
        return 'Do not repeat';
      case RecurrenceType.daily:
        return 'Daily';
      case RecurrenceType.weekly:
        return 'Weekly';
      case RecurrenceType.monthly:
        return 'Monthly';
      case RecurrenceType.yearly:
        return 'Yearly';
    }
  }

  /// NEW: Helper to get a summary string for the selected recurrence.
  String _getRecurrenceSummary() {
    if (_selectedRecurrenceType == RecurrenceType.none) {
      return 'No recurrence set';
    }

    String summary = _getRecurrenceTypeLabel(_selectedRecurrenceType);

    if (_selectedRecurrenceType == RecurrenceType.weekly &&
        _selectedWeekdays.isNotEmpty) {
      final sortedDays = _selectedWeekdays
          .map(
            (day) => DateFormat(
              'EEE',
            ).format(DateTime(2023, 1, 1).add(Duration(days: day - 1))),
          )
          .toList();
      summary += ' on ${sortedDays.join(', ')}';
    } else if (_selectedRecurrenceType == RecurrenceType.monthly &&
        _recurrenceValue != null) {
      summary += ' on day $_recurrenceValue';
    } else if (_selectedRecurrenceType == RecurrenceType.yearly &&
        _selectedDate != null) {
      summary += ' on ${_formatDateWithYear(_selectedDate!)}';
    }

    if (_recurrenceEndsDate != null) {
      summary += ' until ${_formatDateWithYear(_recurrenceEndsDate!)}';
    } else if (_selectedRecurrenceType != RecurrenceType.none) {
      summary += ' (Forever)';
    }

    return summary;
  }

  /// Handles the date picker logic for the normal due date.
  Future<void> _selectDate() async {
    // First, show the date picker
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(
        const Duration(days: 365 * 5),
      ), // Allow past dates for initial selection
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
      helpText: 'Select due date',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(
              context,
            ).colorScheme.copyWith(primary: Colors.blue),
          ),
          child: child!,
        );
      },
    );

    // or set to midnight if there was no previous date.
    setState(() {
      _selectedDate = pickedDate;
    });
  }

  /// Handles the date picker logic for the normal due date.
  Future<void> _selectTime() async {
    // First, show the date picker

    // If a date was picked, now show the time picker
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(DateTime.now()),
      helpText: 'Select notification time',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(
              context,
            ).colorScheme.copyWith(primary: Colors.blue),
          ),
          child: child!,
        );
      },
    );

    // If a time was also picked, combine the date and time
    setState(() {
      _selectedTime = TimeOfDay(
        hour: pickedTime!.hour,
        minute: pickedTime.minute,
      );
    });
  }

  /// NEW: Handles the date picker logic for the recurrence ends date.
  Future<void> _selectRecurrenceEndDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate:
          _recurrenceEndsDate ??
          _selectedDate ??
          DateTime.now().add(
            const Duration(days: 365),
          ), // Default to 1 year from now
      firstDate: _selectedDate?.isAfter(DateTime.now()) ?? true
          ? (_selectedDate ?? DateTime.now())
          : DateTime.now(), // Ends date cannot be before due date
      lastDate: DateTime.now().add(
        const Duration(days: 365 * 20),
      ), // 20 years from now
      helpText: 'Select recurrence end date',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(
              context,
            ).colorScheme.copyWith(primary: Colors.blue),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _recurrenceEndsDate = picked;
      });
    }
  }

  /// Formats a DateTime object into a user-friendly string (without year if same year).
  String _formatDate(DateTime? date) {
    if (date == null) {
      return 'No due date selected';
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final selectedDay = DateTime(date.year, date.month, date.day);

    if (selectedDay == today) {
      return 'Today (${DateFormat('d/M/yyyy').format(date)})';
    } else if (selectedDay == tomorrow) {
      return 'Tomorrow (${DateFormat('d/M/yyyy').format(date)})';
    } else {
      return DateFormat('d/M/yyyy').format(date);
    }
  }

  String _formatTime(TimeOfDay? time) {
    if (time == null) {
      return 'No time selected';
    } else {
      return "${time.hour}:${time.minute}";
    }
  }

  /// NEW: Formats a DateTime object into a user-friendly string including the year.
  String _formatDateWithYear(DateTime date) {
    return DateFormat('d/M/yyyy').format(date);
  }

  /// Provides helper text for the selected due date.
  String _getDateHelperText() {
    if (_selectedDate == null) {
      return 'Optional: Tap to select a due date';
    }
    if (_isOverdue()) {
      return 'This date is in the past';
    }

    final now = DateTime.now();
    final difference = _selectedDate!.difference(now).inDays;

    if (difference == 0) {
      return 'Due today';
    } else if (difference == 1) {
      return 'Due tomorrow';
    } else if (difference > 1) {
      return 'Due in $difference days';
    } else {
      return 'Past due date';
    }
  }

  /// Checks if the selected date is in the past relative to today.
  bool _isOverdue() {
    if (_selectedDate == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
    );
    return selected.isBefore(today);
  }

  /// Saves the task (either new or updated) and calls the `onSave` callback.
  void _saveTask() async {
    print('_saveTask 1......');
    if (!_formKey.currentState!.validate()) {
      return;
    }
    print('_saveTask 2......');
    // NEW: Validation for weekly recurrence
    if (_selectedRecurrenceType == RecurrenceType.weekly &&
        _selectedWeekdays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please select at least one day for weekly recurrence.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    print('_saveTask 3......');
    setState(() {
      _isLoading = true;
    });

    await Future.delayed(const Duration(milliseconds: 500));
    print('_saveTask 4......');
    Task taskToSave;
    if (widget.task == null) {
      taskToSave = Task(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        description: _descriptionController.text.trim(),
        dueDate: _selectedDate,
        notificationTime: _selectedTime,
        // NEW: Assign recurrence fields
        recurrenceType: _selectedRecurrenceType,
        recurrenceValue: _recurrenceValue,
        recurrenceEndsDate: _recurrenceEndsDate,
      );
    } else {
      taskToSave = widget.task!.copyWith(
        description: _descriptionController.text.trim(),
        dueDate: _selectedDate,
        notificationTime: _selectedTime,
        // NEW: Assign recurrence fields
        recurrenceType: _selectedRecurrenceType,
        recurrenceValue: _recurrenceValue,
        recurrenceEndsDate: _recurrenceEndsDate,
      );
    }
    print('_saveTask 5......');
    // Call the notification service to schedule the notification
    if (taskToSave.dueDate != null && taskToSave.notificationTime != null) {
      print('scheduleNotification......');
      await notificationService.scheduleNotification(taskToSave);
      // await notificationService.scheduleReminder(
      //   id: 1,
      //   title: 'Scheduled Notification',
      //   body: 'Body of Scheduled Notification',
      // );
    } else {
      print('cancelNotification......');
      await notificationService.cancelNotification(taskToSave.id);
    }

    widget.onSave(taskToSave);

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}

// lib/models/task.dart

import 'package:flutter/material.dart';
import '../services/notification_service.dart';

enum TaskStatus { pending, completed }

// Create a global instance of the notification service
final NotificationService notificationService = NotificationService();

// Enum for recurrence tasks
enum RecurrenceType { none, daily, weekly, monthly, yearly }

class Task {
  final String id;
  final String description;
  TaskStatus status;
  DateTime? dueDate;
  TimeOfDay? notificationTime;
  DateTime? completionDate;
  final DateTime createdAt;

  // Recurrence fields
  RecurrenceType recurrenceType;
  int?
  recurrenceValue; // e.g., for weekly: bitmask of weekdays; for monthly: day of month
  DateTime? recurrenceEndsDate; // Optional end date for recurrence

  Task({
    required this.id,
    required this.description,
    this.status = TaskStatus.pending,
    this.dueDate,
    this.notificationTime,
    this.completionDate,
    DateTime? createdAt,

    // Recurrence fields
    this.recurrenceType = RecurrenceType.none,
    this.recurrenceValue,
    this.recurrenceEndsDate,
  }) : createdAt = createdAt ?? DateTime.now();

  // Convenience getters
  bool get isCompleted => status == TaskStatus.completed;
  bool get isPending => status == TaskStatus.pending;

  // Check if task is overdue
  bool get isOverdue {
    if (isCompleted || dueDate == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueDate!.year, dueDate!.month, dueDate!.day);
    return due.isBefore(today);
  }

  bool get isDueTodayAndNotificationTimePassed {
    if (dueDate == null || notificationTime == null) return false;
    final now = TimeOfDay.now();
    return isDueToday &&
        (now.hour > notificationTime!.hour ||
            (now.hour == notificationTime!.hour &&
                now.minute >= notificationTime!.minute));
  }

  // Check if task is due today
  bool get isDueToday {
    if (dueDate == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueDate!.year, dueDate!.month, dueDate!.day);
    return due.isAtSameMomentAs(today);
  }

  // Mark task as completed
  void markCompleted() async {
    await notificationService.cancelNotification(this.id);
    status = TaskStatus.completed;
    completionDate = DateTime.now();
  }

  // Mark task as pending
  void markPending() async {
    await notificationService.scheduleNotification(this);
    status = TaskStatus.pending;
    completionDate = null;
  }

  // Toggle completion status
  void toggleCompletion() {
    if (isCompleted) {
      markPending();
    } else {
      markCompleted();
    }
  }

  // Create a copy of the task with updated fields
  Task copyWith({
    String? id,
    String? description,
    TaskStatus? status,
    DateTime? dueDate,
    TimeOfDay? notificationTime,
    DateTime? completionDate,
    DateTime? createdAt,

    // Recurrence fields
    RecurrenceType? recurrenceType,
    int? recurrenceValue,
    DateTime? recurrenceEndsDate,
  }) {
    return Task(
      id: id ?? this.id,
      description: description ?? this.description,
      status: status ?? this.status,
      dueDate: dueDate ?? this.dueDate,
      notificationTime: notificationTime ?? this.notificationTime,
      completionDate: completionDate ?? this.completionDate,
      createdAt: createdAt ?? this.createdAt,

      // Recurrence fields
      recurrenceType: recurrenceType ?? this.recurrenceType,
      recurrenceValue: recurrenceValue ?? this.recurrenceValue,
      recurrenceEndsDate: recurrenceEndsDate ?? this.recurrenceEndsDate,
    );
  }

  // Convert to Map (for database storage later)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'description': description,
      'status': status.index,
      'dueDate': dueDate?.millisecondsSinceEpoch,
      'notificationHour': notificationTime?.hour,
      'notificationMinute': notificationTime?.minute,
      'completionDate': completionDate?.millisecondsSinceEpoch,
      'createdAt': createdAt.millisecondsSinceEpoch,

      // Add recurrence fields to map
      'recurrenceTYpe': recurrenceType.index,
      'recurrenceValue': recurrenceValue,
      'recurrenceEndsDate': recurrenceEndsDate?.millisecondsSinceEpoch,
    };
  }

  // Create Task from Map (for database loading later)
  factory Task.fromMap(Map<String, dynamic> map) {
    final int? hour = map['notificationHour'] as int?;
    final int? minute = map['notificationMinute'] as int?;
    final TimeOfDay? notificationTime = (hour != null && minute != null)
        ? TimeOfDay(hour: hour, minute: minute)
        : null;

    return Task(
      // Make sure all required fields have a fallback
      id:
          map['id'] as String? ??
          DateTime.now().millisecondsSinceEpoch
              .toString(), // Provide fallback ID
      description:
          map['description'] as String? ??
          'No description', // Provide fallback description
      status:
          TaskStatus.values[map['status'] as int? ??
              TaskStatus.pending.index], // Robustly handle status
      dueDate: map['dueDate'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['dueDate'])
          : null,
      notificationTime: notificationTime,
      completionDate: map['completionDate'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['completionDate'])
          : null,
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'])
          : DateTime.now(), // Provide fallback for createdAt
      // NEW: Read recurrence fields from map with fallbacks
      recurrenceType: RecurrenceType
          .values[map['recurrenceType'] as int? ?? RecurrenceType.none.index],
      recurrenceValue: map['recururrenceValue'] as int?,
      recurrenceEndsDate: map['recurrenceEndsDate'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['recurrenceEndsDate'])
          : null,
    );
  }

  @override
  String toString() {
    return 'Task{id: $id, description: $description, status: $status, dueDate: $dueDate, notificationTime: $notificationTime}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Task && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

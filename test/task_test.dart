import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_app/models/task.dart';

void main() {
  group('Task', () {
    test('toMap y fromMap conservan todos los datos', () {
      final task = Task(
        id: '1',
        description: 'Pagar la luz',
        dueDate: DateTime(2026, 1, 15),
        notificationTime: const TimeOfDay(hour: 9, minute: 30),
        createdAt: DateTime(2026, 1, 1),
        recurrenceType: RecurrenceType.monthly,
        recurrenceValue: 15,
        recurrenceEndsDate: DateTime(2026, 12, 31),
      );

      final copy = Task.fromMap(task.toMap());

      expect(copy.id, task.id);
      expect(copy.description, task.description);
      expect(copy.status, task.status);
      expect(copy.dueDate, task.dueDate);
      expect(copy.notificationTime, task.notificationTime);
      expect(copy.createdAt, task.createdAt);
      expect(copy.recurrenceType, task.recurrenceType);
      expect(copy.recurrenceValue, task.recurrenceValue);
      expect(copy.recurrenceEndsDate, task.recurrenceEndsDate);
    });

    test('una tarea pendiente con fecha pasada está atrasada', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final task = Task(id: '1', description: 'Prueba', dueDate: yesterday);

      expect(task.isOverdue, isTrue);
    });

    test('una tarea completada nunca está atrasada', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final task = Task(
        id: '1',
        description: 'Prueba',
        dueDate: yesterday,
        status: TaskStatus.completed,
      );

      expect(task.isOverdue, isFalse);
    });
  });
}

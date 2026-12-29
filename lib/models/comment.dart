// lib/models/comment.dart

import 'package:uuid/uuid.dart'; // Make sure to add uuid to your pubspec.yaml

class Comment {
  final String id;
  final String taskId; // The ID of the task this comment belongs to
  final String content;
  final DateTime createdAt;

  Comment({
    String? id,
    required this.taskId,
    required this.content,
    DateTime? createdAt,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now();

  // Convert a Comment object into a Map for database insertion
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'taskId': taskId,
      'content': content,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  // Create a Comment object from a Map retrieved from the database
  factory Comment.fromMap(Map<String, dynamic> map) {
    return Comment(
      id: map['id'] as String? ?? const Uuid().v4(), // Fallback for ID
      taskId: map['taskId'] as String? ?? '', // Fallback for taskId
      content: map['content'] as String? ?? '', // Fallback for content
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'])
          : DateTime.now(), // Fallback for createdAt
    );
  }

  @override
  String toString() {
    return 'Comment{id: $id, taskId: $taskId, content: $content, createdAt: $createdAt}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Comment && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

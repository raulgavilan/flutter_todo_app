// lib/services/database_helper.dart

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/task.dart';
import '../models/comment.dart'; // NEW: Import the Comment model

class DatabaseHelper {
  static Database? _database;
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  DatabaseHelper._privateConstructor();

  // NEW: Increment database version for migration
  static const int _databaseVersion = 3; // Changed from 1 to 2

  static const String _databaseName = "tasks.db";
  static const String _tableName = "tasks";
  static const String _commentsTableName =
      "comments"; // NEW: Comments table name

  // Task Column names (already defined)
  static const String columnId = 'id';
  static const String columnDescription = 'description';
  static const String columnStatus = 'status';
  static const String columnDueDate = 'dueDate';

  static const String columnNotificationHour = 'notificationHour';
  static const String columnNotificationMinute = 'notificationMinute';

  static const String columnCompletionDate = 'completionDate';
  static const String columnCreatedAt = 'createdAt';
  // NEW: Recurrence Columns (already defined in task.dart, but good to list here for clarity)
  static const String columnRecurrenceType = 'recurrenceType';
  static const String columnRecurrenceValue = 'recurrenceValue';
  static const String columnRecurrenceEndsDate = 'recurrenceEndsDate';

  // NEW: Comment Column names
  static const String columnCommentId = 'id';
  static const String columnCommentTaskId = 'taskId';
  static const String columnCommentContent = 'content';
  static const String columnCommentCreatedAt = 'createdAt';

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, _databaseName);

    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade, // Will be called when version changes from 1 to 2
    );
  }

  /// Creates the tasks and comments tables when the database is first created.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_tableName (
        $columnId TEXT PRIMARY KEY,
        $columnDescription TEXT NOT NULL,
        $columnStatus INTEGER NOT NULL,
        $columnDueDate INTEGER NULL,
        $columnNotificationHour INTEGER NULL,
        $columnNotificationMinute INTEGAR NULL,
        $columnCompletionDate INTEGER,
        $columnCreatedAt INTEGER NOT NULL,
        $columnRecurrenceType INTEGER NOT NULL DEFAULT 0,
        $columnRecurrenceValue INTEGER NULL,
        $columnRecurrenceEndsDate INTEGER NULL
      )
    ''');
    // NEW: Create comments table
    await db.execute('''
      CREATE TABLE $_commentsTableName (
        $columnCommentId TEXT PRIMARY KEY,
        $columnCommentTaskId TEXT NOT NULL,
        $columnCommentContent TEXT NOT NULL,
        $columnCommentCreatedAt INTEGER NOT NULL,
        FOREIGN KEY ($columnCommentTaskId) REFERENCES $_tableName($columnId) ON DELETE CASCADE
      )
    ''');
    print('Database created with version $version');
  }

  /// Handles database migrations when the database version changes.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 4) {
      try {
        await db.execute(
          "ALTER TABLE $_tableName ADD COLUMN $columnNotificationHour INTEGER NULL",
        );
      } catch (e) {
        print("Column $columnNotificationHour already exist or $e");
      }

      try {
        await db.execute(
          "ALTER TABLE $_tableName ADD COLUMN $columnNotificationMinute INTEGER NULL",
        );
      } catch (e) {
        print("Column $columnNotificationMinute already exist or $e");
      }

      // Migrate from version 1 to 2: Add recurrence columns if not present
      /*       try {
        await db.execute(
          "ALTER TABLE $_tableName ADD COLUMN $columnRecurrenceType INTEGER NOT NULL DEFAULT 0",
        );
      } catch (e) {
        print("Column $columnRecurrenceType already exists or other error: $e");
      }
      try {
        await db.execute(
          "ALTER TABLE $_tableName ADD COLUMN $columnRecurrenceValue INTEGER NULL",
        );
      } catch (e) {
        print(
          "Column $columnRecurrenceValue already exists or other error: $e",
        );
      }
      try {
        await db.execute(
          "ALTER TABLE $_tableName ADD COLUMN $columnRecurrenceEndsDate INTEGER NULL",
        );
      } catch (e) {
        print(
          "Column $columnRecurrenceEndsDate already exists or other error: $e",
        );
      } */

      // NEW: Create the comments table if upgrading from a version before 2
      /*
      await db.execute('''
        CREATE TABLE $_commentsTableName (
          $columnCommentId TEXT PRIMARY KEY,
          $columnCommentTaskId TEXT NOT NULL,
          $columnCommentContent TEXT NOT NULL,
          $columnCommentCreatedAt INTEGER NOT NULL,
          FOREIGN KEY ($columnCommentTaskId) REFERENCES $_tableName($columnId) ON DELETE CASCADE
        )
      ''');
      print('Created $_commentsTableName table during upgrade to version 3');*/
    }
    print('Database upgraded from version $oldVersion to $newVersion');
  }

  // Task methods (insertTask, getTasks, updateTask, deleteTask, close - remain the same)

  Future<int> insertTask(Task task) async {
    try {
      final db = await instance.database;
      return await db.insert(
        _tableName,
        task.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      print('Error inserting task: $e');
      throw Exception('Failed to add task: $e');
    }
  }

  Future<List<Task>> getTasks() async {
    try {
      final db = await instance.database;
      final List<Map<String, dynamic>> maps = await db.query(_tableName);
      return List.generate(maps.length, (i) {
        return Task.fromMap(maps[i]);
      });
    } catch (e) {
      print('Error getting tasks: $e');
      throw Exception('Failed to load tasks: $e');
    }
  }

  Future<int> updateTask(Task task) async {
    try {
      final db = await instance.database;
      return await db.update(
        _tableName,
        task.toMap(),
        where: '$columnId = ?',
        whereArgs: [task.id],
      );
    } catch (e) {
      print('Error updating task: $e');
      throw Exception('Failed to update task: $e');
    }
  }

  Future<int> deleteTask(String id) async {
    try {
      final db = await instance.database;
      return await db.delete(
        _tableName,
        where: '$columnId = ?',
        whereArgs: [id],
      );
    } catch (e) {
      print('Error deleting task: $e');
      throw Exception('Failed to delete task: $e');
    }
  }

  /// NEW: Inserts a new comment into the database.
  Future<int> insertComment(Comment comment) async {
    try {
      final db = await instance.database;
      return await db.insert(
        _commentsTableName,
        comment.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      print('Error inserting comment: $e');
      throw Exception('Failed to add comment: $e');
    }
  }

  /// NEW: Retrieves all comments for a specific task from the database.
  Future<List<Comment>> getCommentsForTask(String taskId) async {
    try {
      final db = await instance.database;
      final List<Map<String, dynamic>> maps = await db.query(
        _commentsTableName,
        where: '$columnCommentTaskId = ?',
        whereArgs: [taskId],
        orderBy:
            '$columnCommentCreatedAt ASC', // Order comments by creation time
      );
      return List.generate(maps.length, (i) {
        return Comment.fromMap(maps[i]);
      });
    } catch (e) {
      print('Error getting comments for task $taskId: $e');
      throw Exception('Failed to load comments: $e');
    }
  }

  /// Closes the database connection.
  Future<void> close() async {
    final db = await instance.database;
    await db.close();
    _database = null;
  }
}

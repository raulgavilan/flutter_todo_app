// lib/widgets/task_chat_view.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/task.dart';
import '../models/comment.dart';
import '../services/database_helper.dart';
import 'add_edit_task_screen.dart'; // To navigate to the edit screen

class TaskChatView extends StatefulWidget {
  final Task task;
  final VoidCallback onTaskUpdated; // Callback to refresh tasks in parent

  const TaskChatView({
    Key? key,
    required this.task,
    required this.onTaskUpdated,
  }) : super(key: key);

  @override
  State<TaskChatView> createState() => _TaskChatViewState();
}

class _TaskChatViewState extends State<TaskChatView> {
  final TextEditingController _commentController = TextEditingController();
  List<Comment> _comments = [];
  bool _isLoadingComments = true;
  Task? _currentTask; // To hold the potentially updated task

  @override
  void initState() {
    super.initState();
    _currentTask = widget.task;
    _loadComments();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    setState(() {
      _isLoadingComments = true;
    });
    try {
      final loadedComments = await DatabaseHelper.instance.getCommentsForTask(
        widget.task.id,
      );
      setState(() {
        _comments = loadedComments;
      });
    } catch (e) {
      print('Error loading comments: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load comments: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isLoadingComments = false;
      });
    }
  }

  Future<void> _addComment() async {
    if (_commentController.text.trim().isEmpty) return;

    final newComment = Comment(
      taskId: widget.task.id,
      content: _commentController.text.trim(),
    );

    try {
      await DatabaseHelper.instance.insertComment(newComment);
      _commentController.clear();
      await _loadComments(); // Reload comments to show the new one
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Comment added!'),
            duration: Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      print('Error adding comment: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add comment: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return DateFormat('MMM d, yyyy HH:mm').format(dateTime);
  }

  Future<void> _navigateToEditTaskScreen() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AddEditTaskScreen(
          task: _currentTask, // Pass the current state of the task
          onSave: (updatedTask) async {
            try {
              await DatabaseHelper.instance.updateTask(updatedTask);
              setState(() {
                _currentTask = updatedTask; // Update local task state
              });
              widget.onTaskUpdated(); // Notify parent to refresh
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Task updated successfully! 👝'),
                  ),
                );
              }
            } catch (e) {
              print('Error updating task from chat view: $e');
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Failed to update task: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            }
          },
        ),
      ),
    );
    // After returning from edit screen, ensure the task details are refreshed
    setState(
      () {},
    ); // This will re-render the TaskChatView with potentially updated task details
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentTask?.description ?? 'Task Details'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Column(
        children: [
          // Task Details Card (optional, but good for context)
          Card(
            margin: const EdgeInsets.all(8.0),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _currentTask?.description ?? 'No Description',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_currentTask?.dueDate != null)
                    Text(
                      'Due: ${DateFormat('MMM d, yyyy').format(_currentTask!.dueDate!)}',
                    ),
                  if (_currentTask?.recurrenceType != RecurrenceType.none)
                    Text(
                      'Recurrence: ${_currentTask?.recurrenceType.toString().split('.').last}',
                    ),
                  // Add more task details as needed
                ],
              ),
            ),
          ),
          const Divider(),
          Expanded(
            child: _isLoadingComments
                ? const Center(child: CircularProgressIndicator())
                : _comments.isEmpty
                ? const Center(
                    child: Text(
                      'No comments yet. Be the first to add one!',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    itemCount: _comments.length,
                    itemBuilder: (context, index) {
                      final comment = _comments[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                comment.content,
                                style: const TextStyle(fontSize: 16),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatDateTime(comment.createdAt),
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    decoration: InputDecoration(
                      hintText: 'Add a comment...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
                    maxLines: null, // Allows multiline input
                    keyboardType: TextInputType.multiline,
                  ),
                ),
                const SizedBox(width: 8),
                FloatingActionButton(
                  mini: true,
                  onPressed: _addComment,
                  child: const Icon(Icons.send),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 16.0, top: 8.0),
            child: ElevatedButton.icon(
              onPressed: _navigateToEditTaskScreen,
              icon: const Icon(Icons.edit),
              label: const Text('Edit Task'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(
                  double.infinity,
                  48,
                ), // Full width button
              ),
            ),
          ),
        ],
      ),
    );
  }
}

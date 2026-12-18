import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../models/task_model.dart';
import '../providers/task_provider.dart';
import '../widgets/task_form.dart';

class EditTaskScreen extends ConsumerWidget {
  final TaskModel task;

  const EditTaskScreen({
    super.key,
    required this.task,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Task')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: TaskForm(
              initialTask: task,
              submitLabel: 'Save Changes',
              onSubmit: ({
                required title,
                required description,
                required priority,
                required dueDate,
              }) async {
                try {
                  final updated =
                      await ref.read(taskListProvider.notifier).updateTask(
                            id: task.id,
                            title: title,
                            description: description,
                            priority: priority,
                            dueDate: dueDate,
                          );
                  if (context.mounted) {
                    AppFeedback.showSuccess(context, 'Task updated');
                    Navigator.of(context).pop(updated);
                  }
                } on ApiException catch (e) {
                  if (context.mounted) {
                    AppFeedback.showError(context, e.message);
                  }
                }
              },
            ),
          ),
        ),
      ),
    );
  }
}

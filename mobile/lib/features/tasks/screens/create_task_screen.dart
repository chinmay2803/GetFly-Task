import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../providers/task_provider.dart';
import '../widgets/task_form.dart';

class CreateTaskScreen extends ConsumerWidget {
  const CreateTaskScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Task')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: TaskForm(
              submitLabel: 'Create Task',
              onSubmit: ({
                required title,
                required description,
                required priority,
                required dueDate,
              }) async {
                try {
                  await ref.read(taskListProvider.notifier).createTask(
                        title: title,
                        description: description,
                        priority: priority,
                        dueDate: dueDate,
                      );
                  if (context.mounted) {
                    AppFeedback.showSuccess(context, 'Task created');
                    Navigator.of(context).pop(true);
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

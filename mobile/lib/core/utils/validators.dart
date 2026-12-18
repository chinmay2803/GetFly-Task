class FormValidators {
  FormValidators._();

  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$',
  );

  static String? validateName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Name is required';
    }
    if (trimmed.length < 2) {
      return 'Name must be at least 2 characters';
    }
    if (trimmed.length > 80) {
      return 'Name cannot exceed 80 characters';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email is required';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? validatePassword(String? value, {String label = 'Password'}) {
    final val = value ?? '';
    if (val.isEmpty) {
      return '$label is required';
    }
    if (val.length < 8) {
      return '$label must be at least 8 characters';
    }
    if (val.length > 128) {
      return '$label cannot exceed 128 characters';
    }
    return null;
  }

  static String? validateRequired(String? value, String fieldName) {
    if ((value?.trim() ?? '').isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? validateTaskTitle(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Task title cannot be empty';
    }
    if (trimmed.length > 120) {
      return 'Task title cannot exceed 120 characters';
    }
    return null;
  }

  static String? validateTaskDescription(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.length > 2000) {
      return 'Description cannot exceed 2000 characters';
    }
    return null;
  }
}

// notepad_app — ConfirmationDialog.
//
// Spec §7.2: shared/widgets/confirmation_dialog.dart.
// Reusable wrapper around AlertDialog for "are you sure?" prompts.
// Returns true if the user confirmed, false (or null via dismiss) otherwise.

import 'package:flutter/material.dart';

class ConfirmationDialog {
  const ConfirmationDialog._();

  static Future<bool?> show({
    required BuildContext context,
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool destructive = false,
  }) {
    final theme = Theme.of(context);
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.error,
                    foregroundColor: theme.colorScheme.onError,
                  )
                : null,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }
}

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tasks_scheduler/l10n/app_localizations.dart';
import 'package:tasks_scheduler/providers/confirmation_provider.dart';

Future<bool> confirmMoveToTrash(BuildContext context) async {
  final confirmationProvider = context.read<ConfirmationProvider>();
  if (!confirmationProvider.confirmMoveToTrash) {
    return true;
  }

  final l10n = AppLocalizations.of(context)!;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Row(
        children: [
          Icon(
            FluentIcons.delete_24_regular,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(l10n.moveToTrashDialogTitle)),
        ],
      ),
      content: Text(l10n.moveToTrashDialogMessage),
      actions: [
        TextButton.icon(
          onPressed: () => Navigator.of(context).pop(false),
          icon: const Icon(FluentIcons.dismiss_24_regular),
          label: Text(l10n.cancelButton),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(FluentIcons.delete_24_regular),
          label: Text(l10n.moveToTrashAction),
        ),
      ],
    ),
  );

  return result ?? false;
}

Future<bool> confirmBulkMoveToTrash(BuildContext context, int count) async {
  if (count <= 1) {
    return confirmMoveToTrash(context);
  }

  final confirmationProvider = context.read<ConfirmationProvider>();
  if (!confirmationProvider.confirmMoveToTrash) {
    return true;
  }

  final l10n = AppLocalizations.of(context)!;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Row(
        children: [
          Icon(
            FluentIcons.delete_24_regular,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(l10n.bulkMoveToTrashDialogTitle)),
        ],
      ),
      content: Text(l10n.bulkMoveToTrashDialogMessage),
      actions: [
        TextButton.icon(
          onPressed: () => Navigator.of(context).pop(false),
          icon: const Icon(FluentIcons.dismiss_24_regular),
          label: Text(l10n.cancelButton),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(FluentIcons.delete_24_regular),
          label: Text(l10n.moveToTrashAction),
        ),
      ],
    ),
  );

  return result ?? false;
}

Future<bool> confirmDeleteForever(BuildContext context) async {
  final confirmationProvider = context.read<ConfirmationProvider>();
  if (!confirmationProvider.confirmDeleteForever) {
    return true;
  }

  final l10n = AppLocalizations.of(context)!;
  final theme = Theme.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Row(
        children: [
          Icon(
            FluentIcons.delete_dismiss_24_regular,
            color: theme.colorScheme.error,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(l10n.deleteForeverDialogTitle)),
        ],
      ),
      content: Text(l10n.deleteForeverDialogMessage),
      actions: [
        TextButton.icon(
          onPressed: () => Navigator.of(context).pop(false),
          icon: const Icon(FluentIcons.dismiss_24_regular),
          label: Text(l10n.cancelButton),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(FluentIcons.delete_dismiss_24_regular),
          label: Text(l10n.deleteForeverAction),
        ),
      ],
    ),
  );

  return result ?? false;
}

Future<bool> confirmBulkDeleteForever(BuildContext context, int count) async {
  if (count <= 1) {
    return confirmDeleteForever(context);
  }

  final confirmationProvider = context.read<ConfirmationProvider>();
  if (!confirmationProvider.confirmDeleteForever) {
    return true;
  }

  final l10n = AppLocalizations.of(context)!;
  final theme = Theme.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Row(
        children: [
          Icon(
            FluentIcons.delete_dismiss_24_regular,
            color: theme.colorScheme.error,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(l10n.bulkDeleteForeverDialogTitle(count))),
        ],
      ),
      content: Text(l10n.bulkDeleteForeverDialogMessage),
      actions: [
        TextButton.icon(
          onPressed: () => Navigator.of(context).pop(false),
          icon: const Icon(FluentIcons.dismiss_24_regular),
          label: Text(l10n.cancelButton),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(FluentIcons.delete_dismiss_24_regular),
          label: Text(l10n.deleteForeverAction),
        ),
      ],
    ),
  );

  return result ?? false;
}

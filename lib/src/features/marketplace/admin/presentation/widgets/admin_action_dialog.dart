import 'package:flutter/material.dart';

/// Reusable dialog for admin actions with confirm/cancel pattern
class AdminActionDialog extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final List<Widget> children;
  final String confirmLabel;
  final bool isDestructive;
  final VoidCallback? onCancel;
  final Future<void> Function() onConfirm;

  const AdminActionDialog({
    super.key,
    required this.title,
    required this.icon,
    this.iconColor = Colors.blue,
    required this.children,
    this.confirmLabel = 'Confirm',
    this.isDestructive = false,
    this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: const TextStyle(fontSize: 18))),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
      actions: [
        TextButton(
          onPressed: onCancel ?? () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        _AsyncConfirmButton(
          label: confirmLabel,
          isDestructive: isDestructive,
          onConfirm: onConfirm,
        ),
      ],
    );
  }
}

/// A button that shows a loading spinner while the async action executes
class _AsyncConfirmButton extends StatefulWidget {
  final String label;
  final bool isDestructive;
  final Future<void> Function() onConfirm;

  const _AsyncConfirmButton({
    required this.label,
    this.isDestructive = false,
    required this.onConfirm,
  });

  @override
  State<_AsyncConfirmButton> createState() => _AsyncConfirmButtonState();
}

class _AsyncConfirmButtonState extends State<_AsyncConfirmButton> {
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: _loading
          ? null
          : () async {
              setState(() => _loading = true);
              try {
                await widget.onConfirm();
              } catch (_) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Action failed. Please try again.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              } finally {
                if (mounted) setState(() => _loading = false);
              }
            },
      style: widget.isDestructive
          ? FilledButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            )
          : null,
      child: _loading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(widget.label),
    );
  }
}

/// A simple confirmation dialog
Future<bool?> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  IconData icon = Icons.warning_amber_rounded,
  Color iconColor = Colors.orange,
  String confirmLabel = 'Confirm',
  bool isDestructive = false,
}) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: const TextStyle(fontSize: 18))),
        ],
      ),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: isDestructive
              ? FilledButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                )
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
}

/// A form dialog with a dropdown + text fields, returns the Map of values
Future<Map<String, String>?> showAdminFormDialog(
  BuildContext context, {
  required String title,
  required List<AdminFormField> fields,
}) {
  final controllers = <String, TextEditingController>{};
  final dropdowns = <String, String>{};

  for (final f in fields) {
    if (f.type == AdminFormFieldType.dropdown) {
      dropdowns[f.key] = f.options!.first;
    } else {
      controllers[f.key] = TextEditingController(text: f.initialValue ?? '');
    }
  }

  return showDialog<Map<String, String>>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(title, style: const TextStyle(fontSize: 18)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: fields.map((f) {
                switch (f.type) {
                  case AdminFormFieldType.text:
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TextField(
                        controller: controllers[f.key],
                        decoration: InputDecoration(
                          labelText: f.label,
                          hintText: f.hint,
                          border: const OutlineInputBorder(),
                        ),
                        keyboardType: f.isNumeric
                            ? TextInputType.number
                            : TextInputType.text,
                        maxLines: f.multiline ? 3 : 1,
                      ),
                    );
                  case AdminFormFieldType.dropdown:
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: DropdownButtonFormField<String>(
                    isExpanded: true,
                        initialValue: dropdowns[f.key],
                        decoration: InputDecoration(
                          labelText: f.label,
                          border: const OutlineInputBorder(),
                        ),
                        items: f.options!
                            .map(
                              (o) => DropdownMenuItem(value: o, child: Text(o)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setDialogState(() => dropdowns[f.key] = v);
                          }
                        },
                      ),
                    );
                  case AdminFormFieldType.switchField:
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: SwitchListTile(
                        title: Text(f.label),
                        value: dropdowns[f.key] == 'true',
                        onChanged: (v) => setDialogState(
                          () => dropdowns[f.key] = v.toString(),
                        ),
                      ),
                    );
                }
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final result = <String, String>{};
                for (final f in fields) {
                  result[f.key] =
                      f.type == AdminFormFieldType.dropdown ||
                          f.type == AdminFormFieldType.switchField
                      ? dropdowns[f.key]!
                      : controllers[f.key]!.text;
                }
                Navigator.pop(ctx, result);
              },
              child: const Text('Submit'),
            ),
          ],
        );
      },
    ),
  );
}

enum AdminFormFieldType { text, dropdown, switchField }

class AdminFormField {
  final String key;
  final String label;
  final AdminFormFieldType type;
  final String? hint;
  final String? initialValue;
  final List<String>? options;
  final bool isNumeric;
  final bool multiline;

  const AdminFormField({
    required this.key,
    required this.label,
    this.type = AdminFormFieldType.text,
    this.hint,
    this.initialValue,
    this.options,
    this.isNumeric = false,
    this.multiline = false,
  });
}

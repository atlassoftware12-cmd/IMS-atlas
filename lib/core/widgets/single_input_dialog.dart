import 'package:flutter/material.dart';

/// Shows a single-field input dialog whose [TextEditingController] lifecycle
/// is safely tied to the dialog [State] so it is disposed only after the
/// exit animation completes.
Future<String?> showSingleInputDialog(
  BuildContext context, {
  required String title,
  required String labelText,
  String initialValue = '',
  String confirmLabel = 'Apply',
  String cancelLabel = 'Cancel',
  TextInputType keyboardType = TextInputType.text,
  String? Function(String? value)? validator,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _SingleInputDialog(
      title: title,
      labelText: labelText,
      initialValue: initialValue,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      keyboardType: keyboardType,
      validator: validator,
    ),
  );
}

class _SingleInputDialog extends StatefulWidget {
  const _SingleInputDialog({
    required this.title,
    required this.labelText,
    required this.initialValue,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.keyboardType,
    this.validator,
  });

  final String title;
  final String labelText;
  final String initialValue;
  final String confirmLabel;
  final String cancelLabel;
  final TextInputType keyboardType;
  final String? Function(String? value)? validator;

  @override
  State<_SingleInputDialog> createState() => _SingleInputDialogState();
}

class _SingleInputDialogState extends State<_SingleInputDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.validator != null && !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    Navigator.of(context).pop(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: widget.keyboardType,
          decoration: InputDecoration(labelText: widget.labelText),
          validator: widget.validator,
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

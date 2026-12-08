import 'package:flutter/material.dart';

import '../../../application/watchlist_controller.dart';

/// Asks for a watchlist name. [submit] returns an error message to show
/// inline (keeping the dialog open) or `null` on success.
Future<void> showWatchlistNameDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required String? Function(String name) submit,
  String initialName = '',
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _NameDialog(
      title: title,
      confirmLabel: confirmLabel,
      initialName: initialName,
      submit: submit,
    ),
  );
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.confirmLabel,
    required this.initialName,
    required this.submit,
  });

  final String title;
  final String confirmLabel;
  final String initialName;
  final String? Function(String name) submit;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initialName);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    final error = widget.submit(_controller.text);
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        maxLength: WatchlistController.maxNameLength + 6, // validated inline
        onChanged: (_) => setState(() => _error = null),
        onSubmitted: (_) => _confirm(),
        decoration: InputDecoration(
          hintText: 'e.g. Long term',
          errorText: _error,
          counterText: '',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
          onPressed: _confirm,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

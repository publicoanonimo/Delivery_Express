import 'package:flutter/material.dart';

import 'moto_loader.dart';

class StatePlaceholder extends StatelessWidget {
  final String message;
  final bool isLoading;
  final VoidCallback? retry;

  const StatePlaceholder({
    super.key,
    required this.message,
    this.isLoading = false,
    this.retry,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Center(child: MotoLoader(message: message, compact: true));
    }

    final textColor =
        Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: textColor),
            ),
            if (retry != null) ...[
              const SizedBox(height: 16),
              ElevatedButton(onPressed: retry, child: const Text('Reintentar')),
            ],
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import 'package:app/core/theme/app_theme_extension.dart';
import 'package:app/design_system/atoms/app_button.dart';

class ErrorStateWidget extends StatelessWidget {
  const ErrorStateWidget({
    super.key,
    this.message,
    this.onRetry,
  });

  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppTokens>()!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: tokens.errorColor),
            const SizedBox(height: 16),
            Text(
              message ?? 'Something went wrong',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: tokens.subtleColor),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 24),
              AppButton.secondary(label: 'Retry', onPressed: onRetry),
            ],
          ],
        ),
      ),
    );
  }
}

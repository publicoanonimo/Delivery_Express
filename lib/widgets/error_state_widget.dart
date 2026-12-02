import 'package:flutter/material.dart';

import '../exceptions/app_exception.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'press_scale_animation.dart';

class ErrorStateWidget extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final ErrorType errorType;

  const ErrorStateWidget({
    super.key,
    this.message = 'No pudimos cargar tu información',
    required this.onRetry,
    this.errorType = ErrorType.unknown,
  });

  @override
  Widget build(BuildContext context) {
    final errColor = _errorColor(errorType);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.82, end: 1.0),
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutBack,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.of(context).surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: errColor.withValues(alpha: 0.2),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryBlueDark.withValues(alpha: 0.08),
                      blurRadius: 18,
                      offset: const Offset(0, 5),
                    ),
                    BoxShadow(
                      color: errColor.withValues(alpha: 0.14),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(_errorIcon(errorType), color: errColor, size: 44),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.of(context).primaryBlueDark,
                fontSize: AppTextStyles.bodySize,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 18),
            PressScaleAnimation(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryBlue.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Reintentar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

IconData _errorIcon(ErrorType type) {
  switch (type) {
    case ErrorType.connection:
      return Icons.wifi_off_outlined;
    case ErrorType.server:
      return Icons.dns_outlined;
    case ErrorType.notFound:
      return Icons.search_off_outlined;
    case ErrorType.unauthorized:
      return Icons.lock_outline;
    case ErrorType.forbidden:
      return Icons.block_outlined;
    case ErrorType.validation:
      return Icons.rule_outlined;
    case ErrorType.timeout:
      return Icons.timer_off_outlined;
    case ErrorType.unknown:
      return Icons.error_outline;
  }
}

Color _errorColor(ErrorType type) =>
    type == ErrorType.notFound ? AppColors.amber : AppColors.danger;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Continues native launch branding while the saved session is restored.
class AppLaunchScreen extends StatelessWidget {
  const AppLaunchScreen({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.institutionalYellow,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 240),
          child: Image.asset(
            'assets/delivery_express_blue.png',
            fit: BoxFit.contain,
            semanticLabel: 'Delivery Express',
          ),
        ),
      ),
    ),
  );
}

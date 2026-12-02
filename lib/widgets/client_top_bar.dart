import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Shared floating header for the client's main tabs.
class ClientTopBar extends StatelessWidget {
  static const _bottomRadius = 40.0;
  static const _shape = BorderRadius.vertical(
    bottom: Radius.circular(_bottomRadius),
  );
  final String displayName;
  final VoidCallback onOpenClientDataCard;
  final int notificationCount;
  final VoidCallback onOpenDrawer;
  final VoidCallback onShowNotifications;

  const ClientTopBar({
    super.key,
    required this.displayName,
    required this.onOpenClientDataCard,
    required this.notificationCount,
    required this.onOpenDrawer,
    required this.onShowNotifications,
  });

  @override
  Widget build(BuildContext context) {
    final statusBarHeight = MediaQuery.viewPaddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemStatusBarContrastEnforced: false,
      ),
      child: Container(
        height: 72 + statusBarHeight,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          borderRadius: _shape,
          gradient: AppColors.yellowAccentGradient,
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryBlue.withValues(alpha: 0.14),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: _shape,
          child: Padding(
            padding: EdgeInsets.only(top: statusBarHeight),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: -30,
                  right: -30,
                  child: IgnorePointer(
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.23),
                            Colors.white.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -35,
                  left: -35,
                  child: IgnorePointer(
                    child: Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.3),
                            Colors.white.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Equal side insets keep the logo at the bar's geometric center.
                Positioned.fill(
                  left: 108,
                  right: 108,
                  top: 12,
                  bottom: 12,
                  child: Image.asset(
                    'assets/delivery_express_white.png',
                    fit: BoxFit.contain,
                    color: AppColors.primaryBlueDark,
                    semanticLabel: 'Delivery Express',
                  ),
                ),
                Positioned(
                  left: 8,
                  child: IconButton(
                    tooltip: 'Abrir menú',
                    onPressed: onOpenDrawer,
                    color: AppColors.primaryBlueDark,
                    iconSize: 28,
                    icon: const Icon(Icons.menu_rounded),
                  ),
                ),
                Positioned(
                  right: 8,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Datos del cliente',
                        onPressed: onOpenClientDataCard,
                        icon: Text(
                          (displayName.isEmpty ? 'U' : displayName[0])
                              .toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.primaryBlueDark,
                            fontSize: AppTextStyles.sectionSize,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: notificationCount == 0
                            ? 'Notificaciones'
                            : 'Notificaciones, $notificationCount sin leer',
                        onPressed: onShowNotifications,
                        color: AppColors.primaryBlueDark,
                        iconSize: 28,
                        icon: Badge(
                          isLabelVisible: notificationCount > 0,
                          backgroundColor: AppColors.danger,
                          textColor: Colors.white,
                          label: Text(
                            notificationCount > 99
                                ? '99+'
                                : '$notificationCount',
                          ),
                          child: const Icon(Icons.notifications_outlined),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

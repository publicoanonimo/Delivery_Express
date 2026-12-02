import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class ClientInfoCard extends StatelessWidget {
  final String name;
  final String email;
  final String phone;
  final String ci;
  final String address;
  final VoidCallback? onEdit;
  final VoidCallback? onClose;

  const ClientInfoCard({
    super.key,
    required this.name,
    required this.email,
    required this.phone,
    required this.ci,
    required this.address,
    this.onEdit,
    this.onClose,
  });

  Widget _buildRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primaryBlue.withValues(alpha: 0.06),
            child: Icon(icon, color: AppColors.primaryBlue, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: AppColors.of(context).textMuted,
                    fontSize: AppTextStyles.captionSize,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value.isEmpty ? 'No especificado' : value,
                  style: TextStyle(
                    color: AppColors.of(context).textPrimary,
                    fontSize: AppTextStyles.bodySize,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 12, 20),
          decoration: BoxDecoration(gradient: AppColors.blueGradient),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  gradient: AppColors.blueGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Datos del Cliente',
                      style: TextStyle(
                        fontSize: AppTextStyles.titleSize,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Tu información personal',
                      style: TextStyle(fontSize: AppTextStyles.captionSize, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              if (onClose != null)
                IconButton(
                  tooltip: 'Cerrar',
                  onPressed: onClose,
                  icon: const Icon(Icons.close_rounded, size: 20),
                  color: Colors.white70,
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildRow(
                context,
                Icons.person_outline_rounded,
                'Nombre completo',
                name,
              ),
              Divider(height: 1, color: AppColors.of(context).border),
              _buildRow(
                context,
                Icons.email_outlined,
                'Correo electrónico',
                email,
              ),
              Divider(height: 1, color: AppColors.of(context).border),
              _buildRow(
                context,
                Icons.phone_outlined,
                'Teléfono de contacto',
                phone,
              ),
              Divider(height: 1, color: AppColors.of(context).border),
              _buildRow(context, Icons.badge_outlined, 'CI / Carnet', ci),
              Divider(height: 1, color: AppColors.of(context).border),
              _buildRow(context, Icons.home_outlined, 'Dirección', address),
              if (onEdit != null) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onEdit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Editar perfil'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

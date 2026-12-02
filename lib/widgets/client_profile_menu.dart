import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/auth_provider.dart';
import '../providers/cliente_panel_provider.dart';
import '../providers/view_state.dart';
import '../screens/edit_profile_screen.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'client_info_card.dart';

Future<void> showClientProfilePopup(BuildContext parentContext) {
  return showDialog<void>(
    context: parentContext,
    barrierColor: AppColors.primaryBlueDark.withValues(alpha: 0.4),
    builder: (dialogContext) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      backgroundColor: AppColors.of(parentContext).surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(child: const _ClientProfilePopup()),
      ),
    ),
  );
}

class _ClientProfilePopup extends ConsumerStatefulWidget {
  const _ClientProfilePopup();

  @override
  ConsumerState<_ClientProfilePopup> createState() =>
      _ClientProfilePopupState();
}

class _ClientProfilePopupState extends ConsumerState<_ClientProfilePopup> {
  bool _editing = false;

  @override
  Widget build(BuildContext context) {
    final panel = ref.watch(clientePanelProvider).viewState;
    final cliente = panel is ViewStateSuccess<ClientePanelData>
        ? panel.data.cliente
        : ref.watch(authProvider).cliente;
    if (_editing) {
      return EditProfileScreen(
        initialCliente: cliente,
        embedded: true,
        onCancel: () => setState(() => _editing = false),
        onSaved: () => setState(() => _editing = false),
      );
    }
    if (cliente == null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Los datos del cliente aún no están disponibles.'),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cerrar'),
            ),
          ],
        ),
      );
    }
    return ClientInfoCard(
      name: cliente.nombreCompleto,
      email: cliente.correo,
      phone: cliente.telefono,
      ci: cliente.ci,
      address: cliente.direccion,
      onClose: () => Navigator.pop(context),
      onEdit: () => setState(() => _editing = true),
    );
  }
}

class ClientProfileMenu extends StatelessWidget {
  final VoidCallback? onPressed;
  final String displayName;

  const ClientProfileMenu({
    super.key,
    this.onPressed,
    required this.displayName,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        gradient: AppColors.blueGradient,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: IconButton(
        tooltip: 'Datos del cliente',
        onPressed: onPressed ?? () => showClientProfilePopup(context),
        padding: EdgeInsets.zero,
        icon: Text(
          (displayName.isNotEmpty ? displayName[0] : 'U').toUpperCase(),
          style: const TextStyle(
            color: Colors.white,
            fontSize: AppTextStyles.bodyLargeSize,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

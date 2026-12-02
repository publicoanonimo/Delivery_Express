import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/cliente_model.dart';
import '../providers/auth_provider.dart';
import '../providers/cliente_panel_provider.dart';
import '../providers/request_state.dart';
import '../services/location_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/app_spacing.dart';
import '../validators.dart';
import '../widgets/press_scale_animation.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  final ClienteModel? initialCliente;
  final bool embedded;
  final VoidCallback? onSaved;
  final VoidCallback? onCancel;

  const EditProfileScreen({
    super.key,
    this.initialCliente,
    this.embedded = false,
    this.onSaved,
    this.onCancel,
  });

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombreController;
  late final TextEditingController _carnetController;
  late final TextEditingController _telefonoController;
  late final TextEditingController _direccionController;
  bool _saving = false;
  bool _loadingLocation = false;

  @override
  void initState() {
    super.initState();
    final authState = ref.read(authProvider);
    final cliente = widget.initialCliente ?? authState.cliente;
    _nombreController = TextEditingController(
      text: cliente?.nombreCompleto.isNotEmpty == true
          ? cliente!.nombreCompleto
          : authState.user?.name ?? '',
    );
    _carnetController = TextEditingController(text: cliente?.ci ?? '');
    _telefonoController = TextEditingController(text: cliente?.telefono ?? '');
    _direccionController = TextEditingController(
      text: cliente?.direccion ?? '',
    );
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _carnetController.dispose();
    _telefonoController.dispose();
    _direccionController.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    final nombreNormalizado = normalizePersonName(_nombreController.text);
    _nombreController.text = nombreNormalizado;

    setState(() => _saving = true);
    try {
      await ref
          .read(authProvider.notifier)
          .actualizarPerfilCliente(
            name: nombreNormalizado,
            numeroCarnet: _carnetController.text.trim(),
            telefono: _telefonoController.text.trim(),
            direccion: _direccionController.text.trim(),
          );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted) return;

    final authState = ref.read(authProvider);
    if (authState.status == RequestState.success) {
      final userId = authState.user?.id.toString();
      if (userId != null) {
        await ref.read(clientePanelProvider.notifier).cargarDatos(userId);
      }
      if (mounted) {
        if (widget.onSaved != null) {
          widget.onSaved!();
        } else {
          Navigator.of(context).pop();
        }
      }
    }
  }

  Future<void> _usarUbicacion() async {
    if (_loadingLocation) return;
    setState(() => _loadingLocation = true);
    try {
      final position = await LocationService().obtenerUbicacionActual();
      if (position == null) return;
      final address = await LocationService().obtenerDireccionCompleta(
        position.latitude,
        position.longitude,
      );
      if (!mounted) return;
      if (address == null || address.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No se pudo identificar la dirección automáticamente.',
            ),
          ),
        );
        return;
      }
      _direccionController.text = address;
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _loadingLocation = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isLoading = _saving || authState.status == RequestState.loading;

    final form = Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Actualiza tus datos',
            style: TextStyle(
              color: AppColors.of(context).primaryBlueDark,
              fontSize: AppTextStyles.sectionSize,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 22),
          _field(_nombreController, 'Nombre completo', validateNombreCompleto),
          _field(
            _carnetController,
            'CI / Carnet',
            validateCarnet,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(8),
            ],
          ),
          _field(
            _telefonoController,
            'Teléfono',
            validateTelefonoBoliviano,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(8),
            ],
          ),
          _field(
            _direccionController,
            'Dirección',
            (value) => validateDireccion(value, fieldName: 'La dirección'),
            suffixIcon: IconButton(
              tooltip: 'Usar mi ubicación',
              onPressed: _loadingLocation ? null : _usarUbicacion,
              icon: _loadingLocation
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location),
            ),
          ),
          const SizedBox(height: 8),
          PressScaleAnimation(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryBlue.withValues(alpha: 0.28),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: isLoading ? null : _guardar,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('GUARDAR CAMBIOS'),
              ),
            ),
          ),
          if (authState.status == RequestState.error) ...[
            const SizedBox(height: 12),
            Text(
              authState.errorMessage ?? 'No se pudo actualizar el perfil.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.danger),
            ),
          ],
        ],
      ),
    );
    if (widget.embedded) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Volver a mis datos',
                  onPressed: isLoading ? null : widget.onCancel,
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                Expanded(
                  child: Text(
                    'Editar perfil',
                    style: TextStyle(
                      fontSize: AppTextStyles.titleSize,
                      fontWeight: FontWeight.w800,
                      color: AppColors.of(context).primaryBlueDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            form,
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Editar perfil')),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(gradient: AppColors.of(context).bgGradient),
        child: Stack(
          children: [
            // Ambient diffuse light orb 1 (top-right blue)
            Positioned(
              top: -60,
              right: -60,
              child: IgnorePointer(
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.primaryBlueLight.withValues(alpha: 0.22),
                        AppColors.primaryBlueLight.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Ambient diffuse light orb 2 (bottom-left yellow glow)
            Positioned(
              bottom: -40,
              left: -40,
              child: IgnorePointer(
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.institutionalYellow.withValues(alpha: 0.25),
                        AppColors.institutionalYellow.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppBreakpoints.pageHorizontal(
                      constraints.maxWidth,
                    ),
                    vertical: AppBreakpoints.pageVertical(
                      constraints.maxHeight,
                    ),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primaryBlueDark.withValues(
                                alpha: 0.16,
                              ),
                              blurRadius: 30,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Card(
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.8),
                              width: 1.5,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(22),
                            child: form,
                          ),
                        ),
                      ),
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

  Widget _field(
    TextEditingController controller,
    String label,
    String? Function(String?) validator, {
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    Widget? suffixIcon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: suffixIcon,
          filled: true,
          fillColor: AppColors.of(context).surfaceSecondary,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: AppColors.of(context).border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: AppColors.of(context).border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(
              color: AppColors.primaryBlue,
              width: 2,
            ),
          ),
        ),
      ),
    );
  }
}

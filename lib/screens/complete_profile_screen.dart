import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/registro_request.dart';
import '../providers/auth_provider.dart';
import '../providers/registro_flow_provider.dart';
import '../providers/request_state.dart';
import '../services/location_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/app_spacing.dart';
import '../validators.dart';
import '../widgets/press_scale_animation.dart';

class CompleteProfileScreen extends ConsumerStatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  ConsumerState<CompleteProfileScreen> createState() =>
      _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends ConsumerState<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _carnetController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _direccionController = TextEditingController();
  bool _loadingLocation = false;

  @override
  void initState() {
    super.initState();
    final flow = ref.read(registroFlowProvider);
    if (flow != null) {
      _emailController.text = flow.email;
      _passwordController.text = flow.password;
      _confirmPasswordController.text = flow.passwordConfirmation;
    }
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _carnetController.dispose();
    _telefonoController.dispose();
    _direccionController.dispose();
    super.dispose();
  }

  Future<void> _registrar() async {
    if (!_formKey.currentState!.validate()) return;

    final flow = ref.read(registroFlowProvider);
    final nombreNormalizado = normalizePersonName(_nombreController.text);
    _nombreController.text = nombreNormalizado;

    if (flow != null) {
      await ref
          .read(authProvider.notifier)
          .registrar(
            RegistroRequest(
              name: nombreNormalizado,
              email: _emailController.text.trim(),
              password: _passwordController.text.trim(),
              passwordConfirmation: _confirmPasswordController.text.trim(),
              numeroCarnet: _carnetController.text.trim(),
              telefono: _telefonoController.text.trim(),
              direccion: _direccionController.text.trim(),
            ),
          );
    } else {
      await ref
          .read(authProvider.notifier)
          .actualizarPerfilCliente(
            name: nombreNormalizado,
            numeroCarnet: _carnetController.text.trim(),
            telefono: _telefonoController.text.trim(),
            direccion: _direccionController.text.trim(),
          );
    }

    if (!mounted) return;
    if (ref.read(authProvider).status == RequestState.success) {
      if (flow != null) {
        ref.read(registroFlowProvider.notifier).limpiar();
      }
      context.go('/panel');
    }
  }

  Future<void> _usarUbicacion() async {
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

    return Scaffold(
      appBar: AppBar(title: const Text('Completa tus datos')),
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
            Center(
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
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Completa tus datos',
                                  style: TextStyle(
                                    color: AppColors.of(
                                      context,
                                    ).primaryBlueDark,
                                    fontSize: AppTextStyles.sectionSize,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Estos datos se guardarán en tu perfil.',
                                  style: TextStyle(
                                    color: AppColors.of(context).textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 22),
                                _field(
                                  _nombreController,
                                  'Nombre completo',
                                  validateNombreCompleto,
                                ),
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
                                  (value) => validateDireccion(
                                    value,
                                    fieldName: 'La dirección',
                                  ),
                                  suffixIcon: IconButton(
                                    tooltip: 'Usar mi ubicación',
                                    onPressed: _loadingLocation
                                        ? null
                                        : _usarUbicacion,
                                    icon: _loadingLocation
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(Icons.my_location),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                PressScaleAnimation(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.primaryBlue
                                              .withValues(alpha: 0.28),
                                          blurRadius: 14,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: ElevatedButton(
                                      onPressed:
                                          authState.status ==
                                              RequestState.loading
                                          ? null
                                          : _registrar,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primaryBlue,
                                        foregroundColor: Colors.white,
                                        minimumSize: const Size.fromHeight(50),
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                      ),
                                      child:
                                          authState.status ==
                                              RequestState.loading
                                          ? const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                color: Colors.white,
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Text('GUARDAR DATOS'),
                                    ),
                                  ),
                                ),
                                if (authState.status == RequestState.error) ...[
                                  const SizedBox(height: 12),
                                  Text(
                                    authState.errorMessage ??
                                        'No se pudo completar el registro.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: AppColors.danger,
                                    ),
                                  ),
                                ],
                              ],
                            ),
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
    Widget? suffixIcon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    bool obscureText = false,
    bool enabled = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        obscureText: obscureText,
        enabled: enabled,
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

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../exceptions/app_exception.dart';
import '../providers/correo_repository_provider.dart';
import '../providers/local_storage_providers.dart';
import '../providers/registro_flow_provider.dart';
import '../services/codigo_verificacion_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/app_spacing.dart';
import '../validators.dart';
import '../widgets/press_scale_animation.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _showPassword = false;
  bool _showConfirmPassword = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool _loading = false;
  String? _errorMessage;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final email = _emailController.text.trim();
      ref
          .read(registroFlowProvider.notifier)
          .guardarCredenciales(
            email: email,
            password: _passwordController.text,
            passwordConfirmation: _confirmPasswordController.text,
          );
      final codigo = await ref
          .read(codigoVerificacionServiceProvider)
          .generarCodigo(email);
      await ref
          .read(correoRepositoryProvider)
          .enviarCorreo(
            para: [email],
            asunto: 'Verifica tu correo - Delivery Express',
            mensaje: CodigoVerificacionService.mensajeCorreoVerificacion(
              codigo,
            ),
          );
      if (mounted) context.push('/verify-code');
    } on AppException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.primaryBlueDark,
        elevation: 0,
        title: Text(
          'Crear cuenta',
          style: TextStyle(
            color: AppColors.of(context).primaryBlueDark,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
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
              child: Center(
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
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
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.of(context).surface,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.8),
                            width: 2,
                          ),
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
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Registro de cliente',
                                style: TextStyle(
                                  color: AppColors.of(context).primaryBlueDark,
                                  fontSize: AppTextStyles.sectionSize,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Completa tus datos para crear tu cuenta',
                                style: TextStyle(
                                  color: AppColors.of(context).textSecondary,
                                  fontSize: AppTextStyles.bodySize,
                                ),
                              ),
                              const SizedBox(height: 22),
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                scrollPadding: const EdgeInsets.only(
                                  bottom: 120,
                                ),
                                style: TextStyle(
                                  color: AppColors.of(context).textPrimary,
                                ),
                                validator: validateEmail,
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: AppColors.of(
                                    context,
                                  ).surfaceSecondary,
                                  hintText: 'Correo electrónico',
                                  hintStyle: TextStyle(
                                    color: AppColors.of(context).textMuted,
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.email_outlined,
                                    color: AppColors.primaryBlue,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: !_showPassword,
                                scrollPadding: const EdgeInsets.only(
                                  bottom: 120,
                                ),
                                style: TextStyle(
                                  color: AppColors.of(context).textPrimary,
                                ),
                                validator: validatePassword,
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: AppColors.of(
                                    context,
                                  ).surfaceSecondary,
                                  hintText: 'Contraseña',
                                  hintStyle: TextStyle(
                                    color: AppColors.of(context).textMuted,
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.lock_outline,
                                    color: AppColors.primaryBlue,
                                  ),
                                  suffixIcon: IconButton(
                                    onPressed: () => setState(
                                      () => _showPassword = !_showPassword,
                                    ),
                                    icon: Icon(
                                      _showPassword
                                          ? Icons.visibility_off
                                          : Icons.visibility,
                                      color: AppColors.of(
                                        context,
                                      ).textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _confirmPasswordController,
                                obscureText: !_showConfirmPassword,
                                scrollPadding: const EdgeInsets.only(
                                  bottom: 120,
                                ),
                                style: TextStyle(
                                  color: AppColors.of(context).textPrimary,
                                ),
                                validator: (value) => validateConfirmPassword(
                                  value,
                                  _passwordController.text,
                                ),
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: AppColors.of(
                                    context,
                                  ).surfaceSecondary,
                                  hintText: 'Confirmar contraseña',
                                  hintStyle: TextStyle(
                                    color: AppColors.of(context).textMuted,
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.lock_reset_outlined,
                                    color: AppColors.primaryBlue,
                                  ),
                                  suffixIcon: IconButton(
                                    onPressed: () => setState(
                                      () => _showConfirmPassword =
                                          !_showConfirmPassword,
                                    ),
                                    icon: Icon(
                                      _showConfirmPassword
                                          ? Icons.visibility_off
                                          : Icons.visibility,
                                      color: AppColors.of(
                                        context,
                                      ).textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 22),
                              PressScaleAnimation(
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primaryBlue.withValues(
                                          alpha: 0.28,
                                        ),
                                        blurRadius: 14,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: ElevatedButton(
                                    onPressed: _loading ? null : _submit,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primaryBlue,
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size.fromHeight(52),
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: _loading
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Text('CONTINUAR'),
                                  ),
                                ),
                              ),
                              if (_errorMessage != null) ...[
                                const SizedBox(height: 12),
                                Text(
                                  _errorMessage!,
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
          ],
        ),
      ),
    );
  }
}

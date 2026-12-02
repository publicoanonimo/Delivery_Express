import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../providers/registro_flow_provider.dart';
import '../providers/request_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/app_spacing.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _showPassword = false;
  bool _isGoogleLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_isGoogleLoading) return;
    if (!_formKey.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    ref.read(authProvider.notifier).login(email, password);
  }

  Future<void> _submitGoogle() async {
    final currentStatus = ref.read(authProvider).status;
    if (currentStatus == RequestState.loading || _isGoogleLoading) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _isGoogleLoading = true);
    try {
      final identity = await ref.read(authProvider.notifier).loginConGoogle();
      if (!mounted || identity == null) return;
      if (ref.read(registroFlowProvider) != null) {
        context.go('/complete-profile');
      }
    } finally {
      if (mounted) {
        setState(() => _isGoogleLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isLoading = authState.status == RequestState.loading;
    final isGoogleAction = _isGoogleLoading || (isLoading && _isGoogleLoading);
    final isEmailLoading = isLoading && !_isGoogleLoading;

    return Scaffold(
      backgroundColor: AppColors.of(context).background,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(gradient: AppColors.of(context).bgGradient),
        child: Stack(
          children: [
            // Difuminados y esferas de luz ambiental en el fondo
            Positioned(
              top: -60,
              left: -40,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.of(context).surface.withValues(alpha: 0.22),
                ),
              ),
            ),
            Positioned(
              bottom: -80,
              right: -50,
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryBlueLight.withValues(alpha: 0.12),
                ),
              ),
            ),
            Center(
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
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: AppColors.yellowAccentGradient,
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.9),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryBlueDark.withValues(
                              alpha: 0.16,
                            ),
                            blurRadius: 32,
                            offset: const Offset(0, 12),
                          ),
                          BoxShadow(
                            color: AppColors.institutionalYellow.withValues(
                              alpha: 0.25,
                            ),
                            blurRadius: 16,
                            offset: const Offset(0, -2),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const RepaintBoundary(child: SplashGradientLine()),
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              gradient: AppColors.blueGradient,
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primaryBlueDark.withValues(
                                    alpha: 0.28,
                                  ),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Image.asset(
                                'assets/delivery_express_white.png',
                                height: 76,
                                fit: BoxFit.contain,
                                semanticLabel: 'Delivery Express',
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'Iniciar sesión',
                            style: TextStyle(
                              color: AppColors.of(context).primaryBlueDark,
                              fontSize: AppTextStyles.pageTitleSize,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Ingresa tus credenciales para continuar',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.of(context).textSecondary,
                              fontSize: AppTextStyles.bodySize,
                            ),
                          ),
                          const SizedBox(height: 22),
                          Form(
                            key: _formKey,
                            child: Column(
                              children: [
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  validator: (value) =>
                                      value == null || value.trim().isEmpty
                                      ? 'Correo electrónico es obligatorio'
                                      : null,
                                  scrollPadding: const EdgeInsets.only(
                                    bottom: 120,
                                  ),
                                  decoration: _inputDecoration(
                                    'Correo electrónico',
                                    Icons.email_outlined,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: !_showPassword,
                                  scrollPadding: const EdgeInsets.only(
                                    bottom: 120,
                                  ),
                                  validator: (value) =>
                                      value == null || value.trim().isEmpty
                                      ? 'Contraseña es obligatoria'
                                      : null,
                                  decoration:
                                      _inputDecoration(
                                        'Contraseña',
                                        Icons.lock_outline,
                                      ).copyWith(
                                        suffixIcon: IconButton(
                                          onPressed: () => setState(
                                            () =>
                                                _showPassword = !_showPassword,
                                          ),
                                          icon: Icon(
                                            _showPassword
                                                ? Icons.visibility_off
                                                : Icons.visibility,
                                          ),
                                        ),
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => context.push('/forgot-password'),
                              child: const Text('¿Olvidaste tu contraseña?'),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: (isLoading || _isGoogleLoading)
                                  ? null
                                  : _submit,
                              child: isEmailLoading
                                  ? const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                  Colors.white,
                                                ),
                                          ),
                                        ),
                                        SizedBox(width: 12),
                                        Text('INICIANDO SESIÓN...'),
                                      ],
                                    )
                                  : const Text('INICIAR SESIÓN'),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: 1,
                                  color: AppColors.of(context).border,
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 14),
                                child: Text(
                                  'o continúa con',
                                  style: TextStyle(
                                    color: AppColors.of(context).textSecondary,
                                    fontSize: AppTextStyles.bodySize,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Container(
                                  height: 1,
                                  color: AppColors.of(context).border,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _GoogleSignInButton(
                            onPressed: _submitGoogle,
                            isLoading: isGoogleAction,
                            isBlocked: isEmailLoading,
                          ),
                          if (authState.status == RequestState.error) ...[
                            const SizedBox(height: 12),
                            Text(
                              authState.errorMessage ??
                                  'Error al iniciar sesión',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppColors.danger),
                            ),
                          ],
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: () => context.push('/register'),
                            child: const Text('Crear cuenta'),
                          ),
                        ],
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

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      filled: true,
      fillColor: AppColors.of(context).surfaceSecondary,
      hintText: hint,
      hintStyle: TextStyle(
        color: AppColors.of(context).textMuted,
        fontSize: AppTextStyles.bodySize,
      ),
      prefixIcon: Icon(icon, color: AppColors.primaryBlue),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.of(context).border, width: 1.2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.of(context).border, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primaryBlue, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
      ),
    );
  }
}

class SplashGradientLine extends StatelessWidget {
  const SplashGradientLine({super.key});

  @override
  Widget build(BuildContext context) {
    const colors = [Color(0xFFEF4444), Color(0xFFF59E0B), Color(0xFF22C55E)];
    return SizedBox(
      height: 12,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: colors),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          Container(
            height: 2,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: colors),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoogleSignInButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isBlocked;

  const _GoogleSignInButton({
    required this.onPressed,
    this.isLoading = false,
    this.isBlocked = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool disabled = isBlocked || isLoading || onPressed == null;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: disabled && !isLoading ? 0.55 : 1.0,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: AppColors.of(context).surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isLoading
                ? AppColors.primaryBlue.withValues(alpha: 0.3)
                : const Color(0xFFDADCE0),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F3B6E).withValues(alpha: 0.07),
              blurRadius: 14,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: disabled ? null : onPressed,
            borderRadius: BorderRadius.circular(16),
            splashColor: AppColors.primaryBlue.withValues(alpha: 0.08),
            highlightColor: Colors.black.withValues(alpha: 0.03),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isLoading)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.primaryBlue,
                        ),
                      ),
                    )
                  else
                    Image.asset(
                      'assets/logos/google_light.png',
                      package: 'sign_in_button',
                      width: 28,
                      height: 28,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.g_mobiledata_rounded,
                          size: 28,
                          color: AppColors.primaryBlue,
                        );
                      },
                    ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      isLoading
                          ? 'Conectando con Google...'
                          : 'Continuar con Google',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isLoading
                            ? AppColors.of(context).textSecondary
                            : const Color(0xFF1E293B),
                        fontSize: AppTextStyles.bodySize,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

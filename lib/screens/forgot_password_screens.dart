import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../exceptions/app_exception.dart';
import '../providers/auth_repository_provider.dart';
import '../providers/correo_repository_provider.dart';
import '../providers/local_storage_providers.dart';
import '../services/codigo_verificacion_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/app_spacing.dart';
import '../validators.dart';
import '../widgets/press_scale_animation.dart';

class ForgotPasswordEmailScreen extends ConsumerStatefulWidget {
  const ForgotPasswordEmailScreen({super.key});

  @override
  ConsumerState<ForgotPasswordEmailScreen> createState() =>
      _ForgotPasswordEmailScreenState();
}

class _ForgotPasswordEmailScreenState
    extends ConsumerState<ForgotPasswordEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _loading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim();
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final sessionService = ref.read(sessionServiceProvider);
      final clienteId = await sessionService.obtenerClienteIdPorEmail(email);

      if (clienteId == null || clienteId.trim().isEmpty) {
        throw const ValidationException(
          'No encontramos una cuenta asociada a este dispositivo con ese correo. Por seguridad, contacta a soporte.',
        );
      }

      final codigo = await ref
          .read(codigoVerificacionServiceProvider)
          .generarCodigo(
            email,
            purpose: VerificationCodePurpose.passwordRecovery,
          );

      await ref
          .read(correoRepositoryProvider)
          .enviarCorreo(
            para: [email],
            asunto: 'Recupera tu contraseña - Delivery Express',
            mensaje: CodigoVerificacionService.mensajeCorreoRecuperacion(
              codigo,
            ),
          );

      if (!mounted) return;
      context.push(
        '/forgot-password/verify',
        extra: {'email': email, 'clienteId': clienteId},
      );
    } on AppException catch (error) {
      await _clearRecoveryCode();
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } catch (error) {
      await _clearRecoveryCode();
      if (mounted) {
        setState(() => _errorMessage = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _clearRecoveryCode() {
    return ref
        .read(codigoVerificacionServiceProvider)
        .limpiarCodigo(purpose: VerificationCodePurpose.passwordRecovery);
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
          'Recuperar contraseña',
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
            Positioned(
              top: -30,
              right: -30,
              child: IgnorePointer(
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.institutionalYellow.withValues(alpha: 0.22),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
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
                        AppColors.primaryBlueLight.withValues(alpha: 0.22),
                        Colors.transparent,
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
                                alpha: 0.18,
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
                                '¿Olvidaste tu contraseña?',
                                style: TextStyle(
                                  color: AppColors.of(context).primaryBlueDark,
                                  fontSize: AppTextStyles.sectionSize,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Ingresa el correo con el que te registraste para enviarte un código de recuperación.',
                                style: TextStyle(
                                  color: AppColors.of(context).textSecondary,
                                  fontSize: AppTextStyles.bodySize,
                                ),
                              ),
                              const SizedBox(height: 22),
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                validator: validateEmail,
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: AppColors.of(
                                    context,
                                  ).surfaceSecondary,
                                  hintText: 'Correo electrónico',
                                  prefixIcon: const Icon(
                                    Icons.email_outlined,
                                    color: AppColors.primaryBlue,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              PressScaleAnimation(
                                child: Container(
                                  height: 48,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primaryBlue.withValues(
                                          alpha: 0.35,
                                        ),
                                        blurRadius: 14,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: ElevatedButton(
                                    onPressed: _loading ? null : _submit,
                                    child: _loading
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.2,
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                    Colors.white,
                                                  ),
                                            ),
                                          )
                                        : const Text('ENVIAR CÓDIGO'),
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

class ForgotPasswordCodeScreen extends ConsumerStatefulWidget {
  final String email;
  final String clienteId;

  const ForgotPasswordCodeScreen({
    super.key,
    required this.email,
    required this.clienteId,
  });

  @override
  ConsumerState<ForgotPasswordCodeScreen> createState() =>
      _ForgotPasswordCodeScreenState();
}

class _ForgotPasswordCodeScreenState
    extends ConsumerState<ForgotPasswordCodeScreen> {
  final _codeController = TextEditingController();
  Timer? _timer;
  int _secondsRemaining = 0;
  int _resendCount = 0;
  bool _loading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _secondsRemaining = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), _tickCountdown);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final email = widget.email;
    final code = _codeController.text.trim();

    if (code.length != 6) {
      setState(() => _errorMessage = 'Ingresa el código de 6 dígitos.');
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final service = ref.read(codigoVerificacionServiceProvider);
      final expired = await service.estaExpirado(
        email,
        purpose: VerificationCodePurpose.passwordRecovery,
      );
      if (expired) {
        setState(() {
          _loading = false;
          _errorMessage =
              'El código expiró. Solicita uno nuevo para continuar.';
        });
        return;
      }

      final valid = await service.validarCodigo(
        email,
        code,
        purpose: VerificationCodePurpose.passwordRecovery,
      );
      if (!valid) {
        setState(() {
          _loading = false;
          _errorMessage = 'El código ingresado no es correcto.';
        });
        return;
      }

      if (!mounted) return;
      context.push(
        '/forgot-password/reset',
        extra: {'email': email, 'clienteId': widget.clienteId},
      );
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _resend() async {
    if (_secondsRemaining > 0 || _resendCount >= 3) return;

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final codigo = await ref
          .read(codigoVerificacionServiceProvider)
          .generarCodigo(
            widget.email,
            purpose: VerificationCodePurpose.passwordRecovery,
          );
      await ref
          .read(correoRepositoryProvider)
          .enviarCorreo(
            para: [widget.email],
            asunto: 'Recupera tu contraseña - Delivery Express',
            mensaje: CodigoVerificacionService.mensajeCorreoRecuperacion(
              codigo,
            ),
          );

      if (!mounted) return;
      setState(() {
        _resendCount = _resendCount + 1;
        _loading = false;
      });
      _startCountdown();
    } on AppException catch (error) {
      await ref
          .read(codigoVerificacionServiceProvider)
          .limpiarCodigo(purpose: VerificationCodePurpose.passwordRecovery);
      if (mounted) {
        setState(() {
          _loading = false;
          _errorMessage = error.message;
        });
      }
    } catch (error) {
      await ref
          .read(codigoVerificacionServiceProvider)
          .limpiarCodigo(purpose: VerificationCodePurpose.passwordRecovery);
      if (mounted) {
        setState(() {
          _loading = false;
          _errorMessage = error.toString();
        });
      }
    }
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _secondsRemaining = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), _tickCountdown);
  }

  void _tickCountdown(Timer timer) {
    if (!mounted) {
      timer.cancel();
      return;
    }
    if (_secondsRemaining <= 1) {
      timer.cancel();
      setState(() => _secondsRemaining = 0);
    } else {
      setState(() => _secondsRemaining--);
    }
  }

  Future<void> _handleBack() async {
    await ref
        .read(codigoVerificacionServiceProvider)
        .limpiarCodigo(purpose: VerificationCodePurpose.passwordRecovery);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Ingresa tu código')),
        body: Container(
          decoration: BoxDecoration(gradient: AppColors.of(context).bgGradient),
          child: Stack(
            children: [
              Positioned(
                top: -30,
                right: -30,
                child: IgnorePointer(
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.institutionalYellow.withValues(alpha: 0.22),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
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
                          AppColors.primaryBlueLight.withValues(alpha: 0.22),
                          Colors.transparent,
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
                        padding: const EdgeInsets.all(26),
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: AppColors.primaryBlue.withValues(
                                    alpha: 0.1,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.mark_email_read_outlined,
                                  color: AppColors.primaryBlue,
                                  size: 28,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Revisa tu correo',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.of(context).primaryBlueDark,
                                fontSize: AppTextStyles.sectionSize,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Enviamos un código de 6 dígitos a ${widget.email}.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.of(context).textSecondary,
                                fontSize: AppTextStyles.bodySize,
                              ),
                            ),
                            const SizedBox(height: 24),
                            TextField(
                              controller: _codeController,
                              autofocus: true,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: AppTextStyles.pageTitleSize,
                                letterSpacing: 8,
                                fontWeight: FontWeight.w700,
                                color: AppColors.of(context).primaryBlueDark,
                              ),
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: AppColors.of(
                                  context,
                                ).surfaceSecondary,
                                labelText: 'Código de verificación',
                                labelStyle: TextStyle(
                                  color: AppColors.of(context).textMuted,
                                ),
                                counterText: '',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(
                                    color: AppColors.of(context).border,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(
                                    color: AppColors.of(context).border,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                    color: AppColors.primaryBlue,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            PressScaleAnimation(
                              child: Container(
                                height: 48,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primaryBlue.withValues(
                                        alpha: 0.35,
                                      ),
                                      blurRadius: 14,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                                ),
                                child: ElevatedButton(
                                  onPressed: _loading ? null : _verify,
                                  child: _loading
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                  Colors.white,
                                                ),
                                          ),
                                        )
                                      : const Text('VERIFICAR'),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextButton(
                              onPressed:
                                  _loading ||
                                      _secondsRemaining > 0 ||
                                      _resendCount >= 3
                                  ? null
                                  : _resend,
                              child: Text(
                                _resendCount >= 3
                                    ? 'Límite de reenvíos alcanzado'
                                    : _secondsRemaining > 0
                                    ? 'Reenviar código ($_secondsRemaining s)'
                                    : 'Reenviar código',
                              ),
                            ),
                            if (_errorMessage != null) ...[
                              const SizedBox(height: 10),
                              Text(
                                _errorMessage!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: AppColors.danger),
                              ),
                            ],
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
      ),
    );
  }
}

class ForgotPasswordResetScreen extends ConsumerStatefulWidget {
  final String email;
  final String clienteId;

  const ForgotPasswordResetScreen({
    super.key,
    required this.email,
    required this.clienteId,
  });

  @override
  ConsumerState<ForgotPasswordResetScreen> createState() =>
      _ForgotPasswordResetScreenState();
}

class _ForgotPasswordResetScreenState
    extends ConsumerState<ForgotPasswordResetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _showPassword = false;
  bool _showConfirmPassword = false;
  bool _loading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .actualizarPassword(
            widget.clienteId,
            password: _passwordController.text,
            passwordConfirmation: _confirmPasswordController.text,
          );

      await ref
          .read(codigoVerificacionServiceProvider)
          .limpiarCodigo(purpose: VerificationCodePurpose.passwordRecovery);

      if (!mounted) return;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('¡Contraseña actualizada!'),
          content: const Text(
            'Tu contraseña se cambió correctamente. Ahora puedes iniciar sesión con tus nuevas credenciales.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                context.go('/login');
              },
              child: const Text('Ir a iniciar sesión'),
            ),
          ],
        ),
      );
    } on AppException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva contraseña')),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(gradient: AppColors.of(context).bgGradient),
        child: Stack(
          children: [
            Positioned(
              top: -30,
              right: -30,
              child: IgnorePointer(
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.institutionalYellow.withValues(alpha: 0.22),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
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
                        AppColors.primaryBlueLight.withValues(alpha: 0.22),
                        Colors.transparent,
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
                                alpha: 0.18,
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
                                'Crea una nueva contraseña',
                                style: TextStyle(
                                  color: AppColors.of(context).primaryBlueDark,
                                  fontSize: AppTextStyles.sectionSize,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Usa una contraseña segura para ${widget.email}.',
                                style: TextStyle(
                                  color: AppColors.of(context).textSecondary,
                                ),
                              ),
                              const SizedBox(height: 20),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: !_showPassword,
                                validator: validatePassword,
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: AppColors.of(
                                    context,
                                  ).surfaceSecondary,
                                  hintText: 'Nueva contraseña',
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
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _confirmPasswordController,
                                obscureText: !_showConfirmPassword,
                                validator: (value) => validateConfirmPassword(
                                  value,
                                  _passwordController.text,
                                ),
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: AppColors.of(
                                    context,
                                  ).surfaceSecondary,
                                  hintText: 'Confirmar nueva contraseña',
                                  prefixIcon: const Icon(
                                    Icons.lock_reset_rounded,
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
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              PressScaleAnimation(
                                child: Container(
                                  height: 48,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primaryBlue.withValues(
                                          alpha: 0.35,
                                        ),
                                        blurRadius: 14,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: ElevatedButton(
                                    onPressed: _loading ? null : _submit,
                                    child: _loading
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.2,
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                    Colors.white,
                                                  ),
                                            ),
                                          )
                                        : const Text('CAMBIAR CONTRASEÑA'),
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

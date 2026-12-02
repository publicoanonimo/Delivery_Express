import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../widgets/press_scale_animation.dart';

class VerifyCodeScreen extends ConsumerStatefulWidget {
  const VerifyCodeScreen({super.key});

  @override
  ConsumerState<VerifyCodeScreen> createState() => _VerifyCodeScreenState();
}

class _VerifyCodeScreenState extends ConsumerState<VerifyCodeScreen> {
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
    final flow = ref.read(registroFlowProvider);
    if (flow == null || _codeController.text.length != 6) {
      setState(() => _errorMessage = 'Ingresa el código de 6 dígitos.');
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    final service = ref.read(codigoVerificacionServiceProvider);
    final expired = await service.estaExpirado(flow.email);
    if (expired) {
      if (mounted) {
        setState(() {
          _loading = false;
          _errorMessage =
              'El código expiró. Solicita uno nuevo para continuar.';
        });
      }
      return;
    }

    final valid = await service.validarCodigo(flow.email, _codeController.text);
    if (!mounted) return;
    if (!valid) {
      setState(() {
        _loading = false;
        _errorMessage = 'El código ingresado no es correcto.';
      });
      return;
    }

    setState(() => _loading = false);
    if (mounted) context.go('/complete-profile');
  }

  Future<void> _resend() async {
    final flow = ref.read(registroFlowProvider);
    if (flow == null || _secondsRemaining > 0 || _resendCount >= 3) return;
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final codigo = await ref
          .read(codigoVerificacionServiceProvider)
          .generarCodigo(flow.email);
      await ref
          .read(correoRepositoryProvider)
          .enviarCorreo(
            para: [flow.email],
            asunto: 'Verifica tu correo - Delivery Express',
            mensaje: CodigoVerificacionService.mensajeCorreoVerificacion(
              codigo,
            ),
          );
      if (!mounted) return;
      setState(() {
        _resendCount++;
        _loading = false;
      });
      _startCountdown();
    } on AppException catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _errorMessage = error.message;
        });
      }
    } catch (error) {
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
    await ref.read(codigoVerificacionServiceProvider).limpiarCodigo();
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final flow = ref.watch(registroFlowProvider);
    if (flow == null) {
      return const Scaffold(
        body: Center(child: Text('El registro no está disponible.')),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Verifica tu código')),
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
                              'Enviamos un código de 6 dígitos a ${flow.email}.',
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

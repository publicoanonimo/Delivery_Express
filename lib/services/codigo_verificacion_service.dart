import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

enum VerificationCodePurpose { registration, passwordRecovery }

class CodigoVerificacionService {
  static const _registrationKeyPrefix = 'registro_verificacion';
  static const _passwordRecoveryKeyPrefix =
      'recuperacion_contrasena_verificacion';

  String _key(String suffix, VerificationCodePurpose purpose) {
    final prefix = switch (purpose) {
      VerificationCodePurpose.registration => _registrationKeyPrefix,
      VerificationCodePurpose.passwordRecovery => _passwordRecoveryKeyPrefix,
    };
    return '${prefix}_$suffix';
  }

  static String mensajeCorreoVerificacion(String codigo) {
    return '''<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Verificación de correo</title>
</head>
<body style="margin:0;background-color:#f4f7fb;font-family:Arial,Helvetica,sans-serif;color:#172b4d;padding:32px 16px;">
  <div style="max-width:560px;margin:0 auto;background:#ffffff;border:1px solid #d9e2ec;border-radius:12px;overflow:hidden;">
    <div style="background:#123f78;padding:24px;text-align:center;color:#ffffff;">
      <div style="font-size:22px;font-weight:bold;">DELIVERY EXPRESS</div>
      <div style="font-size:13px;margin-top:6px;">Correos de Bolivia</div>
    </div>
    <div style="padding:32px 28px;">
      <h1 style="font-size:22px;margin:0 0 16px;color:#123f78;">Verificación de correo</h1>
      <p style="font-size:15px;line-height:1.6;margin:0 0 18px;">Estimado/a usuario:</p>
      <p style="font-size:15px;line-height:1.6;margin:0 0 22px;">Utiliza el siguiente código para completar tu registro:</p>
      <div style="background:#f0b92f;border-radius:8px;padding:18px;text-align:center;font-size:32px;letter-spacing:8px;font-weight:bold;color:#123f78;">$codigo</div>
      <p style="font-size:14px;line-height:1.6;margin:22px 0 0;color:#52606d;">Este código es válido durante 10 minutos. Si no solicitaste este registro, puedes ignorar este mensaje.</p>
    </div>
    <div style="background:#f4f7fb;padding:18px 28px;font-size:12px;line-height:1.5;color:#627d98;text-align:center;">Atentamente,<br>Equipo Delivery Express<br>Correos de Bolivia</div>
  </div>
</body>
</html>''';
  }

  static String mensajeCorreoRecuperacion(String codigo) {
    return '''<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Recupera tu contraseña</title>
</head>
<body style="margin:0;background-color:#f4f7fb;font-family:Arial,Helvetica,sans-serif;color:#172b4d;padding:32px 16px;">
  <div style="max-width:560px;margin:0 auto;background:#ffffff;border:1px solid #d9e2ec;border-radius:12px;overflow:hidden;">
    <div style="background:#123f78;padding:24px;text-align:center;color:#ffffff;">
      <div style="font-size:22px;font-weight:bold;">DELIVERY EXPRESS</div>
      <div style="font-size:13px;margin-top:6px;">Correos de Bolivia</div>
    </div>
    <div style="padding:32px 28px;">
      <h1 style="font-size:22px;margin:0 0 16px;color:#123f78;">Recupera tu contraseña</h1>
      <p style="font-size:15px;line-height:1.6;margin:0 0 18px;">Estimado/a usuario:</p>
      <p style="font-size:15px;line-height:1.6;margin:0 0 22px;">Tu código para restablecer tu contraseña es:</p>
      <div style="background:#f0b92f;border-radius:8px;padding:18px;text-align:center;font-size:32px;letter-spacing:8px;font-weight:bold;color:#123f78;">$codigo</div>
      <p style="font-size:14px;line-height:1.6;margin:22px 0 0;color:#52606d;">Este código expira en 10 minutos. Si no solicitaste este cambio, ignora este mensaje.</p>
    </div>
    <div style="background:#f4f7fb;padding:18px 28px;font-size:12px;line-height:1.5;color:#627d98;text-align:center;">Atentamente,<br>Equipo Delivery Express<br>Correos de Bolivia</div>
  </div>
</body>
</html>''';
  }

  Future<String> generarCodigo(
    String email, {
    VerificationCodePurpose purpose = VerificationCodePurpose.registration,
  }) async {
    final code = (100000 + Random.secure().nextInt(900000)).toString();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_key('codigo', purpose), code);
    await preferences.setString(
      _key('email', purpose),
      email.trim().toLowerCase(),
    );
    await preferences.setInt(
      _key('expira_en', purpose),
      DateTime.now().add(const Duration(minutes: 10)).millisecondsSinceEpoch,
    );
    return code;
  }

  Future<bool> validarCodigo(
    String email,
    String codigoIngresado, {
    VerificationCodePurpose purpose = VerificationCodePurpose.registration,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final code = preferences.getString(_key('codigo', purpose));
    final savedEmail = preferences.getString(_key('email', purpose));
    final expiresAt = preferences.getInt(_key('expira_en', purpose));

    if (code == null || savedEmail == null || expiresAt == null) return false;
    if (DateTime.now().millisecondsSinceEpoch >= expiresAt) {
      await limpiarCodigo(purpose: purpose);
      return false;
    }

    if (savedEmail != email.trim().toLowerCase() || code != codigoIngresado) {
      return false;
    }

    await limpiarCodigo(purpose: purpose);
    return true;
  }

  Future<bool> estaExpirado(
    String email, {
    VerificationCodePurpose purpose = VerificationCodePurpose.registration,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final savedEmail = preferences.getString(_key('email', purpose));
    final expiresAt = preferences.getInt(_key('expira_en', purpose));
    if (savedEmail != email.trim().toLowerCase() || expiresAt == null) {
      return false;
    }
    if (DateTime.now().millisecondsSinceEpoch >= expiresAt) {
      await limpiarCodigo(purpose: purpose);
      return true;
    }
    return false;
  }

  Future<void> limpiarCodigo({
    VerificationCodePurpose purpose = VerificationCodePurpose.registration,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_key('codigo', purpose));
    await preferences.remove(_key('email', purpose));
    await preferences.remove(_key('expira_en', purpose));
  }
}

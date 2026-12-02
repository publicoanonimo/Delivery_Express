import '../repositories/correo_repository.dart';

class ReclamoEmailService {
  static const destinatarioReclamos = 'atencionalcliente@correos.gob.bo';

  final CorreoRepository _correoRepository;

  const ReclamoEmailService(this._correoRepository);

  Future<void> enviar({
    required String nombre,
    required String correo,
    required String telefono,
    required String tipoIncidencia,
    required String codigoSeguimiento,
    required String descripcion,
    DateTime? fecha,
  }) {
    final fechaReporte = _formatDate(fecha ?? DateTime.now());
    final codigo = codigoSeguimiento.trim().isEmpty
        ? 'No proporcionado'
        : codigoSeguimiento.trim();
    final normalizedName = nombre
        .trim()
        .replaceAll(RegExp(r'[\r\n]+'), ' ');
    final safeSubjectName = normalizedName.length > 100
        ? normalizedName.substring(0, 100)
        : normalizedName;
    final asunto =
        'Reclamo Delivery Express: $tipoIncidencia - $safeSubjectName';
    final mensaje = _buildHtml(
      nombre: nombre.trim(),
      correo: correo.trim(),
      telefono: telefono.trim(),
      tipoIncidencia: tipoIncidencia,
      codigoSeguimiento: codigo,
      descripcion: descripcion.trim(),
      fechaReporte: fechaReporte,
    );

    return _correoRepository.enviarCorreo(
      para: const [destinatarioReclamos],
      asunto: asunto,
      mensaje: mensaje,
    );
  }

  String _buildHtml({
    required String nombre,
    required String correo,
    required String telefono,
    required String tipoIncidencia,
    required String codigoSeguimiento,
    required String descripcion,
    required String fechaReporte,
  }) {
    final safeDescription = _escapeHtml(descripcion).replaceAll('\n', '<br>');
    return '''
<!doctype html>
<html lang="es">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Informe de reclamo Delivery Express</title>
</head>
<body style="margin:0;padding:24px;background:#f2f6fb;font-family:Arial,Helvetica,sans-serif;color:#18334f;">
  <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="max-width:720px;margin:0 auto;background:#ffffff;border:1px solid #dce6f0;border-radius:16px;overflow:hidden;">
    <tr>
      <td style="padding:26px 30px;background:#174f8e;color:#ffffff;">
        <div style="font-size:12px;letter-spacing:1.5px;color:#d9e8f7;">DELIVERY EXPRESS · ATENCIÓN AL CLIENTE</div>
        <h1 style="margin:10px 0 4px;font-size:25px;">Informe de reclamo</h1>
        <div style="font-size:14px;color:#e5eff9;">Reporte recibido el ${_escapeHtml(fechaReporte)}</div>
      </td>
    </tr>
    <tr>
      <td style="padding:26px 30px;">
        <p style="margin:0 0 20px;font-size:15px;line-height:1.6;">Se registró una nueva queja en la aplicación. A continuación se detallan los datos proporcionados por el usuario:</p>
        <h2 style="margin:0 0 10px;font-size:17px;color:#174f8e;">Datos de contacto</h2>
        <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="border-collapse:collapse;font-size:14px;">
          ${_row('Nombre completo', nombre)}
          ${_row('Correo electrónico', correo)}
          ${_row('Teléfono de contacto', telefono)}
          ${_row('Código de seguimiento', codigoSeguimiento)}
        </table>
        <h2 style="margin:26px 0 10px;font-size:17px;color:#174f8e;">Detalle de la incidencia</h2>
        <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="border-collapse:collapse;font-size:14px;">
          ${_row('Tipo de incidencia', tipoIncidencia)}
          <tr>
            <td colspan="2" style="padding:14px 12px;border:1px solid #dce6f0;background:#f8fafc;line-height:1.7;">$safeDescription</td>
          </tr>
        </table>
        <p style="margin:24px 0 0;color:#60758b;font-size:12px;line-height:1.6;">Este informe fue generado automáticamente por la aplicación Delivery Express. Para responder al usuario, utiliza el correo de contacto indicado arriba.</p>
      </td>
    </tr>
  </table>
</body>
</html>
''';
  }

  String _row(String label, String value) =>
      '''
<tr>
  <td style="width:36%;padding:11px 12px;border:1px solid #dce6f0;background:#f8fafc;color:#60758b;font-weight:bold;">${_escapeHtml(label)}</td>
  <td style="padding:11px 12px;border:1px solid #dce6f0;">${_escapeHtml(value)}</td>
</tr>
''';

  String _escapeHtml(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&#39;');

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} $hour:$minute';
  }
}

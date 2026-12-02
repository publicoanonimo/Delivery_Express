import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MethodChannel, rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../models/solicitud_model.dart';

class ComprobantePdfService {
  static const _whatsAppShareChannel = MethodChannel(
    'bo.gob.correos.deliveryexpress/whatsapp_share',
  );

  static Future<Uint8List> generarBytes(
    SolicitudModel solicitud, {
    PdfPageFormat format = PdfPageFormat.a4,
  }) async {
    final pdf = pw.Document();
    final codigo = solicitud.codigoSolicitud.trim().isNotEmpty
        ? solicitud.codigoSolicitud.trim()
        : 'SOL-${solicitud.id}';

    pw.MemoryImage? logoImage;
    try {
      final byteData = await rootBundle.load('assets/AGBClogo1.png');
      logoImage = pw.MemoryImage(byteData.buffer.asUint8List());
    } catch (_) {}

    final isRoll = format.width < 100 * PdfPageFormat.mm;
    final ticketWidth = isRoll ? 72 * PdfPageFormat.mm : 88 * PdfPageFormat.mm;

    pdf.addPage(
      pw.Page(
        pageFormat: format,
        margin: isRoll
            ? const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 6)
            : const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        build: (context) {
          return pw.Center(
            child: pw.Container(
              width: ticketWidth,
              color: PdfColors.white,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  // Header con Logo y Título
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.center,
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      if (logoImage != null) ...[
                        pw.Image(
                          logoImage,
                          width: 24,
                          height: 24,
                          fit: pw.BoxFit.contain,
                        ),
                        pw.SizedBox(width: 8),
                      ],
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'Delivery Express',
                            style: pw.TextStyle(
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Text(
                            'Comprobante de solicitud',
                            style: const pw.TextStyle(fontSize: 7.5),
                          ),
                        ],
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 5),

                  // Separador punteado
                  _buildDottedDivider(),
                  pw.SizedBox(height: 5),

                  // Código de solicitud
                  pw.Text(
                    codigo,
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                  pw.SizedBox(height: 3),

                  // Código de barras
                  pw.Center(
                    child: pw.BarcodeWidget(
                      barcode: pw.Barcode.code128(),
                      data: codigo,
                      width: 155,
                      height: 36,
                      drawText: false,
                    ),
                  ),
                  pw.SizedBox(height: 4),

                  // Fecha de generación
                  pw.Text(
                    'FECHA DE GENERACION: ${_formatDate(solicitud.fechaCreacion)}',
                    style: pw.TextStyle(
                      fontSize: 7,
                      fontWeight: pw.FontWeight.bold,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                  pw.SizedBox(height: 5),

                  // Separador punteado
                  _buildDottedDivider(),
                  pw.SizedBox(height: 3),

                  // RUTA
                  pw.Text(
                    'RUTA',
                    style: pw.TextStyle(
                      fontSize: 8,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Row(
                    children: [
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              'ORIGEN',
                              style: pw.TextStyle(
                                fontSize: 6.5,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.Text(
                              solicitud.origen.isNotEmpty
                                  ? solicitud.origen.toUpperCase()
                                  : '-',
                              style: pw.TextStyle(
                                fontSize: 7.5,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              'DESTINO',
                              style: pw.TextStyle(
                                fontSize: 6.5,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.Text(
                              solicitud.destino.isNotEmpty
                                  ? solicitud.destino.toUpperCase()
                                  : '-',
                              style: pw.TextStyle(
                                fontSize: 7.5,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 4),

                  // Separador punteado
                  _buildDottedDivider(),
                  pw.SizedBox(height: 3),

                  // REMITENTE con marca de agua detrás
                  pw.Stack(
                    alignment: pw.Alignment.center,
                    children: [
                      _buildWatermark(),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                        children: [
                          pw.Text(
                            'REMITENTE',
                            style: pw.TextStyle(
                              fontSize: 8,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'NOMBRE',
                            style: pw.TextStyle(
                              fontSize: 6.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Text(
                            solicitud.nombreRemitente.isNotEmpty
                                ? solicitud.nombreRemitente.toUpperCase()
                                : '-',
                            style: pw.TextStyle(
                              fontSize: 7.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'TELEFONO',
                            style: pw.TextStyle(
                              fontSize: 6.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Text(
                            solicitud.telefonoRemitente.isNotEmpty
                                ? solicitud.telefonoRemitente
                                : '-',
                            style: pw.TextStyle(
                              fontSize: 7.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'DIRECCION DE RECOJO',
                            style: pw.TextStyle(
                              fontSize: 6.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Text(
                            solicitud.direccionRecojo.isNotEmpty
                                ? solicitud.direccionRecojo
                                : '-',
                            style: const pw.TextStyle(fontSize: 7.5),
                          ),
                        ],
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 4),

                  // Separador punteado
                  _buildDottedDivider(),
                  pw.SizedBox(height: 3),

                  // DESTINATARIO con marca de agua detrás
                  pw.Stack(
                    alignment: pw.Alignment.center,
                    children: [
                      _buildWatermark(),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                        children: [
                          pw.Text(
                            'DESTINATARIO',
                            style: pw.TextStyle(
                              fontSize: 8,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'NOMBRE',
                            style: pw.TextStyle(
                              fontSize: 6.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Text(
                            solicitud.destinatario.isNotEmpty
                                ? solicitud.destinatario.toUpperCase()
                                : '-',
                            style: pw.TextStyle(
                              fontSize: 7.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'TELEFONO',
                            style: pw.TextStyle(
                              fontSize: 6.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Text(
                            solicitud.telefonoDestinatario.isNotEmpty
                                ? solicitud.telefonoDestinatario
                                : '-',
                            style: pw.TextStyle(
                              fontSize: 7.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'DIRECCION DE ENTREGA',
                            style: pw.TextStyle(
                              fontSize: 6.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Text(
                            solicitud.direccion.isNotEmpty
                                ? solicitud.direccion
                                : '-',
                            style: const pw.TextStyle(fontSize: 7.5),
                          ),
                        ],
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 4),

                  // Separador punteado
                  _buildDottedDivider(),
                  pw.SizedBox(height: 3),

                  // DATOS DEL ENVIO con marca de agua detrás
                  pw.Stack(
                    alignment: pw.Alignment.center,
                    children: [
                      _buildWatermark(),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                        children: [
                          pw.Text(
                            'DATOS DEL ENVIO',
                            style: pw.TextStyle(
                              fontSize: 8,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Row(
                            children: [
                              pw.Expanded(
                                child: pw.Column(
                                  crossAxisAlignment:
                                      pw.CrossAxisAlignment.start,
                                  children: [
                                    pw.Text(
                                      'PAGO DESTINO',
                                      style: pw.TextStyle(
                                        fontSize: 6.5,
                                        fontWeight: pw.FontWeight.bold,
                                      ),
                                    ),
                                    pw.Text(
                                      solicitud.pagoDestinatario ? 'SI' : 'NO',
                                      style: pw.TextStyle(
                                        fontSize: 7.5,
                                        fontWeight: pw.FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              pw.Expanded(
                                child: pw.Column(
                                  crossAxisAlignment:
                                      pw.CrossAxisAlignment.start,
                                  children: [
                                    pw.Text(
                                      'PESO',
                                      style: pw.TextStyle(
                                        fontSize: 6.5,
                                        fontWeight: pw.FontWeight.bold,
                                      ),
                                    ),
                                    pw.Text(
                                      solicitud.peso != null &&
                                              solicitud.peso! > 0
                                          ? '${solicitud.peso!.toStringAsFixed(1)} kg'
                                          : '-',
                                      style: pw.TextStyle(
                                        fontSize: 7.5,
                                        fontWeight: pw.FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'CONTENIDO',
                            style: pw.TextStyle(
                              fontSize: 6.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Text(
                            solicitud.descripcionPaquete.isNotEmpty
                                ? solicitud.descripcionPaquete
                                : 'Documentos',
                            style: const pw.TextStyle(fontSize: 7.5),
                          ),
                        ],
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 4),

                  // Separador punteado
                  _buildDottedDivider(),
                  pw.SizedBox(height: 4),

                  // PRECIO
                  pw.Center(
                    child: pw.Column(
                      children: [
                        pw.Text(
                          'PRECIO',
                          style: pw.TextStyle(
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 1),
                        pw.Text(
                          _formatMoney(solicitud.precio),
                          style: pw.TextStyle(
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 4),

                  // Línea sólida negra bajo el precio
                  pw.Divider(
                    thickness: 1.0,
                    height: 6,
                    color: PdfColors.black,
                    borderStyle: pw.BorderStyle.solid,
                  ),
                  pw.SizedBox(height: 4),

                  // Cuadro 1: Recargo por volumen
                  _buildNoticeBox(
                    'Importante: Si el volumen del paquete es muy grande, se añadirá un recargo de Bs 10 al precio indicado.',
                    borderStyle: pw.BorderStyle.solid,
                    isBold: true,
                  ),

                  // Cuadros 2 y 3 con marca de agua tenue
                  pw.Stack(
                    alignment: pw.Alignment.center,
                    children: [
                      _buildWatermark(
                        opacityColor: const PdfColor(0.88, 0.88, 0.88),
                      ),
                      pw.Column(
                        children: [
                          // Cuadro 2: Operario contacto
                          _buildNoticeBox(
                            'SE COMUNICARÁ UN OPERARIO DENTRO DE LAS PRÓXIMAS 24 HORAS PARA CONFIRMAR EL RECOJO. SI NADIE SE COMUNICA, POR FAVOR CONTÁCTESE AL 71522163.',
                            borderStyle: pw.BorderStyle.solid,
                            isBold: true,
                          ),

                          // Cuadro 3: Provincias
                          _buildNoticeBox(
                            'IMPORTANTE: SI REGISTRÓ UNA PROVINCIA PARA EL ENVÍO, LA SOLICITUD NO SERÁ RECOGIDA NI VALIDADA.',
                            borderStyle: pw.BorderStyle.solid,
                            isBold: true,
                          ),
                        ],
                      ),
                    ],
                  ),

                  // Cuadro 4: Declaración jurada con borde punteado/dashed
                  _buildNoticeBox(
                    'El cliente declara que los datos proporcionados son ciertos; y que el contenido cumple con las normas de seguridad postal, bajo su única y exclusiva responsabilidad.',
                    borderStyle: pw.BorderStyle.dashed,
                    fontSize: 6.0,
                  ),
                  pw.SizedBox(height: 10),

                  // Línea de firma
                  pw.Center(
                    child: pw.Container(
                      width: 140,
                      height: 1,
                      color: PdfColors.black,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Firma de recepcion',
                    style: pw.TextStyle(
                      fontSize: 7.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Impresion para Epson TM-T20II',
                    style: const pw.TextStyle(fontSize: 6.5),
                    textAlign: pw.TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    return pdf.save();
  }

  static Future<ShareResult> compartir(
    SolicitudModel solicitud, {
    Rect? sharePositionOrigin,
    bool soloWhatsApp = false,
  }) async {
    final bytes = await generarBytes(solicitud);
    final codigoComprobante = solicitud.codigoSolicitud.trim().isNotEmpty
        ? solicitud.codigoSolicitud.trim()
        : 'SOL-${solicitud.id}';
    final nombreArchivo =
        '${codigoComprobante.replaceAll(RegExp(r'[^\w.-]'), '_')}.pdf';

    if (soloWhatsApp &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android) {
      await _whatsAppShareChannel.invokeMethod<bool>('shareReceiptToWhatsApp', {
        'bytes': bytes,
        'fileName': nombreArchivo,
      });
      return const ShareResult('whatsapp', ShareResultStatus.success);
    }

    return SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            bytes,
            name: nombreArchivo,
            mimeType: 'application/pdf',
          ),
        ],
        fileNameOverrides: [nombreArchivo],
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
  }

  static Future<void> descargar(
    SolicitudModel solicitud, {
    PdfPageFormat? format,
  }) async {
    final nombre = solicitud.codigoSolicitud.trim().isNotEmpty
        ? solicitud.codigoSolicitud.trim()
        : 'solicitud-${solicitud.id}';

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat layoutFormat) async {
        final targetFormat =
            format ??
            (layoutFormat.width < 100 * PdfPageFormat.mm
                ? layoutFormat
                : PdfPageFormat.a4);
        return generarBytes(solicitud, format: targetFormat);
      },
      name: '$nombre.pdf',
    );
  }

  static pw.Widget _buildWatermark({PdfColor? opacityColor}) {
    return pw.Transform.rotate(
      angle: -0.38,
      child: pw.Text(
        'SOLICITUD\nDELIVERY EXPRESS',
        style: pw.TextStyle(
          fontSize: 15,
          fontWeight: pw.FontWeight.bold,
          color: opacityColor ?? const PdfColor(0.80, 0.80, 0.80),
          letterSpacing: 1.2,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  static pw.Widget _buildDottedDivider() {
    return pw.Divider(
      thickness: 0.8,
      height: 5,
      borderStyle: pw.BorderStyle.dashed,
      color: PdfColors.black,
    );
  }

  static pw.Widget _buildNoticeBox(
    String text, {
    pw.BorderStyle borderStyle = pw.BorderStyle.solid,
    bool isBold = false,
    double fontSize = 6.5,
  }) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 4),
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3.5),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(
          width: 0.9,
          color: PdfColors.black,
          style: borderStyle,
        ),
      ),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: fontSize,
          fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  static String _formatDate(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year;
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }

  static String _formatMoney(double value) {
    final whole = value.toStringAsFixed(2);
    final parts = whole.split('.');
    final intPart = parts[0];
    final decimal = parts.length > 1 ? parts[1] : '00';
    return 'Bs $intPart,$decimal';
  }
}

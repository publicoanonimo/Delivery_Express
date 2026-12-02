import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/solicitud_model.dart';

class AdminReportPdfService {
  static Future<void> descargar({
    required List<SolicitudModel> solicitudes,
    required Map<String, int> estados,
    String zona = 'Todas',
    String periodo = 'Toda la jornada',
  }) async {
    final bytes = await _generarBytes(
      solicitudes: solicitudes,
      estados: estados,
      zona: zona,
      periodo: periodo,
    );
    await Printing.layoutPdf(
      name: 'reporte-administrativo.pdf',
      onLayout: (_) async => bytes,
    );
  }

  static Future<Uint8List> _generarBytes({
    required List<SolicitudModel> solicitudes,
    required Map<String, int> estados,
    required String zona,
    required String periodo,
  }) async {
    final document = pw.Document();
    final generatedAt = DateTime.now();
    final blue = PdfColor.fromHex('#0B3A66');
    final lightBlue = PdfColor.fromHex('#EAF2FA');
    final muted = PdfColor.fromHex('#526579');

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 14),
            decoration: pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: blue, width: 2)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'REPORTE ADMINISTRATIVO',
                      style: pw.TextStyle(
                        color: blue,
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Centro operativo de envios',
                      style: pw.TextStyle(color: muted, fontSize: 10),
                    ),
                  ],
                ),
                pw.Text(
                  '${generatedAt.day.toString().padLeft(2, '0')}/${generatedAt.month.toString().padLeft(2, '0')}/${generatedAt.year}',
                  style: pw.TextStyle(color: muted, fontSize: 10),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Row(
            children: [
              _summaryBox(
                'Solicitudes',
                '${solicitudes.length}',
                blue,
                lightBlue,
              ),
              pw.SizedBox(width: 10),
              _summaryBox('Zona', zona, blue, lightBlue),
              pw.SizedBox(width: 10),
              _summaryBox('Periodo', periodo, blue, lightBlue),
            ],
          ),
          pw.SizedBox(height: 22),
          pw.Text(
            'Distribucion por estado',
            style: pw.TextStyle(
              color: blue,
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300, width: .5),
            children: [
              _tableRow(['Estado', 'Cantidad'], header: true, color: lightBlue),
              for (final entry in estados.entries)
                _tableRow([entry.key, '${entry.value}']),
            ],
          ),
          pw.SizedBox(height: 22),
          pw.Text(
            'Detalle de solicitudes',
            style: pw.TextStyle(
              color: blue,
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300, width: .5),
            columnWidths: const {
              0: pw.FixedColumnWidth(82),
              1: pw.FlexColumnWidth(2),
              2: pw.FlexColumnWidth(1.5),
              3: pw.FlexColumnWidth(1.2),
            },
            children: [
              _tableRow(
                ['Codigo', 'Destinatario', 'Destino', 'Estado'],
                header: true,
                color: lightBlue,
              ),
              for (final solicitud in solicitudes)
                _tableRow([
                  solicitud.codigoSolicitud.isEmpty
                      ? 'SOL-${solicitud.id}'
                      : solicitud.codigoSolicitud,
                  solicitud.nombreDestinatario.isEmpty
                      ? 'Sin destinatario'
                      : solicitud.nombreDestinatario,
                  solicitud.destino.isEmpty
                      ? solicitud.ciudad
                      : solicitud.destino,
                  solicitud.estado,
                ]),
            ],
          ),
        ],
      ),
    );
    return Uint8List.fromList(await document.save());
  }

  static pw.Widget _summaryBox(
    String label,
    String value,
    PdfColor blue,
    PdfColor background,
  ) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: background,
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: pw.TextStyle(color: blue, fontSize: 8)),
            pw.SizedBox(height: 5),
            pw.Text(
              value,
              style: pw.TextStyle(
                color: blue,
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static pw.TableRow _tableRow(
    List<String> values, {
    bool header = false,
    PdfColor? color,
  }) {
    return pw.TableRow(
      decoration: color == null ? null : pw.BoxDecoration(color: color),
      children: [
        for (final value in values)
          pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 8,
                fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
          ),
      ],
    );
  }
}

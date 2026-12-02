import 'package:barcode/barcode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/pago_demo_provider.dart';
import '../services/shipping_catalog.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class PagoQrDemoCard extends ConsumerWidget {
  final num? totalBolivianos;
  const PagoQrDemoCard({super.key, required this.totalBolivianos});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = totalBolivianos;
    final pago = total != null && total > 0
        ? ref.watch(pagoDemoProvider(total))
        : null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.institutionalYellow.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.borderYellow.withValues(alpha: 0.4),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final amount = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'TOTAL A PAGAR:',
                style: TextStyle(
                  fontSize: AppTextStyles.captionSize,
                  fontWeight: FontWeight.w800,
                  color: AppColors.of(context).textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                total == null
                    ? '-- Bs.'
                    : '${ShippingCatalog.formatearImporte(total)} Bs.',
                style: const TextStyle(
                  fontSize: AppTextStyles.pageTitleSize,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primaryBlueDark,
                ),
              ),
              Text(
                'Tarifa regulada oficial',
                style: TextStyle(
                  fontSize: AppTextStyles.captionSize,
                  color: AppColors.of(context).textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                ShippingCatalog.avisoPesoExtra,
                style: TextStyle(
                  fontSize: AppTextStyles.captionSize,
                  color: AppColors.of(context).textSecondary,
                ),
              ),
            ],
          );
          final qr = SizedBox(
            width: 136,
            child: pago == null
                ? const Text('Selecciona una tarifa válida para generar el QR.')
                : pago.qr.when(
                    loading: () => const SizedBox(
                      height: 136,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, _) => const Text(
                      'No se pudo generar el QR de prueba. Modifica los datos e intenta nuevamente.',
                    ),
                    data: (data) => Semantics(
                      label:
                          'Código QR de pago simulado de ${data.montoBolivianos} bolivianos',
                      child: Container(
                        color: Colors.white,
                        padding: const EdgeInsets.all(12),
                        child: SizedBox.square(
                          dimension: 112,
                          child: CustomPaint(
                            painter: _QrPainter(data.contenidoQr),
                          ),
                        ),
                      ),
                    ),
                  ),
          );
          return constraints.maxWidth >= 250
              ? Row(
                  children: [
                    Expanded(child: amount),
                    const SizedBox(width: 12),
                    qr,
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    amount,
                    const SizedBox(height: 16),
                    Center(child: qr),
                  ],
                );
        },
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  final String data;
  _QrPainter(this.data);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black
      ..isAntiAlias = false;
    for (final element in Barcode.qrCode().make(
      data,
      width: size.width,
      height: size.height,
      drawText: false,
    )) {
      if (element is BarcodeBar && element.black) {
        canvas.drawRect(
          Rect.fromLTWH(
            element.left,
            element.top,
            element.width,
            element.height,
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) =>
      oldDelegate.data != data;
}

import 'package:flutter/material.dart';

import '../models/metodo_pago.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Selección de método. El padre inicia y verifica el pago mediante su provider.
class PagoMetodoSheet extends StatefulWidget {
  final int totalBolivianos;
  final ValueChanged<MetodoPago> onContinue;
  final VoidCallback onBack;
  final bool isLoading;
  final String? errorMessage;

  const PagoMetodoSheet({
    super.key,
    required this.totalBolivianos,
    required this.onContinue,
    required this.onBack,
    this.isLoading = false,
    this.errorMessage,
  }) : assert(totalBolivianos > 0);

  @override
  State<PagoMetodoSheet> createState() => _PagoMetodoSheetState();
}

class _PagoMetodoSheetState extends State<PagoMetodoSheet> {
  MetodoPago? _selected;

  Widget _method(MetodoPago method, String label, IconData icon) {
    final selected = _selected == method;
    return Semantics(
      button: true,
      selected: selected,
      enabled: !widget.isLoading,
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        color: selected ? const Color(0xFFF0F6FF) : Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected
                ? AppColors.primaryBlue
                : AppColors.of(context).border,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: widget.isLoading
              ? null
              : () => setState(() => _selected = method),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Icon(icon, color: AppColors.primaryBlue, size: 30),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: AppTextStyles.bodyLargeSize,
                      fontWeight: FontWeight.w700,
                      color: AppColors.of(context).primaryBlueDark,
                    ),
                  ),
                ),
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected
                      ? AppColors.primaryBlue
                      : AppColors.of(context).textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(22, 16, 22, 24 + keyboardInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.of(context).border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: AppColors.primaryBlue,
                size: 38,
              ),
              const SizedBox(height: 12),
              Text(
                'Pago del envío',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppTextStyles.sectionSize,
                  fontWeight: FontWeight.w900,
                  color: AppColors.of(context).primaryBlueDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Elige cómo deseas pagar.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.of(context).textSecondary,
                  fontSize: AppTextStyles.bodySize,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.institutionalYellow.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Total a pagar',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.of(context).primaryBlueDark,
                        ),
                      ),
                    ),
                    Text(
                      '${widget.totalBolivianos} Bs.',
                      style: TextStyle(
                        fontSize: AppTextStyles.pageTitleSize,
                        fontWeight: FontWeight.w900,
                        color: AppColors.of(context).primaryBlueDark,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _method(MetodoPago.qr, 'Código QR', Icons.qr_code_2_rounded),
              _method(MetodoPago.tarjeta, 'Tarjeta', Icons.credit_card_rounded),
              if (widget.errorMessage != null) ...[
                Semantics(
                  liveRegion: true,
                  child: Text(
                    widget.errorMessage!,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 6),
              ElevatedButton.icon(
                onPressed: widget.isLoading || _selected == null
                    ? null
                    : () => widget.onContinue(_selected!),
                icon: widget.isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.arrow_forward_rounded),
                label: Text(
                  widget.isLoading ? 'Procesando…' : 'Continuar al pago',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.institutionalYellow,
                  foregroundColor: AppColors.primaryBlueDark,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: widget.isLoading ? null : widget.onBack,
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: const Text('Volver al resumen'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

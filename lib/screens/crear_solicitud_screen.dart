import '../widgets/client_page_layout.dart';
import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/solicitud_crear_request.dart';
import '../models/solicitud_model.dart';
import '../providers/auth_provider.dart';
import '../providers/pago_demo_provider.dart';
import '../providers/tarifario_provider.dart';
import '../models/tarifa_delivery_express.dart';
import '../widgets/pago_qr_demo_card.dart';
import '../providers/cliente_panel_provider.dart';
import '../providers/crear_solicitud_draft_provider.dart';
import '../providers/crear_solicitud_provider.dart';
import '../providers/historial_provider.dart';
import '../providers/location_provider.dart';
import '../providers/view_state.dart';
import '../services/comprobante_pdf_service.dart';
import '../services/frequent_recipient_service.dart';
import '../services/location_service.dart';
import '../services/shipping_catalog.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/app_spacing.dart';
import '../validators.dart';
import '../widgets/press_scale_animation.dart';

class CrearSolicitudScreen extends ConsumerStatefulWidget {
  final VoidCallback? onViewHistory;

  const CrearSolicitudScreen({super.key, this.onViewHistory});

  @override
  ConsumerState<CrearSolicitudScreen> createState() =>
      _CrearSolicitudScreenState();
}

class _CrearSolicitudScreenState extends ConsumerState<CrearSolicitudScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();

  final _paisOrigenFieldKey = GlobalKey<FormFieldState<String>>();
  final _paisDestinoFieldKey = GlobalKey<FormFieldState<String>>();
  final _descripcionFieldKey = GlobalKey<FormFieldState<String>>();
  final _destinatarioNombreFieldKey = GlobalKey<FormFieldState<String>>();
  final _telefonoFieldKey = GlobalKey<FormFieldState<String>>();

  final _paisOrigenController = TextEditingController();
  final _carnetController = TextEditingController();
  final _remitenteController = TextEditingController();

  final _cantidadController = TextEditingController(text: '1');
  final _descripcionController = TextEditingController();

  final _destinatarioController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _paisDestinoController = TextEditingController();
  final _destinoController = TextEditingController();

  final _destinatarioFocusNode = FocusNode();

  Timer? _draftSaveTimer;
  List<FrequentRecipient> _frequentRecipients = const [];
  bool _loadingOriginLocation = false;
  bool _originFromGps = false;
  int _originSelectionRevision = 0;
  bool _sharingReceipt = false;
  String? _originLocationError;
  int _servicioSeleccionado = 1;
  bool _pagoDestinatario = false;
  String? _destinoSeleccionado;
  ({SolicitudCrearRequest request, num tarifa})? _envioPendiente;
  bool _confirmacionAbierta = false;

  static const List<String> _departamentos = [
    'La Paz',
    'Santa Cruz',
    'Cochabamba',
    'Chuquisaca',
    'Oruro',
    'Potosí',
    'Tarija',
    'Beni',
    'Pando',
  ];

  @override
  void initState() {
    super.initState();
    _restoreDraft();
    _listenToDraftFields();
    _asignarRemitenteActual();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _cargarDatosClienteLogueado();
      if (_paisOrigenController.text.isEmpty) unawaited(_usarUbicacion());
      await _cargarDestinatariosFrecuentes();
    });
  }

  @override
  void dispose() {
    _draftSaveTimer?.cancel();
    _scrollController.dispose();
    _destinatarioFocusNode.dispose();
    _paisOrigenController.dispose();
    _carnetController.dispose();
    _remitenteController.dispose();
    _cantidadController.dispose();
    _descripcionController.dispose();
    _destinatarioController.dispose();
    _telefonoController.dispose();
    _paisDestinoController.dispose();
    _destinoController.dispose();
    super.dispose();
  }

  String get _clienteId => ref.read(authProvider).user?.id.toString() ?? '';

  void _restoreDraft() {
    final draft = ref.read(crearSolicitudDraftProvider);
    _pagoDestinatario = draft.pagoDestinatario;
    if (_departamentos.contains(draft.paisOrigen)) {
      _paisOrigenController.text = draft.paisOrigen;
    }
    _carnetController.text = draft.carnet;
    _remitenteController.text = draft.remitente;
    _cantidadController.text = '1';
    _descripcionController.text = draft.descripcion;
    _destinatarioController.text = draft.destinatario;
    _telefonoController.text = draft.telefono;
    _paisDestinoController.text = draft.paisDestino;
    _destinoController.text = draft.destino;
    _destinoSeleccionado =
        draft.destinoSeleccionado ??
        (draft.paisDestino.isNotEmpty ? draft.paisDestino : null);
    if (draft.servicioSeleccionado != null) {
      _servicioSeleccionado = draft.servicioSeleccionado == 3
          ? ShippingCatalog.ventanillaAVentanilla
          : draft.servicioSeleccionado!;
    }
  }

  RutaTarifario? get _rutaTarifario {
    final origenId = ShippingCatalog.originIdFor(_paisOrigenController.text);
    final destinoId = ShippingCatalog.destinationIdFor(
      _paisDestinoController.text,
    );
    if (origenId == null || destinoId == null) return null;
    return (origenId: origenId, destinoId: destinoId);
  }

  AsyncValue<List<TarifaDeliveryExpress>> get _tarifas {
    final ruta = _rutaTarifario;
    return ruta == null
        ? const AsyncData([])
        : ref.read(tarifasRutaProvider(ruta));
  }

  num? get _tarifaActual {
    final base = _tarifaBase;
    return base == null
        ? null
        : ShippingCatalog.totalCotizado(
            base,
            pagoDestinatario: _pagoDestinatario,
          );
  }

  num? get _tarifaBase {
    final ruta = _rutaTarifario;
    final tarifas = _tarifas.asData?.value;
    if (ruta == null || tarifas == null) return null;
    try {
      return precioParaServicio(
        tarifas,
        origenId: ruta.origenId,
        destinoId: ruta.destinoId,
        servicioExtraId: _servicioSeleccionado,
      );
    } catch (_) {
      return null;
    }
  }

  void _listenToDraftFields() {
    _paisOrigenController.addListener(_saveDraft);
    _carnetController.addListener(_saveDraft);
    _remitenteController.addListener(_saveDraft);
    _descripcionController.addListener(_saveDraft);
    _destinatarioController.addListener(_saveDraft);
    _telefonoController.addListener(_saveDraft);
    _paisDestinoController.addListener(_saveDraft);
    _destinoController.addListener(_saveDraft);
  }

  void _saveDraft() {
    if (!mounted) return;
    _draftSaveTimer?.cancel();
    _draftSaveTimer = Timer(const Duration(milliseconds: 200), _persistDraft);
  }

  void _persistDraft() {
    if (!mounted) return;
    ref
        .read(crearSolicitudDraftProvider.notifier)
        .update(
          (draft) => draft.copyWith(
            paisOrigen: _paisOrigenController.text,
            carnet: _carnetController.text,
            remitente: _remitenteController.text,
            cantidad: '1',
            descripcion: _descripcionController.text,
            destinatario: _destinatarioController.text,
            telefono: _telefonoController.text,
            paisDestino: _paisDestinoController.text,
            destino: _destinoController.text,
            destinoSeleccionado: _destinoSeleccionado,
            servicioSeleccionado: _servicioSeleccionado,
            pagoDestinatario: _pagoDestinatario,
          ),
        );
  }

  String _nombreRemitenteActual() {
    final authState = ref.read(authProvider);
    final nombreCliente = authState.cliente?.nombreCompleto.trim() ?? '';
    if (nombreCliente.isNotEmpty) return nombreCliente;
    return authState.user?.name.trim() ?? '';
  }

  void _asignarRemitenteActual() {
    final nombre = _nombreRemitenteActual();
    if (nombre.isNotEmpty && _remitenteController.text.trim() != nombre) {
      _remitenteController.text = nombre;
    }
  }

  Future<void> _cargarDatosClienteLogueado() async {
    if (!mounted) return;
    final authState = ref.read(authProvider);
    final nombre = _nombreRemitenteActual();
    final cliente = authState.cliente;
    _remitenteController.text = nombre;
    _carnetController.text = cliente?.numeroCarnet?.trim().isNotEmpty == true
        ? cliente!.numeroCarnet!.trim()
        : cliente?.ci.trim() ?? '';
    _asignarRemitenteActual();
  }

  Future<void> _cargarDestinatariosFrecuentes() async {
    final clienteId = _clienteId;
    if (clienteId.isEmpty) return;

    final recipients = await FrequentRecipientService().getFrequentRecipients(
      clienteId,
    );
    if (!mounted) return;
    setState(() => _frequentRecipients = recipients);
  }

  Widget _buildDepartmentSelector({
    required GlobalKey<FormFieldState<String>> fieldKey,
    required String? selectedValue,
    required String hint,
    required String label,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      key: fieldKey,
      initialValue: selectedValue,
      isExpanded: true,
      dropdownColor: AppColors.institutionalYellow,
      borderRadius: BorderRadius.circular(14),
      hint: Text(
        hint,
        style: TextStyle(
          color: AppColors.of(context).textMuted,
          fontSize: AppTextStyles.bodySize,
        ),
      ),
      icon: const Icon(
        Icons.keyboard_arrow_down_rounded,
        color: AppColors.primaryBlue,
      ),
      items: _departamentos.map((depto) {
        return DropdownMenuItem<String>(
          value: depto,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              ShippingCatalog.nombreVisible(depto),
              style: const TextStyle(
                color: AppColors.primaryBlueDark,
                fontWeight: FontWeight.w600,
                fontSize: AppTextStyles.bodySize,
              ),
            ),
          ),
        );
      }).toList(),
      selectedItemBuilder: (context) => _departamentos
          .map(
            (depto) => Align(
              alignment: Alignment.centerLeft,
              child: Text(
                ShippingCatalog.nombreVisible(depto),
                style: TextStyle(
                  color: AppColors.of(context).textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: AppTextStyles.bodySize,
                ),
              ),
            ),
          )
          .toList(),
      onChanged: onChanged,
      validator: (value) => validateOrigenDestino(value, fieldName: label),
      decoration: InputDecoration(
        filled: true,
        fillColor: AppColors.of(context).surface,
        prefixIcon: const Icon(
          Icons.map_rounded,
          color: AppColors.primaryBlue,
          size: 20,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.of(context).border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.of(context).border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.institutionalYellow,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
    );
  }

  Widget _buildOriginLocationStatus() {
    final hasDepartment = _paisOrigenController.text.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (_loadingOriginLocation)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primaryBlue,
                ),
              )
            else
              const Icon(
                Icons.location_on_outlined,
                color: AppColors.primaryBlue,
                size: 20,
              ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _loadingOriginLocation
                    ? 'Buscando ubicación. También puedes elegir el origen.'
                    : _originLocationError != null
                    ? 'GPS no disponible. Puedes elegir el origen manualmente.'
                    : hasDepartment
                    ? (_originFromGps
                          ? 'Origen detectado por GPS'
                          : 'Origen seleccionado manualmente')
                    : 'Elige el origen o utiliza tu ubicación.',
                style: TextStyle(
                  color: AppColors.of(context).textSecondary,
                  fontSize: AppTextStyles.captionSize,
                ),
              ),
            ),
          ],
        ),
        TextButton.icon(
          onPressed: _loadingOriginLocation ? null : _usarUbicacion,
          style: TextButton.styleFrom(foregroundColor: AppColors.primaryBlue),
          icon: const Icon(Icons.my_location_rounded, size: 18),
          label: const Text('Usar GPS'),
        ),
      ],
    );
  }

  String? _validarDepartamentoOrigen() {
    final value = _paisOrigenController.text.trim();
    if (value.isEmpty) {
      return 'Selecciona el departamento de origen';
    }
    if (!_departamentos.any(
      (item) => item.toLowerCase() == value.toLowerCase(),
    )) {
      return 'El departamento de origen no es válido';
    }
    return null;
  }

  Future<void> _usarUbicacion() async {
    if (!mounted || _loadingOriginLocation) return;
    final selectionRevision = _originSelectionRevision;
    setState(() {
      _loadingOriginLocation = true;
      _originLocationError = null;
    });
    HapticFeedback.lightImpact();

    try {
      final position = await ref
          .read(locationServiceProvider)
          .obtenerUbicacionActual();
      if (position == null) {
        throw const LocationPermissionDeniedException(
          'No se pudo obtener tu ubicación actual.',
        );
      }
      if (!mounted || selectionRevision != _originSelectionRevision) return;
      final departamento = await ref
          .read(locationServiceProvider)
          .obtenerDepartamentoDesdeCoordenadas(
            position.latitude,
            position.longitude,
          );
      final departamentoCoincidente = departamento != null
          ? LocationService.coincidirCiudadConOpciones(
              departamento,
              _departamentos,
            )
          : null;

      if (departamentoCoincidente == null) {
        throw const LocationPermissionDeniedException(
          'No se pudo detectar un departamento válido en tu ubicación.',
        );
      }

      if (!mounted || selectionRevision != _originSelectionRevision) return;
      final departamentoFinal = departamentoCoincidente;
      setState(() {
        _paisOrigenController.text = departamentoFinal;
        _originFromGps = true;
      });
      _paisOrigenFieldKey.currentState?.didChange(departamentoFinal);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Origen detectado: $departamentoFinal',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.primaryBlue,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } on Exception catch (error) {
      if (mounted && selectionRevision == _originSelectionRevision) {
        setState(() => _originLocationError = error.toString());
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error.toString(),
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingOriginLocation = false);
    }
  }

  void _scrollToFirstError() {
    final fieldChecks = [
      (_paisOrigenFieldKey, _validarDepartamentoOrigen()),
      (
        _descripcionFieldKey,
        validateDescripcionPaquete(_descripcionController.text),
      ),
      (
        _destinatarioNombreFieldKey,
        validateNombreDestinatario(_destinatarioController.text),
      ),
      (_telefonoFieldKey, validateTelefonoBoliviano(_telefonoController.text)),
      (
        _paisDestinoFieldKey,
        validateOrigenDestino(
          _paisDestinoController.text,
          fieldName: 'Departamento destino',
        ),
      ),
    ];

    for (final entry in fieldChecks) {
      final key = entry.$1;
      final error = entry.$2;
      if (error != null && key.currentContext != null) {
        Scrollable.ensureVisible(
          key.currentContext!,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          alignment: 0.15,
        );
        return;
      }
    }
  }

  Future<void> _submit() async {
    if (_confirmacionAbierta || _envioPendiente != null) return;
    FocusScope.of(context).unfocus();

    final authState = ref.read(authProvider);
    final clienteId = authState.user?.id ?? 0;
    final cliente = authState.cliente;
    final carnet = cliente?.numeroCarnet?.trim().isNotEmpty == true
        ? cliente!.numeroCarnet!.trim()
        : cliente?.ci.trim() ?? '';
    if (clienteId == 0) {
      _showSubmitError('Debes iniciar sesión para crear un envío.');
      return;
    }
    if (cliente == null ||
        _nombreRemitenteActual().isEmpty ||
        carnet.isEmpty ||
        cliente.telefono.trim().isEmpty ||
        cliente.direccion.trim().isEmpty) {
      _showSubmitError(
        'Completa los datos del remitente en tu perfil antes de crear el envío.',
      );
      return;
    }
    if (!_formKey.currentState!.validate()) {
      HapticFeedback.heavyImpact();
      _scrollToFirstError();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Por favor corrige los campos marcados en rojo.',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }

    final tarifaBase = _tarifaBase;
    if (tarifaBase == null) {
      _showSubmitError(
        'Espera una tarifa disponible para el origen, destino y modalidad seleccionados.',
      );
      return;
    }
    HapticFeedback.mediumImpact();
    final request = SolicitudCrearRequest.fromRegisteredClient(
      clienteId: clienteId,
      cliente: cliente,
      servicioExtraId: _servicioSeleccionado,
      pagoDestinatario: _pagoDestinatario,
      precioBase: tarifaBase,
      origen: _paisOrigenController.text.trim(),
      destinoId:
          ShippingCatalog.destinationIdFor(_paisDestinoController.text) ?? 0,
      destinoNombre: _paisDestinoController.text.trim().isNotEmpty
          ? _paisDestinoController.text.trim()
          : _destinoSeleccionado,
      peso: 1.0,
      cantidad: 1,
      contenido: _descripcionController.text.trim(),
      nombreDestinatario: _destinatarioController.text.trim(),
      telefonoDestinatario: normalizeTelefonoBoliviano(
        _telefonoController.text,
      ),
      telefonoRemitente: normalizeTelefonoBoliviano(cliente.telefono),
      direccionEntrega: _destinoController.text.trim().isNotEmpty
          ? _destinoController.text.trim()
          : (_paisDestinoController.text.trim().isNotEmpty
                ? _paisDestinoController.text.trim()
                : 'Entrega en agencia postal'),
    );

    final tarifa = request.precioSobrecargo ?? tarifaBase;
    _confirmacionAbierta = true;
    try {
      final confirmado = await _showConfirmationModal(request, tarifa);
      if (confirmado != true || !mounted || _clienteId != '$clienteId') return;
      _envioPendiente = (request: request, tarifa: tarifa);
      await ref.read(crearSolicitudProvider.notifier).crearSolicitud(request);
    } finally {
      _envioPendiente = null;
      _confirmacionAbierta = false;
    }
  }

  Future<bool?> _showConfirmationModal(
    SolicitudCrearRequest request,
    num tarifa,
  ) {
    HapticFeedback.lightImpact();

    final modalidadNombre = switch (_servicioSeleccionado) {
      ShippingCatalog.puertaAPuerta => 'Puerta a Puerta (Domicilio)',
      ShippingCatalog.ventanillaAVentanilla =>
        'Ventanilla a Ventanilla (Agencia)',
      _ => 'Puerta a Ventanilla',
    };

    var confirmado = false;
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: SolicitudConfirmacionSheet(
            request: request,
            tarifa: tarifa,
            modalidadNombre: modalidadNombre,
            onVerified: () {
              if (confirmado || ModalRoute.of(ctx)?.isCurrent != true) return;
              confirmado = true;
              Navigator.of(ctx).pop(true);
            },
            onCancel: () => Navigator.of(ctx).pop(),
          ),
        );
      },
    );
  }

  void _showSubmitError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.danger,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showCreationSuccessModal(
    String trackingCode,
    SolicitudCrearRequest request,
    num tarifa,
  ) {
    HapticFeedback.lightImpact();

    final solicitudModel = SolicitudModel(
      codigoSolicitud: trackingCode,
      barcode: trackingCode,
      precio: tarifa.toDouble(),
      pagoDestinatario: request.pagoDestinatario,
      origen: request.origen,
      destinoNombre: request.destinoNombre ?? request.origen,
      contenido: request.contenido,
      cantidad: request.cantidad,
      peso: request.peso,
      nombreRemitente: request.nombreRemitente,
      carnet: request.carnet,
      telefonoRemitente: request.telefonoRemitente,
      nombreDestinatario: request.nombreDestinatario,
      telefonoDestinatario: request.telefonoDestinatario,
      direccionRecojo: request.direccionRecojo,
      direccion: request.direccionEntrega,
      fechaCreacion: DateTime.now(),
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.of(context).surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 24,
                  offset: Offset(0, -6),
                ),
              ],
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Indicador de arrastre
                    Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Ilustración de confirmación del envío
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 650),
                      curve: Curves.elasticOut,
                      builder: (context, scale, child) {
                        return Transform.scale(scale: scale, child: child);
                      },
                      child: Image.asset(
                        'assets/cartero.png',
                        height: 116,
                        fit: BoxFit.contain,
                        semanticLabel: 'Cartero de Correos de Bolivia',
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.success,
                            size: 72,
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text(
                      '¡Envío Registrado con Éxito!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: AppTextStyles.headingSize,
                        fontWeight: FontWeight.w900,
                        color: AppColors.of(context).primaryBlueDark,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tu paquete ha ingresado a la red de Delivery Express de Correos de Bolivia.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: AppTextStyles.bodySize,
                        color: AppColors.of(context).textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Tarjeta estilo Ticket con el código de seguimiento
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.of(context).surfaceSecondary,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.of(context).border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlue.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.qr_code_2_rounded,
                              color: AppColors.primaryBlue,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'CÓDIGO DE SEGUIMIENTO',
                                  style: TextStyle(
                                    fontSize: AppTextStyles.captionSize,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.of(context).textMuted,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  trackingCode,
                                  style: TextStyle(
                                    fontSize: AppTextStyles.bodyLargeSize,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.of(context).primaryBlue,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Copiar código',
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: trackingCode),
                              );
                              HapticFeedback.lightImpact();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Código copiado al portapapeles',
                                  ),
                                  duration: Duration(seconds: 1),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.copy_rounded,
                              color: AppColors.primaryBlue,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Botones de acción rápida
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              await ComprobantePdfService.descargar(
                                solicitudModel,
                              );
                            },
                            icon: const Icon(
                              Icons.picture_as_pdf_rounded,
                              size: 18,
                            ),
                            label: const Text('Comprobante'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primaryBlue,
                              side: const BorderSide(
                                color: AppColors.primaryBlue,
                                width: 1.4,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(ctx).pop();
                              widget.onViewHistory?.call();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryBlue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'Ver Envíos',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Builder(
                      builder: (buttonContext) => SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _sharingReceipt
                              ? null
                              : () => _shareReceipt(
                                  solicitudModel,
                                  buttonContext,
                                ),
                          icon: _sharingReceipt
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF168C4A),
                                  ),
                                )
                              : const Icon(Icons.chat_rounded, size: 18),
                          label: Text(
                            _sharingReceipt
                                ? 'Preparando comprobante...'
                                : 'Compartir por WhatsApp',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF168C4A),
                            side: const BorderSide(
                              color: Color(0xFF25D366),
                              width: 1.4,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      !kIsWeb && defaultTargetPlatform == TargetPlatform.android
                          ? 'WhatsApp se abrirá para que elijas el contacto y confirmes el envío.'
                          : 'Elige WhatsApp en la ventana que se abre y luego selecciona el contacto.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.of(context).textSecondary,
                        fontSize: AppTextStyles.captionSize,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _limpiarFormulario() {
    setState(() {
      _originSelectionRevision++;
      _originFromGps = false;
      _originLocationError = null;
      _destinoSeleccionado = null;
      _servicioSeleccionado = ShippingCatalog.puertaAVentanilla;
      _pagoDestinatario = false;
      _paisOrigenController.clear();
      _paisDestinoController.clear();
      _destinoController.clear();
      _descripcionController.clear();
      _destinatarioController.clear();
      _telefonoController.clear();
      _cantidadController.text = '1';
    });
    _draftSaveTimer?.cancel();
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  Future<void> _shareReceipt(
    SolicitudModel solicitud,
    BuildContext buttonContext,
  ) async {
    if (_sharingReceipt) return;
    setState(() => _sharingReceipt = true);

    try {
      final renderObject = buttonContext.findRenderObject();
      final sharePositionOrigin = renderObject is RenderBox
          ? renderObject.localToGlobal(Offset.zero) & renderObject.size
          : null;

      await ComprobantePdfService.compartir(
        solicitud,
        sharePositionOrigin: sharePositionOrigin,
        soloWhatsApp: true,
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo compartir el comprobante: $error'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _sharingReceipt = false);
    }
  }

  Widget _buildFrequentRecipientsSection() {
    if (_frequentRecipients.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.bookmark_added_rounded,
              size: 16,
              color: AppColors.institutionalYellow,
            ),
            SizedBox(width: 6),
            Text(
              'Destinatarios guardados frecuentes',
              style: TextStyle(
                color: AppColors.of(context).textPrimary,
                fontSize: AppTextStyles.captionSize,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _frequentRecipients.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final recipient = _frequentRecipients[index];
              return PressScaleAnimation(
                child: ActionChip(
                  backgroundColor: AppColors.of(context).surface,
                  elevation: 0,
                  side: BorderSide(color: AppColors.of(context).border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  avatar: CircleAvatar(
                    backgroundColor: AppColors.primaryBlue,
                    radius: 12,
                    child: Text(
                      recipient.name.isNotEmpty
                          ? recipient.name[0].toUpperCase()
                          : '?',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: AppTextStyles.captionSize,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  label: Text(
                    recipient.name,
                    style: TextStyle(
                      color: AppColors.of(context).primaryBlueDark,
                      fontWeight: FontWeight.w700,
                      fontSize: AppTextStyles.captionSize,
                    ),
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    _destinatarioController.text = recipient.name;
                    _telefonoController.text = telefonoNacionalBoliviano(
                      recipient.phone,
                    );
                    if (recipient.deliveryAddress.trim().isNotEmpty) {
                      _destinoController.text = recipient.deliveryAddress;
                    }
                    _saveDraft();
                  },
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildServiceSelectionCards() {
    final services = [
      {
        'id': ShippingCatalog.puertaAVentanilla,
        'title': 'Puerta a Ventanilla',
        'subtitle': 'Recojo a domicilio • Entrega en oficina postal',
        'icon': Icons.storefront_rounded,
      },
      {
        'id': ShippingCatalog.puertaAPuerta,
        'title': 'Puerta a Puerta',
        'subtitle': 'Recojo y entrega directa a domicilio',
        'icon': Icons.home_work_outlined,
      },
      {
        'id': ShippingCatalog.ventanillaAVentanilla,
        'title': 'Ventanilla a Ventanilla',
        'subtitle': 'Dejas y retiran en oficina postal',
        'icon': Icons.account_balance_rounded,
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: services.map((s) {
            final id = s['id'] as int;
            final isSelected = _servicioSeleccionado == id;

            return PressScaleAnimation(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _servicioSeleccionado = id);
                  _saveDraft();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.of(context).surfaceSecondary
                        : AppColors.of(context).surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.institutionalYellow
                          : AppColors.of(context).border,
                      width: isSelected ? 2 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryBlueDark.withValues(
                          alpha: 0.06,
                        ),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryBlue
                              : AppColors.of(context).surfaceSecondary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          s['icon'] as IconData,
                          size: 20,
                          color: isSelected
                              ? Colors.white
                              : AppColors.primaryBlue,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s['title'] as String,
                              style: TextStyle(
                                fontSize: AppTextStyles.bodySize,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? AppColors.of(context).primaryBlueDark
                                    : AppColors.of(context).textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              s['subtitle'] as String,
                              style: TextStyle(
                                fontSize: AppTextStyles.captionSize,
                                color: AppColors.of(context).textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        isSelected
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        color: isSelected
                            ? AppColors.primaryBlue
                            : AppColors.of(context).textMuted,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _textField({
    Key? key,
    required TextEditingController controller,
    required String label,
    String? hint,
    String? Function(String?)? validator,
    bool readOnly = false,
    Widget? suffixIcon,
    IconData? prefixIcon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    int? maxLength,
    int maxLines = 1,
    VoidCallback? onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppColors.of(context).primaryBlueDark,
            fontSize: AppTextStyles.bodySize,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          key: key,
          controller: controller,
          readOnly: readOnly,
          validator: validator,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          maxLength: maxLength,
          maxLines: maxLines,
          onTap: onTap,
          style: TextStyle(
            color: AppColors.of(context).textPrimary,
            fontSize: AppTextStyles.bodySize,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.of(context).surface,
            hintText: hint,
            hintStyle: TextStyle(
              color: AppColors.of(context).textMuted,
              fontSize: AppTextStyles.bodySize,
            ),
            counterText: '',
            prefixIcon: prefixIcon != null
                ? Icon(prefixIcon, color: AppColors.primaryBlue, size: 20)
                : null,
            suffixIcon: suffixIcon,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.of(context).border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.of(context).border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AppColors.institutionalYellow,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.danger),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.danger, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ruta = _rutaTarifario;
    if (ruta != null) ref.watch(tarifasRutaProvider(ruta));
    ref.listen<CrearSolicitudState>(crearSolicitudProvider, (previous, next) {
      final nextViewState = next.viewState;
      if (previous?.viewState is! ViewStateSuccess<String> &&
          nextViewState is ViewStateSuccess<String>) {
        if (!mounted) return;
        final envio = _envioPendiente;
        if (envio != null && _clienteId == '${envio.request.clienteId}') {
          _limpiarFormulario();
          _showCreationSuccessModal(
            nextViewState.data,
            envio.request,
            envio.tarifa,
          );
          unawaited(
            ref.read(clientePanelProvider.notifier).cargarDatos(_clienteId),
          );
          unawaited(
            ref.read(historialProvider.notifier).loadHistorial(_clienteId),
          );
        }
      }

      if (nextViewState is ViewStateError<String> &&
          previous?.viewState is! ViewStateError<String>) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(nextViewState.message),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    });

    final screenWidth = MediaQuery.sizeOf(context).width;

    return Stack(
      children: [
        // 1. Capa de Difuminado Ambiental (Glow Orbs decorativos de fondo)
        Positioned(
          top: -40,
          right: -30,
          child: Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.institutionalYellow.withValues(alpha: 0.28),
                  AppColors.institutionalYellow.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 360,
          left: -50,
          child: Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.primaryBlueLight.withValues(alpha: 0.12),
                  AppColors.primaryBlueLight.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),

        // 2. Formulario con el comportamiento de scroll natural de la app.
        Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: screenWidth >= AppBreakpoints.tablet
                  ? 760
                  : double.infinity,
            ),
            child: SingleChildScrollView(
              controller: _scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                AppBreakpoints.pageHorizontal(screenWidth),
                16 + ClientPageLayout.topInsetOf(context),
                AppBreakpoints.pageHorizontal(screenWidth),
                16,
              ),
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.disabled,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Encabezado Heroico con Vidrio Difuminado
                    _buildHeroBanner(),
                    const SizedBox(height: 18),

                    // Tarjeta 1: ORIGEN Y REMITENTE
                    _GlassCard(
                      header: const _SectionHeader(
                        icon: Icons.outbox_rounded,
                        title: 'Origen y remitente',
                        subtitle: 'Lugar de salida de la encomienda',
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Departamento origen',
                            style: TextStyle(
                              color: AppColors.of(context).textSecondary,
                              fontSize: AppTextStyles.bodySize,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _buildDepartmentSelector(
                            fieldKey: _paisOrigenFieldKey,
                            selectedValue: _paisOrigenController.text.isEmpty
                                ? null
                                : _paisOrigenController.text,
                            hint: 'Selecciona el origen',
                            label: 'Departamento origen',
                            onChanged: (value) {
                              setState(() {
                                _originSelectionRevision++;
                                _paisOrigenController.text = value ?? '';
                                _originFromGps = false;
                                _originLocationError = null;
                              });
                            },
                          ),
                          const SizedBox(height: 10),
                          _buildOriginLocationStatus(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Tarjeta 2: DESTINATARIO
                    _GlassCard(
                      header: const _SectionHeader(
                        icon: Icons.person_pin_rounded,
                        title: 'Destinatario',
                        subtitle: 'Datos de quien recibe la encomienda',
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildFrequentRecipientsSection(),
                          _textField(
                            key: _destinatarioNombreFieldKey,
                            controller: _destinatarioController,
                            label: 'Destinatario - Nombre completo',
                            hint: 'Nombre y apellido del destinatario',
                            prefixIcon: Icons.person_outline_rounded,
                            validator: validateNombreDestinatario,
                          ),
                          const SizedBox(height: 14),
                          _textField(
                            key: _telefonoFieldKey,
                            controller: _telefonoController,
                            label: 'Destinatario - Teléfono / celular',
                            hint: '76543210',
                            prefixIcon: Icons.phone_android_rounded,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(8),
                            ],
                            validator: validateTelefonoBoliviano,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Departamento destino',
                            style: TextStyle(
                              color: AppColors.of(context).textSecondary,
                              fontSize: AppTextStyles.bodySize,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _buildDepartmentSelector(
                            fieldKey: _paisDestinoFieldKey,
                            selectedValue: _destinoSeleccionado,
                            hint: 'Selecciona el destino',
                            label: 'Departamento destino',
                            onChanged: (value) {
                              setState(() {
                                _destinoSeleccionado = value;
                                _paisDestinoController.text = value ?? '';
                              });
                              _saveDraft();
                            },
                          ),
                          const SizedBox(height: 14),
                          _textField(
                            controller: _destinoController,
                            label: 'Dirección destino',
                            hint: 'Calle / Avenida #123, Zona o Edificio',
                            prefixIcon: Icons.location_city_rounded,
                            validator: (value) => validateDireccion(
                              value,
                              fieldName: 'Dirección destino',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Tarjeta 3: DETALLE DEL PAQUETE
                    _GlassCard(
                      header: const _SectionHeader(
                        icon: Icons.inventory_2_rounded,
                        title: 'Detalle del paquete',
                        subtitle: 'Contenido y características del envío',
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _textField(
                            controller: _cantidadController,
                            label: 'Cantidad de paquetes',
                            hint: '1',
                            prefixIcon: Icons.numbers_rounded,
                            readOnly: true,
                          ),
                          const SizedBox(height: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _textField(
                                key: _descripcionFieldKey,
                                controller: _descripcionController,
                                label: 'Descripción del paquete',
                                hint:
                                    'Indica el contenido de manera específica',
                                prefixIcon: Icons.description_outlined,
                                maxLines: 3,
                                maxLength: 500,
                                validator: validateDescripcionPaquete,
                              ),
                              Padding(
                                padding: EdgeInsets.only(top: 8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.info_outline_rounded,
                                      size: 15,
                                      color: AppColors.institutionalYellow,
                                    ),
                                    SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        ShippingCatalog.avisoPesoExtra,
                                        style: TextStyle(
                                          color: AppColors.of(
                                            context,
                                          ).textSecondary,
                                          fontSize: AppTextStyles.captionSize,
                                          height: 1.3,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ValueListenableBuilder<TextEditingValue>(
                                valueListenable: _descripcionController,
                                builder: (context, value, _) {
                                  return Align(
                                    alignment: Alignment.centerRight,
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        '${value.text.length}/500 caracteres',
                                        style: TextStyle(
                                          fontSize: AppTextStyles.captionSize,
                                          color: AppColors.of(
                                            context,
                                          ).textMuted,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Tarjeta 4: MODALIDAD DE SERVICIO
                    _GlassCard(
                      header: const _SectionHeader(
                        icon: Icons.route_rounded,
                        title: 'Modalidad de servicio',
                        subtitle: 'Elige cómo se recoge y entrega tu envío',
                      ),
                      child: _buildServiceSelectionCards(),
                    ),
                    const SizedBox(height: 18),

                    // Tarjeta 5: RESUMEN Y PRECIO DESTACADO DEL ENVÍO
                    _buildPriceSummaryCard(),
                    const SizedBox(height: 24),

                    // Botón de Enviar Solicitud Principal
                    _SubmitButton(onPressed: _submit),

                    // Espacio de resguardo inferior
                    const SizedBox(height: 36),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroBanner() {
    return _GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _SectionIcon(icon: Icons.local_shipping_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3CF),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'DELIVERY EXPRESS',
                            style: TextStyle(
                              color: AppColors.of(context).primaryBlueDark,
                              fontWeight: FontWeight.w900,
                              fontSize: AppTextStyles.captionSize,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '• Bolivia',
                          style: TextStyle(
                            color: AppColors.primaryBlueDark,
                            fontSize: AppTextStyles.captionSize,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Crear Solicitud de Envío',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppTextStyles.headingSize,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primaryBlueDark,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(
            height: 1,
            color: AppColors.primaryBlueDark.withValues(alpha: 0.22),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 15,
                      color: AppColors.primaryBlueDark,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        'Seguimiento 24/7 y seguro postal',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: AppTextStyles.captionSize,
                          color: AppColors.primaryBlueDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3CF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.price_check_rounded,
                      size: 14,
                      color: AppColors.primaryBlueDark,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _tarifaActual == null
                          ? 'Tarifa: --'
                          : 'Tarifa: ${ShippingCatalog.formatearImporte(_tarifaActual!)} Bs.',
                      style: TextStyle(
                        fontSize: AppTextStyles.bodySize,
                        fontWeight: FontWeight.w900,
                        color: AppColors.of(context).primaryBlueDark,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentSelector() {
    Widget option(String label, bool enDestino) {
      final selected = _pagoDestinatario == enDestino;
      return Expanded(
        child: Semantics(
          selected: selected,
          child: TextButton(
            onPressed: _confirmacionAbierta
                ? null
                : () {
                    setState(() => _pagoDestinatario = enDestino);
                    _saveDraft();
                  },
            style: TextButton.styleFrom(
              backgroundColor: selected
                  ? AppColors.primaryBlueDark
                  : Colors.white,
              foregroundColor: selected
                  ? Colors.white
                  : AppColors.primaryBlueDark,
              minimumSize: const Size(0, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(label),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tipo de pago que realizará:',
          style: TextStyle(
            color: AppColors.primaryBlueDark,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            option('Origen', false),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '/',
                style: TextStyle(color: AppColors.primaryBlueDark),
              ),
            ),
            option('Destino', true),
          ],
        ),
        if (_pagoDestinatario)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Pago en destino: +2,50 Bs.',
              style: TextStyle(color: AppColors.primaryBlueDark, fontSize: AppTextStyles.captionSize),
            ),
          ),
      ],
    );
  }

  /// Tarjeta destacada con el precio grande y cotización transparente del envío
  Widget _buildPriceSummaryCard() {
    final tarifa = _tarifaActual;
    final destino = ShippingCatalog.nombreVisible(
      _destinoSeleccionado ?? _paisDestinoController.text,
    );
    final origen = _paisOrigenController.text.isNotEmpty
        ? ShippingCatalog.nombreVisible(_paisOrigenController.text)
        : 'Origen detectado';

    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const _SectionIcon(icon: Icons.receipt_long_rounded),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'COTIZACIÓN DE ENVÍO',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: AppTextStyles.captionSize,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryBlueDark,
                              letterSpacing: 0.8,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Precio Total Estimado',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: AppTextStyles.bodyLargeSize,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryBlueDark,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          Divider(
            height: 1,
            color: AppColors.primaryBlueDark.withValues(alpha: 0.22),
          ),
          const SizedBox(height: 16),

          _buildPaymentSelector(),
          const SizedBox(height: 14),

          // Contenedor principal con el precio bien grande y destacado
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.of(context).surface,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total a pagar por el envío:',
                        style: TextStyle(
                          fontSize: AppTextStyles.captionSize,
                          fontWeight: FontWeight.w600,
                          color: AppColors.of(context).textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (destino.isNotEmpty)
                        Row(
                          children: [
                            const Icon(
                              Icons.route_rounded,
                              size: 14,
                              color: AppColors.primaryBlue,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '$origen ➔ $destino',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: AppTextStyles.captionSize,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.of(context).primaryBlueDark,
                                ),
                              ),
                            ),
                          ],
                        )
                      else
                        Text(
                          'Elige un departamento destino',
                          style: TextStyle(
                            fontSize: AppTextStyles.captionSize,
                            fontStyle: FontStyle.italic,
                            color: AppColors.of(context).textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // Cifra gigante del precio
                tarifa != null
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              ShippingCatalog.formatearImporte(tarifa),
                              style: TextStyle(
                                fontSize: AppTextStyles.displaySize,
                                fontWeight: FontWeight.w900,
                                color: AppColors.of(context).primaryBlueDark,
                                letterSpacing: -1.2,
                                height: 1,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Bs.',
                              style: TextStyle(
                                fontSize: AppTextStyles.titleSize,
                                fontWeight: FontWeight.w900,
                                color: AppColors.of(context).primaryBlue,
                              ),
                            ),
                          ],
                        ),
                      )
                    : Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.of(context).surfaceSecondary,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.of(context).border,
                          ),
                        ),
                        child: Text(
                          '-- Bs.',
                          style: TextStyle(
                            fontSize: AppTextStyles.sectionSize,
                            fontWeight: FontWeight.w800,
                            color: AppColors.of(context).textMuted,
                          ),
                        ),
                      ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          if (_rutaTarifario != null)
            _tarifas.when(
              loading: () => const Text(
                'Consultando tarifa…',
                style: TextStyle(color: AppColors.primaryBlueDark),
              ),
              error: (error, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    error.toString(),
                    style: const TextStyle(color: AppColors.primaryBlueDark),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        ref.invalidate(tarifasRutaProvider(_rutaTarifario!)),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar tarifa'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primaryBlueDark,
                    ),
                  ),
                ],
              ),
              data: (_) => _tarifaActual == null
                  ? const Text(
                      'No hay una tarifa disponible para esta ruta y modalidad.',
                      style: TextStyle(color: AppColors.primaryBlueDark),
                    )
                  : const SizedBox.shrink(),
            ),

          // Garantías y transparencia
          Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                size: 15,
                color: AppColors.primaryBlueDark,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Tarifa regulada oficial',
                  style: TextStyle(
                    fontSize: AppTextStyles.captionSize,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryBlueDark,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// COMPONENTE: TARJETA DE FORMULARIO CON BORDE Y SOMBRA SUAVES
// ============================================================================
class _GlassCard extends StatelessWidget {
  final Widget? header;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _GlassCard({
    this.header,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  Widget build(BuildContext context) {
    final hasHeader = header != null;
    final palette = AppColors.of(context);
    return Container(
      clipBehavior: hasHeader ? Clip.antiAlias : Clip.none,
      decoration: BoxDecoration(
        color: hasHeader ? palette.surface : null,
        gradient: hasHeader ? null : AppColors.yellowAccentGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: hasHeader
              ? palette.border
              : AppColors.borderYellow.withValues(alpha: 0.48),
        ),
        boxShadow: [
          BoxShadow(
            color: hasHeader
                ? AppColors.primaryBlueDark.withValues(alpha: 0.07)
                : AppColors.borderYellow.withValues(alpha: 0.20),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: hasHeader
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header!,
                Divider(height: 1, color: palette.border),
                Padding(padding: padding, child: child),
              ],
            )
          : Padding(padding: padding, child: child),
    );
  }
}

class _SectionIcon extends StatelessWidget {
  final IconData icon;

  const _SectionIcon({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.46),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: AppColors.primaryBlueDark, size: 22),
    );
  }
}

// ============================================================================
// COMPONENTE: ENCABEZADO DE SECCIÓN CON ÍCONO ARMÓNICO
// ============================================================================
class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;

  const _SectionHeader({
    required this.icon,
    required this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(gradient: AppColors.yellowAccentGradient),
      child: Row(
        children: [
          _SectionIcon(icon: icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.primaryBlueDark,
                    fontSize: AppTextStyles.bodySize,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: AppColors.primaryBlueDark,
                      fontSize: AppTextStyles.captionSize,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// COMPONENTE: BOTÓN DE ENVÍO CON FEEDBACK TÁCTIL Y ANIMACIÓN
// ============================================================================
class _SubmitButton extends ConsumerWidget {
  final VoidCallback? onPressed;

  const _SubmitButton({required this.onPressed});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loading = ref.watch(
      crearSolicitudProvider.select(
        (state) => state.viewState is ViewStateLoading<String>,
      ),
    );

    return PressScaleAnimation(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.institutionalYellow.withValues(alpha: 0.45),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: loading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.institutionalYellow,
            foregroundColor: AppColors.primaryBlueDark,
            minimumSize: const Size.fromHeight(54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
          ),
          child: loading
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.primaryBlueDark,
                      ),
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Registrando encomienda...',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: AppTextStyles.bodySize,
                        color: AppColors.of(context).primaryBlueDark,
                      ),
                    ),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.send_rounded,
                      size: 20,
                      color: AppColors.primaryBlueDark,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'CREAR SOLICITUD',
                      style: TextStyle(
                        fontSize: AppTextStyles.bodyLargeSize,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                        color: AppColors.of(context).primaryBlueDark,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

// ============================================================================
// COMPONENTE: MODAL DE VERIFICACIÓN / CONFIRMACIÓN DE SOLICITUD
// ============================================================================
class SolicitudConfirmacionSheet extends ConsumerWidget {
  final SolicitudCrearRequest request;
  final num? tarifa;
  final String modalidadNombre;
  final VoidCallback onVerified;
  final VoidCallback onCancel;

  const SolicitudConfirmacionSheet({
    super.key,
    required this.request,
    required this.tarifa,
    required this.modalidadNombre,
    required this.onVerified,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pago = tarifa != null && tarifa! > 0
        ? ref.watch(pagoDemoProvider(tarifa!))
        : null;
    final destino = ShippingCatalog.nombreVisible(request.destinoNombre ?? '');
    final origen = request.origen.isNotEmpty
        ? ShippingCatalog.nombreVisible(request.origen)
        : 'Origen detectado';

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 24,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Indicador de arrastre superior
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 14),

              PagoQrDemoCard(totalBolivianos: tarifa),
              const SizedBox(height: 18),

              // Título y subtítulo
              Text(
                'Verifica tu Solicitud',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppTextStyles.headingSize,
                  fontWeight: FontWeight.w900,
                  color: AppColors.of(context).primaryBlueDark,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Por favor confirma los datos de la encomienda antes de registrarla.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppTextStyles.captionSize,
                  color: AppColors.of(context).textSecondary,
                ),
              ),
              const SizedBox(height: 18),

              // Tarjeta Resumen / Leyenda de la Solicitud
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.of(context).surfaceSecondary,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.primaryBlue.withValues(alpha: 0.14),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Ruta de origen a destino
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primaryBlue.withValues(alpha: 0.08),
                            AppColors.institutionalYellow.withValues(
                              alpha: 0.16,
                            ),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.primaryBlue.withValues(alpha: 0.18),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.route_rounded,
                            color: AppColors.primaryBlue,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'TRAYECTO DE ENVÍO',
                                  style: TextStyle(
                                    fontSize: AppTextStyles.captionSize,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.of(context).textMuted,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$origen  ➔  $destino',
                                  style: TextStyle(
                                    fontSize: AppTextStyles.bodySize,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.of(
                                      context,
                                    ).primaryBlueDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Destinatario
                    _buildRow(
                      context,
                      icon: Icons.person_pin_rounded,
                      iconColor: AppColors.primaryBlue,
                      title: 'Destinatario',
                      content:
                          '${request.nombreDestinatario}\nTeléfono: ${request.telefonoDestinatario}',
                    ),

                    Divider(height: 18, color: AppColors.of(context).border),

                    // Dirección de entrega
                    _buildRow(
                      context,
                      icon: Icons.location_on_rounded,
                      iconColor: AppColors.danger,
                      title: 'Dirección de Entrega',
                      content: request.direccionEntrega,
                    ),

                    Divider(height: 18, color: AppColors.of(context).border),

                    // Paquete y contenido
                    _buildRow(
                      context,
                      icon: Icons.inventory_2_rounded,
                      iconColor: AppColors.amber,
                      title:
                          'Paquete (${request.cantidad} ${request.cantidad == 1 ? "unidad" : "unidades"})',
                      content:
                          '${request.contenido}\nModalidad: $modalidadNombre\nPago: ${request.pagoDestinatario ? 'Destino' : 'Origen'}',
                    ),

                    Divider(height: 18, color: AppColors.of(context).border),

                    // Remitente
                    _buildRow(
                      context,
                      icon: Icons.badge_rounded,
                      iconColor: AppColors.primaryBlueLight,
                      title: 'Remitente',
                      content:
                          '${request.nombreRemitente} • CI: ${request.carnet}',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              if (pago?.error != null) ...[
                Text(
                  pago!.error!,
                  style: const TextStyle(color: AppColors.danger),
                ),
                const SizedBox(height: 12),
              ],
              const Text(
                'Al verificar se registrará la solicitud. La verificación es simulada y no realiza cobros.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              PressScaleAnimation(
                child: ElevatedButton.icon(
                  onPressed:
                      pago == null ||
                          pago.qr.asData == null ||
                          pago.verificando ||
                          pago.verificado
                      ? null
                      : () async {
                          final verificado = await ref
                              .read(pagoDemoProvider(tarifa!).notifier)
                              .verificar();
                          if (verificado && context.mounted) onVerified();
                        },
                  icon: const Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: AppColors.primaryBlueDark,
                  ),
                  label: Text(
                    pago?.verificando == true
                        ? 'Verificando pago...'
                        : 'Verificar pago',
                    style: TextStyle(
                      fontSize: AppTextStyles.bodyLargeSize,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      color: AppColors.of(context).primaryBlueDark,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.institutionalYellow,
                    foregroundColor: AppColors.primaryBlueDark,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 3,
                    shadowColor: AppColors.institutionalYellow.withValues(
                      alpha: 0.16,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: pago?.verificando == true ? null : onCancel,
                icon: const Icon(Icons.edit_note_rounded, size: 19),
                label: Text(
                  'Modificar datos',
                  style: TextStyle(
                    fontSize: AppTextStyles.bodySize,
                    fontWeight: FontWeight.w700,
                    color: AppColors.of(context).textSecondary,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _buildRow(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String content,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: AppTextStyles.captionSize,
                  fontWeight: FontWeight.w700,
                  color: AppColors.of(context).textMuted,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                content,
                style: TextStyle(
                  fontSize: AppTextStyles.bodySize,
                  fontWeight: FontWeight.w600,
                  color: AppColors.of(context).textPrimary,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

class CrearSolicitudDraft {
  final String paisOrigen;
  final String destino;
  final String peso;
  final String descripcion;
  final String destinatario;
  final String paisDestino;
  final String telefono;
  final String cantidad;
  final String carnet;
  final String remitente;
  final int? servicioSeleccionado;
  final bool pagoDestinatario;
  final String? destinoSeleccionado;

  const CrearSolicitudDraft({
    this.paisOrigen = '',
    this.destino = '',
    this.peso = '',
    this.descripcion = '',
    this.destinatario = '',
    this.paisDestino = '',
    this.telefono = '',
    this.cantidad = '1',
    this.carnet = '',
    this.remitente = '',
    this.servicioSeleccionado,
    this.pagoDestinatario = false,
    this.destinoSeleccionado,
  });

  CrearSolicitudDraft copyWith({
    String? paisOrigen,
    String? destino,
    String? peso,
    String? descripcion,
    String? destinatario,
    String? paisDestino,
    String? telefono,
    String? cantidad,
    String? carnet,
    String? remitente,
    int? servicioSeleccionado,
    bool? pagoDestinatario,
    String? destinoSeleccionado,
  }) {
    return CrearSolicitudDraft(
      paisOrigen: paisOrigen ?? this.paisOrigen,
      destino: destino ?? this.destino,
      peso: peso ?? this.peso,
      descripcion: descripcion ?? this.descripcion,
      destinatario: destinatario ?? this.destinatario,
      paisDestino: paisDestino ?? this.paisDestino,
      telefono: telefono ?? this.telefono,
      cantidad: cantidad ?? this.cantidad,
      carnet: carnet ?? this.carnet,
      remitente: remitente ?? this.remitente,
      servicioSeleccionado: servicioSeleccionado ?? this.servicioSeleccionado,
      pagoDestinatario: pagoDestinatario ?? this.pagoDestinatario,
      destinoSeleccionado: destinoSeleccionado ?? this.destinoSeleccionado,
    );
  }
}

class CrearSolicitudDraftNotifier extends StateNotifier<CrearSolicitudDraft> {
  CrearSolicitudDraftNotifier() : super(const CrearSolicitudDraft());

  void update(CrearSolicitudDraft Function(CrearSolicitudDraft) change) {
    state = change(state);
  }

  void clear() => state = const CrearSolicitudDraft();
}

final crearSolicitudDraftProvider =
    StateNotifierProvider<CrearSolicitudDraftNotifier, CrearSolicitudDraft>(
      (ref) => CrearSolicitudDraftNotifier(),
    );

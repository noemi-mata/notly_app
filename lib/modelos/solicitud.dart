import 'fechas.dart';

enum EstadoSolicitud { pendiente, aprobada, rechazada }

/// Petición para entrar a una clase privada.
class Solicitud {
  Solicitud({
    required this.id,
    required this.claseId,
    required this.usuarioId,
    required this.fecha,
    this.claseNombre = '',
    this.estado = EstadoSolicitud.pendiente,
  });

  final String id;
  final String claseId;
  final String usuarioId;
  final DateTime fecha;

  /// Nombre de la clase (quien solicita todavía no puede ver la clase).
  final String claseNombre;
  EstadoSolicitud estado;

  Map<String, dynamic> toJson() => {
        'id': id,
        'clase_id': claseId,
        'usuario_id': usuarioId,
        'fecha': isoDb(fecha),
        'estado': estado.name,
      };

  factory Solicitud.fromJson(Map<String, dynamic> j) => Solicitud(
        id: j['id'] as String,
        claseId: j['clase_id'] as String,
        usuarioId: j['usuario_id'] as String,
        fecha: fechaDb(j['fecha']),
        claseNombre: (j['clase_nombre'] ?? '') as String,
        estado: EstadoSolicitud.values.byName(j['estado'] as String),
      );
}

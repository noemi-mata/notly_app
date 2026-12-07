import 'fechas.dart';

/// Registro de una descarga (se crea solo al descargar).
class Descarga {
  Descarga({
    required this.usuarioId,
    required this.apunteId,
    required this.fecha,
  });

  final String usuarioId;
  final String apunteId;
  final DateTime fecha;

  Map<String, dynamic> toJson() => {
        'usuario_id': usuarioId,
        'apunte_id': apunteId,
        'fecha': isoDb(fecha),
      };

  factory Descarga.fromJson(Map<String, dynamic> j) => Descarga(
        usuarioId: j['usuario_id'] as String,
        apunteId: j['apunte_id'] as String,
        fecha: fechaDb(j['fecha']),
      );
}

/// Apunte que un usuario marcó como favorito.
class Favorito {
  Favorito({
    required this.usuarioId,
    required this.apunteId,
    required this.fecha,
  });

  final String usuarioId;
  final String apunteId;
  final DateTime fecha;

  Map<String, dynamic> toJson() => {
        'usuario_id': usuarioId,
        'apunte_id': apunteId,
        'fecha': isoDb(fecha),
      };

  factory Favorito.fromJson(Map<String, dynamic> j) => Favorito(
        usuarioId: j['usuario_id'] as String,
        apunteId: j['apunte_id'] as String,
        fecha: fechaDb(j['fecha']),
      );
}

/// Bitácora: quién moderó qué, qué hizo y cuándo.
class RegistroModeracion {
  RegistroModeracion({
    required this.id,
    required this.fecha,
    required this.actorId,
    required this.accion,
    this.apunteId,
    this.usuarioId,
    this.reporteId,
    this.claseId,
    this.detalle = '',
  });

  final String id;
  final DateTime fecha;
  final String actorId;
  final String accion;
  final String? apunteId;

  /// Usuario afectado (el autor del apunte, la cuenta suspendida, etc.).
  final String? usuarioId;
  final String? reporteId;
  final String? claseId;
  final String detalle;

  Map<String, dynamic> toJson() => {
        'id': id,
        'fecha': isoDb(fecha),
        'actor_id': actorId,
        'accion': accion,
        'apunte_id': apunteId,
        'usuario_id': usuarioId,
        'reporte_id': reporteId,
        'clase_id': claseId,
        'detalle': detalle,
      };

  factory RegistroModeracion.fromJson(Map<String, dynamic> j) =>
      RegistroModeracion(
        id: j['id'] as String,
        fecha: fechaDb(j['fecha']),
        actorId: j['actor_id'] as String,
        accion: j['accion'] as String,
        apunteId: j['apunte_id'] as String?,
        usuarioId: j['usuario_id'] as String?,
        reporteId: j['reporte_id'] as String?,
        claseId: j['clase_id'] as String?,
        detalle: (j['detalle'] ?? '') as String,
      );
}

/// Aviso para el usuario. Cada una también llega como notificación push.
class Notificacion {
  Notificacion({
    required this.id,
    required this.titulo,
    required this.cuerpo,
    required this.creadaEn,
    this.datos = const {},
    this.leida = false,
  });

  final String id;
  final String titulo;
  final String cuerpo;
  final Map<String, dynamic> datos;
  final DateTime creadaEn;
  bool leida;

  /// 'apunte', 'clase', 'reporte' o 'solicitud'.
  String get tipo => (datos['tipo'] ?? '') as String;
  String? get objetivoId => datos['id'] as String?;

  factory Notificacion.fromJson(Map<String, dynamic> j) => Notificacion(
        id: j['id'] as String,
        titulo: j['titulo'] as String,
        cuerpo: j['cuerpo'] as String,
        datos: Map<String, dynamic>.from((j['datos'] ?? const {}) as Map),
        creadaEn: fechaDb(j['creada_en']),
        leida: (j['leida'] ?? false) as bool,
      );
}

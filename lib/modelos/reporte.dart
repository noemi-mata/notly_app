import 'package:flutter/material.dart';

import '../widgets/app_tema.dart';
import 'fechas.dart';

enum MotivoReporte {
  ajenoMateria,
  ilegible,
  duplicado,
  inapropiado,
  derechosAutor,
  datosPersonales,
  otro,
}

extension MotivoReporteX on MotivoReporte {
  String get etiqueta => switch (this) {
        MotivoReporte.ajenoMateria => 'Contenido ajeno a la materia',
        MotivoReporte.ilegible => 'Archivo ilegible o dañado',
        MotivoReporte.duplicado => 'Contenido duplicado',
        MotivoReporte.inapropiado => 'Contenido inapropiado u ofensivo',
        MotivoReporte.derechosAutor => 'Infringe derechos de autor',
        MotivoReporte.datosPersonales =>
          'Expone datos personales o de menores',
        MotivoReporte.otro => 'Otro motivo',
      };
}

enum EstadoReporte { pendiente, resuelto }

extension EstadoReporteX on EstadoReporte {
  String get etiqueta => switch (this) {
        EstadoReporte.pendiente => 'Pendiente',
        EstadoReporte.resuelto => 'Resuelto',
      };

  Color get color => switch (this) {
        EstadoReporte.pendiente => AppColores.aviso,
        EstadoReporte.resuelto => AppColores.exito,
      };
}

/// Acciones posibles al resolver un reporte.
enum ResolucionReporte { conservar, ocultar, retirar }

extension ResolucionReporteX on ResolucionReporte {
  String get etiqueta => switch (this) {
        ResolucionReporte.conservar => 'Conservar apunte',
        ResolucionReporte.ocultar => 'Ocultar apunte',
        ResolucionReporte.retirar => 'Retirar apunte',
      };

  String get descripcion => switch (this) {
        ResolucionReporte.conservar =>
          'El reporte no procede. El apunte sigue publicado.',
        ResolucionReporte.ocultar =>
          'Deja de verse en la clase, pero se puede volver a publicar.',
        ResolucionReporte.retirar =>
          'Baja lógica: se retira de la clase y se conserva el historial.',
      };

  String get resultado => switch (this) {
        ResolucionReporte.conservar => 'Se conservó el apunte',
        ResolucionReporte.ocultar => 'Se ocultó el apunte',
        ResolucionReporte.retirar => 'Se retiró el apunte',
      };
}

class Reporte {
  Reporte({
    required this.id,
    required this.apunteId,
    required this.reportanteId,
    required this.motivo,
    required this.fecha,
    this.comentario = '',
    this.estado = EstadoReporte.pendiente,
    this.resolucion,
    this.notaResolucion = '',
    this.revisorId,
    this.resueltoEn,
  });

  final String id;

  // Se asignan solos al crear el reporte.
  final String apunteId;
  final String reportanteId;
  final DateTime fecha;

  final MotivoReporte motivo;
  final String comentario;

  EstadoReporte estado;

  // Se llenan al resolver (son opcionales hasta entonces).
  ResolucionReporte? resolucion;
  String notaResolucion;
  String? revisorId;
  DateTime? resueltoEn;

  Map<String, dynamic> toJson() => {
        'id': id,
        'apunte_id': apunteId,
        'reportante_id': reportanteId,
        'fecha': isoDb(fecha),
        'motivo': motivo.name,
        'comentario': comentario,
        'estado': estado.name,
        'resolucion': resolucion?.name,
        'nota_resolucion': notaResolucion,
        'revisor_id': revisorId,
        'resuelto_en': isoDb(resueltoEn),
      };

  factory Reporte.fromJson(Map<String, dynamic> j) => Reporte(
        id: j['id'] as String,
        apunteId: j['apunte_id'] as String,
        reportanteId: j['reportante_id'] as String,
        fecha: fechaDb(j['fecha']),
        motivo: MotivoReporte.values.byName(j['motivo'] as String),
        comentario: (j['comentario'] ?? '') as String,
        estado: EstadoReporte.values.byName(j['estado'] as String),
        resolucion: j['resolucion'] == null
            ? null
            : ResolucionReporte.values.byName(j['resolucion'] as String),
        notaResolucion: (j['nota_resolucion'] ?? '') as String,
        revisorId: j['revisor_id'] as String?,
        resueltoEn: fechaDbOpcional(j['resuelto_en']),
      );
}

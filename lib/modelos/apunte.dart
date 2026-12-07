import 'package:flutter/material.dart';

import '../widgets/app_tema.dart';
import 'fechas.dart';

/// Formato del archivo del apunte.
enum TipoArchivo { pdf, img, doc }

extension TipoArchivoX on TipoArchivo {
  String get etiqueta => switch (this) {
        TipoArchivo.pdf => 'PDF',
        TipoArchivo.img => 'IMG',
        TipoArchivo.doc => 'DOC',
      };

  Color get color => switch (this) {
        TipoArchivo.pdf => AppColores.terracota,
        TipoArchivo.img => AppColores.verde,
        TipoArchivo.doc => AppColores.primario,
      };
}

TipoArchivo tipoDesdeNombre(String nombre) {
  final n = nombre.toLowerCase();
  if (n.endsWith('.jpg') || n.endsWith('.jpeg') || n.endsWith('.png')) {
    return TipoArchivo.img;
  }
  if (n.endsWith('.docx') || n.endsWith('.doc')) return TipoArchivo.doc;
  return TipoArchivo.pdf;
}

/// Formatos aceptados: PDF, JPG, PNG y DOCX.
bool formatoValido(String nombre) {
  final n = nombre.toLowerCase();
  return ['.pdf', '.jpg', '.jpeg', '.png', '.docx'].any(n.endsWith);
}

/// Tipo de contenido del apunte.
enum TipoApunte { clase, resumen, ejercicios, guia, otro }

extension TipoApunteX on TipoApunte {
  String get etiqueta => switch (this) {
        TipoApunte.clase => 'Apunte de clase',
        TipoApunte.resumen => 'Resumen',
        TipoApunte.ejercicios => 'Ejercicios',
        TipoApunte.guia => 'Guía de estudio',
        TipoApunte.otro => 'Otro',
      };
}

/// De dónde salió el archivo.
enum OrigenApunte { archivo, escaneo }

extension OrigenApunteX on OrigenApunte {
  String get etiqueta => switch (this) {
        OrigenApunte.archivo => 'Archivo',
        OrigenApunte.escaneo => 'Escaneo',
      };

  IconData get icono => switch (this) {
        OrigenApunte.archivo => Icons.upload_file_outlined,
        OrigenApunte.escaneo => Icons.document_scanner_outlined,
      };
}

/// Estado según las reglas de moderación.
/// - publicado: estado al subirlo (no hay revisión previa).
/// - pendiente ("En revisión"): alguien lo reportó; la clase deja de verlo
///   (solo su autor y moderación) hasta que moderación decida.
/// - rechazado: la revisión no lo aprobó (solo lo ve su autor).
/// - oculto: un moderador lo ocultó tras un reporte.
/// - retirado: baja lógica (lo retiró su autor o un moderador).
enum EstadoApunte { pendiente, publicado, rechazado, oculto, retirado }

extension EstadoApunteX on EstadoApunte {
  String get etiqueta => switch (this) {
        EstadoApunte.pendiente => 'En revisión',
        EstadoApunte.publicado => 'Publicado',
        EstadoApunte.rechazado => 'Rechazado',
        EstadoApunte.oculto => 'Oculto',
        EstadoApunte.retirado => 'Retirado',
      };

  Color get color => switch (this) {
        EstadoApunte.pendiente => AppColores.aviso,
        EstadoApunte.publicado => AppColores.exito,
        EstadoApunte.rechazado => AppColores.error,
        EstadoApunte.oculto => AppColores.grafito,
        EstadoApunte.retirado => AppColores.textoSuave,
      };
}

class Apunte {
  Apunte({
    required this.id,
    required this.claseId,
    required this.materiaId,
    required this.tema,
    required this.autorId,
    required this.nombreArchivo,
    required this.tamanoBytes,
    required this.paginas,
    required this.fecha,
    this.descripcion = '',
    this.tipo = TipoApunte.clase,
    this.origen = OrigenApunte.archivo,
    this.estado = EstadoApunte.publicado,
    this.notaModeracion = '',
    this.moderadoPor,
    this.moderadoEn,
    this.editadoEn,
    this.version = 1,
    List<String>? rutas,
  }) : rutas = rutas ?? [];

  final String id;
  final String claseId;
  String materiaId;
  String tema;
  String descripcion;
  TipoApunte tipo;
  OrigenApunte origen;
  final String autorId;
  String nombreArchivo;
  int tamanoBytes;

  /// Número de páginas (se calcula al subir o al generar el escaneo).
  int paginas;
  final DateTime fecha;
  DateTime? editadoEn;
  int version;

  EstadoApunte estado;
  String notaModeracion;

  /// Quién y cuándo moderó el apunte por última vez.
  String? moderadoPor;
  DateTime? moderadoEn;

  /// Archivos reales guardados en el teléfono.
  List<String> rutas;

  bool get tieneArchivo => rutas.isNotEmpty;

  TipoArchivo get formato => tipoDesdeNombre(nombreArchivo);

  double get tamanoMb => tamanoBytes / 1048576;

  Map<String, dynamic> toJson() => {
        'id': id,
        'clase_id': claseId,
        'materia_id': materiaId,
        'tema': tema,
        'descripcion': descripcion,
        'tipo': tipo.name,
        'origen': origen.name,
        'autor_id': autorId,
        'nombre_archivo': nombreArchivo,
        'tamano_bytes': tamanoBytes,
        'paginas': paginas,
        'fecha': isoDb(fecha),
        'editado_en': isoDb(editadoEn),
        'version': version,
        'estado': estado.name,
        'nota_moderacion': notaModeracion,
        'moderado_por': moderadoPor,
        'moderado_en': isoDb(moderadoEn),
        'rutas': rutas,
      };

  factory Apunte.fromJson(Map<String, dynamic> j) => Apunte(
        id: j['id'] as String,
        claseId: j['clase_id'] as String,
        materiaId: j['materia_id'] as String,
        tema: j['tema'] as String,
        descripcion: (j['descripcion'] ?? '') as String,
        tipo: TipoApunte.values.byName(j['tipo'] as String),
        origen: OrigenApunte.values.byName(j['origen'] as String),
        autorId: j['autor_id'] as String,
        nombreArchivo: j['nombre_archivo'] as String,
        tamanoBytes: (j['tamano_bytes'] as num).toInt(),
        paginas: (j['paginas'] as num).toInt(),
        fecha: fechaDb(j['fecha']),
        editadoEn: fechaDbOpcional(j['editado_en']),
        version: ((j['version'] ?? 1) as num).toInt(),
        estado: EstadoApunte.values.byName(j['estado'] as String),
        notaModeracion: (j['nota_moderacion'] ?? '') as String,
        moderadoPor: j['moderado_por'] as String?,
        moderadoEn: fechaDbOpcional(j['moderado_en']),
        rutas: List<String>.from((j['rutas'] ?? const []) as List),
      );
}

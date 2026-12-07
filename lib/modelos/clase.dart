import 'package:flutter/material.dart';

import 'fechas.dart';

/// Rol de una persona DENTRO de una clase (independiente de su rol global).
enum RolClase { administrador, moderador, miembro }

extension RolClaseX on RolClase {
  String get etiqueta => switch (this) {
        RolClase.administrador => 'Administrador',
        RolClase.moderador => 'Moderador',
        RolClase.miembro => 'Miembro',
      };

  String get descripcion => switch (this) {
        RolClase.administrador =>
          'Edita la clase, cambia roles, retira miembros y gestiona todo.',
        RolClase.moderador =>
          'Gestiona materias, revisa apuntes y ve el código de invitación.',
        RolClase.miembro => 'Ve, sube, descarga y reporta apuntes.',
      };

  /// Orden para listar: administradores primero.
  int get orden => index;
}

class Clase {
  Clase({
    required this.id,
    required this.nombre,
    required this.grupo,
    required this.color,
    required this.codigo,
    required this.codigoVenceEn,
    required this.creadorId,
    this.docenteId,
    this.codigoActivo = true,
    this.privada = false,
    this.revisarApuntes = false,
    DateTime? creada,
    this.archivadaEn,
    this.eliminadaEn,
  }) : creadaEn = creada ?? DateTime.now();

  final String id;
  String nombre;
  String grupo;
  Color color;

  /// El docente es una cuenta de Notly (no texto libre).
  String? docenteId;

  /// Código de invitación aleatorio (difícil de adivinar). Se puede
  /// revocar o renovar y vence a los 30 días.
  String codigo;
  DateTime codigoVenceEn;
  bool codigoActivo;

  /// Pública: entra cualquiera con el código.
  /// Privada: se envía una solicitud que la administración aprueba.
  bool privada;

  /// Si está activo, los apuntes de los miembros quedan "pendientes"
  /// hasta que un administrador o moderador de la clase los publique.
  bool revisarApuntes;

  final String creadorId;
  final DateTime creadaEn;

  /// Baja lógica: la clase eliminada conserva su historial.
  /// (Archivar ya no se usa en la app; el campo se conserva por compatibilidad.)
  DateTime? archivadaEn;
  DateTime? eliminadaEn;

  bool get archivada => archivadaEn != null;
  bool get eliminada => eliminadaEn != null;

  bool get codigoVigente =>
      codigoActivo && DateTime.now().isBefore(codigoVenceEn);

  static String inicialesDe(String nombre) {
    final palabras = nombre.split(' ').where((p) => p.length > 2).toList();
    if (palabras.isEmpty) {
      return nombre.isEmpty ? '?' : nombre[0].toUpperCase();
    }
    return palabras.take(2).map((p) => p[0].toUpperCase()).join();
  }

  String get iniciales => inicialesDe(nombre);

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'grupo': grupo,
        'color': color.toARGB32(),
        'docente_id': docenteId,
        'codigo': codigo,
        'codigo_vence_en': isoDb(codigoVenceEn),
        'codigo_activo': codigoActivo,
        'privada': privada,
        'revisar_apuntes': revisarApuntes,
        'creador_id': creadorId,
        'creada_en': isoDb(creadaEn),
        'archivada_en': isoDb(archivadaEn),
        'eliminada_en': isoDb(eliminadaEn),
      };

  factory Clase.fromJson(Map<String, dynamic> j) => Clase(
        id: j['id'] as String,
        nombre: j['nombre'] as String,
        grupo: j['grupo'] as String,
        color: Color((j['color'] as num).toInt()),
        docenteId: j['docente_id'] as String?,
        codigo: j['codigo'] as String,
        codigoVenceEn: fechaDb(j['codigo_vence_en']),
        codigoActivo: (j['codigo_activo'] ?? true) as bool,
        privada: (j['privada'] ?? false) as bool,
        revisarApuntes: (j['revisar_apuntes'] ?? false) as bool,
        creadorId: j['creador_id'] as String,
        creada: fechaDb(j['creada_en']),
        archivadaEn: fechaDbOpcional(j['archivada_en']),
        eliminadaEn: fechaDbOpcional(j['eliminada_en']),
      );
}

/// Pertenencia de un usuario a una clase, con su rol y fecha de ingreso.
class Membresia {
  Membresia({
    required this.claseId,
    required this.usuarioId,
    required this.rol,
    required this.fechaIngreso,
    this.oculta = false,
  });

  final String claseId;
  final String usuarioId;
  RolClase rol;
  final DateTime fechaIngreso;

  /// El usuario ocultó la clase de su lista.
  bool oculta;

  Map<String, dynamic> toJson() => {
        'clase_id': claseId,
        'usuario_id': usuarioId,
        'rol': rol.name,
        'fecha_ingreso': isoDb(fechaIngreso),
        'oculta': oculta,
      };

  factory Membresia.fromJson(Map<String, dynamic> j) => Membresia(
        claseId: j['clase_id'] as String,
        usuarioId: j['usuario_id'] as String,
        rol: RolClase.values.byName(j['rol'] as String),
        fechaIngreso: fechaDb(j['fecha_ingreso']),
        oculta: (j['oculta'] ?? false) as bool,
      );
}

/// Clase que el administrador global le asignó a un moderador global.
class Asignacion {
  Asignacion({
    required this.moderadorId,
    required this.claseId,
    required this.asignadoEn,
    this.asignadoPor,
  });

  final String moderadorId;
  final String claseId;
  final String? asignadoPor;
  final DateTime asignadoEn;

  Map<String, dynamic> toJson() => {
        'moderador_id': moderadorId,
        'clase_id': claseId,
        'asignado_por': asignadoPor,
        'asignado_en': isoDb(asignadoEn),
      };

  factory Asignacion.fromJson(Map<String, dynamic> j) => Asignacion(
        moderadorId: j['moderador_id'] as String,
        claseId: j['clase_id'] as String,
        asignadoPor: j['asignado_por'] as String?,
        asignadoEn: fechaDb(j['asignado_en']),
      );
}

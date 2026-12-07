import 'package:flutter/material.dart';

/// Una materia o una unidad dentro de una clase.
class Materia {
  Materia({
    required this.id,
    required this.claseId,
    required this.nombre,
    required this.color,
    this.docente = '',
    this.grupo = '',
    this.esUnidad = false,
    this.archivada = false,
  });

  final String id;
  final String claseId;
  String nombre;
  String docente;
  String grupo;
  Color color;
  bool esUnidad;

  /// Las materias con apuntes no se eliminan: se archivan.
  bool archivada;

  String get tipo => esUnidad ? 'Unidad' : 'Materia';

  Map<String, dynamic> toJson() => {
        'id': id,
        'clase_id': claseId,
        'nombre': nombre,
        'docente': docente,
        'grupo': grupo,
        'color': color.toARGB32(),
        'es_unidad': esUnidad,
        'archivada': archivada,
      };

  factory Materia.fromJson(Map<String, dynamic> j) => Materia(
        id: j['id'] as String,
        claseId: j['clase_id'] as String,
        nombre: j['nombre'] as String,
        docente: (j['docente'] ?? '') as String,
        grupo: (j['grupo'] ?? '') as String,
        color: Color((j['color'] as num).toInt()),
        esUnidad: (j['es_unidad'] ?? false) as bool,
        archivada: (j['archivada'] ?? false) as bool,
      );
}

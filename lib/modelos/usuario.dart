import 'fechas.dart';

/// Rol GLOBAL de la cuenta en toda la plataforma Notly.
/// (Es distinto del rol que la persona tiene dentro de cada clase.)
enum RolGlobal { usuario, moderador, administrador }

extension RolGlobalX on RolGlobal {
  String get etiqueta => switch (this) {
        RolGlobal.usuario => 'Usuario',
        RolGlobal.moderador => 'Moderador',
        RolGlobal.administrador => 'Administrador',
      };

  /// Moderadores y administradores entran a la vista de moderación.
  bool get puedeModerar => this != RolGlobal.usuario;
}

/// Vista con la que se usa la app. Solo moderadores y administradores
/// pueden cambiar a la vista de moderación (menú de la esquina).
enum Vista { usuario, moderacion }

class Usuario {
  Usuario({
    required this.id,
    required this.nombre,
    required this.correo,
    this.rol = RolGlobal.usuario,
    this.suspendido = false,
    this.motivoSuspension = '',
    DateTime? creado,
    this.eliminadoEn,
  }) : creadoEn = creado ?? DateTime.now();

  final String id;
  String nombre;
  String correo;

  // La contraseña la guarda Supabase Auth con hash: la app nunca la ve.

  RolGlobal rol;
  bool suspendido;
  String motivoSuspension;
  final DateTime creadoEn;

  /// Baja lógica de la cuenta.
  DateTime? eliminadoEn;

  bool get eliminado => eliminadoEn != null;

  String get iniciales {
    final partes =
        nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (partes.isEmpty) return '?';
    return partes.take(2).map((p) => p[0].toUpperCase()).join();
  }

  factory Usuario.fromJson(Map<String, dynamic> j) => Usuario(
        id: j['id'] as String,
        nombre: j['nombre'] as String,
        correo: j['correo'] as String,
        rol: RolGlobal.values.byName(j['rol'] as String),
        suspendido: (j['suspendido'] ?? false) as bool,
        motivoSuspension: (j['motivo_suspension'] ?? '') as String,
        creado: fechaDb(j['creado_en']),
        eliminadoEn: fechaDbOpcional(j['eliminado_en']),
      );
}

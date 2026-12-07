import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../modelos/actividad.dart';
import '../modelos/apunte.dart';
import '../modelos/archivo_seleccionado.dart';
import '../modelos/clase.dart';
import '../modelos/materia.dart';
import '../modelos/reporte.dart';
import '../modelos/solicitud.dart';
import '../modelos/usuario.dart';
import 'archivos_service.dart';
import 'push_service.dart';
import 'seguridad.dart';

/// Datos de una clase encontrada con su código (antes de unirse no se puede
/// leer la tabla de clases; la búsqueda la hace la función RPC del servidor).
class ClaseEncontrada {
  const ClaseEncontrada({
    required this.id,
    required this.codigo,
    required this.nombre,
    required this.grupo,
    required this.color,
    required this.privada,
    required this.docente,
    required this.miembros,
    required this.vigente,
  });

  final String id;
  final String codigo;
  final String nombre;
  final String grupo;
  final Color color;
  final bool privada;
  final String docente;
  final int miembros;
  final bool vigente;

  String get iniciales => Clase.inicialesDe(nombre);
}

/// Almacén de datos de Notly conectado a Supabase.
///
/// Las pantallas leen las listas en memoria (rápido y sin esperas). Cada
/// cambio se aplica primero en la app y luego se manda al servidor; si el
/// servidor lo rechaza (por ejemplo por las políticas RLS) se avisa en
/// [errores] y se recargan los datos reales. Con Realtime, los cambios de
/// otras personas llegan solos.
class AppStore extends ChangeNotifier {
  AppStore._();
  static final AppStore instance = AppStore._();

  static const diasVigenciaCodigo = 30;

  SupabaseClient get _db => Supabase.instance.client;

  final List<Usuario> usuarios = [];
  final List<Clase> clases = [];
  final List<Membresia> membresias = [];
  final List<Asignacion> asignaciones = [];
  final List<Materia> materias = [];
  final List<Apunte> apuntes = [];
  final List<Reporte> reportes = [];
  final List<Solicitud> solicitudes = [];
  final List<Descarga> descargas = [];
  final List<Favorito> favoritos = [];
  final List<RegistroModeracion> bitacora = [];
  final List<Notificacion> notificaciones = [];

  Usuario? usuarioActual;
  Vista vista = Vista.usuario;

  /// Mensajes de error del servidor para mostrarlos en pantalla.
  final ValueNotifier<String?> errores = ValueNotifier(null);

  /// true si el último intento de inicio de sesión fue de una cuenta suspendida.
  bool ultimoIntentoSuspendido = false;

  /// Correo que intentó entrar sin haberlo verificado.
  String? correoPorVerificar;

  RealtimeChannel? _canal;
  Timer? _espera;

  // ================================================================ Servidor

  /// Manda un cambio al servidor. Si falla, avisa y recarga lo real.
  Future<bool> _remoto(String que, Future<Object?> Function() accion) async {
    try {
      await accion();
      return true;
    } on PostgrestException catch (e) {
      errores.value = 'No se pudo $que: ${e.message}';
    } catch (_) {
      errores.value = 'No se pudo $que. Revisa tu conexión.';
    }
    _programarRecarga();
    return false;
  }

  Future<List<Map<String, dynamic>>> _tabla(String nombre) async =>
      List<Map<String, dynamic>>.from(await _db.from(nombre).select());

  Future<List<Map<String, dynamic>>> _propias(String nombre) async =>
      List<Map<String, dynamic>>.from(await _db
          .from(nombre)
          .select()
          .eq('usuario_id', usuarioActual!.id));

  /// Trae todo lo que el usuario puede ver (las políticas RLS filtran).
  Future<void> recargar() async {
    final yo = usuarioActual;
    if (yo == null) return;
    try {
      final r = await Future.wait([
        _tabla('perfiles'),
        _tabla('clases'),
        _tabla('membresias'),
        _tabla('moderador_clases'),
        _tabla('materias'),
        _tabla('apuntes'),
        _tabla('reportes'),
        _tabla('solicitudes'),
        _propias('descargas'),
        _propias('favoritos'),
        _tabla('bitacora'),
        _db
            .from('notificaciones')
            .select()
            .eq('usuario_id', yo.id)
            .order('creada_en', ascending: false)
            .limit(100)
            .then((l) => List<Map<String, dynamic>>.from(l)),
      ]);
      if (usuarioActual == null) return;
      _reemplazar(usuarios, r[0].map(Usuario.fromJson));
      _reemplazar(clases, r[1].map(Clase.fromJson));
      _reemplazar(membresias, r[2].map(Membresia.fromJson));
      _reemplazar(asignaciones, r[3].map(Asignacion.fromJson));
      _reemplazar(materias, r[4].map(Materia.fromJson));
      _reemplazar(apuntes, r[5].map(Apunte.fromJson));
      _reemplazar(reportes, r[6].map(Reporte.fromJson));
      _reemplazar(solicitudes, r[7].map(Solicitud.fromJson));
      _reemplazar(descargas, r[8].map(Descarga.fromJson));
      _reemplazar(favoritos, r[9].map(Favorito.fromJson));
      _reemplazar(bitacora, r[10].map(RegistroModeracion.fromJson));
      _reemplazar(notificaciones, r[11].map(Notificacion.fromJson));

      // Si un administrador cambió mi rol o me suspendió, se aplica ya.
      final actualizado = usuarioPorId(yo.id);
      if (actualizado == null ||
          actualizado.suspendido ||
          actualizado.eliminado) {
        errores.value = 'Tu cuenta fue suspendida. Contacta a un administrador.';
        await cerrarSesion();
        return;
      }
      usuarioActual = actualizado;
      if (!puedeModerar) vista = Vista.usuario;
      notifyListeners();
    } catch (e) {
      errores.value = 'No se pudieron cargar los datos. Revisa tu conexión.';
    }
  }

  void _reemplazar<T>(List<T> lista, Iterable<T> nuevos) {
    lista
      ..clear()
      ..addAll(nuevos);
  }

  void _programarRecarga() {
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 700), recargar);
  }

  /// Tiempo real: cualquier cambio en las tablas recarga los datos.
  void _suscribir() {
    _canal?.unsubscribe();
    _canal = _db
        .channel('notly-cambios')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          callback: (_) => _programarRecarga(),
        )
        .subscribe();
  }

  void _limpiar() {
    for (final l in <List<Object>>[
      usuarios, clases, membresias, asignaciones, materias, apuntes,
      reportes, solicitudes, descargas, favoritos, bitacora, notificaciones,
    ]) {
      l.clear();
    }
    usuarioActual = null;
    vista = Vista.usuario;
  }

  // ================================================================ Sesión

  /// Al abrir la app: si ya había sesión, entra directo.
  Future<void> iniciar() async {
    final sesion = _db.auth.currentSession;
    if (sesion == null) return;
    final e = await _entrar(sesion.user);
    if (e != null) errores.value = e;
  }

  Future<String?> _entrar(User user) async {
    final fila =
        await _db.from('perfiles').select().eq('id', user.id).maybeSingle();
    if (fila == null) {
      await _db.auth.signOut();
      return 'No se encontró tu perfil. Revisa que corriste schema.sql en Supabase.';
    }
    final u = Usuario.fromJson(fila);
    if (u.suspendido || u.eliminado) {
      ultimoIntentoSuspendido = u.suspendido;
      await _db.auth.signOut();
      final motivo =
          u.motivoSuspension.isEmpty ? '' : '\nMotivo: ${u.motivoSuspension}';
      return 'Tu cuenta está suspendida. Contacta a un administrador.$motivo';
    }
    usuarioActual = u;
    vista = u.rol.puedeModerar ? Vista.moderacion : Vista.usuario;
    await recargar();
    _suscribir();
    unawaited(PushService.registrar(u.id));
    notifyListeners();
    return null;
  }

  /// Errores de la base de datos con una pista de qué revisar.
  String _errorBaseDeDatos(PostgrestException e) {
    final m = e.message.toLowerCase();
    if (m.contains('does not exist') || e.code == '42P01' || e.code == 'PGRST205') {
      return 'Falta crear las tablas: corre supabase/schema.sql en el SQL Editor de Supabase. (${e.message})';
    }
    if (m.contains('row-level security') || e.code == '42501') {
      return 'Sin permiso en la base de datos: vuelve a correr supabase/schema.sql. (${e.message})';
    }
    return 'Error de la base de datos: ${e.message}';
  }

  String _traducir(AuthException e) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login') || m.contains('invalid credentials')) {
      return 'Correo o contraseña incorrectos';
    }
    if (m.contains('not confirmed')) return 'Tu correo no está verificado';
    if (m.contains('already registered') || m.contains('already been')) {
      return 'Ya existe una cuenta con ese correo';
    }
    if (m.contains('token') && (m.contains('expired') || m.contains('invalid'))) {
      return 'El código no es válido o ya venció';
    }
    if (m.contains('rate limit') || m.contains('security purposes')) {
      return 'Demasiados intentos. Espera un minuto e inténtalo de nuevo';
    }
    if (m.contains('weak') || m.contains('password should')) {
      return 'La contraseña es muy débil';
    }
    return e.message;
  }

  Future<String?> iniciarSesion(String correo, String contrasena) async {
    ultimoIntentoSuspendido = false;
    correoPorVerificar = null;
    if (correo.trim().isEmpty || contrasena.isEmpty) {
      return 'Escribe tu correo y tu contraseña';
    }
    try {
      final r = await _db.auth
          .signInWithPassword(email: correo.trim(), password: contrasena);
      return await _entrar(r.user!);
    } on AuthException catch (e) {
      final texto = _traducir(e);
      if (texto == 'Tu correo no está verificado') {
        correoPorVerificar = correo.trim();
        return 'Tu correo no está verificado. Escribe el código que te enviamos.';
      }
      return texto;
    } on PostgrestException catch (e) {
      return _errorBaseDeDatos(e);
    } catch (e) {
      return 'No hay conexión con el servidor ($e)';
    }
  }

  /// Crea la cuenta. Supabase manda un correo con el código de verificación.
  Future<String?> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
    required String confirmacion,
    required bool aceptaPoliticas,
  }) async {
    if (nombre.trim().isEmpty || correo.trim().isEmpty || contrasena.isEmpty) {
      return 'Completa todos los campos';
    }
    if (nombre.trim().length < 3) return 'Escribe tu nombre completo';
    if (!Seguridad.correoValido(correo)) return 'Escribe un correo válido';
    final errorPass = Seguridad.validarContrasena(contrasena);
    if (errorPass != null) return errorPass;
    if (contrasena != confirmacion) return 'Las contraseñas no coinciden';
    if (!aceptaPoliticas) {
      return 'Debes aceptar las políticas de uso para crear tu cuenta';
    }
    try {
      final r = await _db.auth.signUp(
        email: correo.trim(),
        password: contrasena,
        data: {'nombre': nombre.trim()},
      );
      // Supabase no revela si el correo ya existía: regresa un usuario sin
      // identidades.
      if (r.user != null && (r.user!.identities?.isEmpty ?? false)) {
        return 'Ya existe una cuenta con ese correo';
      }
      // Si en Supabase está desactivada la confirmación, entra directo.
      if (r.session != null && r.user != null) return await _entrar(r.user!);
      return null;
    } on AuthException catch (e) {
      return _traducir(e);
    } on PostgrestException catch (e) {
      return _errorBaseDeDatos(e);
    } catch (e) {
      return 'No hay conexión con el servidor ($e)';
    }
  }

  /// Verifica el correo con el código de 6 dígitos que llegó por correo.
  Future<String?> verificarCorreo(String correo, String codigo) async {
    if (codigo.trim().length < 6) return 'Escribe el código completo';
    try {
      final r = await _db.auth.verifyOTP(
          email: correo.trim(), token: codigo.trim(), type: OtpType.signup);
      if (r.user == null) return 'El código no es válido o ya venció';
      correoPorVerificar = null;
      return await _entrar(r.user!);
    } on AuthException catch (e) {
      return _traducir(e);
    } on PostgrestException catch (e) {
      return _errorBaseDeDatos(e);
    } catch (e) {
      return 'No hay conexión con el servidor ($e)';
    }
  }

  Future<String?> reenviarVerificacion(String correo) async {
    try {
      await _db.auth.resend(type: OtpType.signup, email: correo.trim());
      return null;
    } on AuthException catch (e) {
      return _traducir(e);
    } on PostgrestException catch (e) {
      return _errorBaseDeDatos(e);
    } catch (e) {
      return 'No hay conexión con el servidor ($e)';
    }
  }

  /// Manda por correo el código para recuperar el acceso. No revela si la
  /// cuenta existe: la respuesta es la misma.
  Future<String?> solicitarRecuperacion(String correo) async {
    if (!Seguridad.correoValido(correo)) return 'Escribe un correo válido';
    try {
      await _db.auth.resetPasswordForEmail(correo.trim());
      return null;
    } on AuthException catch (e) {
      final t = _traducir(e);
      // Cualquier otro error se calla para no revelar nada.
      return t.startsWith('Demasiados') ? t : null;
    } on PostgrestException catch (e) {
      return _errorBaseDeDatos(e);
    } catch (e) {
      return 'No hay conexión con el servidor ($e)';
    }
  }

  Future<String?> restablecerContrasena({
    required String correo,
    required String codigo,
    required String nueva,
    required String confirmacion,
  }) async {
    final errorPass = Seguridad.validarContrasena(nueva);
    if (errorPass != null) return errorPass;
    if (nueva != confirmacion) return 'Las contraseñas no coinciden';
    try {
      await _db.auth.verifyOTP(
          email: correo.trim(), token: codigo.trim(), type: OtpType.recovery);
      await _db.auth.updateUser(UserAttributes(password: nueva));
      await _db.auth.signOut();
      return null;
    } on AuthException catch (e) {
      return _traducir(e);
    } on PostgrestException catch (e) {
      return _errorBaseDeDatos(e);
    } catch (e) {
      return 'No hay conexión con el servidor ($e)';
    }
  }

  Future<void> cerrarSesion() async {
    await PushService.quitar();
    await _canal?.unsubscribe();
    _canal = null;
    try {
      await _db.auth.signOut();
    } catch (_) {}
    _limpiar();
    notifyListeners();
  }

  // ---------------------------------------------------------------- Perfil

  /// Cambiar el correo manda un enlace de confirmación al correo nuevo.
  Future<String?> actualizarPerfil(String nombre, String correo) async {
    final u = usuarioActual!;
    if (nombre.trim().length < 3) return 'Escribe tu nombre completo';
    if (!Seguridad.correoValido(correo)) return 'Escribe un correo válido';
    try {
      await _db
          .from('perfiles')
          .update({'nombre': nombre.trim()}).eq('id', u.id);
      u.nombre = nombre.trim();
      if (correo.trim().toLowerCase() != u.correo.toLowerCase()) {
        await _db.auth.updateUser(UserAttributes(email: correo.trim()));
      }
      notifyListeners();
      return null;
    } on AuthException catch (e) {
      return _traducir(e);
    } on PostgrestException catch (e) {
      return e.message;
    } catch (e) {
      return 'No hay conexión con el servidor ($e)';
    }
  }

  Future<String?> cambiarContrasena(
      String actual, String nueva, String confirmacion) async {
    final u = usuarioActual!;
    final errorPass = Seguridad.validarContrasena(nueva);
    if (errorPass != null) return errorPass;
    if (nueva != confirmacion) return 'Las contraseñas no coinciden';
    if (nueva == actual) return 'La nueva contraseña debe ser diferente';
    try {
      // Se confirma la contraseña actual volviendo a iniciar sesión.
      await _db.auth.signInWithPassword(email: u.correo, password: actual);
    } on AuthException {
      return 'La contraseña actual no es correcta';
    } on PostgrestException catch (e) {
      return _errorBaseDeDatos(e);
    } catch (e) {
      return 'No hay conexión con el servidor ($e)';
    }
    try {
      await _db.auth.updateUser(UserAttributes(password: nueva));
      return null;
    } on AuthException catch (e) {
      return _traducir(e);
    }
  }

  /// El administrador global NO puede eliminar su cuenta.
  bool get puedeEliminarCuenta => !esAdministrador;

  /// Regla al eliminar la cuenta (la aplica el servidor):
  /// - Los apuntes publicados se conservan como "Cuenta eliminada", salvo
  ///   que la persona elija retirarlos.
  /// - Se borran favoritos, descargas, membresías y dispositivos.
  Future<String?> eliminarCuenta(String contrasena,
      {required bool retirarApuntes}) async {
    final u = usuarioActual!;
    if (!puedeEliminarCuenta) {
      return 'El administrador no puede eliminar su cuenta';
    }
    try {
      await _db.auth.signInWithPassword(email: u.correo, password: contrasena);
    } on AuthException {
      return 'La contraseña no es correcta';
    } on PostgrestException catch (e) {
      return _errorBaseDeDatos(e);
    } catch (e) {
      return 'No hay conexión con el servidor ($e)';
    }
    try {
      await PushService.quitar();
      await _db.rpc('eliminar_mi_cuenta',
          params: {'p_retirar_apuntes': retirarApuntes});
    } on PostgrestException catch (e) {
      return e.message;
    } catch (e) {
      return 'No hay conexión con el servidor ($e)';
    }
    await cerrarSesion();
    return null;
  }

  // ================================================================ Roles y vistas

  bool get puedeModerar => usuarioActual?.rol.puedeModerar ?? false;
  bool get esAdministrador => usuarioActual?.rol == RolGlobal.administrador;
  bool get enModeracion => vista == Vista.moderacion && puedeModerar;

  void cambiarVista(Vista nueva) {
    if (nueva == Vista.moderacion && !puedeModerar) return;
    vista = nueva;
    notifyListeners();
  }

  // ================================================================ Consultas

  Usuario? usuarioPorId(String id) =>
      usuarios.where((u) => u.id == id).firstOrNull;
  Clase? clasePorId(String id) => clases.where((c) => c.id == id).firstOrNull;
  Materia? materiaPorId(String id) =>
      materias.where((m) => m.id == id).firstOrNull;
  Apunte? apuntePorId(String id) =>
      apuntes.where((a) => a.id == id).firstOrNull;
  Reporte? reportePorId(String id) =>
      reportes.where((r) => r.id == id).firstOrNull;

  String nombreUsuario(String? id) =>
      id == null ? '—' : (usuarioPorId(id)?.nombre ?? 'Cuenta eliminada');

  String primerNombre(String id) => nombreUsuario(id).split(' ').first;

  // ================================================================ Membresías

  Membresia? membresia(String claseId, [String? usuarioId]) {
    final uid = usuarioId ?? usuarioActual?.id;
    return membresias
        .where((m) => m.claseId == claseId && m.usuarioId == uid)
        .firstOrNull;
  }

  RolClase? rolDe(Clase c, String usuarioId) =>
      membresia(c.id, usuarioId)?.rol;

  RolClase? rolEn(Clase c) => membresia(c.id)?.rol;

  bool esMiembro(Clase c) => membresia(c.id) != null;

  /// Editar datos de la clase, cambiar roles y retirar miembros.
  bool puedeEditarClase(Clase c) =>
      !c.eliminada && rolEn(c) == RolClase.administrador;

  /// Materias, revisión de apuntes, solicitudes y código de invitación.
  bool puedeGestionarClase(Clase c) {
    final r = rolEn(c);
    return !c.eliminada &&
        (r == RolClase.administrador || r == RolClase.moderador);
  }

  bool puedeVerCodigo(Clase c) => puedeGestionarClase(c);

  List<Membresia> miembrosDe(Clase c) {
    final l = membresias.where((m) => m.claseId == c.id).toList()
      ..sort((a, b) {
        final r = a.rol.orden.compareTo(b.rol.orden);
        return r != 0 ? r : a.fechaIngreso.compareTo(b.fechaIngreso);
      });
    return l;
  }

  List<Membresia> _administradoresDe(Clase c) => membresias
      .where((m) => m.claseId == c.id && m.rol == RolClase.administrador)
      .toList();

  /// Clases del usuario (sin las eliminadas).
  List<Clase> get misClases =>
      clases.where((c) => !c.eliminada && esMiembro(c)).toList()
        ..sort((a, b) => a.nombre.compareTo(b.nombre));

  List<Clase> get clasesVisibles =>
      misClases.where((c) => !(membresia(c.id)?.oculta ?? false)).toList();

  List<Clase> get clasesOcultas =>
      misClases.where((c) => membresia(c.id)?.oculta ?? false).toList();

  bool estaOculta(Clase c) => membresia(c.id)?.oculta ?? false;

  void alternarOculta(Clase c) {
    final m = membresia(c.id);
    if (m == null) return;
    m.oculta = !m.oculta;
    notifyListeners();
    _remoto(
        'actualizar la clase',
        () => _db
            .from('membresias')
            .update({'oculta': m.oculta})
            .eq('clase_id', c.id)
            .eq('usuario_id', m.usuarioId));
  }

  String? cambiarRol(Clase c, String usuarioId, RolClase nuevo) {
    if (!puedeEditarClase(c)) {
      return 'Solo un administrador de la clase puede cambiar roles';
    }
    final m = membresia(c.id, usuarioId);
    if (m == null) return 'Esa persona ya no pertenece a la clase';
    if (m.rol == RolClase.administrador &&
        nuevo != RolClase.administrador &&
        _administradoresDe(c).length == 1) {
      return 'La clase debe tener al menos un administrador';
    }
    m.rol = nuevo;
    notifyListeners();
    _remoto(
        'cambiar el rol',
        () => _db
            .from('membresias')
            .update({'rol': nuevo.name})
            .eq('clase_id', c.id)
            .eq('usuario_id', usuarioId));
    return null;
  }

  String? retirarMiembro(Clase c, String usuarioId) {
    if (!puedeEditarClase(c)) {
      return 'Solo un administrador de la clase puede retirar miembros';
    }
    if (usuarioId == usuarioActual?.id) {
      return 'Para salir tú, usa "Salir de la clase"';
    }
    membresias
        .removeWhere((m) => m.claseId == c.id && m.usuarioId == usuarioId);
    notifyListeners();
    _remoto(
        'retirar al miembro',
        () => _db
            .from('membresias')
            .delete()
            .eq('clase_id', c.id)
            .eq('usuario_id', usuarioId));
    return null;
  }

  String? salirDeClase(Clase c) {
    final m = membresia(c.id);
    if (m == null) return 'No perteneces a esta clase';
    if (m.rol == RolClase.administrador &&
        _administradoresDe(c).length == 1 &&
        miembrosDe(c).length > 1) {
      return 'Eres el único administrador. Asigna otro administrador antes de salir';
    }
    membresias.remove(m);
    notifyListeners();
    _remoto(
        'salir de la clase',
        () => _db
            .from('membresias')
            .delete()
            .eq('clase_id', c.id)
            .eq('usuario_id', m.usuarioId));
    return null;
  }

  // ================================================================ Clases

  DateTime get _nuevaVigencia =>
      DateTime.now().add(const Duration(days: diasVigenciaCodigo));

  String? validarClase(String nombre, String grupo) {
    if (nombre.trim().length < 3) return 'Escribe el nombre de la clase';
    if (grupo.trim().isEmpty) return 'Escribe el grupo';
    return null;
  }

  /// Crea la clase; el servidor agrega al creador como administrador.
  Future<({Clase? clase, String? error})> crearClase({
    required String nombre,
    required String grupo,
    required Color color,
    String? docenteId,
    bool privada = false,
    bool revisarApuntes = false,
  }) async {
    final u = usuarioActual!;
    final c = Clase(
      id: Seguridad.uuid(),
      nombre: nombre.trim(),
      grupo: grupo.trim().toUpperCase(),
      color: color,
      docenteId: docenteId,
      codigo: Seguridad.codigoClase(),
      codigoVenceEn: _nuevaVigencia,
      creadorId: u.id,
      privada: privada,
      revisarApuntes: revisarApuntes,
    );
    try {
      await _db.from('clases').insert(c.toJson());
    } on PostgrestException catch (e) {
      return (clase: null, error: 'No se pudo crear la clase: ${e.message}');
    } catch (_) {
      return (clase: null, error: 'No hay conexión con el servidor');
    }
    clases.add(c);
    membresias.add(Membresia(
      claseId: c.id,
      usuarioId: u.id,
      rol: RolClase.administrador,
      fechaIngreso: DateTime.now(),
    ));
    notifyListeners();
    return (clase: c, error: null);
  }

  String? editarClase(
    Clase c, {
    required String nombre,
    required String grupo,
    required Color color,
    String? docenteId,
    required bool privada,
    required bool revisarApuntes,
  }) {
    if (!puedeEditarClase(c)) {
      return 'Solo el administrador de la clase puede editar sus datos';
    }
    final e = validarClase(nombre, grupo);
    if (e != null) return e;
    c
      ..nombre = nombre.trim()
      ..grupo = grupo.trim().toUpperCase()
      ..color = color
      ..docenteId = docenteId
      ..privada = privada
      ..revisarApuntes = revisarApuntes;
    notifyListeners();
    _remoto(
        'guardar la clase',
        () => _db.from('clases').update({
              'nombre': c.nombre,
              'grupo': c.grupo,
              'color': c.color.toARGB32(),
              'docente_id': c.docenteId,
              'privada': c.privada,
              'revisar_apuntes': c.revisarApuntes,
            }).eq('id', c.id));
    return null;
  }

  /// Crea un código nuevo: el anterior deja de funcionar.
  void renovarCodigo(Clase c) {
    if (!puedeVerCodigo(c) && !puedeAdministrarEnModeracion(c)) return;
    c
      ..codigo = Seguridad.codigoClase()
      ..codigoVenceEn = _nuevaVigencia
      ..codigoActivo = true;
    if (puedeAdministrarEnModeracion(c)) {
      _registrar('Renovó el código de la clase',
          claseId: c.id, detalle: c.nombre);
    }
    notifyListeners();
    _remoto(
        'renovar el código',
        () => _db.from('clases').update({
              'codigo': c.codigo,
              'codigo_vence_en': c.codigoVenceEn.toUtc().toIso8601String(),
              'codigo_activo': true,
            }).eq('id', c.id));
  }

  /// Desactiva el código: nadie más puede unirse hasta renovarlo.
  void revocarCodigo(Clase c) {
    if (!puedeVerCodigo(c) && !puedeAdministrarEnModeracion(c)) return;
    c.codigoActivo = false;
    if (puedeAdministrarEnModeracion(c)) {
      _registrar('Revocó el código de la clase',
          claseId: c.id, detalle: c.nombre);
    }
    notifyListeners();
    _remoto('revocar el código',
        () => _db.from('clases').update({'codigo_activo': false}).eq('id', c.id));
  }

  Future<({ClaseEncontrada? clase, String? error})> buscarPorCodigo(
      String codigo) async {
    final buscado = codigo.trim().toUpperCase().replaceAll(' ', '');
    if (buscado.isEmpty) return (clase: null, error: 'Escribe el código');
    try {
      final r = await _db
          .rpc('buscar_clase_por_codigo', params: {'p_codigo': buscado});
      final filas = List<Map<String, dynamic>>.from(r as List);
      if (filas.isEmpty || filas.first['vigente'] != true) {
        return (
          clase: null,
          error: 'El código no es válido, venció o fue revocado. '
              'Pide uno nuevo a la administración de la clase'
        );
      }
      final f = filas.first;
      return (
        clase: ClaseEncontrada(
          id: f['id'] as String,
          codigo: buscado,
          nombre: f['nombre'] as String,
          grupo: f['grupo'] as String,
          color: Color((f['color'] as num).toInt()),
          privada: f['privada'] as bool,
          docente: (f['docente'] ?? '') as String,
          miembros: (f['miembros'] as num).toInt(),
          vigente: true,
        ),
        error: null
      );
    } catch (_) {
      return (clase: null, error: 'No hay conexión con el servidor');
    }
  }

  /// Pública: entra al instante. Privada: envía una solicitud.
  /// Devuelve 'miembro' o 'solicitud', o el error.
  Future<({String? resultado, String? error})> unirse(
      ClaseEncontrada c) async {
    try {
      final r = await _db.rpc('unirse_clase', params: {'p_codigo': c.codigo});
      await recargar();
      return (resultado: r as String, error: null);
    } on PostgrestException catch (e) {
      return (resultado: null, error: e.message);
    } catch (_) {
      return (resultado: null, error: 'No hay conexión con el servidor');
    }
  }

  /// El administrador de la clase o, desde moderación, quien la administra.
  bool puedeAdministrarClaseGlobal(Clase c) =>
      puedeEditarClase(c) || puedeAdministrarEnModeracion(c);

  /// Desde la vista de moderación:
  /// - el ADMINISTRADOR global administra todas las clases de todos;
  /// - el MODERADOR global solo las clases que el administrador le asignó.
  bool puedeAdministrarEnModeracion(Clase c) {
    final u = usuarioActual;
    if (!enModeracion || u == null) return false;
    if (esAdministrador) return true;
    return !c.eliminada &&
        asignaciones.any((a) => a.moderadorId == u.id && a.claseId == c.id);
  }

  /// Clases de la vista de moderación (administrador: todas; moderador:
  /// solo las visibles que le asignaron).
  List<Clase> get clasesAdministrables =>
      todasLasClases.where(puedeAdministrarEnModeracion).toList();

  /// Baja lógica: la clase deja de verse pero se conserva su historial.
  String? eliminarClase(Clase c) {
    if (!puedeAdministrarClaseGlobal(c)) {
      return 'No tienes permiso para eliminar esta clase';
    }
    c.eliminadaEn = DateTime.now();
    _registrar('Eliminó la clase', claseId: c.id, detalle: c.nombre);
    notifyListeners();
    _remoto(
        'eliminar la clase',
        () => _db.from('clases').update({
              'eliminada_en': c.eliminadaEn!.toUtc().toIso8601String(),
            }).eq('id', c.id));
    return null;
  }

  /// Deshace la baja lógica de una clase.
  String? restaurarClaseEliminada(Clase c) {
    if (!(enModeracion && esAdministrador)) {
      return 'Solo el administrador puede restaurar clases eliminadas';
    }
    c.eliminadaEn = null;
    _registrar('Restauró la clase eliminada', claseId: c.id, detalle: c.nombre);
    notifyListeners();
    _remoto('restaurar la clase',
        () => _db.from('clases').update({'eliminada_en': null}).eq('id', c.id));
    return null;
  }

  /// Todas las clases que llegan del servidor, más nuevas primero.
  List<Clase> get todasLasClases =>
      List.of(clases)..sort((a, b) => b.creadaEn.compareTo(a.creadaEn));

  /// Apuntes de una clase sin filtrar por permisos (monitoreo).
  List<Apunte> apuntesTotalesDe(String claseId) =>
      apuntes.where((a) => a.claseId == claseId).toList()
        ..sort((a, b) => b.fecha.compareTo(a.fecha));

  List<Reporte> reportesDeClase(String claseId) => reportes
      .where((r) => apuntePorId(r.apunteId)?.claseId == claseId)
      .toList()
    ..sort((a, b) => b.fecha.compareTo(a.fecha));

  int descargasDeClase(String claseId) => descargas
      .where((d) => apuntePorId(d.apunteId)?.claseId == claseId)
      .length;

  // ---------------------------------------------------------------- Asignaciones

  List<Usuario> get moderadoresGlobales => usuarios
      .where((u) => !u.eliminado && u.rol == RolGlobal.moderador)
      .toList()
    ..sort((a, b) => a.nombre.compareTo(b.nombre));

  Set<String> clasesAsignadasA(String moderadorId) => {
        for (final a in asignaciones)
          if (a.moderadorId == moderadorId) a.claseId,
      };

  List<Usuario> moderadoresDeClase(String claseId) => [
        for (final a in asignaciones)
          if (a.claseId == claseId)
            if (usuarioPorId(a.moderadorId) case final u?) u,
      ];

  /// El administrador decide qué clases modera cada moderador.
  Future<String?> asignarClases(Usuario moderador, Set<String> claseIds) async {
    if (!esAdministrador) return 'Solo el administrador asigna clases';
    if (moderador.rol != RolGlobal.moderador) {
      return 'Primero cambia su rol global a Moderador';
    }
    final antes = clasesAsignadasA(moderador.id);
    final nuevas = claseIds.difference(antes);
    final quitadas = antes.difference(claseIds);
    try {
      if (nuevas.isNotEmpty) {
        await _db.from('moderador_clases').insert([
          for (final id in nuevas)
            Asignacion(
              moderadorId: moderador.id,
              claseId: id,
              asignadoPor: usuarioActual!.id,
              asignadoEn: DateTime.now(),
            ).toJson(),
        ]);
      }
      if (quitadas.isNotEmpty) {
        await _db
            .from('moderador_clases')
            .delete()
            .eq('moderador_id', moderador.id)
            .inFilter('clase_id', quitadas.toList());
      }
    } on PostgrestException catch (e) {
      return e.message;
    } catch (e) {
      return 'No hay conexión con el servidor ($e)';
    }
    _registrar('Asignó clases para moderar',
        usuarioId: moderador.id,
        detalle: '${claseIds.length} clases asignadas');
    await recargar();
    return null;
  }

  // ---------------------------------------------------------------- Solicitudes

  Solicitud? solicitudDe(String claseId) {
    final uid = usuarioActual?.id;
    final mias = solicitudes
        .where((s) => s.claseId == claseId && s.usuarioId == uid)
        .toList()
      ..sort((a, b) => a.fecha.compareTo(b.fecha));
    return mias.isEmpty ? null : mias.last;
  }

  List<Solicitud> solicitudesPendientesDe(Clase c) => solicitudes
      .where((s) => s.claseId == c.id && s.estado == EstadoSolicitud.pendiente)
      .toList();

  /// Pendientes de las clases que el usuario gestiona.
  List<Solicitud> get solicitudesPorResponder => solicitudes.where((s) {
        final c = clasePorId(s.claseId);
        return s.estado == EstadoSolicitud.pendiente &&
            c != null &&
            puedeGestionarClase(c);
      }).toList();

  List<Solicitud> get misSolicitudesAbiertas {
    final uid = usuarioActual?.id;
    return solicitudes
        .where((s) => s.usuarioId == uid && s.estado != EstadoSolicitud.aprobada)
        .toList();
  }

  void responderSolicitud(Solicitud s, {required bool aprobar}) {
    final c = clasePorId(s.claseId);
    if (c == null || !puedeGestionarClase(c)) return;
    s.estado = aprobar ? EstadoSolicitud.aprobada : EstadoSolicitud.rechazada;
    if (aprobar && membresia(c.id, s.usuarioId) == null) {
      membresias.add(Membresia(
        claseId: c.id,
        usuarioId: s.usuarioId,
        rol: RolClase.miembro,
        fechaIngreso: DateTime.now(),
      ));
    }
    notifyListeners();
    _remoto(
        'responder la solicitud',
        () => _db.rpc('responder_solicitud',
            params: {'p_id': s.id, 'p_aprobar': aprobar}));
  }

  void descartarSolicitud(Solicitud s) {
    solicitudes.remove(s);
    notifyListeners();
    _remoto('quitar el aviso',
        () => _db.from('solicitudes').delete().eq('id', s.id));
  }

  // ================================================================ Materias

  List<Materia> materiasDe(String claseId, {bool incluirArchivadas = false}) =>
      materias
          .where((m) =>
              m.claseId == claseId && (incluirArchivadas || !m.archivada))
          .toList()
        ..sort((a, b) => a.nombre.compareTo(b.nombre));

  int apuntesEnMateria(String materiaId) => apuntes
      .where((a) =>
          a.materiaId == materiaId && a.estado != EstadoApunte.retirado)
      .length;

  bool _gestionaOModera(Clase c) =>
      puedeGestionarClase(c) || puedeAdministrarEnModeracion(c);

  String? guardarMateria({
    Materia? existente,
    required String claseId,
    required String nombre,
    required String docente,
    required String grupo,
    required Color color,
    required bool esUnidad,
  }) {
    final clase = clasePorId(claseId);
    if (clase == null || !_gestionaOModera(clase)) {
      return 'Solo la administración de la clase puede gestionar materias';
    }
    final n = nombre.trim();
    if (n.isEmpty) {
      return esUnidad
          ? 'Escribe el nombre de la unidad'
          : 'Escribe el nombre de la materia';
    }
    final repetida = materiasDe(claseId, incluirArchivadas: true).any((m) =>
        m.id != existente?.id && m.nombre.toLowerCase() == n.toLowerCase());
    if (repetida) {
      return 'Ya existe una materia o unidad con ese nombre en la clase';
    }
    if (existente != null) {
      existente
        ..nombre = n
        ..docente = docente.trim()
        ..grupo = grupo.trim().toUpperCase()
        ..color = color
        ..esUnidad = esUnidad;
      _remoto('guardar la materia',
          () => _db.from('materias').update(existente.toJson()).eq('id', existente.id));
    } else {
      final m = Materia(
        id: Seguridad.uuid(),
        claseId: claseId,
        nombre: n,
        docente: docente.trim(),
        grupo: grupo.trim().toUpperCase(),
        color: color,
        esUnidad: esUnidad,
      );
      materias.add(m);
      _remoto('agregar la materia', () => _db.from('materias').insert(m.toJson()));
    }
    notifyListeners();
    return null;
  }

  /// Solo se puede eliminar si no tiene apuntes; si los tiene, se archiva
  /// o se reasignan sus apuntes a otra materia.
  String? eliminarMateria(Materia m) {
    final c = clasePorId(m.claseId);
    if (c == null || !_gestionaOModera(c)) return 'Sin permiso';
    final tiene = apuntes.any((a) => a.materiaId == m.id);
    if (tiene) {
      return 'Tiene apuntes asociados: archívala o reasigna sus apuntes primero';
    }
    materias.remove(m);
    notifyListeners();
    _remoto('eliminar la materia',
        () => _db.from('materias').delete().eq('id', m.id));
    return null;
  }

  void archivarMateria(Materia m, {required bool archivar}) {
    final c = clasePorId(m.claseId);
    if (c == null || !_gestionaOModera(c)) return;
    m.archivada = archivar;
    notifyListeners();
    _remoto('archivar la materia',
        () => _db.from('materias').update({'archivada': archivar}).eq('id', m.id));
  }

  String? reasignarApuntes(Materia de, String aMateriaId) {
    final c = clasePorId(de.claseId);
    if (c == null || !_gestionaOModera(c)) return 'Sin permiso';
    if (de.id == aMateriaId) return 'Elige una materia diferente';
    for (final a in apuntes.where((a) => a.materiaId == de.id)) {
      a.materiaId = aMateriaId;
    }
    notifyListeners();
    _remoto(
        'mover los apuntes',
        () => _db
            .from('apuntes')
            .update({'materia_id': aMateriaId}).eq('materia_id', de.id));
    return null;
  }

  // ================================================================ Apuntes

  /// Acceso a un apunte según la pertenencia a la clase y su estado.
  bool puedeVerApunte(Apunte a) {
    final u = usuarioActual;
    if (u == null) return false;
    final c = clasePorId(a.claseId);
    if (c == null) return false;
    if (enModeracion) return puedeAdministrarEnModeracion(c);
    if (c.eliminada || !esMiembro(c)) return false;
    // En revisión (reportado), oculto o rechazado: solo lo ve su autor.
    if (a.estado == EstadoApunte.publicado) return true;
    return a.autorId == u.id;
  }

  bool esAutor(Apunte a) => a.autorId == usuarioActual?.id;

  /// Lista base de apuntes que el usuario puede consultar
  /// (sin los retirados, que solo ve su autor en "Mis apuntes").
  List<Apunte> get apuntesAccesibles => apuntes
      .where((a) => a.estado != EstadoApunte.retirado && puedeVerApunte(a))
      .toList()
    ..sort((a, b) => b.fecha.compareTo(a.fecha));

  List<Apunte> apuntesDeClase(String claseId) =>
      apuntesAccesibles.where((a) => a.claseId == claseId).toList();

  List<Apunte> apuntesDeMateria(String materiaId) =>
      apuntesAccesibles.where((a) => a.materiaId == materiaId).toList();

  /// Apuntes publicados recientes de las clases visibles del usuario.
  List<Apunte> get apuntesRecientes {
    final ids = clasesVisibles.map((c) => c.id).toSet();
    return apuntesAccesibles
        .where((a) =>
            ids.contains(a.claseId) && a.estado == EstadoApunte.publicado)
        .take(6)
        .toList();
  }

  List<Apunte> get misApuntes => apuntes
      .where((a) => a.autorId == usuarioActual?.id)
      .toList()
    ..sort((a, b) => b.fecha.compareTo(a.fecha));

  /// Todos los apuntes de las clases que se moderan (incluye retirados).
  List<Apunte> get apuntesModerados => apuntes.where((a) {
        final c = clasePorId(a.claseId);
        return c != null && puedeAdministrarEnModeracion(c);
      }).toList()
        ..sort((a, b) => b.fecha.compareTo(a.fecha));

  /// Apuntes con al menos un reporte pendiente (moderación).
  List<Apunte> get apuntesReportados {
    final ids = reportesPendientes.map((r) => r.apunteId).toSet();
    return apuntesModerados.where((a) => ids.contains(a.id)).toList();
  }

  bool puedeEditarApunte(Apunte a) =>
      esAutor(a) && a.estado != EstadoApunte.retirado;

  bool puedeRetirarApunte(Apunte a) {
    if (a.estado == EstadoApunte.retirado) return false;
    if (esAutor(a)) return true;
    final c = clasePorId(a.claseId);
    return c != null && _gestionaOModera(c);
  }

  /// Revisar apuntes reportados es tarea de moderación (administrador o
  /// moderador asignado a la clase).
  bool puedeRevisarApunte(Apunte a) {
    final c = clasePorId(a.claseId);
    return c != null && enModeracion && puedeAdministrarEnModeracion(c);
  }

  /// Los apuntes se publican directo; solo un reporte los manda a revisión.
  EstadoApunte _estadoInicial(Clase c) => EstadoApunte.publicado;

  void _actualizarApunte(Apunte a, String que, Map<String, dynamic> datos) {
    _remoto(que, () => _db.from('apuntes').update(datos).eq('id', a.id));
  }

  Map<String, dynamic> _moderacion(Apunte a) => {
        'estado': a.estado.name,
        'nota_moderacion': a.notaModeracion,
        'moderado_por': a.moderadoPor,
        'moderado_en': a.moderadoEn?.toUtc().toIso8601String(),
      };

  /// Valida y analiza el archivo, lo sube a Storage y guarda el apunte.
  Future<({Apunte? apunte, String? error})> subirApunte({
    required String claseId,
    required String materiaId,
    required String tema,
    required String descripcion,
    required TipoApunte tipo,
    required ArchivoSeleccionado archivo,
  }) async {
    final c = clasePorId(claseId);
    if (c == null || !esMiembro(c) || c.eliminada) {
      return (apunte: null, error: 'No puedes subir apuntes a esta clase');
    }
    if (tema.trim().length < 3) {
      return (apunte: null, error: 'Escribe el tema del apunte');
    }
    final analisis = await ArchivosService.analizar(
        archivo.nombre, archivo.rutas, archivo.tamanoBytes);
    if (analisis != null) return (apunte: null, error: analisis);

    final id = Seguridad.uuid();
    try {
      final rutas = await ArchivosService.subir(
          archivo.rutas, '$claseId/$id/v1', archivo.nombre);
      final a = Apunte(
        id: id,
        claseId: claseId,
        materiaId: materiaId,
        tema: tema.trim(),
        descripcion: descripcion.trim(),
        tipo: tipo,
        origen: archivo.origen,
        autorId: usuarioActual!.id,
        nombreArchivo: archivo.nombre,
        tamanoBytes: archivo.tamanoBytes,
        paginas: archivo.paginas,
        fecha: DateTime.now(),
        estado: _estadoInicial(c),
        rutas: rutas,
      );
      await _db.from('apuntes').insert(a.toJson());
      apuntes.insert(0, a);
      notifyListeners();
      return (apunte: a, error: null);
    } on StorageException catch (e) {
      return (apunte: null, error: 'No se pudo subir el archivo: ${e.message}');
    } on PostgrestException catch (e) {
      return (apunte: null, error: 'No se pudo guardar el apunte: ${e.message}');
    } catch (_) {
      return (apunte: null, error: 'No hay conexión con el servidor');
    }
  }

  /// Edita el propio apunte. Si cambia el archivo se crea una nueva versión.
  Future<String?> editarApunte(
    Apunte a, {
    required String materiaId,
    required String tema,
    required String descripcion,
    required TipoApunte tipo,
    ArchivoSeleccionado? nuevoArchivo,
  }) async {
    if (!puedeEditarApunte(a)) return 'Solo el autor puede editar su apunte';
    if (tema.trim().length < 3) return 'Escribe el tema del apunte';
    final c = clasePorId(a.claseId);
    try {
      if (nuevoArchivo != null) {
        final analisis = await ArchivosService.analizar(
            nuevoArchivo.nombre, nuevoArchivo.rutas, nuevoArchivo.tamanoBytes);
        if (analisis != null) return analisis;
        final version = a.version + 1;
        a.rutas = await ArchivosService.subir(nuevoArchivo.rutas,
            '${a.claseId}/${a.id}/v$version', nuevoArchivo.nombre);
        a
          ..version = version
          ..nombreArchivo = nuevoArchivo.nombre
          ..tamanoBytes = nuevoArchivo.tamanoBytes
          ..paginas = nuevoArchivo.paginas
          ..origen = nuevoArchivo.origen;
      }
      a
        ..materiaId = materiaId
        ..tema = tema.trim()
        ..descripcion = descripcion.trim()
        ..tipo = tipo
        ..editadoEn = DateTime.now();
      // Editar no cambia el estado (no hay revisión previa).
      if (c != null && a.estado == EstadoApunte.rechazado) {
        a.estado = _estadoInicial(c);
      }
      await _db.from('apuntes').update(a.toJson()).eq('id', a.id);
      notifyListeners();
      return null;
    } on StorageException catch (e) {
      return 'No se pudo subir el archivo: ${e.message}';
    } on PostgrestException catch (e) {
      _programarRecarga();
      return 'No se pudo guardar: ${e.message}';
    } catch (e) {
      return 'No hay conexión con el servidor ($e)';
    }
  }

  /// Baja lógica del apunte. Sus reportes pendientes se resuelven solos
  /// (lo hace el servidor).
  String? retirarApunte(Apunte a, {String nota = ''}) {
    if (!puedeRetirarApunte(a)) {
      return 'No tienes permiso para retirar este apunte';
    }
    a.estado = EstadoApunte.retirado;
    if (!esAutor(a)) {
      a
        ..notaModeracion = nota
        ..moderadoPor = usuarioActual!.id
        ..moderadoEn = DateTime.now();
      _registrar('Retiró el apunte',
          apunteId: a.id, usuarioId: a.autorId, detalle: nota);
    }
    for (final r in reportes.where(
        (r) => r.apunteId == a.id && r.estado == EstadoReporte.pendiente)) {
      r
        ..estado = EstadoReporte.resuelto
        ..resolucion = ResolucionReporte.retirar
        ..notaResolucion = esAutor(a) ? 'El autor retiró el apunte' : nota
        ..revisorId = usuarioActual!.id
        ..resueltoEn = DateTime.now();
    }
    notifyListeners();
    _actualizarApunte(a, 'retirar el apunte', _moderacion(a));
    return null;
  }

  void aprobarApunte(Apunte a) {
    if (!puedeRevisarApunte(a)) return;
    a
      ..estado = EstadoApunte.publicado
      ..notaModeracion = ''
      ..moderadoPor = usuarioActual!.id
      ..moderadoEn = DateTime.now();
    _registrar('Publicó el apunte', apunteId: a.id, usuarioId: a.autorId);
    notifyListeners();
    _actualizarApunte(a, 'publicar el apunte', _moderacion(a));
  }

  void rechazarApunte(Apunte a, String nota) {
    if (!puedeRevisarApunte(a)) return;
    a
      ..estado = EstadoApunte.rechazado
      ..notaModeracion = nota.trim()
      ..moderadoPor = usuarioActual!.id
      ..moderadoEn = DateTime.now();
    _registrar('Rechazó el apunte',
        apunteId: a.id, usuarioId: a.autorId, detalle: nota.trim());
    notifyListeners();
    _actualizarApunte(a, 'rechazar el apunte', _moderacion(a));
  }

  /// Vuelve a publicar un apunte oculto.
  void republicarApunte(Apunte a) {
    if (!puedeRevisarApunte(a) || !enModeracion) return;
    a
      ..estado = EstadoApunte.publicado
      ..moderadoPor = usuarioActual!.id
      ..moderadoEn = DateTime.now();
    _registrar('Volvió a publicar el apunte',
        apunteId: a.id, usuarioId: a.autorId);
    notifyListeners();
    _actualizarApunte(a, 'publicar el apunte', _moderacion(a));
  }

  /// Apuntes pendientes de revisión que el usuario puede revisar.
  List<Apunte> get apuntesPendientes => apuntes.where((a) {
        final c = clasePorId(a.claseId);
        return a.estado == EstadoApunte.pendiente &&
            c != null &&
            !c.eliminada &&
            puedeRevisarApunte(a);
      }).toList()
        ..sort((a, b) => a.fecha.compareTo(b.fecha));

  // ================================================================ Descargas y favoritos

  Future<void> registrarDescarga(Apunte a) async {
    final d = Descarga(
      usuarioId: usuarioActual!.id,
      apunteId: a.id,
      fecha: DateTime.now(),
    );
    descargas.add(d);
    notifyListeners();
    await _remoto(
        'registrar la descarga', () => _db.from('descargas').insert(d.toJson()));
  }

  /// Historial completo de descargas del usuario (más reciente primero).
  List<Descarga> get historialDescargas => descargas
      .where((d) =>
          d.usuarioId == usuarioActual?.id && apuntePorId(d.apunteId) != null)
      .toList()
    ..sort((a, b) => b.fecha.compareTo(a.fecha));

  bool esFavorito(Apunte a) => favoritos
      .any((f) => f.usuarioId == usuarioActual?.id && f.apunteId == a.id);

  void alternarFavorito(Apunte a) {
    final uid = usuarioActual!.id;
    final antes = favoritos.length;
    favoritos.removeWhere((f) => f.usuarioId == uid && f.apunteId == a.id);
    if (favoritos.length == antes) {
      final f = Favorito(usuarioId: uid, apunteId: a.id, fecha: DateTime.now());
      favoritos.add(f);
      _remoto('guardar el favorito',
          () => _db.from('favoritos').insert(f.toJson()));
    } else {
      _remoto(
          'quitar el favorito',
          () => _db
              .from('favoritos')
              .delete()
              .eq('usuario_id', uid)
              .eq('apunte_id', a.id));
    }
    notifyListeners();
  }

  /// Favoritos a los que el usuario todavía tiene acceso.
  List<Apunte> get favoritosDelUsuario {
    final mios = favoritos
        .where((f) => f.usuarioId == usuarioActual?.id)
        .toList()
      ..sort((a, b) => b.fecha.compareTo(a.fecha));
    return [
      for (final f in mios)
        if (apuntePorId(f.apunteId) case final a?)
          if (a.estado != EstadoApunte.retirado && puedeVerApunte(a)) a,
    ];
  }

  // ================================================================ Reportes

  Reporte? reportePendienteMio(Apunte a) => reportes
      .where((r) =>
          r.apunteId == a.id &&
          r.reportanteId == usuarioActual?.id &&
          r.estado == EstadoReporte.pendiente)
      .firstOrNull;

  /// Un reporte pendiente por usuario y apunte (evita duplicados).
  String? reportar(Apunte a, MotivoReporte motivo, String comentario) {
    final u = usuarioActual!;
    if (esAutor(a)) return 'No puedes reportar tu propio apunte';
    if (reportePendienteMio(a) != null) {
      return 'Ya reportaste este apunte; está en revisión';
    }
    if (motivo == MotivoReporte.otro && comentario.trim().isEmpty) {
      return 'Cuéntanos el motivo en el comentario';
    }
    final r = Reporte(
      id: Seguridad.uuid(),
      apunteId: a.id,
      reportanteId: u.id,
      motivo: motivo,
      comentario: comentario.trim(),
      fecha: DateTime.now(),
    );
    reportes.add(r);
    // Un reporte manda el apunte a revisión (lo aplica el servidor).
    if (a.estado == EstadoApunte.publicado) a.estado = EstadoApunte.pendiente;
    notifyListeners();
    _remoto('enviar el reporte', () => _db.from('reportes').insert(r.toJson()));
    return null;
  }

  List<Reporte> get misReportes => reportes
      .where((r) => r.reportanteId == usuarioActual?.id)
      .toList()
    ..sort((a, b) => b.fecha.compareTo(a.fecha));

  List<Reporte> reportesDeApunte(String apunteId) =>
      reportes.where((r) => r.apunteId == apunteId).toList()
        ..sort((a, b) => b.fecha.compareTo(a.fecha));

  bool _moderaReporte(Reporte r) {
    final a = apuntePorId(r.apunteId);
    final c = a == null ? null : clasePorId(a.claseId);
    return c != null && puedeAdministrarEnModeracion(c);
  }

  /// Reportes de las clases que se moderan (administrador: todas).
  List<Reporte> get todosLosReportes =>
      reportes.where(_moderaReporte).toList()
        ..sort((a, b) => b.fecha.compareTo(a.fecha));

  List<Reporte> get reportesPendientes => todosLosReportes
      .where((r) => r.estado == EstadoReporte.pendiente)
      .toList();

  /// Resuelve el reporte y, con él, los demás pendientes del mismo apunte.
  String? resolverReporte(
    Reporte r,
    ResolucionReporte resolucion,
    String nota, {
    bool suspenderAutor = false,
  }) {
    if (!enModeracion || !_moderaReporte(r)) {
      return 'Solo la moderación de esta clase puede resolver el reporte';
    }
    final a = apuntePorId(r.apunteId);
    if (a == null) return 'El apunte ya no existe';
    if (resolucion != ResolucionReporte.conservar && nota.trim().isEmpty) {
      return 'Escribe una nota con la razón de la resolución';
    }
    final ahora = DateTime.now();
    final yo = usuarioActual!.id;
    for (final x in reportes.where((x) =>
        x.apunteId == a.id && x.estado == EstadoReporte.pendiente)) {
      x
        ..estado = EstadoReporte.resuelto
        ..resolucion = resolucion
        ..notaResolucion = nota.trim()
        ..revisorId = yo
        ..resueltoEn = ahora;
    }
    _remoto(
        'resolver el reporte',
        () => _db
            .from('reportes')
            .update({
              'estado': EstadoReporte.resuelto.name,
              'resolucion': resolucion.name,
              'nota_resolucion': nota.trim(),
              'revisor_id': yo,
              'resuelto_en': ahora.toUtc().toIso8601String(),
            })
            .eq('apunte_id', a.id)
            .eq('estado', EstadoReporte.pendiente.name));
    switch (resolucion) {
      case ResolucionReporte.conservar:
        // Sale de revisión y sigue publicado.
        if (a.estado == EstadoApunte.pendiente) {
          a.estado = EstadoApunte.publicado;
        }
      case ResolucionReporte.ocultar:
        a.estado = EstadoApunte.oculto;
      case ResolucionReporte.retirar:
        a.estado = EstadoApunte.retirado;
    }
    a
      ..notaModeracion = nota.trim()
      ..moderadoPor = yo
      ..moderadoEn = ahora;
    _actualizarApunte(a, 'moderar el apunte', _moderacion(a));
    _registrar(resolucion.resultado,
        apunteId: a.id,
        usuarioId: a.autorId,
        reporteId: r.id,
        claseId: a.claseId,
        detalle: nota.trim());
    if (suspenderAutor) {
      final autor = usuarioPorId(a.autorId);
      if (autor != null && puedeSuspender(autor)) {
        _suspender(autor, 'Contenido reportado: ${r.motivo.etiqueta}');
      }
    }
    notifyListeners();
    return null;
  }

  // ---------------------------------------------------------------- Bitácora

  void _registrar(String accion,
      {String? apunteId,
      String? usuarioId,
      String? reporteId,
      String? claseId,
      String detalle = ''}) {
    final u = usuarioActual;
    if (u == null) return;
    final b = RegistroModeracion(
      id: Seguridad.uuid(),
      fecha: DateTime.now(),
      actorId: u.id,
      accion: accion,
      apunteId: apunteId,
      usuarioId: usuarioId,
      reporteId: reporteId,
      claseId: claseId,
      detalle: detalle,
    );
    bitacora.add(b);
    _remoto('guardar la bitácora', () => _db.from('bitacora').insert(b.toJson()));
  }

  List<RegistroModeracion> get bitacoraReciente =>
      List.of(bitacora)..sort((a, b) => b.fecha.compareTo(a.fecha));

  /// Antecedentes de un usuario: acciones de moderación sobre él o sus apuntes.
  List<RegistroModeracion> antecedentesDe(String usuarioId) =>
      bitacoraReciente.where((b) => b.usuarioId == usuarioId).toList();

  List<RegistroModeracion> historialDeApunte(String apunteId) =>
      bitacoraReciente.where((b) => b.apunteId == apunteId).toList();

  // ================================================================ Usuarios

  List<Usuario> get usuariosActivos =>
      usuarios.where((u) => !u.eliminado).toList();

  List<Usuario> get usuariosSuspendidos =>
      usuariosActivos.where((u) => u.suspendido).toList();

  /// Moderadores suspenden usuarios; el administrador suspende a cualquiera
  /// (menos a sí mismo).
  bool puedeSuspender(Usuario u) {
    if (!puedeModerar || u.eliminado || u.id == usuarioActual?.id) {
      return false;
    }
    return esAdministrador || u.rol == RolGlobal.usuario;
  }

  void _suspender(Usuario u, String motivo) {
    u
      ..suspendido = true
      ..motivoSuspension = motivo;
    _registrar('Suspendió la cuenta', usuarioId: u.id, detalle: motivo);
    _remoto(
        'suspender la cuenta',
        () => _db.from('perfiles').update({
              'suspendido': true,
              'motivo_suspension': motivo,
            }).eq('id', u.id));
  }

  String? suspender(Usuario u, String motivo) {
    if (!puedeSuspender(u)) {
      return 'No tienes permiso para suspender esta cuenta';
    }
    if (motivo.trim().isEmpty) return 'Escribe el motivo de la suspensión';
    _suspender(u, motivo.trim());
    notifyListeners();
    return null;
  }

  String? reactivar(Usuario u) {
    if (!puedeSuspender(u)) {
      return 'No tienes permiso para reactivar esta cuenta';
    }
    u
      ..suspendido = false
      ..motivoSuspension = '';
    _registrar('Reactivó la cuenta', usuarioId: u.id);
    notifyListeners();
    _remoto(
        'reactivar la cuenta',
        () => _db.from('perfiles').update({
              'suspendido': false,
              'motivo_suspension': '',
            }).eq('id', u.id));
    return null;
  }

  String? cambiarRolGlobal(Usuario u, RolGlobal nuevo) {
    if (!esAdministrador) {
      return 'Solo un administrador puede cambiar roles globales';
    }
    if (u.id == usuarioActual?.id) return 'No puedes cambiar tu propio rol';
    if (u.rol == nuevo) return null;
    final antes = u.rol.etiqueta;
    u.rol = nuevo;
    _registrar('Cambió el rol global',
        usuarioId: u.id, detalle: '$antes → ${nuevo.etiqueta}');
    notifyListeners();
    _remoto('cambiar el rol global',
        () => _db.from('perfiles').update({'rol': nuevo.name}).eq('id', u.id));
    return null;
  }

  int apuntesPublicadosDe(String usuarioId) => apuntes
      .where((a) =>
          a.autorId == usuarioId && a.estado == EstadoApunte.publicado)
      .length;

  int clasesDe(String usuarioId) => membresias
      .where((m) =>
          m.usuarioId == usuarioId &&
          !(clasePorId(m.claseId)?.eliminada ?? true))
      .length;

  // ================================================================ Estadísticas

  int get reportesResueltosSemana => todosLosReportes
      .where((r) =>
          r.resueltoEn != null &&
          DateTime.now().difference(r.resueltoEn!).inDays < 7)
      .length;

  int get apuntesOcultos =>
      apuntesModerados.where((a) => a.estado == EstadoApunte.oculto).length;

  int get apuntesRetirados =>
      apuntesModerados.where((a) => a.estado == EstadoApunte.retirado).length;

  /// Apuntes publicados con 2 o más reportes pendientes: requieren atención.
  List<Apunte> get apuntesConVariosReportes {
    final cuenta = <String, int>{};
    for (final r in reportesPendientes) {
      cuenta[r.apunteId] = (cuenta[r.apunteId] ?? 0) + 1;
    }
    return [
      for (final e in cuenta.entries)
        if (e.value >= 2)
          if (apuntePorId(e.key) case final a?) a,
    ];
  }

  Map<MotivoReporte, int> get pendientesPorMotivo {
    final m = <MotivoReporte, int>{};
    for (final r in reportesPendientes) {
      m[r.motivo] = (m[r.motivo] ?? 0) + 1;
    }
    return m;
  }

  // ================================================================ Notificaciones

  int get notificacionesSinLeer => notificaciones.where((n) => !n.leida).length;

  void marcarLeida(Notificacion n) {
    if (n.leida) return;
    n.leida = true;
    notifyListeners();
    _remoto('marcar la notificación',
        () => _db.from('notificaciones').update({'leida': true}).eq('id', n.id));
  }

  void marcarTodasLeidas() {
    if (notificacionesSinLeer == 0) return;
    for (final n in notificaciones) {
      n.leida = true;
    }
    notifyListeners();
    _remoto(
        'marcar las notificaciones',
        () => _db
            .from('notificaciones')
            .update({'leida': true})
            .eq('usuario_id', usuarioActual!.id)
            .eq('leida', false));
  }
}

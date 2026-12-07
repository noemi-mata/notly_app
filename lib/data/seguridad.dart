import 'dart:math';

/// Reglas de contraseña, correo y códigos de clase.
/// (El hash de contraseñas lo hace Supabase Auth.)
class Seguridad {
  static final _azar = Random.secure();

  /// Sin letras que se confunden (O/0, I/1).
  static const _alfabeto = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  /// Código de clase tipo "K7PX-29QM": 32^8 combinaciones.
  static String codigoClase() {
    String bloque() => List.generate(
        4, (_) => _alfabeto[_azar.nextInt(_alfabeto.length)]).join();
    return '${bloque()}-${bloque()}';
  }

  /// Identificador único (UUID v4) para crear filas desde la app.
  static String uuid() {
    final b = List<int>.generate(16, (_) => _azar.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-'
        '${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  /// Reglas de contraseña. Devuelve el error o null si es válida.
  static String? validarContrasena(String p) {
    if (p.length < 8) return 'La contraseña debe tener al menos 8 caracteres';
    if (!RegExp(r'[A-Za-zÁÉÍÓÚáéíóúÑñ]').hasMatch(p) ||
        !RegExp(r'\d').hasMatch(p)) {
      return 'La contraseña debe tener letras y números';
    }
    return null;
  }

  static bool correoValido(String c) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(c.trim());
}

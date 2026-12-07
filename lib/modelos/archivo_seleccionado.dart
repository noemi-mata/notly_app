import 'apunte.dart';

/// Archivo elegido (o generado con el escáner) antes de subirlo.
class ArchivoSeleccionado {
  const ArchivoSeleccionado({
    required this.nombre,
    required this.tamanoBytes,
    required this.paginas,
    required this.origen,
    this.rutas = const [],
  });

  final String nombre;
  final int tamanoBytes;
  final int paginas;
  final OrigenApunte origen;

  /// Rutas reales en el teléfono (en web, direcciones blob).
  final List<String> rutas;

  double get tamanoMb => tamanoBytes / 1048576;
}

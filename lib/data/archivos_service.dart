import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart' show PdfDocument;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';

/// Todo lo que toca archivos: subirlos a Supabase Storage, bajarlos para
/// verlos, guardarlos en el teléfono, abrirlos con otra app y contar páginas.
class ArchivosService {
  // ------------------------------------------------------------ Supabase Storage

  static StorageFileApi get _bucket =>
      Supabase.instance.client.storage.from(Config.bucketApuntes);

  static String _seguro(String nombre) =>
      nombre.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');

  /// Sube los archivos al bucket privado. [carpeta] empieza con el id de la
  /// clase (así lo exigen las políticas de Storage). Devuelve las rutas
  /// dentro del bucket, que es lo que se guarda en la tabla apuntes.
  static Future<List<String>> subir(
      List<String> locales, String carpeta, String nombre) async {
    final rutas = <String>[];
    final punto = nombre.lastIndexOf('.');
    final ext = punto > 0 ? nombre.substring(punto + 1) : '';
    for (var i = 0; i < locales.length; i++) {
      final bytes = await XFile(locales[i]).readAsBytes();
      final ruta = '$carpeta/${i}_${_seguro(nombre)}';
      await _bucket.uploadBinary(
        ruta,
        bytes,
        fileOptions: FileOptions(contentType: _mime(ext), upsert: true),
      );
      rutas.add(ruta);
    }
    return rutas;
  }

  static final Map<String, List<String>> _cache = {};

  /// Rutas que el visor puede abrir:
  /// - Teléfono: descarga los archivos a la caché de la app (solo una vez).
  /// - Web: direcciones firmadas que vencen en una hora.
  static Future<List<String>> locales(List<String> remotas) async {
    if (remotas.isEmpty) return const [];
    if (kIsWeb) {
      return [for (final r in remotas) await _bucket.createSignedUrl(r, 3600)];
    }
    final clave = remotas.join('|');
    final guardadas = _cache[clave];
    if (guardadas != null && guardadas.every((r) => File(r).existsSync())) {
      return guardadas;
    }
    final dir = await getTemporaryDirectory();
    final res = <String>[];
    for (final r in remotas) {
      final f = File('${dir.path}/notly/$r');
      if (!await f.exists()) {
        await f.parent.create(recursive: true);
        await f.writeAsBytes(await _bucket.download(r), flush: true);
      }
      res.add(f.path);
    }
    _cache[clave] = res;
    return res;
  }

  // ------------------------------------------------------------ Archivos locales

  static Future<Directory> _carpeta(String sub) async {
    final raiz = await getApplicationDocumentsDirectory();
    final dir = Directory('${raiz.path}/$sub');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static String nombreDe(String ruta) => ruta.split(RegExp(r'[\\/]')).last;

  static bool existe(String ruta) => kIsWeb ? true : File(ruta).existsSync();

  /// Copia los archivos a una carpeta permanente de la app (los que entrega
  /// el selector o la cámara viven en la caché y el sistema los puede borrar).
  static Future<List<String>> copiar(List<String> origenes, String sub) async {
    if (kIsWeb) return List.of(origenes); // en web no hay carpeta del teléfono
    final dir = await _carpeta(sub);
    final nuevas = <String>[];
    for (var i = 0; i < origenes.length; i++) {
      final destino = '${dir.path}/${i}_${nombreDe(origenes[i])}';
      await File(origenes[i]).copy(destino);
      nuevas.add(destino);
    }
    return nuevas;
  }

  static Future<void> borrarCarpeta(String sub) async {
    if (kIsWeb) return;
    try {
      final raiz = await getApplicationDocumentsDirectory();
      final dir = Directory('${raiz.path}/$sub');
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {}
  }

  static Future<int> paginasPdf(String ruta) async {
    try {
      final doc = await PdfDocument.openFile(ruta);
      final n = doc.pages.length;
      doc.dispose();
      return n < 1 ? 1 : n;
    } catch (_) {
      return 1;
    }
  }

  /// Abre el archivo con la app del teléfono que corresponda (Word, galería…).
  /// Devuelve un mensaje de error, o null si todo salió bien.
  static Future<String?> abrir(String ruta) async {
    if (kIsWeb) return 'Abrir con otra app solo está disponible en el teléfono';
    try {
      final r = await OpenFilex.open(ruta);
      if (r.type == ResultType.done) return null;
      if (r.type == ResultType.noAppToOpen) {
        return 'No hay una app instalada para abrir este tipo de archivo';
      }
      return 'No se pudo abrir el archivo';
    } catch (_) {
      return 'No se pudo abrir el archivo';
    }
  }

  static String _mime(String ext) => switch (ext.toLowerCase()) {
        'pdf' => 'application/pdf',
        'png' => 'image/png',
        'jpg' || 'jpeg' => 'image/jpeg',
        'docx' =>
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        _ => 'application/octet-stream',
      };

  /// Guarda de verdad el archivo en el dispositivo.
  /// - Navegador: lo descarga (carpeta Descargas del navegador).
  /// - Teléfono: abre el selector de carpeta del sistema (p. ej. Descargas).
  /// Devuelve null si se guardó, o un mensaje si no se pudo.
  static Future<String?> guardarEnDispositivo(
      String nombre, List<String> rutas) async {
    if (rutas.isEmpty) {
      return 'Este apunte no tiene archivo para guardar';
    }
    try {
      for (var i = 0; i < rutas.length; i++) {
        final bytes = await XFile(rutas[i]).readAsBytes();
        final punto = nombre.lastIndexOf('.');
        final base = punto > 0 ? nombre.substring(0, punto) : nombre;
        final ext = punto > 0 ? nombre.substring(punto + 1) : '';
        final sufijo = rutas.length > 1 ? '_pagina_${i + 1}' : '';

        if (kIsWeb) {
          await FileSaver.instance.saveFile(
            name: '$base$sufijo',
            bytes: bytes,
            fileExtension: ext,
            mimeType: MimeType.custom,
            customMimeType: _mime(ext),
          );
        } else {
          final destino = await FilePicker.platform.saveFile(
            dialogTitle: 'Guardar apunte',
            fileName: ext.isEmpty ? '$base$sufijo' : '$base$sufijo.$ext',
            bytes: bytes,
          );
          if (destino == null) return 'No se guardó en el dispositivo';
        }
      }
      return null;
    } catch (e) {
      return 'No se pudo guardar el archivo: $e';
    }
  }

  // ------------------------------------------------------------ Bytes

  /// Lee un archivo (en web, una dirección blob).
  static Future<Uint8List> leer(String ruta) => XFile(ruta).readAsBytes();

  /// Guarda bytes generados por la app (páginas recortadas, PDF del
  /// escaneo) y devuelve su ruta. En web devuelve una dirección blob.
  static Future<String> guardarBytes(Uint8List bytes, String nombre,
      {String mime = 'application/octet-stream'}) async {
    if (kIsWeb) {
      return XFile.fromData(bytes, name: nombre, mimeType: mime).path;
    }
    final dir = await getTemporaryDirectory();
    final marca = DateTime.now().microsecondsSinceEpoch;
    final f = File('${dir.path}/${marca}_$nombre');
    await f.writeAsBytes(bytes, flush: true);
    return f.path;
  }

  // ------------------------------------------------------------ Validación

  static const int limiteBytes = 20 * 1024 * 1024;

  /// Revisa el archivo ANTES de publicarlo:
  /// formato permitido, tamaño máximo y que el contenido real coincida
  /// con la extensión (firma del archivo). Devuelve el error o null.
  static Future<String?> analizar(
      String nombre, List<String> rutas, int tamanoBytes) async {
    final n = nombre.toLowerCase();
    final permitido =
        ['.pdf', '.jpg', '.jpeg', '.png', '.docx'].any(n.endsWith);
    if (!permitido) return 'Formato no permitido (usa PDF, JPG, PNG o DOCX)';
    if (tamanoBytes <= 0) return 'El archivo está vacío';
    if (tamanoBytes > limiteBytes) return 'El archivo supera el límite de 20 MB';
    if (rutas.isEmpty) return 'No hay archivo para subir';
    for (final r in rutas) {
      try {
        final cabecera = await XFile(r)
            .openRead(0, 8)
            .fold<List<int>>(<int>[], (a, b) => a..addAll(b));
        if (!_firmaValida(n, cabecera)) {
          return 'El contenido del archivo no corresponde a su formato';
        }
      } catch (_) {
        return 'No se pudo analizar el archivo';
      }
    }
    return null;
  }

  static bool _firmaValida(String nombre, List<int> b) {
    bool empieza(List<int> firma) {
      if (b.length < firma.length) return false;
      for (var i = 0; i < firma.length; i++) {
        if (b[i] != firma[i]) return false;
      }
      return true;
    }

    final esPdf = empieza(const [0x25, 0x50, 0x44, 0x46]);
    final esPng = empieza(const [0x89, 0x50, 0x4E, 0x47]);
    final esJpg = empieza(const [0xFF, 0xD8, 0xFF]);
    final esZip = empieza(const [0x50, 0x4B, 0x03, 0x04]);
    if (nombre.endsWith('.pdf')) return esPdf;
    if (nombre.endsWith('.docx')) return esZip;
    // Imágenes: se aceptan JPG o PNG aunque la extensión sea la otra.
    return esPng || esJpg;
  }
}

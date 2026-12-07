import 'dart:convert' show latin1;
import 'dart:math' show min;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;

/// Una página ya lista: JPG sin rotación EXIF y con su tamaño en píxeles.
class ImagenPagina {
  const ImagenPagina(this.bytes, this.ancho, this.alto);

  final Uint8List bytes;
  final int ancho;
  final int alto;
}

/// Procesa las fotos del escaneo: normalizar, recortar, rotar y unirlas
/// en un PDF (el archivo final del apunte). El trabajo pesado corre en
/// segundo plano con compute() para no congelar la pantalla.
class ImagenesService {
  static Future<ImagenPagina?> normalizar(Uint8List bytes) =>
      compute(_normalizar, bytes);

  static Future<ImagenPagina?> recortar(
          Uint8List bytes, int x, int y, int ancho, int alto) =>
      compute(_recortar, <Object>[bytes, x, y, ancho, alto]);

  static Future<ImagenPagina?> rotar(Uint8List bytes) =>
      compute(_rotar, bytes);

  static Future<Uint8List> crearPdf(List<ImagenPagina> paginas) =>
      compute(_crearPdf, paginas);
}

const _maximo = 1600;

int _entre(int v, int a, int b) => v < a ? a : (v > b ? b : v);

ImagenPagina _aJpg(img.Image im) => ImagenPagina(
    Uint8List.fromList(img.encodeJpg(im, quality: 85)), im.width, im.height);

ImagenPagina? _normalizar(Uint8List datos) {
  final decodificada = img.decodeImage(datos);
  if (decodificada == null) return null;
  var im = img.bakeOrientation(decodificada);
  if (im.width > _maximo || im.height > _maximo) {
    im = im.width >= im.height
        ? img.copyResize(im, width: _maximo)
        : img.copyResize(im, height: _maximo);
  }
  return _aJpg(im);
}

ImagenPagina? _recortar(List<Object> datos) {
  final im = img.decodeImage(datos[0] as Uint8List);
  if (im == null) return null;
  final x = _entre(datos[1] as int, 0, im.width - 1);
  final y = _entre(datos[2] as int, 0, im.height - 1);
  final w = _entre(datos[3] as int, 1, im.width - x);
  final h = _entre(datos[4] as int, 1, im.height - y);
  return _aJpg(img.copyCrop(im, x: x, y: y, width: w, height: h));
}

ImagenPagina? _rotar(Uint8List datos) {
  final im = img.decodeImage(datos);
  if (im == null) return null;
  return _aJpg(img.copyRotate(im, angle: 90));
}

/// Arma un PDF (tamaño carta A4) con una imagen JPG por página.
Uint8List _crearPdf(List<ImagenPagina> paginas) {
  const anchoHoja = 595.0;
  const altoHoja = 842.0;
  final salida = BytesBuilder(copy: false);
  final posiciones = <int>[];

  void escribir(String s) => salida.add(latin1.encode(s));
  void abrirObjeto(int numero) {
    posiciones.add(salida.length);
    escribir('$numero 0 obj\n');
  }

  escribir('%PDF-1.4\n');
  salida.add(const [0x25, 0xE2, 0xE3, 0xCF, 0xD3, 0x0A]);

  final n = paginas.length;
  abrirObjeto(1);
  escribir('<< /Type /Catalog /Pages 2 0 R >>\nendobj\n');

  final hijos = [for (var i = 0; i < n; i++) '${3 + i * 3} 0 R'].join(' ');
  abrirObjeto(2);
  escribir('<< /Type /Pages /Kids [$hijos] /Count $n >>\nendobj\n');

  for (var i = 0; i < n; i++) {
    final p = paginas[i];
    final base = 3 + i * 3;
    final escala = min(anchoHoja / p.ancho, altoHoja / p.alto);
    final w = p.ancho * escala;
    final h = p.alto * escala;
    final x = (anchoHoja - w) / 2;
    final y = (altoHoja - h) / 2;
    final contenido = 'q ${w.toStringAsFixed(2)} 0 0 ${h.toStringAsFixed(2)} '
        '${x.toStringAsFixed(2)} ${y.toStringAsFixed(2)} cm /Im0 Do Q';

    abrirObjeto(base);
    escribir('<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
        '/Resources << /XObject << /Im0 ${base + 2} 0 R >> >> '
        '/Contents ${base + 1} 0 R >>\nendobj\n');

    abrirObjeto(base + 1);
    escribir('<< /Length ${contenido.length} >>\nstream\n$contenido\n'
        'endstream\nendobj\n');

    abrirObjeto(base + 2);
    escribir('<< /Type /XObject /Subtype /Image /Width ${p.ancho} '
        '/Height ${p.alto} /ColorSpace /DeviceRGB /BitsPerComponent 8 '
        '/Filter /DCTDecode /Length ${p.bytes.length} >>\nstream\n');
    salida.add(p.bytes);
    escribir('\nendstream\nendobj\n');
  }

  final inicioTabla = salida.length;
  final total = posiciones.length + 1;
  escribir('xref\n0 $total\n0000000000 65535 f \n');
  for (final pos in posiciones) {
    escribir('${pos.toString().padLeft(10, '0')} 00000 n \n');
  }
  escribir('trailer\n<< /Size $total /Root 1 0 R >>\n'
      'startxref\n$inicioTabla\n%%EOF\n');
  return salida.toBytes();
}

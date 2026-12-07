import 'dart:math' show min;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/archivos_service.dart';
import '../data/imagenes_service.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';

double _lim(double v, double a, double b) => v < a ? a : (v > b ? b : v);

/// Recorta (y rota) una página escaneada. Devuelve la ruta de la nueva
/// imagen o null si se cancela.
class RecortarView extends StatefulWidget {
  const RecortarView({super.key, required this.ruta});

  final String ruta;

  @override
  State<RecortarView> createState() => _RecortarViewState();
}

class _RecortarViewState extends State<RecortarView> {
  static const _inicial = Rect.fromLTRB(0.04, 0.04, 0.96, 0.96);
  static const _minimo = 0.1;

  Uint8List? _bytes;
  int _ancho = 1;
  int _alto = 1;
  Rect _rect = _inicial;
  bool _ocupado = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final datos = await ArchivosService.leer(widget.ruta);
      final p = await ImagenesService.normalizar(datos);
      if (!mounted) return;
      if (p == null) {
        setState(() {
          _ocupado = false;
          _error = 'No se pudo abrir la imagen';
        });
        return;
      }
      _usar(p);
    } catch (_) {
      if (mounted) {
        setState(() {
          _ocupado = false;
          _error = 'No se pudo abrir la imagen';
        });
      }
    }
  }

  void _usar(ImagenPagina p) {
    setState(() {
      _bytes = p.bytes;
      _ancho = p.ancho;
      _alto = p.alto;
      _rect = _inicial;
      _ocupado = false;
    });
  }

  Future<void> _rotar() async {
    final b = _bytes;
    if (b == null) return;
    setState(() => _ocupado = true);
    final p = await ImagenesService.rotar(b);
    if (!mounted) return;
    if (p != null) {
      _usar(p);
    } else {
      setState(() => _ocupado = false);
    }
  }

  Future<void> _aplicar() async {
    final b = _bytes;
    if (b == null) return;
    setState(() => _ocupado = true);
    final x = (_rect.left * _ancho).round();
    final y = (_rect.top * _alto).round();
    final w = (_rect.width * _ancho).round();
    final h = (_rect.height * _alto).round();
    final p = await ImagenesService.recortar(b, x, y, w, h);
    if (p == null) {
      if (mounted) {
        setState(() {
          _ocupado = false;
          _error = 'No se pudo recortar';
        });
      }
      return;
    }
    final ruta = await ArchivosService.guardarBytes(p.bytes, 'pagina.jpg',
        mime: 'image/jpeg');
    if (mounted) Navigator.of(context).pop(ruta);
  }

  /// esquina: 0 sup-izq, 1 sup-der, 2 inf-izq, 3 inf-der, 4 mover todo.
  void _mover(int esquina, Offset delta, Size tam) {
    final dx = delta.dx / tam.width;
    final dy = delta.dy / tam.height;
    var l = _rect.left, t = _rect.top, r = _rect.right, b = _rect.bottom;
    switch (esquina) {
      case 0:
        l = _lim(l + dx, 0, r - _minimo);
        t = _lim(t + dy, 0, b - _minimo);
      case 1:
        r = _lim(r + dx, l + _minimo, 1);
        t = _lim(t + dy, 0, b - _minimo);
      case 2:
        l = _lim(l + dx, 0, r - _minimo);
        b = _lim(b + dy, t + _minimo, 1);
      case 3:
        r = _lim(r + dx, l + _minimo, 1);
        b = _lim(b + dy, t + _minimo, 1);
      default:
        final w = r - l;
        final h = b - t;
        l = _lim(l + dx, 0, 1 - w);
        t = _lim(t + dy, 0, 1 - h);
        r = l + w;
        b = t + h;
    }
    setState(() => _rect = Rect.fromLTRB(l, t, r, b));
  }

  Widget _editor() {
    final bytes = _bytes!;
    return LayoutBuilder(
      builder: (context, cons) {
        final escala = min(cons.maxWidth / _ancho, cons.maxHeight / _alto);
        final tam = Size(_ancho * escala, _alto * escala);
        final sel = Rect.fromLTRB(_rect.left * tam.width,
            _rect.top * tam.height, _rect.right * tam.width,
            _rect.bottom * tam.height);

        Widget asa(int esquina, Offset centro) => Positioned(
              left: centro.dx - 18,
              top: centro.dy - 18,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: (d) => _mover(esquina, d.delta, tam),
                child: Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: AppColores.primario, width: 3),
                    ),
                  ),
                ),
              ),
            );

        return Center(
          child: SizedBox(
            width: tam.width,
            height: tam.height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                    child: Image.memory(bytes,
                        fit: BoxFit.fill, gaplessPlayback: true)),
                Positioned.fill(
                    child: CustomPaint(painter: _Sombra(sel))),
                Positioned.fromRect(
                  rect: sel,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanUpdate: (d) => _mover(4, d.delta, tam),
                  ),
                ),
                asa(0, sel.topLeft),
                asa(1, sel.topRight),
                asa(2, sel.bottomLeft),
                asa(3, sel.bottomRight),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Cancelar',
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Expanded(
                    child: Text('Recortar página',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                  'Mueve las esquinas para dejar solo la hoja. Arrastra el centro para mover el marco.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFFCBD5E1))),
              const SizedBox(height: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: _bytes == null
                      ? Center(
                          child: _error != null
                              ? Text(_error!,
                                  style: const TextStyle(color: Colors.white))
                              : const CircularProgressIndicator())
                      : _editor(),
                ),
              ),
              if (_error != null && _bytes != null) ...[
                MensajeError(_error!),
                const SizedBox(height: 8),
              ],
              Row(
                children: [
                  IconButton.filledTonal(
                    tooltip: 'Rotar 90°',
                    onPressed: (_ocupado || _bytes == null) ? null : _rotar,
                    icon: const Icon(Icons.rotate_right),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Restablecer marco',
                    onPressed: _ocupado
                        ? null
                        : () => setState(() => _rect = _inicial),
                    icon: const Icon(Icons.crop_free),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed:
                          (_ocupado || _bytes == null) ? null : _aplicar,
                      child: _ocupado && _bytes != null
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.5, color: Colors.white))
                          : const Text('Aplicar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Oscurece lo que queda fuera del recorte y dibuja el marco con guías.
class _Sombra extends CustomPainter {
  _Sombra(this.sel);

  final Rect sel;

  @override
  void paint(Canvas canvas, Size size) {
    final fuera = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(sel);
    canvas.drawPath(fuera, Paint()..color = const Color(0x99000000));
    final linea = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(sel, linea);
    final guia = Paint()
      ..color = const Color(0x88FFFFFF)
      ..strokeWidth = 1;
    for (var i = 1; i < 3; i++) {
      final x = sel.left + sel.width * i / 3;
      final y = sel.top + sel.height * i / 3;
      canvas.drawLine(Offset(x, sel.top), Offset(x, sel.bottom), guia);
      canvas.drawLine(Offset(sel.left, y), Offset(sel.right, y), guia);
    }
  }

  @override
  bool shouldRepaint(_Sombra old) => old.sel != sel;
}

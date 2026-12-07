import 'package:flutter/material.dart';

import '../data/archivos_service.dart';
import '../data/imagenes_service.dart';
import '../modelos/apunte.dart';
import '../modelos/archivo_seleccionado.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/visor_archivo.dart';
import 'escanear_view.dart';
import 'recortar_view.dart';

class _Pagina {
  _Pagina(this.id, this.ruta);

  final int id;
  String ruta;
}

/// Gestión de páginas del escaneo: muestra número e imagen de cada página,
/// permite recortar, ordenar (arrastrando) y eliminar, y genera el archivo
/// final del apunte (un PDF con todas las páginas).
class GestionPaginasView extends StatefulWidget {
  const GestionPaginasView({
    super.key,
    required this.fotos,
    required this.nombreBase,
  });

  final List<String> fotos;
  final String nombreBase;

  @override
  State<GestionPaginasView> createState() => _GestionPaginasViewState();
}

class _GestionPaginasViewState extends State<GestionPaginasView> {
  final List<_Pagina> _paginas = [];
  int _siguienteId = 0;
  bool _generando = false;
  int _procesadas = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final f in widget.fotos) {
      _paginas.add(_Pagina(_siguienteId++, f));
    }
  }

  Future<void> _agregar() async {
    final fotos = await Navigator.of(context).push<List<String>>(
      MaterialPageRoute(builder: (_) => const EscanearView()),
    );
    if (fotos == null || !mounted) return;
    setState(() {
      for (final f in fotos) {
        _paginas.add(_Pagina(_siguienteId++, f));
      }
    });
  }

  Future<void> _recortar(_Pagina p) async {
    final nueva = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => RecortarView(ruta: p.ruta)),
    );
    if (nueva != null && mounted) setState(() => p.ruta = nueva);
  }

  Future<void> _eliminar(int i) async {
    final ok = await confirmar(context,
        titulo: 'Eliminar página',
        mensaje: '¿Quitar la página ${i + 1} del apunte?',
        textoAccion: 'Eliminar',
        peligro: true);
    if (ok && mounted) setState(() => _paginas.removeAt(i));
  }

  void _verPagina(_Pagina p, int i) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PaginaSecundaria(
        titulo: 'Página ${i + 1}',
        conMenu: false,
        cuerpo: InteractiveViewer(
          maxScale: 5,
          child: Center(child: ImagenLocal(p.ruta)),
        ),
      ),
    ));
  }

  String _nombreArchivo() {
    var base = widget.nombreBase
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9ÁÉÍÓÚáéíóúÑñ]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (base.isEmpty) base = 'Escaneo';
    if (base.length > 40) base = base.substring(0, 40);
    return '$base.pdf';
  }

  Future<void> _generar() async {
    setState(() {
      _generando = true;
      _procesadas = 0;
      _error = null;
    });
    try {
      final listas = <ImagenPagina>[];
      for (final p in _paginas) {
        final bytes = await ArchivosService.leer(p.ruta);
        final pagina = await ImagenesService.normalizar(bytes);
        if (pagina == null) {
          throw Exception('No se pudo leer la página ${listas.length + 1}');
        }
        listas.add(pagina);
        if (mounted) setState(() => _procesadas = listas.length);
      }
      final pdf = await ImagenesService.crearPdf(listas);
      final nombre = _nombreArchivo();
      final ruta = await ArchivosService.guardarBytes(pdf, nombre,
          mime: 'application/pdf');
      if (!mounted) return;
      Navigator.of(context).pop(ArchivoSeleccionado(
        nombre: nombre,
        tamanoBytes: pdf.length,
        paginas: listas.length,
        origen: OrigenApunte.escaneo,
        rutas: [ruta],
      ));
    } catch (e) {
      if (mounted) {
        setState(() {
          _generando = false;
          _error = 'No se pudo generar el archivo. Intenta de nuevo.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = _paginas.length;
    return PaginaSecundaria(
      titulo: 'Páginas del apunte',
      conMenu: false,
      cuerpo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TextoSuave(
              'Arrastra ☰ para ordenar. Recorta o elimina páginas y después genera el archivo final.'),
          const SizedBox(height: 12),
          Expanded(
            child: n == 0
                ? const EstadoVacio('No hay páginas. Agrega al menos una.',
                    icono: Icons.document_scanner_outlined)
                : ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    itemCount: n,
                    onReorder: (viejo, nuevo) => setState(() {
                      if (nuevo > viejo) nuevo -= 1;
                      final p = _paginas.removeAt(viejo);
                      _paginas.insert(nuevo, p);
                    }),
                    itemBuilder: (context, i) {
                      final p = _paginas[i];
                      return Padding(
                        key: ValueKey(p.id),
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TarjetaBase(
                          onTap: () => _verPagina(p, i),
                          child: Row(
                            children: [
                              Container(
                                width: 56,
                                height: 74,
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: AppColores.bordeTarjeta),
                                ),
                                child: ImagenLocal(p.ruta, fit: BoxFit.cover),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text('Página ${i + 1}',
                                    style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800)),
                              ),
                              IconButton(
                                tooltip: 'Recortar o rotar',
                                icon: const Icon(Icons.crop),
                                onPressed:
                                    _generando ? null : () => _recortar(p),
                              ),
                              IconButton(
                                tooltip: 'Eliminar página',
                                icon: const Icon(Icons.delete_outline,
                                    color: AppColores.error),
                                onPressed:
                                    _generando ? null : () => _eliminar(i),
                              ),
                              ReorderableDragStartListener(
                                index: i,
                                child: const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: Icon(Icons.drag_handle),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            MensajeError(_error!),
          ],
          if (_generando) ...[
            const SizedBox(height: 8),
            Text('Procesando página $_procesadas de $n…',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            LinearProgressIndicator(
                value: n == 0 ? null : _procesadas / n, minHeight: 8),
          ],
        ],
      ),
      pie: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
              onPressed: _generando ? null : _agregar,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text('Agregar'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              onPressed: (_generando || n == 0) ? null : _generar,
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: Text('Generar PDF ($n)'),
            ),
          ),
        ],
      ),
    );
  }
}

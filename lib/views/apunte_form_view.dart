import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../data/archivos_service.dart';
import '../modelos/apunte.dart';
import '../modelos/archivo_seleccionado.dart';
import '../modelos/materia.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';
import '../widgets/visor_archivo.dart';
import 'apunte_subido_view.dart';
import 'escanear_view.dart';
import 'gestion_paginas_view.dart';
import 'materia_form_view.dart';
import 'selector_archivos.dart';

/// Formulario de apunte (crear o editar el propio).
/// Campos: clase/materia, tema, descripción, tipo, origen y archivo.
/// El archivo se sube desde el teléfono o se genera escaneando páginas.
class ApunteFormView extends StatefulWidget {
  const ApunteFormView({
    super.key,
    this.claseId,
    this.materiaId,
    this.apunteId,
    this.iniciarEscaneo = false,
  });

  final String? claseId;
  final String? materiaId;

  /// Si viene, se edita ese apunte.
  final String? apunteId;

  /// Abre la cámara apenas se muestra el formulario.
  final bool iniciarEscaneo;

  @override
  State<ApunteFormView> createState() => _ApunteFormViewState();
}

class _ApunteFormViewState extends State<ApunteFormView> {
  final _tema = TextEditingController();
  final _desc = TextEditingController();
  String? _claseId;
  String? _materiaId;
  TipoApunte _tipo = TipoApunte.clase;
  ArchivoSeleccionado? _archivo;
  bool _guardando = false;
  String? _error;

  Apunte? get _editando => widget.apunteId == null
      ? null
      : AppStore.instance.apuntePorId(widget.apunteId!);

  @override
  void initState() {
    super.initState();
    final store = AppStore.instance;
    final a = _editando;
    if (a != null) {
      _claseId = a.claseId;
      _materiaId = a.materiaId;
      _tema.text = a.tema;
      _desc.text = a.descripcion;
      _tipo = a.tipo;
    } else {
      final disponibles = store.misClases;
      _claseId = widget.claseId ??
          (disponibles.length == 1 ? disponibles.first.id : null);
      _materiaId = widget.materiaId;
    }
    if (widget.iniciarEscaneo) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _escanear());
    }
  }

  @override
  void dispose() {
    _tema.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _escanear() async {
    final fotos = await Navigator.of(context).push<List<String>>(
      MaterialPageRoute(builder: (_) => const EscanearView()),
    );
    if (fotos == null || fotos.isEmpty || !mounted) return;
    final archivo = await Navigator.of(context).push<ArchivoSeleccionado>(
      MaterialPageRoute(
        builder: (_) => GestionPaginasView(
            fotos: fotos,
            nombreBase: _tema.text.trim().isEmpty ? 'Escaneo' : _tema.text),
      ),
    );
    if (archivo != null && mounted) setState(() => _archivo = archivo);
  }

  Future<void> _elegir() async {
    final r = await elegirArchivo(context);
    if (r != null && mounted) setState(() => _archivo = r);
  }

  Future<void> _nuevaMateria() async {
    final claseId = _claseId;
    if (claseId == null) return;
    final nombre = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => MateriaFormView(claseId: claseId)),
    );
    if (nombre == null || !mounted) return;
    final m = AppStore.instance
        .materiasDe(claseId)
        .where((x) => x.nombre == nombre)
        .firstOrNull;
    setState(() => _materiaId = m?.id);
  }

  void _vistaPrevia() {
    final a = _archivo;
    final e = _editando;
    final rutas = a?.rutas ?? e?.rutas ?? const <String>[];
    final nombre = a?.nombre ?? e?.nombreArchivo ?? '';
    final paginas = a?.paginas ?? e?.paginas ?? 1;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PaginaSecundaria(
        titulo: 'Vista previa',
        cuerpo: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TextoSuave(
                'Así verán tu apunte tus compañeros. Revísalo antes de guardarlo.'),
            const SizedBox(height: 12),
            Expanded(
              // Archivo nuevo (local) o el archivo actual del apunte (Supabase).
              child: a == null && e != null
                  ? VisorApunte(apunte: e)
                  : VisorArchivo(
                      rutas: rutas,
                      nombre: nombre,
                      titulo: _tema.text,
                      paginas: paginas),
            ),
          ],
        ),
      ),
    ));
  }

  Future<void> _guardar() async {
    final store = AppStore.instance;
    void fallo(String m) => setState(() => _error = m);
    if (_claseId == null) {
      fallo('Elige la clase');
      return;
    }
    if (_materiaId == null) {
      fallo('Elige la materia o unidad');
      return;
    }
    if (_tema.text.trim().length < 3) {
      fallo('Escribe el tema del apunte');
      return;
    }
    final editando = _editando;
    if (editando == null && _archivo == null) {
      fallo('Agrega un archivo o escanea las páginas');
      return;
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    final nav = Navigator.of(context);

    if (editando != null) {
      final e = await store.editarApunte(
        editando,
        materiaId: _materiaId!,
        tema: _tema.text,
        descripcion: _desc.text,
        tipo: _tipo,
        nuevoArchivo: _archivo,
      );
      if (!mounted) return;
      if (e != null) {
        setState(() {
          _guardando = false;
          _error = e;
        });
        return;
      }
      nav.pushReplacement(MaterialPageRoute(
          builder: (_) =>
              ApunteSubidoView(apunteId: editando.id, editado: true)));
      return;
    }

    final r = await store.subirApunte(
      claseId: _claseId!,
      materiaId: _materiaId!,
      tema: _tema.text,
      descripcion: _desc.text,
      tipo: _tipo,
      archivo: _archivo!,
    );
    if (!mounted) return;
    if (r.error != null) {
      setState(() {
        _guardando = false;
        _error = r.error;
      });
      return;
    }
    nav.pushReplacement(MaterialPageRoute(
        builder: (_) => ApunteSubidoView(apunteId: r.apunte!.id)));
  }

  Future<void> _retirar(Apunte a) async {
    final ok = await confirmar(context,
        titulo: 'Retirar apunte',
        mensaje:
            'Tu apunte dejará de verse en la clase. Se conserva el historial (baja lógica) y no se puede deshacer.',
        textoAccion: 'Retirar',
        peligro: true);
    if (!ok || !mounted) return;
    final e = AppStore.instance.retirarApunte(a);
    mostrarMensaje(context, e ?? 'Apunte retirado');
    if (e == null) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final editando = _editando;
    if (widget.apunteId != null &&
        (editando == null || !store.puedeEditarApunte(editando))) {
      return const PaginaNoDisponible(
          titulo: 'Editar apunte',
          texto: 'Solo el autor puede editar este apunte.');
    }

    final clases = store.misClases;
    final clase = _claseId == null ? null : store.clasePorId(_claseId!);
    final materias =
        _claseId == null ? const <Materia>[] : store.materiasDe(_claseId!);
    if (_materiaId != null && !materias.any((m) => m.id == _materiaId)) {
      // La materia guardada ya no está disponible (archivada o de otra clase).
      final actual = store.materiaPorId(_materiaId!);
      if (actual == null || actual.claseId != _claseId || editando == null) {
        _materiaId = null;
      }
    }
    final puedeCrearMateria = clase != null && store.puedeGestionarClase(clase);
    final a = _archivo;
    final formatoOk = a == null || formatoValido(a.nombre);
    final tamanoOk = a == null || a.tamanoBytes <= ArchivosService.limiteBytes;

    return PaginaSecundaria(
      titulo: editando != null ? 'Editar apunte' : 'Agregar apunte',
      conMenu: false,
      cuerpo: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ------------------------------------------------ Clase
            if (editando == null && widget.claseId == null) ...[
              const TextoSeccion('Clase'),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _claseId,
                hint: const Text('Elige la clase'),
                isExpanded: true,
                items: [
                  for (final c in clases)
                    DropdownMenuItem(value: c.id, child: Text(c.nombre)),
                ],
                onChanged: (v) => setState(() {
                  _claseId = v;
                  _materiaId = null;
                }),
              ),
              const SizedBox(height: 16),
            ] else if (clase != null) ...[
              Etiqueta('Clase: ${clase.nombre}',
                  color: clase.color, icono: Icons.menu_book_outlined),
              const SizedBox(height: 16),
            ],

            // ------------------------------------------------ Materia
            const TextoSeccion('Materia o unidad'),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              key: ValueKey('materias-$_claseId-${materias.length}'),
              initialValue: _materiaId,
              hint: Text(_claseId == null
                  ? 'Primero elige la clase'
                  : 'Elige una materia o unidad'),
              isExpanded: true,
              items: [
                for (final m in materias)
                  DropdownMenuItem(value: m.id, child: Text(m.nombre)),
                if (editando != null &&
                    _materiaId != null &&
                    !materias.any((m) => m.id == _materiaId))
                  DropdownMenuItem(
                      value: _materiaId,
                      child: Text(
                          '${store.materiaPorId(_materiaId!)?.nombre ?? ''} (archivada)')),
              ],
              onChanged: (v) => setState(() => _materiaId = v),
            ),
            if (puedeCrearMateria)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _nuevaMateria,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Agregar materia o unidad'),
                ),
              )
            else if (_claseId != null && materias.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: TextoSuave(
                    'Esta clase aún no tiene materias. Pide a la administración que las agregue.'),
              ),
            const SizedBox(height: 12),

            // ------------------------------------------------ Datos
            CampoTexto(
              etiqueta: 'Tema del apunte',
              controller: _tema,
              hint: 'Ej. Álgebra - Tema 3',
            ),
            const SizedBox(height: 16),
            CampoTexto(
              etiqueta: 'Descripción (opcional)',
              controller: _desc,
              hint: 'Ej. Ejercicios del pizarrón',
              lineas: 3,
            ),
            const SizedBox(height: 16),
            const TextoSeccion('Tipo de apunte'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in TipoApunte.values)
                  ChoiceChip(
                    label: Text(t.etiqueta),
                    selected: _tipo == t,
                    onSelected: (_) => setState(() => _tipo = t),
                  ),
              ],
            ),
            const SizedBox(height: 20),

            // ------------------------------------------------ Archivo
            TextoSeccion(editando != null
                ? 'Archivo (opcional: reemplázalo para crear una versión nueva)'
                : 'Origen del archivo'),
            const SizedBox(height: 8),
            TarjetaOpcion(
              icono: Icons.document_scanner_outlined,
              color: AppColores.primario,
              titulo: 'Escanear páginas con la cámara',
              subtitulo: 'Captura, recorta y ordena; se genera un PDF',
              onTap: _guardando ? null : _escanear,
            ),
            const SizedBox(height: 10),
            TarjetaOpcion(
              icono: Icons.upload_file_outlined,
              color: AppColores.terracota,
              titulo: 'Subir archivo del teléfono',
              subtitulo: 'PDF, JPG, PNG o DOCX · máx. 20 MB',
              onTap: _guardando ? null : _elegir,
            ),
            if (a != null) ...[
              const SizedBox(height: 16),
              const TextoSeccion('Archivo seleccionado'),
              const SizedBox(height: 8),
              TarjetaArchivo(
                nombre: a.nombre,
                detalle:
                    '${plural(a.paginas, 'página', 'páginas')} · ${tamanoLegible(a.tamanoBytes)} · ${a.origen.etiqueta}',
                trailing: IconButton(
                  tooltip: 'Quitar archivo',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _archivo = null),
                ),
              ),
              const SizedBox(height: 8),
              _Validacion(
                  ok: formatoOk,
                  textoOk: 'Formato válido',
                  textoError:
                      'Formato no permitido (usa PDF, JPG, PNG o DOCX)'),
              const SizedBox(height: 4),
              _Validacion(
                  ok: tamanoOk,
                  textoOk: 'Tamaño dentro del límite de 20 MB',
                  textoError: 'El archivo supera el límite de 20 MB'),
            ] else if (editando != null) ...[
              const SizedBox(height: 16),
              const TextoSeccion('Archivo actual'),
              const SizedBox(height: 8),
              TarjetaArchivo(
                nombre: editando.nombreArchivo,
                detalle:
                    'Versión ${editando.version} · ${tamanoLegible(editando.tamanoBytes)} · ${editando.origen.etiqueta}',
              ),
            ],
            if (a != null || editando != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _vistaPrevia,
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text('Vista previa'),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 16),
              MensajeError(_error!),
            ],
            const SizedBox(height: 20),
            if (_guardando) ...[
              const Text('Analizando y guardando el archivo…',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              const LinearProgressIndicator(minHeight: 8),
              const SizedBox(height: 16),
            ],
            BotonAncho(
              texto: editando != null ? 'Guardar cambios' : 'Subir apunte',
              onPressed:
                  (_guardando || !formatoOk || !tamanoOk) ? null : _guardar,
            ),
            if (editando != null) ...[
              const SizedBox(height: 10),
              BotonAncho(
                texto: 'Retirar apunte',
                contorno: true,
                peligro: true,
                onPressed: _guardando ? null : () => _retirar(editando),
              ),
            ],
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _Validacion extends StatelessWidget {
  const _Validacion({
    required this.ok,
    required this.textoOk,
    required this.textoError,
  });

  final bool ok;
  final String textoOk;
  final String textoError;

  @override
  Widget build(BuildContext context) {
    final color = ok ? AppColores.exito : AppColores.error;
    return Row(
      children: [
        Icon(ok ? Icons.check_circle_outline : Icons.error_outline,
            size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(ok ? textoOk : textoError,
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: color)),
        ),
      ],
    );
  }
}

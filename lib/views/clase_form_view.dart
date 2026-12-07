import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/usuario.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import 'clase_detalle_view.dart';

/// Formulario de clase: crear (cualquier usuario) o editar (solo el
/// administrador de la clase). Campos: nombre, grupo, docente y color.
class ClaseFormView extends StatefulWidget {
  const ClaseFormView({super.key, this.claseId});

  /// null = crear clase nueva.
  final String? claseId;

  @override
  State<ClaseFormView> createState() => _ClaseFormViewState();
}

class _ClaseFormViewState extends State<ClaseFormView> {
  final _nombre = TextEditingController();
  final _grupo = TextEditingController();
  Color _color = AppColores.primario;
  String? _docenteId;
  bool _privada = false;
  bool _revisar = false;
  String? _error;

  bool get _editando => widget.claseId != null;

  @override
  void initState() {
    super.initState();
    final store = AppStore.instance;
    final c = widget.claseId == null ? null : store.clasePorId(widget.claseId!);
    if (c != null) {
      _nombre.text = c.nombre;
      _grupo.text = c.grupo;
      _color = c.color;
      _docenteId = c.docenteId;
      _privada = c.privada;
      _revisar = c.revisarApuntes;
    } else {
      _color = AppColores
          .paleta[store.misClases.length % AppColores.paleta.length];
    }
  }

  @override
  void dispose() {
    _nombre.dispose();
    _grupo.dispose();
    super.dispose();
  }

  bool _creando = false;

  Future<void> _guardar() async {
    final store = AppStore.instance;
    if (_editando) {
      final c = store.clasePorId(widget.claseId!);
      if (c == null) return;
      final e = store.editarClase(c,
          nombre: _nombre.text,
          grupo: _grupo.text,
          color: _color,
          docenteId: _docenteId,
          privada: _privada,
          revisarApuntes: _revisar);
      if (e != null) {
        setState(() => _error = e);
        return;
      }
      mostrarMensaje(context, 'Clase actualizada');
      Navigator.of(context).pop();
      return;
    }
    final e = store.validarClase(_nombre.text, _grupo.text);
    if (e != null) {
      setState(() => _error = e);
      return;
    }
    setState(() => _creando = true);
    final r = await store.crearClase(
      nombre: _nombre.text,
      grupo: _grupo.text,
      color: _color,
      docenteId: _docenteId,
      privada: _privada,
      revisarApuntes: _revisar,
    );
    if (!mounted) return;
    final c = r.clase;
    if (c == null) {
      setState(() {
        _creando = false;
        _error = r.error;
      });
      return;
    }
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      settings: const RouteSettings(name: 'clase'),
      builder: (_) => ClaseDetalleView(claseId: c.id, mostrarCodigo: true),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final clase =
        _editando ? store.clasePorId(widget.claseId!) : null;
    if (_editando && (clase == null || !store.puedeEditarClase(clase))) {
      return const PaginaNoDisponible(
          titulo: 'Editar clase',
          texto: 'Solo el administrador de la clase puede editar sus datos.');
    }
    final yo = store.usuarioActual!;
    final List<Usuario> candidatos = clase == null
        ? [yo]
        : [
            for (final m in store.miembrosDe(clase))
              if (store.usuarioPorId(m.usuarioId) case final u?) u,
          ];
    // Si el docente ya no es miembro, se sigue mostrando para no perderlo.
    if (_docenteId != null && !candidatos.any((u) => u.id == _docenteId)) {
      final d = store.usuarioPorId(_docenteId!);
      if (d != null) candidatos.add(d);
    }
    final docenteValido = candidatos.any((u) => u.id == _docenteId)
        ? _docenteId
        : null;

    return PaginaSecundaria(
      titulo: _editando ? 'Editar clase' : 'Crear clase',
      desplazable: true,
      cuerpo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!_editando) ...[
            const TextoSuave(
                'Serás el administrador de la clase. Al crearla se genera un código para invitar a otros miembros.'),
            const SizedBox(height: 16),
          ],
          CampoTexto(
              etiqueta: 'Nombre de la clase',
              controller: _nombre,
              hint: 'Ej. Programación Móvil'),
          const SizedBox(height: 16),
          CampoTexto(
              etiqueta: 'Grupo', controller: _grupo, hint: 'Ej. GTID244'),
          const SizedBox(height: 16),
          const TextoSeccion('Docente'),
          const SizedBox(height: 6),
          DropdownButtonFormField<String?>(
            initialValue: docenteValido,
            items: [
              const DropdownMenuItem<String?>(
                  value: null, child: Text('Sin asignar')),
              for (final u in candidatos)
                DropdownMenuItem<String?>(
                  value: u.id,
                  child: Text(u.id == yo.id ? '${u.nombre} (yo)' : u.nombre),
                ),
            ],
            onChanged: (v) => setState(() => _docenteId = v),
          ),
          const SizedBox(height: 6),
          const TextoSuave(
              'El docente es una cuenta de Notly. Si aún no está en la clase, invítalo y asígnalo después.'),
          const SizedBox(height: 16),
          const TextoSeccion('Color'),
          const SizedBox(height: 8),
          SelectorColor(
              valor: _color, onChanged: (c) => setState(() => _color = c)),
          const SizedBox(height: 20),
          const TextoSeccion('Tipo de clase'),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                    value: false,
                    icon: Icon(Icons.public),
                    label: Text('Pública')),
                ButtonSegment(
                    value: true,
                    icon: Icon(Icons.lock_outline),
                    label: Text('Privada')),
              ],
              selected: {_privada},
              onSelectionChanged: (s) => setState(() => _privada = s.first),
            ),
          ),
          const SizedBox(height: 6),
          TextoSuave(_privada
              ? 'Privada: quien tenga el código envía una solicitud y la administración la aprueba.'
              : 'Pública: cualquier persona entra al instante con el código.'),
          if (_error != null) ...[
            const SizedBox(height: 12),
            MensajeError(_error!),
          ],
          const SizedBox(height: 20),
          BotonAncho(
              texto: _editando
                  ? 'Guardar cambios'
                  : _creando
                      ? 'Creando…'
                      : 'Crear clase',
              onPressed: _creando ? null : _guardar),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

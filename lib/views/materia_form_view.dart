import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';

/// Formulario de materia: nombre, docente, grupo y color.
/// Solo los roles autorizados de la clase (administrador o moderador).
class MateriaFormView extends StatefulWidget {
  const MateriaFormView({super.key, required this.claseId, this.materiaId});

  final String claseId;

  /// null = nueva materia.
  final String? materiaId;

  @override
  State<MateriaFormView> createState() => _MateriaFormViewState();
}

class _MateriaFormViewState extends State<MateriaFormView> {
  final _nombre = TextEditingController();
  final _docente = TextEditingController();
  final _grupo = TextEditingController();
  Color _color = AppColores.primario;
  bool _esUnidad = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final store = AppStore.instance;
    final m =
        widget.materiaId == null ? null : store.materiaPorId(widget.materiaId!);
    final c = store.clasePorId(widget.claseId);
    if (m != null) {
      _nombre.text = m.nombre;
      _docente.text = m.docente;
      _grupo.text = m.grupo;
      _color = m.color;
      _esUnidad = m.esUnidad;
    } else if (c != null) {
      _docente.text =
          c.docenteId == null ? '' : store.nombreUsuario(c.docenteId);
      _grupo.text = c.grupo;
      _color = c.color;
    }
  }

  @override
  void dispose() {
    _nombre.dispose();
    _docente.dispose();
    _grupo.dispose();
    super.dispose();
  }

  void _guardar() {
    final store = AppStore.instance;
    final existente =
        widget.materiaId == null ? null : store.materiaPorId(widget.materiaId!);
    final e = store.guardarMateria(
      existente: existente,
      claseId: widget.claseId,
      nombre: _nombre.text,
      docente: _docente.text,
      grupo: _grupo.text,
      color: _color,
      esUnidad: _esUnidad,
    );
    if (e != null) {
      setState(() => _error = e);
      return;
    }
    mostrarMensaje(
        context, existente == null ? '${_esUnidad ? 'Unidad' : 'Materia'} agregada' : 'Cambios guardados');
    Navigator.of(context).pop(_nombre.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final c = store.clasePorId(widget.claseId);
    if (c == null || !store.puedeGestionarClase(c)) {
      return const PaginaNoDisponible(
          titulo: 'Materia',
          texto:
              'Solo el administrador o un moderador de la clase puede gestionar materias.');
    }
    final editando = widget.materiaId != null;

    return PaginaSecundaria(
      titulo: editando ? 'Editar materia' : 'Nueva materia o unidad',
      desplazable: true,
      cuerpo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextoSuave('Clase: ${c.nombre}'),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                    value: false,
                    icon: Icon(Icons.menu_book_outlined),
                    label: Text('Materia')),
                ButtonSegment(
                    value: true,
                    icon: Icon(Icons.folder_outlined),
                    label: Text('Unidad')),
              ],
              selected: {_esUnidad},
              onSelectionChanged: (s) => setState(() => _esUnidad = s.first),
            ),
          ),
          const SizedBox(height: 16),
          CampoTexto(
            etiqueta: 'Nombre',
            controller: _nombre,
            hint: _esUnidad ? 'Ej. Unidad 2 · Interfaces' : 'Ej. Matemáticas',
          ),
          const SizedBox(height: 16),
          CampoTexto(
            etiqueta: 'Docente (opcional)',
            controller: _docente,
            hint: 'Quién imparte esta materia',
          ),
          const SizedBox(height: 16),
          CampoTexto(
            etiqueta: 'Grupo (opcional)',
            controller: _grupo,
            hint: 'Si es distinto al de la clase',
          ),
          const SizedBox(height: 16),
          const TextoSeccion('Color'),
          const SizedBox(height: 8),
          SelectorColor(
              valor: _color, onChanged: (v) => setState(() => _color = v)),
          if (_error != null) ...[
            const SizedBox(height: 16),
            MensajeError(_error!),
          ],
          const SizedBox(height: 24),
          BotonAncho(
              texto: editando ? 'Guardar cambios' : 'Agregar',
              onPressed: _guardar),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/materia.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/menu_inferior.dart';
import 'materia_form_view.dart';
import 'navegacion.dart';

/// Apuntes de una materia, con las acciones de administración.
class MateriaView extends StatelessWidget {
  const MateriaView({super.key, required this.materiaId});

  final String materiaId;

  Future<void> _reasignar(BuildContext context, Materia m) async {
    final store = AppStore.instance;
    final destinos =
        store.materiasDe(m.claseId).where((x) => x.id != m.id).toList();
    if (destinos.isEmpty) {
      mostrarMensaje(context, 'No hay otra materia a la cual mover los apuntes');
      return;
    }
    final destino = await showDialog<Materia>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Mover apuntes a…'),
        children: [
          for (final d in destinos)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, d),
              child: Text(d.nombre),
            ),
        ],
      ),
    );
    if (destino == null || !context.mounted) return;
    final e = store.reasignarApuntes(m, destino.id);
    mostrarMensaje(context, e ?? 'Apuntes movidos a ${destino.nombre}');
  }

  Future<void> _eliminar(BuildContext context, Materia m) async {
    final store = AppStore.instance;
    final ok = await confirmar(context,
        titulo: 'Eliminar ${m.tipo.toLowerCase()}',
        mensaje: '¿Eliminar "${m.nombre}"?',
        textoAccion: 'Eliminar',
        peligro: true);
    if (!ok || !context.mounted) return;
    final e = store.eliminarMateria(m);
    if (e != null) {
      mostrarMensaje(context, e);
    } else {
      Navigator.of(context).pop();
      mostrarMensaje(context, 'Materia eliminada');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final m = store.materiaPorId(materiaId);
        final c = m == null ? null : store.clasePorId(m.claseId);
        if (m == null || c == null) {
          return const PaginaNoDisponible(
              titulo: 'Materia', texto: 'Esta materia ya no existe.');
        }
        if (!store.esMiembro(c) && !store.puedeAdministrarEnModeracion(c)) {
          return const PaginaNoDisponible(
              titulo: 'Materia',
              texto: 'Solo los miembros de la clase pueden verla.');
        }
        final gestiona = store.puedeGestionarClase(c);
        final apuntes = store.apuntesDeMateria(m.id);
        final total = store.apuntesEnMateria(m.id);

        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Encabezado(
                    titulo: m.nombre,
                    tamano: 19,
                    acciones: [
                      if (gestiona)
                        PopupMenuButton<String>(
                          tooltip: 'Opciones de la materia',
                          onSelected: (v) {
                            switch (v) {
                              case 'editar':
                                ir<void>(
                                    context,
                                    MateriaFormView(
                                        claseId: c.id, materiaId: m.id));
                              case 'archivar':
                                store.archivarMateria(m,
                                    archivar: !m.archivada);
                                mostrarMensaje(
                                    context,
                                    m.archivada
                                        ? 'Materia archivada: ya no aparece al subir apuntes'
                                        : 'Materia restaurada');
                              case 'reasignar':
                                _reasignar(context, m);
                              case 'eliminar':
                                _eliminar(context, m);
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                                value: 'editar',
                                child: ListTile(
                                    leading: Icon(Icons.edit_outlined),
                                    title: Text('Editar'))),
                            PopupMenuItem(
                                value: 'archivar',
                                child: ListTile(
                                    leading: Icon(m.archivada
                                        ? Icons.unarchive_outlined
                                        : Icons.archive_outlined),
                                    title: Text(m.archivada
                                        ? 'Restaurar'
                                        : 'Archivar'))),
                            if (total > 0)
                              const PopupMenuItem(
                                  value: 'reasignar',
                                  child: ListTile(
                                      leading: Icon(Icons.drive_file_move_outline),
                                      title: Text('Mover sus apuntes'))),
                            const PopupMenuItem(
                                value: 'eliminar',
                                child: ListTile(
                                    leading: Icon(Icons.delete_outline,
                                        color: AppColores.error),
                                    title: Text('Eliminar',
                                        style: TextStyle(
                                            color: AppColores.error)))),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    [
                      m.tipo,
                      c.nombre,
                      if (m.docente.isNotEmpty) 'Doc. ${m.docente}',
                      if (m.grupo.isNotEmpty) 'Grupo ${m.grupo}',
                    ].join(' · '),
                    style: const TextStyle(
                        fontSize: 13, color: AppColores.textoSuave),
                  ),
                  if (m.archivada) ...[
                    const SizedBox(height: 10),
                    const Aviso(
                        'Archivada: se conservan sus apuntes, pero ya no se pueden subir nuevos aquí.',
                        color: AppColores.aviso,
                        icono: Icons.archive_outlined),
                  ],
                  if (gestiona && total > 0) ...[
                    const SizedBox(height: 10),
                    const TextoSuave(
                        'Regla: una materia con apuntes no se elimina; archívala o mueve sus apuntes a otra.'),
                  ],
                  const SizedBox(height: 12),
                  Expanded(
                    child: apuntes.isEmpty
                        ? const EstadoVacio('Aún no hay apuntes aquí',
                            icono: Icons.description_outlined)
                        : ListView.separated(
                            padding: const EdgeInsets.only(bottom: 88),
                            itemCount: apuntes.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, i) => TarjetaApunte(
                              apunte: apuntes[i],
                              onTap: () => abrirApunte(context, apuntes[i]),
                              onDescargar: () =>
                                  descargarApunte(context, apuntes[i]),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
          floatingActionButton: (!m.archivada &&
                  !c.archivada &&
                  store.esMiembro(c))
              ? FloatingActionButton.extended(
                  heroTag: 'subir-materia',
                  onPressed: () => abrirSubirApunte(context,
                      claseId: c.id, materiaId: m.id),
                  icon: const Icon(Icons.add),
                  label: const Text('Subir apunte'),
                )
              : null,
          bottomNavigationBar: const MenuInferior(),
        );
      },
    );
  }
}

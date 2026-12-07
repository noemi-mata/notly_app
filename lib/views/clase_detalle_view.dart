import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/clase.dart';
import '../modelos/materia.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';
import '../widgets/menu_inferior.dart';
import 'clase_form_view.dart';
import 'codigo_clase.dart';
import 'materia_form_view.dart';
import 'materia_view.dart';
import 'miembros_view.dart';
import 'navegacion.dart';
import 'revision_apuntes_view.dart';
import 'solicitudes_view.dart';

/// Detalle de clase: materias, miembros y apuntes compartidos.
class ClaseDetalleView extends StatefulWidget {
  const ClaseDetalleView(
      {super.key, required this.claseId, this.mostrarCodigo = false});

  final String claseId;

  /// Al crear la clase se muestra su código de invitación.
  final bool mostrarCodigo;

  @override
  State<ClaseDetalleView> createState() => _ClaseDetalleViewState();
}

class _ClaseDetalleViewState extends State<ClaseDetalleView> {
  @override
  void initState() {
    super.initState();
    if (widget.mostrarCodigo) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = AppStore.instance.clasePorId(widget.claseId);
        if (c != null && mounted) {
          mostrarMensaje(context, 'Clase creada. Comparte el código para invitar');
          mostrarCodigoClase(context, c);
        }
      });
    }
  }

  Future<void> _opcion(String v, Clase c) async {
    final store = AppStore.instance;
    final nav = Navigator.of(context);
    switch (v) {
      case 'codigo':
        mostrarCodigoClase(context, c);
      case 'editar':
        ir<void>(context, ClaseFormView(claseId: c.id));
      case 'solicitudes':
        ir<void>(context, SolicitudesView(claseId: c.id));
      case 'miembros':
        ir<void>(context, MiembrosView(claseId: c.id));
      case 'ocultar':
        store.alternarOculta(c);
        mostrarMensaje(context,
            store.estaOculta(c) ? 'Clase oculta de tu lista' : 'Clase visible');
      case 'salir':
        final okSalir = await confirmar(context,
            titulo: 'Salir de la clase',
            mensaje:
                'Dejarás de ver los apuntes de "${c.nombre}". Tus apuntes se conservan en la clase.',
            textoAccion: 'Salir',
            peligro: true);
        if (!okSalir || !mounted) return;
        final eSalir = store.salirDeClase(c);
        if (eSalir != null) {
          mostrarMensaje(context, eSalir);
        } else {
          nav.popUntil((r) => r.isFirst);
        }
      case 'eliminar':
        final okEliminar = await confirmar(context,
            titulo: 'Eliminar clase',
            mensaje:
                'La clase dejará de verse para todos sus miembros. Por seguridad se conserva su historial (apuntes, reportes y bitácora) mediante baja lógica. ¿Continuar?',
            textoAccion: 'Eliminar',
            peligro: true);
        if (!okEliminar || !mounted) return;
        final eEliminar = store.eliminarClase(c);
        if (eEliminar != null) {
          mostrarMensaje(context, eEliminar);
        } else {
          nav.popUntil((r) => r.isFirst);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final c = store.clasePorId(widget.claseId);
        if (c == null ||
            (c.eliminada && !store.puedeAdministrarEnModeracion(c))) {
          return const PaginaNoDisponible(
              titulo: 'Clase', texto: 'Esta clase ya no existe.');
        }
        if (!store.esMiembro(c) && !store.puedeAdministrarEnModeracion(c)) {
          return const PaginaNoDisponible(
              titulo: 'Clase',
              texto: 'Solo los miembros de la clase pueden ver su contenido.');
        }

        final rol = store.rolEn(c);
        final gestiona = store.puedeGestionarClase(c);
        final edita = store.puedeEditarClase(c);
        final apuntes = store.apuntesDeClase(c.id);
        final materias = store.materiasDe(c.id);
        final miembros = store.miembrosDe(c);
        final porRevisar = store.apuntesPendientes
            .where((a) => a.claseId == c.id)
            .length;
        final solicitudes = store.solicitudesPendientesDe(c).length;
        final puedeSubir = rol != null && !c.eliminada;

        return DefaultTabController(
          length: 3,
          child: Scaffold(
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Encabezado(
                      titulo: c.nombre,
                      tamano: 19,
                      acciones: [
                        PopupMenuButton<String>(
                          tooltip: 'Opciones de la clase',
                          onSelected: (v) => _opcion(v, c),
                          itemBuilder: (_) => [
                            if (store.puedeVerCodigo(c))
                              _item('codigo', Icons.vpn_key_outlined,
                                  'Código de invitación'),
                            if (edita)
                              _item('editar', Icons.edit_outlined,
                                  'Editar clase'),
                            if (gestiona && c.privada)
                              _item('solicitudes', Icons.how_to_reg_outlined,
                                  'Solicitudes ($solicitudes)'),
                            _item('miembros', Icons.people_outline,
                                'Miembros'),
                            if (rol != null)
                              _item(
                                  'ocultar',
                                  store.estaOculta(c)
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  store.estaOculta(c)
                                      ? 'Mostrar en mi lista'
                                      : 'Ocultar de mi lista'),
                            if (rol != null)
                              _item('salir', Icons.logout,
                                  'Salir de la clase'),
                            if (edita || store.puedeAdministrarEnModeracion(c))
                              _item('eliminar', Icons.delete_outline,
                                  'Eliminar clase',
                                  peligro: true),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                              color: c.color, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Grupo ${c.grupo} · ${c.docenteId == null ? 'Sin docente asignado' : 'Doc. ${store.nombreUsuario(c.docenteId)}'}',
                            style: const TextStyle(
                                fontSize: 13, color: AppColores.textoSuave),
                          ),
                        ),
                        if (rol != null)
                          Etiqueta('Tu rol: ${rol.etiqueta}',
                              color: rol == RolClase.miembro
                                  ? AppColores.textoSuave
                                  : AppColores.morado),
                      ],
                    ),
                    if (c.eliminada) ...[
                      const SizedBox(height: 10),
                      const Aviso('Clase eliminada (baja lógica). Vista de moderación.',
                          color: AppColores.error, icono: Icons.delete_outline),
                    ],
                    if (gestiona && solicitudes > 0) ...[
                      const SizedBox(height: 10),
                      Aviso(
                        '${plural(solicitudes, 'solicitud', 'solicitudes')} para entrar',
                        color: AppColores.morado,
                        icono: Icons.how_to_reg_outlined,
                        accion: 'Revisar',
                        onAccion: () => _opcion('solicitudes', c),
                      ),
                    ],
                    if (gestiona && porRevisar > 0) ...[
                      const SizedBox(height: 10),
                      Aviso(
                        '${plural(porRevisar, 'apunte pendiente', 'apuntes pendientes')} de revisión',
                        color: AppColores.aviso,
                        icono: Icons.rate_review_outlined,
                        accion: 'Revisar',
                        onAccion: () => ir<void>(
                            context, RevisionApuntesView(claseId: c.id)),
                      ),
                    ],
                    const SizedBox(height: 8),
                    TabBar(
                      labelStyle: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 13),
                      tabs: [
                        Tab(text: 'Apuntes (${apuntes.length})'),
                        Tab(text: 'Materias (${materias.length})'),
                        Tab(text: 'Miembros (${miembros.length})'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _TabApuntes(claseId: c.id),
                          _TabMaterias(clase: c),
                          ListaMiembros(claseId: c.id),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            floatingActionButton: puedeSubir
                ? FloatingActionButton.extended(
                    heroTag: 'subir-clase',
                    onPressed: () =>
                        abrirSubirApunte(context, claseId: c.id),
                    icon: const Icon(Icons.add),
                    label: const Text('Subir apunte'),
                  )
                : null,
            bottomNavigationBar: const MenuInferior(),
          ),
        );
      },
    );
  }

  PopupMenuItem<String> _item(String valor, IconData icono, String texto,
      {bool peligro = false}) {
    final color = peligro ? AppColores.error : null;
    return PopupMenuItem<String>(
      value: valor,
      child: Row(
        children: [
          Icon(icono, color: color),
          const SizedBox(width: 12),
          Text(texto, style: TextStyle(color: color)),
        ],
      ),
    );
  }
}

class _TabApuntes extends StatefulWidget {
  const _TabApuntes({required this.claseId});

  final String claseId;

  @override
  State<_TabApuntes> createState() => _TabApuntesState();
}

class _TabApuntesState extends State<_TabApuntes>
    with AutomaticKeepAliveClientMixin {
  final _buscar = TextEditingController();
  Materia? _materia;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _buscar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final store = AppStore.instance;
    final materias = store.materiasDe(widget.claseId);
    if (_materia != null && !materias.contains(_materia)) _materia = null;
    final q = _buscar.text.trim().toLowerCase();
    final apuntes = store.apuntesDeClase(widget.claseId).where((a) {
      final okMateria = _materia == null || a.materiaId == _materia!.id;
      final okTexto = q.isEmpty ||
          a.tema.toLowerCase().contains(q) ||
          store.nombreUsuario(a.autorId).toLowerCase().contains(q);
      return okMateria && okTexto;
    }).toList();

    return Column(
      children: [
        CampoBusqueda(
          controller: _buscar,
          hint: 'Buscar por tema o autor…',
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        FiltroChips<Materia>(
          opciones: materias,
          valor: _materia,
          etiqueta: (m) => m.nombre,
          textoTodos: 'Todas',
          onChanged: (m) => setState(() => _materia = m),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: apuntes.isEmpty
              ? EstadoVacio(
                  store.apuntesDeClase(widget.claseId).isEmpty
                      ? 'Aún no hay apuntes en esta clase. ¡Sé el primero en compartir!'
                      : 'No hay apuntes que coincidan con tu búsqueda',
                  icono: Icons.description_outlined)
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: apuntes.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final a = apuntes[i];
                    return TarjetaApunte(
                      apunte: a,
                      onTap: () => abrirApunte(context, a),
                      onDescargar: () => descargarApunte(context, a),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _TabMaterias extends StatefulWidget {
  const _TabMaterias({required this.clase});

  final Clase clase;

  @override
  State<_TabMaterias> createState() => _TabMateriasState();
}

class _TabMateriasState extends State<_TabMaterias> {
  bool _verArchivadas = false;

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final c = widget.clase;
    final gestiona = store.puedeGestionarClase(c) ||
        store.puedeAdministrarEnModeracion(c);
    final materias =
        store.materiasDe(c.id, incluirArchivadas: _verArchivadas && gestiona);

    return ListView(
      padding: const EdgeInsets.only(bottom: 88),
      children: [
        if (gestiona) ...[
          BotonAncho(
            texto: 'Agregar materia o unidad',
            icono: Icons.add,
            contorno: true,
            onPressed: () =>
                ir<void>(context, MateriaFormView(claseId: c.id)),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _verArchivadas,
            onChanged: (v) => setState(() => _verArchivadas = v),
            title: const Text('Mostrar archivadas',
                style: TextStyle(fontSize: 14)),
          ),
        ],
        if (materias.isEmpty)
          EstadoVacio(
              gestiona
                  ? 'Agrega la primera materia o unidad para organizar los apuntes.'
                  : 'Esta clase aún no tiene materias ni unidades.',
              icono: Icons.folder_open_outlined),
        for (final m in materias) ...[
          TarjetaBase(
            onTap: () => ir<void>(context, MateriaView(materiaId: m.id)),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                      color: m.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12)),
                  child: Icon(
                      m.esUnidad
                          ? Icons.folder_outlined
                          : Icons.menu_book_outlined,
                      color: m.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.nombre,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        [
                          m.tipo,
                          if (m.docente.isNotEmpty) m.docente,
                          if (m.grupo.isNotEmpty) 'Grupo ${m.grupo}',
                        ].join(' · '),
                        style: const TextStyle(
                            fontSize: 12, color: AppColores.textoSuave),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                              plural(store.apuntesDeMateria(m.id).length,
                                  'apunte', 'apuntes'),
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: m.color)),
                          if (m.archivada) ...[
                            const SizedBox(width: 8),
                            const Etiqueta('Archivada',
                                color: AppColores.aviso),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right,
                    color: AppColores.textoSuave),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

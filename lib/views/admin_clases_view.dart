import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/apunte.dart';
import '../modelos/clase.dart';
import '../modelos/reporte.dart';
import '../modelos/solicitud.dart';
import '../modelos/usuario.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';
import 'navegacion.dart';
import 'reporte_detalle_view.dart';

enum _EstadoClase { activas, eliminadas }

extension _EstadoClaseX on _EstadoClase {
  String get etiqueta => switch (this) {
        _EstadoClase.activas => 'Activas',
        _EstadoClase.eliminadas => 'Eliminadas',
      };

  bool incluye(Clase c) => switch (this) {
        _EstadoClase.activas => !c.eliminada,
        _EstadoClase.eliminadas => c.eliminada,
      };
}

/// Filtra clases por nombre, grupo o creador.
List<Clase> filtrarClases(List<Clase> clases, String texto) {
  final store = AppStore.instance;
  final q = texto.trim().toLowerCase();
  if (q.isEmpty) return clases;
  return clases
      .where((c) =>
          c.nombre.toLowerCase().contains(q) ||
          c.grupo.toLowerCase().contains(q) ||
          store.nombreUsuario(c.creadorId).toLowerCase().contains(q))
      .toList();
}

/// Administrar clases (moderación).
/// - Administrador: todas las clases creadas por todos los usuarios.
/// - Moderador: solo las clases visibles que el administrador le asignó.
class AdminClasesView extends StatefulWidget {
  const AdminClasesView({super.key, this.comoPestana = false});

  /// true = se muestra como pestaña "Clases" del menú de moderación.
  final bool comoPestana;

  @override
  State<AdminClasesView> createState() => _AdminClasesViewState();
}

class _AdminClasesViewState extends State<AdminClasesView> {
  final _buscar = TextEditingController();
  _EstadoClase? _estado = _EstadoClase.activas;
  bool _conReportes = false;

  @override
  void dispose() {
    _buscar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        if (!store.enModeracion) {
          return const PaginaNoDisponible(
              titulo: 'Administrar clases',
              texto: 'Solo moderación puede administrar clases.');
        }
        final todas = store.clasesAdministrables;
        final lista = filtrarClases(todas, _buscar.text).where((c) {
          final pendientes = store
              .reportesDeClase(c.id)
              .where((r) => r.estado == EstadoReporte.pendiente)
              .length;
          return (_estado == null || _estado!.incluye(c)) &&
              (!_conReportes || pendientes > 0);
        }).toList();

        final contenido = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RejillaMetricas(metricas: [
              MetricaCard(
                  valor: '${todas.where((c) => !c.eliminada).length}',
                  etiqueta: store.esAdministrador
                      ? 'Clases activas'
                      : 'Clases asignadas',
                  color: AppColores.exito),
              MetricaCard(
                  valor:
                      '${todas.where((c) => store.reportesDeClase(c.id).any((r) => r.estado == EstadoReporte.pendiente)).length}',
                  etiqueta: 'Con reportes pendientes',
                  color: AppColores.aviso),
            ]),
            const SizedBox(height: 12),
            CampoBusqueda(
              controller: _buscar,
              hint: 'Buscar por clase, grupo o creador…',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            if (store.esAdministrador)
              FiltroChips<_EstadoClase>(
                opciones: _EstadoClase.values,
                valor: _estado,
                etiqueta: (e) => e.etiqueta,
                textoTodos: 'Todas',
                onChanged: (e) => setState(() => _estado = e),
              ),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              value: _conReportes,
              onChanged: (v) => setState(() => _conReportes = v),
              title: const Text('Solo con reportes pendientes'),
            ),
            Text(plural(lista.length, 'clase', 'clases'),
                style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColores.textoSuave)),
            const SizedBox(height: 8),
            Expanded(
              child: lista.isEmpty
                  ? EstadoVacio(
                      todas.isEmpty && !store.esAdministrador
                          ? 'El administrador aún no te asigna clases para moderar.'
                          : 'Ninguna clase coincide',
                      icono: Icons.menu_book_outlined)
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: lista.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) =>
                          TarjetaMonitoreo(clase: lista[i]),
                    ),
            ),
          ],
        );

        if (widget.comoPestana) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const TituloPagina('Clases'),
              TextoSuave(store.esAdministrador
                  ? 'Como administrador ves todas las clases creadas por los usuarios.'
                  : 'Como moderador ves solo las clases que el administrador te asignó.'),
              const SizedBox(height: 12),
              Expanded(child: contenido),
            ],
          );
        }
        return PaginaSecundaria(titulo: 'Administrar clases', cuerpo: contenido);
      },
    );
  }
}

/// Tarjeta de una clase para monitoreo (también se usa en el Panel).
class TarjetaMonitoreo extends StatelessWidget {
  const TarjetaMonitoreo({super.key, required this.clase});

  final Clase clase;

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final c = clase;
    final miembros = store.miembrosDe(c).length;
    final apuntes = store
        .apuntesTotalesDe(c.id)
        .where((a) => a.estado != EstadoApunte.retirado)
        .length;
    final pendientes = store
        .reportesDeClase(c.id)
        .where((r) => r.estado == EstadoReporte.pendiente)
        .length;
    final moderadores = store.moderadoresDeClase(c.id).length;

    return TarjetaBase(
      borde: pendientes > 0 ? AppColores.aviso : null,
      onTap: () => ir<void>(context, AdminClaseDetalleView(claseId: c.id)),
      child: Row(
        children: [
          AvatarCuadrado(
              texto: c.iniciales,
              color: c.eliminada ? AppColores.textoSuave : c.color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.nombre,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                    'Grupo ${c.grupo} · Creada por ${store.nombreUsuario(c.creadorId)}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColores.textoSuave)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Etiqueta(plural(miembros, 'miembro', 'miembros'),
                        icono: Icons.people_outline),
                    Etiqueta(plural(apuntes, 'apunte', 'apuntes'),
                        icono: Icons.description_outlined,
                        color: AppColores.primario),
                    if (pendientes > 0)
                      Etiqueta(plural(pendientes, 'reporte', 'reportes'),
                          icono: Icons.flag_outlined,
                          color: AppColores.aviso),
                    if (store.esAdministrador)
                      Etiqueta(
                          moderadores == 0
                              ? 'Sin moderador'
                              : plural(moderadores, 'moderador', 'moderadores'),
                          icono: Icons.shield_outlined,
                          color: moderadores == 0
                              ? AppColores.error
                              : AppColores.morado),
                    if (c.privada)
                      const Etiqueta('Privada', icono: Icons.lock_outline),
                    if (c.eliminada)
                      const Etiqueta('Eliminada', color: AppColores.error),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColores.textoSuave),
        ],
      ),
    );
  }
}

/// Monitoreo y administración de una clase.
class AdminClaseDetalleView extends StatelessWidget {
  const AdminClaseDetalleView({super.key, required this.claseId});

  final String claseId;

  Future<void> _accion(BuildContext context, String v, Clase c) async {
    final store = AppStore.instance;
    switch (v) {
      case 'abrir':
        abrirClase(context, c);
      case 'eliminar':
        final okE = await confirmar(context,
            titulo: 'Eliminar clase',
            mensaje:
                'Baja lógica: deja de verse para sus miembros y se conserva el historial.',
            textoAccion: 'Eliminar',
            peligro: true);
        if (!okE || !context.mounted) return;
        final eE = store.eliminarClase(c);
        mostrarMensaje(context, eE ?? 'Clase eliminada');
      case 'restaurar':
        final eR = store.restaurarClaseEliminada(c);
        mostrarMensaje(context, eR ?? 'Clase restaurada');
      case 'renovar':
        final okRen = await confirmar(context,
            titulo: 'Renovar código',
            mensaje: 'Se crea un código nuevo y el actual deja de funcionar.',
            textoAccion: 'Renovar');
        if (!okRen || !context.mounted) return;
        store.renovarCodigo(c);
        mostrarMensaje(context, 'Nuevo código: ${c.codigo}');
      case 'revocar':
        final okRev = await confirmar(context,
            titulo: 'Revocar código',
            mensaje: 'Nadie podrá unirse con el código hasta que se renueve.',
            textoAccion: 'Revocar',
            peligro: true);
        if (!okRev || !context.mounted) return;
        store.revocarCodigo(c);
        mostrarMensaje(context, 'Código revocado');
      case 'moderadores':
        await elegirModeradores(context, c);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final c = store.clasePorId(claseId);
        if (c == null || !store.puedeAdministrarEnModeracion(c)) {
          return const PaginaNoDisponible(
              titulo: 'Clase',
              texto:
                  'Solo puedes administrar las clases que el administrador te asignó.');
        }
        final esAdmin = store.esAdministrador;
        final miembros = store.miembrosDe(c);
        final porRol = {
          for (final r in RolClase.values)
            r: miembros.where((m) => m.rol == r).length,
        };
        final materias = store.materiasDe(c.id, incluirArchivadas: true);
        final apuntes = store.apuntesTotalesDe(c.id);
        final porEstado = {
          for (final e in EstadoApunte.values)
            e: apuntes.where((a) => a.estado == e).length,
        };
        final reportes = store.reportesDeClase(c.id);
        final pendientes =
            reportes.where((r) => r.estado == EstadoReporte.pendiente).length;
        final solicitudes = store.solicitudes
            .where((s) =>
                s.claseId == c.id && s.estado == EstadoSolicitud.pendiente)
            .length;
        final moderadores = store.moderadoresDeClase(c.id);
        final ultima = apuntes.isEmpty ? null : apuntes.first.fecha;

        final estadoCodigo = !c.codigoActivo
            ? 'Revocado'
            : c.codigoVigente
                ? 'Vigente hasta ${fechaCorta(c.codigoVenceEn)}'
                : 'Vencido';

        return PaginaSecundaria(
          titulo: c.nombre,
          tamanoTitulo: 19,
          desplazable: true,
          acciones: [
            PopupMenuButton<String>(
              tooltip: 'Acciones',
              onSelected: (v) => _accion(context, v, c),
              itemBuilder: (_) => [
                if (!c.eliminada)
                  const PopupMenuItem(
                      value: 'abrir',
                      child: ListTile(
                          leading: Icon(Icons.open_in_new),
                          title: Text('Ver como en la app'))),
                if (esAdmin && !c.eliminada)
                  const PopupMenuItem(
                      value: 'moderadores',
                      child: ListTile(
                          leading: Icon(Icons.shield_outlined),
                          title: Text('Asignar moderadores'))),
                if (!c.eliminada)
                  const PopupMenuItem(
                      value: 'renovar',
                      child: ListTile(
                          leading: Icon(Icons.autorenew),
                          title: Text('Renovar código'))),
                if (!c.eliminada && c.codigoActivo)
                  const PopupMenuItem(
                      value: 'revocar',
                      child: ListTile(
                          leading: Icon(Icons.block),
                          title: Text('Revocar código'))),
                if (!c.eliminada)
                  const PopupMenuItem(
                      value: 'eliminar',
                      child: ListTile(
                          leading: Icon(Icons.delete_outline,
                              color: AppColores.error),
                          title: Text('Eliminar',
                              style: TextStyle(color: AppColores.error)))),
                if (esAdmin && c.eliminada)
                  const PopupMenuItem(
                      value: 'restaurar',
                      child: ListTile(
                          leading: Icon(Icons.restore),
                          title: Text('Restaurar clase eliminada'))),
              ],
            ),
          ],
          cuerpo: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(spacing: 6, runSpacing: 4, children: [
                Etiqueta(c.eliminada ? 'Eliminada' : 'Activa',
                    color: c.eliminada ? AppColores.error : AppColores.exito),
                Etiqueta(c.privada ? 'Privada' : 'Pública',
                    icono: c.privada ? Icons.lock_outline : Icons.public),
              ]),
              const SizedBox(height: 14),
              RejillaMetricas(metricas: [
                MetricaCard(valor: '${miembros.length}', etiqueta: 'Miembros'),
                MetricaCard(
                    valor: '${porEstado[EstadoApunte.publicado]}',
                    etiqueta: 'Apuntes publicados',
                    color: AppColores.exito),
                MetricaCard(
                    valor: '$pendientes',
                    etiqueta: 'Reportes pendientes',
                    color: AppColores.aviso),
                MetricaCard(
                    valor: '${store.descargasDeClase(c.id)}',
                    etiqueta: 'Mis descargas aquí',
                    color: AppColores.morado),
              ]),
              const SizedBox(height: 16),

              const TituloBloque('Información'),
              TarjetaBase(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FilaDato('Grupo', c.grupo),
                    FilaDato('Creada por', store.nombreUsuario(c.creadorId)),
                    FilaDato(
                        'Docente',
                        c.docenteId == null
                            ? 'Sin asignar'
                            : store.nombreUsuario(c.docenteId)),
                    FilaDato('Creada el', fechaCorta(c.creadaEn)),
                    if (c.eliminadaEn != null)
                      FilaDato('Eliminada el', fechaCorta(c.eliminadaEn!)),
                    FilaDato('Código', '${c.codigo} · $estadoCodigo'),
                    FilaDato('Último apunte',
                        ultima == null ? 'Sin apuntes' : hace(ultima)),
                    FilaDato('Solicitudes', '$solicitudes pendientes'),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              TituloBloque('Moderadores asignados (${moderadores.length})',
                  accion: esAdmin && !c.eliminada ? 'Asignar' : null,
                  onAccion: () => elegirModeradores(context, c)),
              if (moderadores.isEmpty)
                TextoSuave(esAdmin
                    ? 'Nadie modera esta clase todavía. Asigna un moderador.'
                    : 'Solo tú la moderas.')
              else
                for (final m in moderadores)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.shield_outlined,
                            size: 18, color: AppColores.morado),
                        const SizedBox(width: 8),
                        Expanded(child: Text(m.nombre)),
                      ],
                    ),
                  ),
              const SizedBox(height: 16),

              TituloBloque('Miembros (${miembros.length})'),
              Text(
                  '${porRol[RolClase.administrador]} administradores · ${porRol[RolClase.moderador]} moderadores · ${porRol[RolClase.miembro]} miembros',
                  style: const TextStyle(
                      fontSize: 12.5, color: AppColores.textoSuave)),
              const SizedBox(height: 6),
              for (final m in miembros)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(store.nombreUsuario(m.usuarioId),
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                      Etiqueta(m.rol.etiqueta,
                          color: m.rol == RolClase.miembro
                              ? AppColores.textoSuave
                              : AppColores.morado),
                      const SizedBox(width: 8),
                      Text(fechaCorta(m.fechaIngreso),
                          style: const TextStyle(
                              fontSize: 12, color: AppColores.textoSuave)),
                    ],
                  ),
                ),
              const SizedBox(height: 16),

              TituloBloque('Materias (${materias.length})'),
              if (materias.isEmpty)
                const TextoSuave('Sin materias.')
              else
                for (final m in materias)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                                color: m.color, shape: BoxShape.circle)),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(
                                '${m.nombre}${m.archivada ? ' (archivada)' : ''}')),
                        Text(
                            plural(store.apuntesEnMateria(m.id), 'apunte',
                                'apuntes'),
                            style: const TextStyle(
                                fontSize: 12, color: AppColores.textoSuave)),
                      ],
                    ),
                  ),
              const SizedBox(height: 16),

              TituloBloque('Apuntes (${apuntes.length})'),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final e in EstadoApunte.values)
                    if ((porEstado[e] ?? 0) > 0)
                      Etiqueta('${e.etiqueta}: ${porEstado[e]}',
                          color: e.color),
                ],
              ),
              const SizedBox(height: 8),
              for (final a in apuntes.take(3)) ...[
                TarjetaApunte(apunte: a, onTap: () => abrirApunte(context, a)),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 8),

              TituloBloque('Reportes (${reportes.length})'),
              if (reportes.isEmpty)
                const TextoSuave('Esta clase no tiene reportes.')
              else
                for (final r in reportes.take(5))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: Icon(Icons.flag_outlined, color: r.estado.color),
                    title:
                        Text(store.apuntePorId(r.apunteId)?.tema ?? 'Apunte'),
                    subtitle: Text(
                        '${r.motivo.etiqueta} · ${fechaCorta(r.fecha)} · ${r.estado.etiqueta}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => ir<void>(
                        context, ReporteDetalleView(reporteId: r.id)),
                  ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}

/// El administrador elige qué moderadores moderan esta clase.
Future<void> elegirModeradores(BuildContext context, Clase c) async {
  final store = AppStore.instance;
  final moderadores = store.moderadoresGlobales;
  if (moderadores.isEmpty) {
    mostrarMensaje(context,
        'No hay moderadores. Cambia el rol global de un usuario a Moderador en Usuarios');
    return;
  }
  final actuales = {for (final u in store.moderadoresDeClase(c.id)) u.id};
  final elegidos = await showDialog<Set<String>>(
    context: context,
    builder: (ctx) {
      final sel = {...actuales};
      return StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('Moderadores de ${c.nombre}'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final m in moderadores)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: sel.contains(m.id),
                    onChanged: (v) => setLocal(() {
                      if (v ?? false) {
                        sel.add(m.id);
                      } else {
                        sel.remove(m.id);
                      }
                    }),
                    title: Text(m.nombre),
                    subtitle: Text(m.correo),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar')),
            TextButton(
                onPressed: () => Navigator.pop(ctx, sel),
                child: const Text('Guardar')),
          ],
        ),
      );
    },
  );
  if (elegidos == null || !context.mounted) return;
  String? error;
  for (final m in moderadores) {
    final antes = actuales.contains(m.id);
    final despues = elegidos.contains(m.id);
    if (antes == despues) continue;
    final clases = store.clasesAsignadasA(m.id);
    if (despues) {
      clases.add(c.id);
    } else {
      clases.remove(c.id);
    }
    error ??= await store.asignarClases(m, clases);
  }
  if (context.mounted) {
    mostrarMensaje(context, error ?? 'Moderadores actualizados');
  }
}

/// El administrador elige qué clases modera un moderador.
Future<void> elegirClasesDeModerador(BuildContext context, Usuario m) async {
  final store = AppStore.instance;
  final clases = store.todasLasClases.where((c) => !c.eliminada).toList();
  final elegidos = await showDialog<Set<String>>(
    context: context,
    builder: (ctx) {
      final sel = store.clasesAsignadasA(m.id);
      var texto = '';
      return StatefulBuilder(
        builder: (ctx, setLocal) {
          final visibles = filtrarClases(clases, texto);
          return AlertDialog(
            title: Text('Clases que modera ${m.nombre.split(' ').first}'),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    decoration: const InputDecoration(
                        hintText: 'Buscar clase…',
                        prefixIcon: Icon(Icons.search)),
                    onChanged: (v) => setLocal(() => texto = v),
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final c in visibles)
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: sel.contains(c.id),
                            onChanged: (v) => setLocal(() {
                              if (v ?? false) {
                                sel.add(c.id);
                              } else {
                                sel.remove(c.id);
                              }
                            }),
                            title: Text(c.nombre),
                            subtitle: Text(
                                'Grupo ${c.grupo} · ${store.nombreUsuario(c.creadorId)}'),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancelar')),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, sel),
                  child: Text('Guardar (${sel.length})')),
            ],
          );
        },
      );
    },
  );
  if (elegidos == null || !context.mounted) return;
  final e = await store.asignarClases(m, elegidos);
  if (context.mounted) {
    mostrarMensaje(context, e ?? 'Clases asignadas a ${m.nombre}');
  }
}

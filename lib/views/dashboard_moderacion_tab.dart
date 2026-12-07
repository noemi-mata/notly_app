import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/reporte.dart';
import '../modelos/usuario.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';
import '../widgets/menu_inferior.dart';
import 'admin_apuntes_view.dart';
import 'admin_clases_view.dart';
import 'cola_moderacion_tab.dart';
import 'navegacion.dart';
import 'reporte_detalle_view.dart';
import 'usuario_detalle_view.dart';
import 'usuarios_tab.dart';

/// Panel principal de moderación / administración.
/// El administrador ve todo; el moderador, lo mismo pero solo de las clases
/// visibles que el administrador le asignó.
class DashboardModeracionTab extends StatefulWidget {
  const DashboardModeracionTab({super.key});

  @override
  State<DashboardModeracionTab> createState() => _DashboardModeracionTabState();
}

class _DashboardModeracionTabState extends State<DashboardModeracionTab> {
  final _buscarClase = TextEditingController();

  @override
  void dispose() {
    _buscarClase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final u = store.usuarioActual!;
        final pendientes = store.reportesPendientes;
        final masAntiguos = pendientes.reversed.take(3).toList();
        final variosReportes = store.apuntesConVariosReportes;
        final suspendidos = store.usuariosSuspendidos;
        final porMotivo = store.pendientesPorMotivo;
        final maximo = porMotivo.values.fold<int>(0, (a, b) => a > b ? a : b);
        final actividad = store.bitacoraReciente.take(5).toList();
        final clasesActivas =
            store.clasesAdministrables.where((c) => !c.eliminada).toList();
        final clasesFiltradas =
            filtrarClases(clasesActivas, _buscarClase.text);

        void irACola(int pestana) {
          pestanaCola.value = pestana;
          irASeccion(context, Seccion.cola);
        }

        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            TituloPagina('Panel',
                derecha: Insignia(u.rol.etiqueta.toUpperCase(),
                    color: u.rol == RolGlobal.administrador
                        ? AppColores.texto
                        : AppColores.morado)),
            TextoSuave(u.rol == RolGlobal.administrador
                ? 'Todo Notly: clases, apuntes y reportes de todos los usuarios.'
                : 'Solo las clases que el administrador te asignó.'),
            const SizedBox(height: 16),
            RejillaMetricas(metricas: [
              MetricaCard(
                valor: '${pendientes.length}',
                etiqueta: 'Reportes pendientes',
                color: AppColores.aviso,
                onTap: () => irACola(0),
              ),
              MetricaCard(
                valor: '${store.apuntesPendientes.length}',
                etiqueta: 'En revisión (reportados)',
                color: AppColores.primario,
                onTap: () => irACola(1),
              ),
              MetricaCard(
                valor: '${store.reportesResueltosSemana}',
                etiqueta: 'Resueltos en 7 días',
                color: AppColores.exito,
                onTap: () => irASeccion(context, Seccion.reportes),
              ),
              MetricaCard(
                valor: '${suspendidos.length}',
                etiqueta: 'Usuarios suspendidos',
                color: AppColores.error,
                onTap: () {
                  filtroEstadoUsuarios.value = true;
                  irASeccion(context, Seccion.usuarios);
                },
              ),
              MetricaCard(
                valor: '${store.apuntesOcultos}',
                etiqueta: 'Apuntes ocultos',
                color: AppColores.grafito,
              ),
              MetricaCard(
                valor: '${store.apuntesRetirados}',
                etiqueta: 'Apuntes retirados',
                color: AppColores.textoSuave,
              ),
            ]),
            const SizedBox(height: 20),

            // ------------------------------------------ Clases (con buscador)
            TituloBloque(
                store.esAdministrador
                    ? 'Clases creadas (${clasesActivas.length})'
                    : 'Clases que moderas (${clasesActivas.length})',
                accion: 'Ver todas',
                onAccion: () => irASeccion(context, Seccion.clasesMod)),
            CampoBusqueda(
              controller: _buscarClase,
              hint: 'Buscar clase, grupo o creador…',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            if (clasesActivas.isEmpty)
              TextoSuave(store.esAdministrador
                  ? 'Todavía no hay clases.'
                  : 'El administrador aún no te asigna clases para moderar.')
            else if (clasesFiltradas.isEmpty)
              const TextoSuave('Ninguna clase coincide con la búsqueda.')
            else ...[
              for (final c in clasesFiltradas.take(4)) ...[
                TarjetaMonitoreo(clase: c),
                const SizedBox(height: 8),
              ],
              if (clasesFiltradas.length > 4)
                TextButton(
                  onPressed: () => irASeccion(context, Seccion.clasesMod),
                  child: Text('Ver las ${clasesFiltradas.length} clases'),
                ),
            ],
            const SizedBox(height: 20),

            // ------------------------------------------ Apuntes por categoría
            TituloBloque('Apuntes',
                accion: 'Ver todos',
                onAccion: () => ir<void>(context, const AdminApuntesView())),
            RejillaMetricas(metricas: [
              for (final cat in CategoriaApuntes.values)
                MetricaCard(
                  valor: '${cat.apuntes(store).length}',
                  etiqueta: cat.etiqueta,
                  color: cat.color,
                  onTap: () =>
                      ir<void>(context, AdminApuntesView(inicial: cat)),
                ),
            ]),
            const SizedBox(height: 20),

            const TituloBloque('Requieren atención'),
            if (variosReportes.isEmpty && masAntiguos.isEmpty)
              const Aviso('Todo al día: no hay reportes pendientes.',
                  color: AppColores.exito, icono: Icons.check_circle_outline),
            for (final a in variosReportes) ...[
              TarjetaApunte(
                apunte: a,
                mostrarClase: true,
                subtitulo:
                    '${store.reportesDeApunte(a.id).where((r) => r.estado == EstadoReporte.pendiente).length} reportes',
                onTap: () => abrirApunte(context, a),
              ),
              const SizedBox(height: 8),
            ],
            for (final r in masAntiguos) ...[
              _FilaReporte(reporte: r),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 12),

            if (porMotivo.isNotEmpty) ...[
              const TituloBloque('Pendientes por motivo'),
              for (final e in porMotivo.entries) ...[
                Row(
                  children: [
                    Expanded(
                        child: Text(e.key.etiqueta,
                            style: const TextStyle(fontSize: 13))),
                    Text('${e.value}',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: maximo == 0 ? 0 : e.value / maximo,
                    minHeight: 8,
                    color: AppColores.aviso,
                    backgroundColor: const Color(0xFFE2DCCF),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 8),
            ],

            TituloBloque('Usuarios suspendidos',
                accion: suspendidos.isEmpty ? null : 'Ver todos',
                onAccion: () {
                  filtroEstadoUsuarios.value = true;
                  irASeccion(context, Seccion.usuarios);
                }),
            if (suspendidos.isEmpty)
              const TextoSuave('No hay cuentas suspendidas.')
            else
              for (final s in suspendidos.take(3)) ...[
                TarjetaBase(
                  onTap: () =>
                      ir<void>(context, UsuarioDetalleView(usuarioId: s.id)),
                  child: Row(
                    children: [
                      AvatarCuadrado(
                          texto: s.iniciales,
                          color: AppColores.error,
                          tamano: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.nombre,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            Text(
                                s.motivoSuspension.isEmpty
                                    ? s.correo
                                    : s.motivoSuspension,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColores.textoSuave)),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            const SizedBox(height: 12),

            const TituloBloque('Actividad reciente'),
            if (actividad.isEmpty)
              const TextoSuave('Aún no hay acciones de moderación.')
            else
              for (final b in actividad)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.history,
                          size: 18, color: AppColores.textoSuave),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${store.primerNombre(b.actorId)} · ${b.accion}'
                          '${b.usuarioId == null ? '' : ' (${store.nombreUsuario(b.usuarioId)})'}'
                          ' · ${hace(b.fecha)}',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _FilaReporte extends StatelessWidget {
  const _FilaReporte({required this.reporte});

  final Reporte reporte;

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final a = store.apuntePorId(reporte.apunteId);
    return TarjetaBase(
      onTap: () => ir<void>(context, ReporteDetalleView(reporteId: reporte.id)),
      child: Row(
        children: [
          const Icon(Icons.flag_outlined, color: AppColores.aviso),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a?.tema ?? 'Apunte',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                    '${reporte.motivo.etiqueta} · ${hace(reporte.fecha)}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColores.textoSuave)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}

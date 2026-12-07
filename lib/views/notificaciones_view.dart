import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/actividad.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';
import 'navegacion.dart';
import 'reporte_detalle_view.dart';
import 'reportes_usuario_view.dart';
import 'solicitudes_view.dart';

/// Abre la pantalla a la que apunta una notificación.
Future<void> abrirDestino(BuildContext context, String tipo, String? id) async {
  final store = AppStore.instance;
  if (id == null) return;
  // Puede ser algo nuevo que aún no llega: se recarga primero.
  if (store.apuntePorId(id) == null &&
      store.clasePorId(id) == null &&
      store.reportePorId(id) == null) {
    await store.recargar();
  }
  if (!context.mounted) return;
  switch (tipo) {
    case 'apunte':
      final a = store.apuntePorId(id);
      if (a != null) {
        abrirApunte(context, a);
        return;
      }
    case 'clase':
      final c = store.clasePorId(id);
      if (c != null) {
        abrirClase(context, c);
        return;
      }
    case 'reporte':
      final r = store.reportePorId(id);
      if (r != null) {
        if (r.reportanteId == store.usuarioActual?.id) {
          ir<void>(context, SeguimientoReporteView(reporteId: r.id));
        } else {
          ir<void>(context, ReporteDetalleView(reporteId: r.id));
        }
        return;
      }
    case 'solicitud':
      ir<void>(context, const SolicitudesView());
      return;
  }
  mostrarMensaje(context, 'Ya no está disponible');
}

/// Bandeja de notificaciones (las mismas que llegan como push).
class NotificacionesView extends StatelessWidget {
  const NotificacionesView({super.key});

  IconData _icono(Notificacion n) => switch (n.tipo) {
        'apunte' => Icons.description_outlined,
        'clase' => Icons.menu_book_outlined,
        'reporte' => Icons.flag_outlined,
        'solicitud' => Icons.how_to_reg_outlined,
        _ => Icons.notifications_outlined,
      };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final lista = store.notificaciones;
        return PaginaSecundaria(
          titulo: 'Notificaciones',
          acciones: [
            if (store.notificacionesSinLeer > 0)
              IconButton(
                tooltip: 'Marcar todas como leídas',
                icon: const Icon(Icons.done_all),
                onPressed: store.marcarTodasLeidas,
              ),
          ],
          cuerpo: lista.isEmpty
              ? const EstadoVacio(
                  'Aquí verás avisos de apuntes nuevos, solicitudes y reportes.',
                  icono: Icons.notifications_none)
              : RefreshIndicator(
                  onRefresh: store.recargar,
                  child: ListView.separated(
                    itemCount: lista.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final n = lista[i];
                      return TarjetaBase(
                        borde: n.leida ? null : AppColores.primario,
                        onTap: () {
                          store.marcarLeida(n);
                          abrirDestino(context, n.tipo, n.objetivoId);
                        },
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(_icono(n),
                                color: n.leida
                                    ? AppColores.textoSuave
                                    : AppColores.primario),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(n.titulo,
                                      style: TextStyle(
                                          fontWeight: n.leida
                                              ? FontWeight.w600
                                              : FontWeight.w800)),
                                  const SizedBox(height: 2),
                                  Text(n.cuerpo,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColores.textoSuave)),
                                  const SizedBox(height: 4),
                                  Text(hace(n.creadaEn),
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColores.textoSuave)),
                                ],
                              ),
                            ),
                            if (!n.leida)
                              Container(
                                width: 10,
                                height: 10,
                                margin: const EdgeInsets.only(top: 4),
                                decoration: const BoxDecoration(
                                    color: AppColores.primario,
                                    shape: BoxShape.circle),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
        );
      },
    );
  }
}

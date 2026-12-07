import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/reporte.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';
import 'navegacion.dart';

/// Mis reportes: apunte reportado, motivo, fecha y estado.
class MisReportesView extends StatelessWidget {
  const MisReportesView({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final lista = store.misReportes;
        return PaginaSecundaria(
          titulo: 'Mis reportes',
          cuerpo: lista.isEmpty
              ? const EstadoVacio(
                  'No has reportado apuntes. Si ves algo que no debería estar, usa "Reportar" en el apunte.',
                  icono: Icons.flag_outlined)
              : ListView.separated(
                  itemCount: lista.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final r = lista[i];
                    final a = store.apuntePorId(r.apunteId);
                    return TarjetaBase(
                      onTap: () => ir<void>(
                          context, SeguimientoReporteView(reporteId: r.id)),
                      child: Row(
                        children: [
                          Icon(Icons.flag_outlined, color: r.estado.color),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    a?.tema ??
                                        (r.estado == EstadoReporte.pendiente
                                            ? 'Apunte en revisión'
                                            : 'Apunte no disponible'),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Text(
                                    '${r.motivo.etiqueta} · ${fechaCorta(r.fecha)}',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColores.textoSuave)),
                              ],
                            ),
                          ),
                          Etiqueta(r.estado.etiqueta, color: r.estado.color),
                        ],
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

/// Seguimiento de un reporte propio.
class SeguimientoReporteView extends StatelessWidget {
  const SeguimientoReporteView({super.key, required this.reporteId});

  final String reporteId;

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final r = store.reportePorId(reporteId);
    if (r == null || r.reportanteId != store.usuarioActual?.id) {
      return const PaginaNoDisponible(
          titulo: 'Reporte', texto: 'No se encontró el reporte.');
    }
    final a = store.apuntePorId(r.apunteId);
    final resuelto = r.estado == EstadoReporte.resuelto;

    return PaginaSecundaria(
      titulo: 'Seguimiento',
      desplazable: true,
      cuerpo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (a != null)
            TarjetaApunte(
              apunte: a,
              onTap: store.puedeVerApunte(a) ? () => abrirApunte(context, a) : null,
            ),
          const SizedBox(height: 12),
          FilaDato('Motivo', r.motivo.etiqueta),
          if (r.comentario.isNotEmpty) FilaDato('Comentario', r.comentario),
          FilaDato('Estado', r.estado.etiqueta),
          const SizedBox(height: 16),
          _Paso(
            hecho: true,
            titulo: 'Reporte enviado',
            detalle: fechaHora(r.fecha),
          ),
          _Paso(
            hecho: true,
            titulo: 'En revisión por moderación',
            detalle: resuelto
                ? 'Revisado'
                : 'Un moderador revisará el apunte pronto',
          ),
          _Paso(
            hecho: resuelto,
            ultimo: true,
            titulo: resuelto
                ? 'Resuelto: ${r.resolucion?.resultado ?? ''}'
                : 'Resolución pendiente',
            detalle: resuelto
                ? '${fechaHora(r.resueltoEn!)}${r.notaResolucion.isEmpty ? '' : '\n${r.notaResolucion}'}'
                : 'Te mostraremos aquí la decisión',
          ),
        ],
      ),
    );
  }
}

class _Paso extends StatelessWidget {
  const _Paso({
    required this.hecho,
    required this.titulo,
    required this.detalle,
    this.ultimo = false,
  });

  final bool hecho;
  final bool ultimo;
  final String titulo;
  final String detalle;

  @override
  Widget build(BuildContext context) {
    final color = hecho ? AppColores.exito : AppColores.borde;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Icon(hecho ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: color),
              if (!ultimo)
                Expanded(child: Container(width: 2, color: color)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 14)),
                  const SizedBox(height: 2),
                  TextoSuave(detalle),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

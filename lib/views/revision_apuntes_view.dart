import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/apunte.dart';
import '../modelos/reporte.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';
import 'navegacion.dart';
import 'reporte_detalle_view.dart';

/// Apuntes pendientes de revisión (de una clase o de todas).
class RevisionApuntesView extends StatelessWidget {
  const RevisionApuntesView({super.key, this.claseId});

  final String? claseId;

  @override
  Widget build(BuildContext context) {
    return PaginaSecundaria(
      titulo: 'Apuntes por revisar',
      cuerpo: ListaApuntesPendientes(claseId: claseId),
    );
  }
}

class ListaApuntesPendientes extends StatelessWidget {
  const ListaApuntesPendientes({super.key, this.claseId});

  final String? claseId;

  Future<void> _rechazar(BuildContext context, Apunte a) async {
    final nota = await pedirTexto(context,
        titulo: 'Rechazar "${a.tema}"',
        etiqueta: 'Motivo (lo verá el autor)',
        textoAccion: 'Rechazar',
        peligro: true);
    if (nota == null || !context.mounted) return;
    AppStore.instance.rechazarApunte(a, nota);
    mostrarMensaje(context, 'Apunte rechazado');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final lista = store.apuntesPendientes
            .where((a) => claseId == null || a.claseId == claseId)
            .toList();
        if (lista.isEmpty) {
          return const EstadoVacio('No hay apuntes reportados en revisión',
              icono: Icons.task_alt);
        }
        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 16),
          itemCount: lista.length + 1,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            if (i == 0) {
              return const TextoSuave(
                  'Apuntes que alguien reportó. No se ven en su clase hasta que decidas: conservar, ocultar o retirar.');
            }
            final a = lista[i - 1];
            return Column(
              children: [
                TarjetaApunte(
                  apunte: a,
                  mostrarClase: true,
                  subtitulo: 'Enviado ${hace(a.fecha)}',
                  onTap: () => abrirApunte(context, a),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 44)),
                    onPressed: () {
                      final pendientes = store
                          .reportesDeApunte(a.id)
                          .where((r) => r.estado == EstadoReporte.pendiente)
                          .toList();
                      if (pendientes.isEmpty) {
                        abrirApunte(context, a);
                      } else {
                        ir<void>(context,
                            ReporteDetalleView(reporteId: pendientes.last.id));
                      }
                    },
                    icon: const Icon(Icons.gavel_outlined, size: 18),
                    label: const Text('Revisar reporte'),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

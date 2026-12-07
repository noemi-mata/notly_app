import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';
import 'navegacion.dart';

/// Historial de descargas (solo consulta). Los registros se crean al
/// descargar. Permite abrir el apunte y descargarlo nuevamente.
class DescargasTab extends StatelessWidget {
  const DescargasTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final historial = store.historialDescargas;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloPagina('Descargas'),
            const SizedBox(height: 4),
            const TextoSuave('Historial de lo que has descargado.'),
            const SizedBox(height: 12),
            Expanded(
              child: historial.isEmpty
                  ? const EstadoVacio(
                      'Todavía no descargas apuntes. Lo que descargues aparecerá aquí con su fecha.',
                      icono: Icons.file_download_outlined)
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: historial.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final d = historial[i];
                        final a = store.apuntePorId(d.apunteId)!;
                        final acceso = store.puedeVerApunte(a);
                        return TarjetaApunte(
                          apunte: a,
                          mostrarClase: true,
                          subtitulo: 'Descargado ${fechaHora(d.fecha)}',
                          onTap: () {
                            if (acceso) {
                              abrirApunte(context, a);
                            } else {
                              mostrarMensaje(context,
                                  'Ya no tienes acceso a este apunte');
                            }
                          },
                          onDescargar:
                              acceso ? () => descargarApunte(context, a) : null,
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

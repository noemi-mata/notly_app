import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';

/// Solicitudes para entrar a clases privadas que el usuario gestiona.
class SolicitudesView extends StatelessWidget {
  const SolicitudesView({super.key, this.claseId});

  /// Si se indica, solo muestra las de esa clase.
  final String? claseId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final lista = store.solicitudesPorResponder
            .where((s) => claseId == null || s.claseId == claseId)
            .toList();
        return PaginaSecundaria(
          titulo: 'Solicitudes de ingreso',
          cuerpo: lista.isEmpty
              ? const EstadoVacio('No hay solicitudes pendientes',
                  icono: Icons.how_to_reg_outlined)
              : ListView.separated(
                  itemCount: lista.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final s = lista[i];
                    final u = store.usuarioPorId(s.usuarioId);
                    final c = store.clasePorId(s.claseId);
                    return TarjetaBase(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              AvatarCuadrado(
                                  texto: u?.iniciales ?? '?',
                                  color: AppColores.morado,
                                  tamano: 40),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(u?.nombre ?? 'Cuenta eliminada',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700)),
                                    Text(
                                        '${c?.nombre ?? ''} · ${hace(s.fecha)}',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColores.textoSuave)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColores.error,
                                      side: const BorderSide(
                                          color: AppColores.error, width: 1.5)),
                                  onPressed: () {
                                    store.responderSolicitud(s, aprobar: false);
                                    mostrarMensaje(context, 'Solicitud rechazada');
                                  },
                                  child: const Text('Rechazar'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton(
                                  style: FilledButton.styleFrom(
                                      minimumSize: const Size(0, 44)),
                                  onPressed: () {
                                    store.responderSolicitud(s, aprobar: true);
                                    mostrarMensaje(context,
                                        '${u?.nombre ?? 'La persona'} ahora es miembro');
                                  },
                                  child: const Text('Aprobar'),
                                ),
                              ),
                            ],
                          ),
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

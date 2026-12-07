import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../widgets/componentes.dart';
import 'navegacion.dart';

/// Apuntes guardados como favoritos: abrir el detalle o quitarlos.
class FavoritosTab extends StatelessWidget {
  const FavoritosTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final lista = store.favoritosDelUsuario;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloPagina('Favoritos'),
            const SizedBox(height: 16),
            Expanded(
              child: lista.isEmpty
                  ? const EstadoVacio(
                      'Aún no tienes favoritos. Toca la ★ en un apunte para guardarlo aquí.',
                      icono: Icons.star_border)
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: lista.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final a = lista[i];
                        return TarjetaApunte(
                          apunte: a,
                          mostrarClase: true,
                          onTap: () => abrirApunte(context, a),
                          trailing: IconButton(
                            tooltip: 'Quitar de favoritos',
                            icon: const Icon(Icons.star,
                                color: Color(0xFFD99A00)),
                            onPressed: () {
                              store.alternarFavorito(a);
                              mostrarMensaje(
                                context,
                                'Quitado de favoritos',
                                accion: 'Deshacer',
                                alAccion: () => store.alternarFavorito(a),
                              );
                            },
                          ),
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

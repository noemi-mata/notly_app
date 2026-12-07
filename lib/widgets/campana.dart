import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../views/notificaciones_view.dart';
import 'app_tema.dart';

/// Campana con el número de notificaciones sin leer.
class Campana extends StatelessWidget {
  const Campana({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        if (store.usuarioActual == null) return const SizedBox.shrink();
        final n = store.notificacionesSinLeer;
        return IconButton(
          tooltip: 'Notificaciones',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NotificacionesView()),
          ),
          icon: Badge(
            isLabelVisible: n > 0,
            label: Text(n > 9 ? '9+' : '$n'),
            child: const Icon(Icons.notifications_outlined,
                color: AppColores.texto),
          ),
        );
      },
    );
  }
}

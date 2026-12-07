import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../widgets/componentes.dart';
import 'reportes_tab.dart';
import 'revision_apuntes_view.dart';

/// Pestaña que se abre al entrar a la cola (0 = reportes, 1 = apuntes).
final ValueNotifier<int> pestanaCola = ValueNotifier(0);

/// Cola de moderación: reportes pendientes y apuntes en revisión,
/// con filtros por motivo y fecha.
class ColaModeracionTab extends StatefulWidget {
  const ColaModeracionTab({super.key});

  @override
  State<ColaModeracionTab> createState() => _ColaModeracionTabState();
}

class _ColaModeracionTabState extends State<ColaModeracionTab>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs =
      TabController(length: 2, vsync: this, initialIndex: pestanaCola.value);

  void _cambio() => _tabs.animateTo(pestanaCola.value);

  @override
  void initState() {
    super.initState();
    pestanaCola.addListener(_cambio);
  }

  @override
  void dispose() {
    pestanaCola.removeListener(_cambio);
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloPagina('Cola de moderación'),
            const SizedBox(height: 8),
            TabBar(
              controller: _tabs,
              onTap: (i) => pestanaCola.value = i,
              labelStyle:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              tabs: [
                Tab(text: 'Reportes (${store.reportesPendientes.length})'),
                Tab(
                    text:
                        'En revisión (${store.apuntesPendientes.length})'),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: const [
                  ListaReportes(soloPendientes: true),
                  ListaApuntesPendientes(),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

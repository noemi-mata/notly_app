import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/apunte.dart';
import '../modelos/reporte.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';
import 'navegacion.dart';

/// Categorías de apuntes para moderación.
enum CategoriaApuntes { reportados, enRevision, retirados, ocultos }

extension CategoriaApuntesX on CategoriaApuntes {
  String get etiqueta => switch (this) {
        CategoriaApuntes.reportados => 'Reportados',
        CategoriaApuntes.enRevision => 'En revisión',
        CategoriaApuntes.retirados => 'Retirados',
        CategoriaApuntes.ocultos => 'Ocultos',
      };

  IconData get icono => switch (this) {
        CategoriaApuntes.reportados => Icons.flag_outlined,
        CategoriaApuntes.enRevision => Icons.hourglass_top,
        CategoriaApuntes.retirados => Icons.archive_outlined,
        CategoriaApuntes.ocultos => Icons.visibility_off_outlined,
      };

  Color get color => switch (this) {
        CategoriaApuntes.reportados => AppColores.error,
        CategoriaApuntes.enRevision => AppColores.aviso,
        CategoriaApuntes.retirados => AppColores.textoSuave,
        CategoriaApuntes.ocultos => AppColores.grafito,
      };

  /// Apuntes de la categoría (solo de las clases que se moderan).
  List<Apunte> apuntes(AppStore store) => switch (this) {
        CategoriaApuntes.reportados => store.apuntesReportados,
        CategoriaApuntes.enRevision => store.apuntesModerados
            .where((a) => a.estado == EstadoApunte.pendiente)
            .toList(),
        CategoriaApuntes.retirados => store.apuntesModerados
            .where((a) => a.estado == EstadoApunte.retirado)
            .toList(),
        CategoriaApuntes.ocultos => store.apuntesModerados
            .where((a) => a.estado == EstadoApunte.oculto)
            .toList(),
      };
}

/// Todos los apuntes, divididos en Reportados, En revisión (pendientes),
/// Retirados y Ocultos, con buscador.
class AdminApuntesView extends StatefulWidget {
  const AdminApuntesView(
      {super.key, this.inicial = CategoriaApuntes.reportados});

  final CategoriaApuntes inicial;

  @override
  State<AdminApuntesView> createState() => _AdminApuntesViewState();
}

class _AdminApuntesViewState extends State<AdminApuntesView> {
  final _buscar = TextEditingController();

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
              titulo: 'Apuntes', texto: 'Solo para moderación.');
        }
        final q = _buscar.text.trim().toLowerCase();
        bool coincide(Apunte a) =>
            q.isEmpty ||
            a.tema.toLowerCase().contains(q) ||
            store.nombreUsuario(a.autorId).toLowerCase().contains(q) ||
            (store.clasePorId(a.claseId)?.nombre.toLowerCase().contains(q) ??
                false);

        return DefaultTabController(
          length: CategoriaApuntes.values.length,
          initialIndex: widget.inicial.index,
          child: PaginaSecundaria(
            titulo: 'Apuntes',
            cuerpo: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CampoBusqueda(
                  controller: _buscar,
                  hint: 'Buscar por tema, autor o clase…',
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelStyle: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 13),
                  tabs: [
                    for (final cat in CategoriaApuntes.values)
                      Tab(text: '${cat.etiqueta} (${cat.apuntes(store).length})'),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: TabBarView(
                    children: [
                      for (final cat in CategoriaApuntes.values)
                        _Lista(
                          categoria: cat,
                          apuntes: cat.apuntes(store).where(coincide).toList(),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.categoria, required this.apuntes});

  final CategoriaApuntes categoria;
  final List<Apunte> apuntes;

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    if (apuntes.isEmpty) {
      return EstadoVacio('No hay apuntes ${categoria.etiqueta.toLowerCase()}',
          icono: categoria.icono);
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: apuntes.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final a = apuntes[i];
        final reportes = store
            .reportesDeApunte(a.id)
            .where((r) => r.estado == EstadoReporte.pendiente)
            .length;
        return TarjetaApunte(
          apunte: a,
          mostrarClase: true,
          subtitulo: switch (categoria) {
            CategoriaApuntes.reportados =>
              plural(reportes, 'reporte pendiente', 'reportes pendientes'),
            CategoriaApuntes.enRevision => 'Enviado ${hace(a.fecha)}',
            _ => a.moderadoEn == null
                ? fechaCorta(a.fecha)
                : '${hace(a.moderadoEn!)} · ${store.primerNombre(a.moderadoPor ?? a.autorId)}',
          },
          onTap: () => abrirApunte(context, a),
        );
      },
    );
  }
}

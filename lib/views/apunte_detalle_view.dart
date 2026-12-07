import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/apunte.dart';
import '../modelos/reporte.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';
import '../widgets/menu_inferior.dart';
import '../widgets/visor_archivo.dart';
import 'apunte_form_view.dart';
import 'navegacion.dart';
import 'reporte_detalle_view.dart';
import 'reporte_form_view.dart';
import 'reportes_usuario_view.dart';

/// Detalle de apunte: tema, descripción, autor, materia y páginas, con
/// acciones de favorito, descargar y reportar. Solo para miembros
/// autorizados de la clase.
class ApunteDetalleView extends StatelessWidget {
  const ApunteDetalleView({super.key, required this.apunteId});

  final String apunteId;

  Future<void> _rechazar(BuildContext context, Apunte a) async {
    final nota = await pedirTexto(context,
        titulo: 'Rechazar apunte',
        etiqueta: 'Motivo (lo verá el autor)',
        textoAccion: 'Rechazar',
        peligro: true);
    if (nota == null || !context.mounted) return;
    AppStore.instance.rechazarApunte(a, nota);
    mostrarMensaje(context, 'Apunte rechazado');
  }

  Future<void> _retirar(BuildContext context, Apunte a) async {
    final store = AppStore.instance;
    String nota = '';
    if (!store.esAutor(a)) {
      final r = await pedirTexto(context,
          titulo: 'Retirar apunte',
          etiqueta: 'Motivo',
          mensaje:
              'Se hará una baja lógica: deja de verse y se conserva el historial.',
          textoAccion: 'Retirar',
          peligro: true);
      if (r == null) return;
      nota = r;
    } else {
      final ok = await confirmar(context,
          titulo: 'Retirar apunte',
          mensaje:
              'Tu apunte dejará de verse en la clase. Se conserva el historial y no se puede deshacer.',
          textoAccion: 'Retirar',
          peligro: true);
      if (!ok) return;
    }
    if (!context.mounted) return;
    final e = store.retirarApunte(a, nota: nota);
    mostrarMensaje(context, e ?? 'Apunte retirado');
    if (e == null) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final a = store.apuntePorId(apunteId);
        if (a == null) {
          return const PaginaNoDisponible(
              titulo: 'Apunte', texto: 'Este apunte ya no existe.');
        }
        if (!store.puedeVerApunte(a)) {
          return const PaginaNoDisponible(
              titulo: 'Apunte',
              texto:
                  'El acceso está limitado a los miembros autorizados de la clase.');
        }

        final clase = store.clasePorId(a.claseId);
        final materia = store.materiaPorId(a.materiaId)?.nombre ?? '—';
        final fav = store.esFavorito(a);
        final autor = store.esAutor(a);
        final miReporte = store.reportePendienteMio(a);
        final revisable =
            a.estado == EstadoApunte.pendiente && store.puedeRevisarApunte(a);
        final republicable =
            a.estado == EstadoApunte.oculto && store.enModeracion;

        final avisoEstado = switch (a.estado) {
          EstadoApunte.publicado => null,
          EstadoApunte.pendiente => const Aviso(
              'En revisión: alguien lo reportó. No se ve en la clase hasta que moderación decida.',
              color: AppColores.aviso,
              icono: Icons.hourglass_top),
          EstadoApunte.rechazado => Aviso(
              'Rechazado${a.notaModeracion.isEmpty ? '' : ': ${a.notaModeracion}'}. ${autor ? 'Puedes editarlo y volver a enviarlo.' : ''}',
              color: AppColores.error,
              icono: Icons.block),
          EstadoApunte.oculto => Aviso(
              'Oculto por moderación${a.notaModeracion.isEmpty ? '' : ': ${a.notaModeracion}'}',
              color: AppColores.grafito,
              icono: Icons.visibility_off_outlined),
          EstadoApunte.retirado => const Aviso(
              'Retirado (baja lógica). Solo queda en el historial.',
              color: AppColores.textoSuave,
              icono: Icons.archive_outlined),
        };

        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Encabezado(
                    titulo: a.tema,
                    tamano: 19,
                    acciones: [
                      IconButton(
                        tooltip:
                            fav ? 'Quitar de favoritos' : 'Agregar a favoritos',
                        icon: Icon(fav ? Icons.star : Icons.star_border,
                            color: fav ? const Color(0xFFD99A00) : null),
                        onPressed: () {
                          store.alternarFavorito(a);
                          mostrarMensaje(
                              context,
                              store.esFavorito(a)
                                  ? 'Agregado a favoritos'
                                  : 'Quitado de favoritos');
                        },
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'Más opciones',
                        onSelected: (v) {
                          switch (v) {
                            case 'reportar':
                              ir<void>(context,
                                  ReporteFormView(apunteId: a.id));
                            case 'editar':
                              ir<void>(
                                  context, ApunteFormView(apunteId: a.id));
                            case 'retirar':
                              _retirar(context, a);
                            case 'clase':
                              if (clase != null) abrirClase(context, clase);
                          }
                        },
                        itemBuilder: (_) => [
                          if (!autor && miReporte == null)
                            const PopupMenuItem(
                                value: 'reportar',
                                child: ListTile(
                                    leading: Icon(Icons.flag_outlined),
                                    title: Text('Reportar'))),
                          if (store.puedeEditarApunte(a))
                            const PopupMenuItem(
                                value: 'editar',
                                child: ListTile(
                                    leading: Icon(Icons.edit_outlined),
                                    title: Text('Editar'))),
                          if (store.puedeRetirarApunte(a))
                            const PopupMenuItem(
                                value: 'retirar',
                                child: ListTile(
                                    leading: Icon(Icons.archive_outlined,
                                        color: AppColores.error),
                                    title: Text('Retirar',
                                        style: TextStyle(
                                            color: AppColores.error)))),
                          if (clase != null && store.esMiembro(clase))
                            const PopupMenuItem(
                                value: 'clase',
                                child: ListTile(
                                    leading: Icon(Icons.menu_book_outlined),
                                    title: Text('Ir a la clase'))),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('$materia · ${clase?.nombre ?? ''}',
                      style: const TextStyle(
                          fontSize: 13, color: AppColores.textoSuave)),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * 0.32),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Etiqueta(a.estado.etiqueta, color: a.estado.color),
                            Etiqueta(a.tipo.etiqueta, color: AppColores.primario),
                            Etiqueta(a.origen.etiqueta, icono: a.origen.icono),
                            Etiqueta(plural(a.paginas, 'página', 'páginas'),
                                icono: Icons.layers_outlined),
                            Etiqueta(tamanoLegible(a.tamanoBytes)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TarjetaBase(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (a.descripcion.isNotEmpty) ...[
                                Text(a.descripcion,
                                    style: const TextStyle(fontSize: 14, height: 1.4)),
                                const SizedBox(height: 8),
                              ],
                              FilaDato('Autor', store.nombreUsuario(a.autorId)),
                              FilaDato('Subido', fechaHora(a.fecha)),
                              if (a.editadoEn != null)
                                FilaDato('Editado',
                                    '${fechaHora(a.editadoEn!)} · versión ${a.version}'),
                              if (a.moderadoPor != null && (autor || store.enModeracion))
                                FilaDato('Moderado por',
                                    '${store.nombreUsuario(a.moderadoPor)} · ${fechaCorta(a.moderadoEn ?? a.fecha)}'),
                            ],
                          ),
                        ),
                        if (avisoEstado != null) ...[
                          const SizedBox(height: 10),
                          avisoEstado,
                        ],
                        if (miReporte != null) ...[
                          const SizedBox(height: 10),
                          Aviso('Reportaste este apunte: está en revisión.',
                              icono: Icons.flag_outlined,
                              accion: 'Seguimiento',
                              onAccion: () =>
                                  ir<void>(context, const MisReportesView())),
                        ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: VisorApunte(apunte: a),
                  ),
                  const SizedBox(height: 12),
                  if (revisable)
                    BotonAncho(
                      texto: 'Revisar reporte',
                      icono: Icons.gavel_outlined,
                      onPressed: () {
                        final pendientes = store
                            .reportesDeApunte(a.id)
                            .where((r) => r.estado == EstadoReporte.pendiente)
                            .toList();
                        if (pendientes.isEmpty) return;
                        ir<void>(context,
                            ReporteDetalleView(reporteId: pendientes.last.id));
                      },
                    )
                  else if (republicable)
                    BotonAncho(
                      texto: 'Volver a publicar',
                      icono: Icons.visibility_outlined,
                      onPressed: () {
                        store.republicarApunte(a);
                        mostrarMensaje(context, 'Apunte publicado de nuevo');
                      },
                    )
                  else if (a.estado != EstadoApunte.retirado)
                    Row(
                      children: [
                        Expanded(
                          child: BotonAncho(
                            texto: 'Descargar',
                            icono: Icons.file_download_outlined,
                            onPressed: () => descargarApunte(context, a),
                          ),
                        ),
                        if (!autor && miReporte == null) ...[
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 56,
                            height: 52,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(56, 52)),
                              onPressed: () => ir<void>(
                                  context, ReporteFormView(apunteId: a.id)),
                              child: const Icon(Icons.flag_outlined,
                                  semanticLabel: 'Reportar'),
                            ),
                          ),
                        ],
                      ],
                    ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: const MenuInferior(),
        );
      },
    );
  }
}

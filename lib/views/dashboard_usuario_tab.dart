import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/apunte.dart';
import '../modelos/clase.dart';
import '../modelos/solicitud.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';
import '../widgets/menu_inferior.dart';
import 'mis_apuntes_view.dart';
import 'navegacion.dart';
import 'revision_apuntes_view.dart';
import 'solicitudes_view.dart';
import 'unirse_clase_view.dart';

/// Dashboard del usuario: clases, el último apunte subido, el último
/// favorito y la última descarga (cada uno con su botón "Ver más"), y
/// accesos rápidos para subir o escanear.
class DashboardUsuarioTab extends StatelessWidget {
  const DashboardUsuarioTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final u = store.usuarioActual!;
        final clases = store.clasesVisibles;
        final recientes = store.apuntesRecientes.take(1).toList();
        final favoritos = store.favoritosDelUsuario.take(1).toList();
        final descargas = store.historialDescargas.take(1).toList();
        final porRevisar = store.apuntesPendientes;
        final rechazados = store.misApuntes
            .where((a) => a.estado == EstadoApunte.rechazado)
            .length;

        return ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            TituloPagina('Hola, ${u.nombre.split(' ').first}'),
            const TextoSuave('Esto es lo más reciente de tus clases.'),
            const SizedBox(height: 16),

            // ------------------------------------------------ Avisos
            if (store.solicitudesPorResponder.isNotEmpty) ...[
              Aviso(
                '${plural(store.solicitudesPorResponder.length, 'solicitud', 'solicitudes')} para entrar a tus clases',
                color: AppColores.morado,
                icono: Icons.how_to_reg_outlined,
                accion: 'Revisar',
                onAccion: () => ir<void>(context, const SolicitudesView()),
              ),
              const SizedBox(height: 10),
            ],
            if (porRevisar.isNotEmpty) ...[
              Aviso(
                '${plural(porRevisar.length, 'apunte espera', 'apuntes esperan')} tu revisión',
                color: AppColores.aviso,
                icono: Icons.rate_review_outlined,
                accion: 'Revisar',
                onAccion: () => ir<void>(context, const RevisionApuntesView()),
              ),
              const SizedBox(height: 10),
            ],
            if (rechazados > 0) ...[
              Aviso(
                'Revisa tus apuntes: ${plural(rechazados, 'fue rechazado', 'fueron rechazados')}',
                color: AppColores.error,
                icono: Icons.report_gmailerrorred_outlined,
                accion: 'Ver',
                onAccion: () => ir<void>(context, const MisApuntesView()),
              ),
              const SizedBox(height: 10),
            ],
            for (final s in store.misSolicitudesAbiertas) ...[
              Aviso(
                s.estado == EstadoSolicitud.pendiente
                    ? 'Solicitud pendiente: ${s.claseNombre}'
                    : 'Rechazaron tu solicitud a ${s.claseNombre}',
                color: s.estado == EstadoSolicitud.pendiente
                    ? AppColores.primario
                    : AppColores.error,
                icono: s.estado == EstadoSolicitud.pendiente
                    ? Icons.hourglass_top
                    : Icons.block,
                accion: s.estado == EstadoSolicitud.pendiente ? null : 'Quitar',
                onAccion: () => store.descartarSolicitud(s),
              ),
              const SizedBox(height: 10),
            ],

            // ------------------------------------------------ Accesos rápidos
            Row(
              children: [
                Expanded(
                  child: _AccesoRapido(
                    icono: Icons.upload_file_outlined,
                    color: AppColores.primario,
                    texto: 'Subir apunte',
                    onTap: () => abrirSubirApunte(context),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _AccesoRapido(
                    icono: Icons.document_scanner_outlined,
                    color: AppColores.terracota,
                    texto: 'Escanear páginas',
                    onTap: () => abrirSubirApunte(context, escanear: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ------------------------------------------------ Clases
            TituloBloque('Mis clases',
                accion: 'Ver todas',
                onAccion: () => irASeccion(context, Seccion.clases)),
            if (clases.isEmpty)
              Aviso(
                'Aún no estás en ninguna clase. Únete con el código que te den.',
                accion: 'Unirme',
                onAccion: () => ir<void>(context, const UnirseClaseView()),
              )
            else
              SizedBox(
                height: 130,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: clases.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, i) => _MiniClase(clase: clases[i]),
                ),
              ),
            const SizedBox(height: 20),

            // ------------------------------------------------ Recientes
            const TituloBloque('Apuntes recientes'),
            if (recientes.isEmpty)
              const TextoSuave('Todavía no hay apuntes en tus clases.')
            else
              for (final a in recientes) ...[
                TarjetaApunte(
                  apunte: a,
                  mostrarClase: true,
                  onTap: () => abrirApunte(context, a),
                ),
                const SizedBox(height: 8),
              ],
            _VerMas(
              texto: 'Ver todos los apuntes',
              onTap: () => irASeccion(context, Seccion.apuntes),
            ),
            const SizedBox(height: 12),

            // ------------------------------------------------ Favoritos
            const TituloBloque('Favoritos'),
            if (favoritos.isEmpty)
              const TextoSuave(
                  'Marca un apunte con ★ para tenerlo siempre a la mano.')
            else
              for (final a in favoritos) ...[
                TarjetaApunte(apunte: a, onTap: () => abrirApunte(context, a)),
                const SizedBox(height: 8),
              ],
            _VerMas(
              texto: 'Ver todos los favoritos',
              onTap: () => irASeccion(context, Seccion.favoritos),
            ),
            const SizedBox(height: 12),

            // ------------------------------------------------ Descargas
            const TituloBloque('Descargas'),
            if (descargas.isEmpty)
              const TextoSuave('Aquí aparecerán los apuntes que descargues.')
            else
              for (final d in descargas)
                if (store.apuntePorId(d.apunteId) case final a?) ...[
                  TarjetaApunte(
                    apunte: a,
                    subtitulo: 'Descargado ${hace(d.fecha)}',
                    onTap: () => abrirApunte(context, a),
                  ),
                  const SizedBox(height: 8),
                ],
            _VerMas(
              texto: 'Ver todas las descargas',
              onTap: () => irASeccion(context, Seccion.descargas),
            ),
          ],
        );
      },
    );
  }
}

/// Botón "Ver todos" debajo de cada bloque del Dashboard.
class _VerMas extends StatelessWidget {
  const _VerMas({required this.texto, required this.onTap});

  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: const Icon(Icons.arrow_forward, size: 18),
          label: Text(texto),
        ),
      ),
    );
  }
}

class _AccesoRapido extends StatelessWidget {
  const _AccesoRapido({
    required this.icono,
    required this.color,
    required this.texto,
    required this.onTap,
  });

  final IconData icono;
  final Color color;
  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icono, color: Colors.white, size: 28),
              const SizedBox(height: 14),
              Text(texto,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15)),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniClase extends StatelessWidget {
  const _MiniClase({required this.clase});

  final Clase clase;

  @override
  Widget build(BuildContext context) {
    final total = AppStore.instance.apuntesDeClase(clase.id).length;
    return SizedBox(
      width: 160,
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColores.bordeTarjeta, width: 1.5),
        ),
        child: InkWell(
          onTap: () => abrirClase(context, clase),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 8, color: clase.color),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(clase.nombre,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 14)),
                    const SizedBox(height: 4),
                    Text('Grupo ${clase.grupo}',
                        style: const TextStyle(
                            fontSize: 12, color: AppColores.textoSuave)),
                    const SizedBox(height: 4),
                    Text(plural(total, 'apunte', 'apuntes'),
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: clase.color)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

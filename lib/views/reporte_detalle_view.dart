import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/actividad.dart';
import '../modelos/reporte.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';
import '../widgets/visor_archivo.dart';
import 'navegacion.dart';
import 'usuario_detalle_view.dart';

/// Detalle y resolución de un reporte: apunte, motivo, reportante y
/// antecedentes; registra la resolución con revisor y fecha.
class ReporteDetalleView extends StatefulWidget {
  const ReporteDetalleView({super.key, required this.reporteId});

  final String reporteId;

  @override
  State<ReporteDetalleView> createState() => _ReporteDetalleViewState();
}

class _ReporteDetalleViewState extends State<ReporteDetalleView> {
  final _nota = TextEditingController();
  ResolucionReporte? _accion;
  bool _suspender = false;
  String? _error;

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  Future<void> _resolver(Reporte r) async {
    final accion = _accion;
    if (accion == null) {
      setState(() => _error = 'Elige qué hacer con el apunte');
      return;
    }
    final ok = await confirmar(context,
        titulo: accion.etiqueta,
        mensaje:
            '${accion.descripcion}${_suspender ? '\nAdemás se suspenderá la cuenta del autor.' : ''}\n\nTambién se resolverán los demás reportes pendientes de este apunte.',
        textoAccion: 'Confirmar',
        peligro: accion != ResolucionReporte.conservar);
    if (!ok || !mounted) return;
    final e = AppStore.instance
        .resolverReporte(r, accion, _nota.text, suspenderAutor: _suspender);
    if (e != null) {
      setState(() => _error = e);
      return;
    }
    mostrarMensaje(context, 'Reporte resuelto: ${accion.resultado}');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final r = store.reportePorId(widget.reporteId);
        if (r == null || !store.enModeracion) {
          return const PaginaNoDisponible(
              titulo: 'Reporte',
              texto: 'Solo moderación puede revisar reportes.');
        }
        final a = store.apuntePorId(r.apunteId);
        final autor = a == null ? null : store.usuarioPorId(a.autorId);
        final otros = a == null
            ? const <Reporte>[]
            : store.reportesDeApunte(a.id).where((x) => x.id != r.id).toList();
        final antecedentesAutor =
            autor == null
            ? const <RegistroModeracion>[]
            : store.antecedentesDe(autor.id);
        final resuelto = r.estado == EstadoReporte.resuelto;

        return PaginaSecundaria(
          titulo: resuelto ? 'Reporte resuelto' : 'Revisar reporte',
          desplazable: true,
          cuerpo: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (a != null) ...[
                SizedBox(
                  height: 240,
                  child: VisorApunte(apunte: a),
                ),
                const SizedBox(height: 10),
                TarjetaApunte(
                    apunte: a,
                    mostrarClase: true,
                    onTap: () => abrirApunte(context, a)),
              ] else
                const Aviso('El apunte ya no existe.'),
              const SizedBox(height: 14),
              const TituloBloque('Reporte'),
              TarjetaBase(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Motivo: ${r.motivo.etiqueta}',
                        style: const TextStyle(
                            color: AppColores.error,
                            fontWeight: FontWeight.w800)),
                    if (r.comentario.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text('"${r.comentario}"',
                          style: const TextStyle(fontStyle: FontStyle.italic)),
                    ],
                    const SizedBox(height: 8),
                    FilaDato('Reportante', store.nombreUsuario(r.reportanteId)),
                    FilaDato('Fecha', fechaHora(r.fecha)),
                    FilaDato('Estado', r.estado.etiqueta),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // ------------------------------------------- Antecedentes
              const TituloBloque('Antecedentes'),
              if (autor != null)
                TarjetaBase(
                  onTap: () => ir<void>(
                      context, UsuarioDetalleView(usuarioId: autor.id)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FilaDato('Autor', autor.nombre),
                      FilaDato('Publicados',
                          '${store.apuntesPublicadosDe(autor.id)} apuntes'),
                      FilaDato('Sanciones previas',
                          '${antecedentesAutor.length} acciones de moderación'),
                      if (autor.suspendido)
                        const FilaDato('Cuenta', 'Suspendida'),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                  otros.isEmpty
                      ? 'No hay otros reportes de este apunte.'
                      : 'Otros reportes de este apunte (${otros.length}):',
                  style: const TextStyle(
                      fontSize: 13, color: AppColores.textoSuave)),
              for (final o in otros)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                      '• ${o.motivo.etiqueta} · ${store.primerNombre(o.reportanteId)} · ${fechaCorta(o.fecha)} · ${o.estado.etiqueta}',
                      style: const TextStyle(fontSize: 13)),
                ),
              for (final b in antecedentesAutor.take(3))
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                      '• ${b.accion} (${fechaCorta(b.fecha)})${b.detalle.isEmpty ? '' : ': ${b.detalle}'}',
                      style: const TextStyle(fontSize: 13)),
                ),
              const SizedBox(height: 16),

              // ------------------------------------------- Resolución
              const TituloBloque('Resolución'),
              if (resuelto)
                TarjetaBase(
                  borde: AppColores.exito,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FilaDato('Acción', r.resolucion?.etiqueta ?? '—'),
                      if (r.notaResolucion.isNotEmpty)
                        FilaDato('Nota', r.notaResolucion),
                      FilaDato('Revisor', store.nombreUsuario(r.revisorId)),
                      FilaDato('Fecha',
                          r.resueltoEn == null ? '—' : fechaHora(r.resueltoEn!)),
                    ],
                  ),
                )
              else if (a != null) ...[
                for (final acc in ResolucionReporte.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TarjetaBase(
                      borde: _accion == acc ? AppColores.primario : null,
                      onTap: () => setState(() => _accion = acc),
                      child: Row(
                        children: [
                          Icon(
                            _accion == acc
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: _accion == acc
                                ? AppColores.primario
                                : AppColores.textoSuave,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(acc.etiqueta,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800)),
                                Text(acc.descripcion,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColores.textoSuave)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
                CampoTexto(
                  etiqueta: _accion == ResolucionReporte.conservar
                      ? 'Nota (opcional)'
                      : 'Nota de la resolución (obligatoria)',
                  controller: _nota,
                  hint: 'Por qué tomaste esta decisión',
                  lineas: 3,
                ),
                if (autor != null && store.puedeSuspender(autor) && !autor.suspendido)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _suspender,
                    onChanged: (v) => setState(() => _suspender = v),
                    title: const Text('Suspender también al autor'),
                    subtitle: const Text(
                        'Úsalo solo en faltas graves o repetidas.'),
                  ),
                const SizedBox(height: 4),
                TextoSuave(
                    'Revisor: ${store.usuarioActual?.nombre} · se registra la fecha y hora automáticamente.'),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  MensajeError(_error!),
                ],
                const SizedBox(height: 16),
                BotonAncho(
                  texto: 'Registrar resolución',
                  icono: Icons.gavel_outlined,
                  onPressed: () => _resolver(r),
                ),
              ],
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/apunte.dart';
import '../modelos/reporte.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';
import 'navegacion.dart';
import 'reporte_detalle_view.dart';

enum RangoFecha { todo, hoy, semana, mes }

extension RangoFechaX on RangoFecha {
  String get etiqueta => switch (this) {
        RangoFecha.todo => 'Cualquier fecha',
        RangoFecha.hoy => 'Hoy',
        RangoFecha.semana => 'Últimos 7 días',
        RangoFecha.mes => 'Últimos 30 días',
      };

  bool incluye(DateTime d) {
    final dias = DateTime.now().difference(d).inDays;
    return switch (this) {
      RangoFecha.todo => true,
      RangoFecha.hoy => dias < 1,
      RangoFecha.semana => dias < 7,
      RangoFecha.mes => dias < 30,
    };
  }
}

/// Pestaña "Reportes" de moderación: historial completo de reportes
/// y bitácora de acciones (quién moderó, qué hizo y cuándo).
class ReportesTab extends StatefulWidget {
  const ReportesTab({super.key});

  @override
  State<ReportesTab> createState() => _ReportesTabState();
}

class _ReportesTabState extends State<ReportesTab> {
  bool _bitacora = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TituloPagina('Reportes'),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                  value: false,
                  icon: Icon(Icons.flag_outlined),
                  label: Text('Historial')),
              ButtonSegment(
                  value: true,
                  icon: Icon(Icons.history),
                  label: Text('Bitácora')),
            ],
            selected: {_bitacora},
            onSelectionChanged: (s) => setState(() => _bitacora = s.first),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _bitacora
              ? const _Bitacora()
              : const ListaReportes(soloPendientes: false),
        ),
      ],
    );
  }
}

/// Lista de reportes filtrable por estado, motivo y fecha.
class ListaReportes extends StatefulWidget {
  const ListaReportes({super.key, required this.soloPendientes});

  final bool soloPendientes;

  @override
  State<ListaReportes> createState() => _ListaReportesState();
}

class _ListaReportesState extends State<ListaReportes> {
  EstadoReporte? _estado;
  MotivoReporte? _motivo;
  RangoFecha _rango = RangoFecha.todo;
  bool _recientes = true;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final base = widget.soloPendientes
            ? store.reportesPendientes
            : store.todosLosReportes;
        final lista = base
            .where((r) =>
                (_estado == null || r.estado == _estado) &&
                (_motivo == null || r.motivo == _motivo) &&
                _rango.incluye(r.fecha))
            .toList();
        if (!_recientes) {
          lista.sort((a, b) => a.fecha.compareTo(b.fecha));
        }

        return Column(
          children: [
            if (!widget.soloPendientes) ...[
              FiltroChips<EstadoReporte>(
                opciones: EstadoReporte.values,
                valor: _estado,
                etiqueta: (e) => e.etiqueta,
                onChanged: (e) => setState(() => _estado = e),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<MotivoReporte?>(
                    initialValue: _motivo,
                    isExpanded: true,
                    decoration: const InputDecoration(
                        labelText: 'Motivo', isDense: true),
                    items: [
                      const DropdownMenuItem<MotivoReporte?>(
                          value: null, child: Text('Todos')),
                      for (final m in MotivoReporte.values)
                        DropdownMenuItem<MotivoReporte?>(
                            value: m,
                            child: Text(m.etiqueta,
                                overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (v) => setState(() => _motivo = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<RangoFecha>(
                    initialValue: _rango,
                    isExpanded: true,
                    decoration: const InputDecoration(
                        labelText: 'Fecha', isDense: true),
                    items: [
                      for (final r in RangoFecha.values)
                        DropdownMenuItem(
                            value: r,
                            child: Text(r.etiqueta,
                                overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (v) =>
                        setState(() => _rango = v ?? RangoFecha.todo),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: Text(plural(lista.length, 'reporte', 'reportes'),
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColores.textoSuave)),
                ),
                TextButton.icon(
                  onPressed: () => setState(() => _recientes = !_recientes),
                  icon: const Icon(Icons.swap_vert, size: 18),
                  label: Text(_recientes ? 'Más recientes' : 'Más antiguos'),
                ),
              ],
            ),
            Expanded(
              child: lista.isEmpty
                  ? EstadoVacio(
                      widget.soloPendientes
                          ? 'No hay reportes pendientes. ¡Todo al día!'
                          : 'No hay reportes con esos filtros',
                      icono: Icons.task_alt)
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: lista.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) =>
                          TarjetaReporte(reporte: lista[i]),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class TarjetaReporte extends StatelessWidget {
  const TarjetaReporte({super.key, required this.reporte});

  final Reporte reporte;

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final r = reporte;
    final a = store.apuntePorId(r.apunteId);
    return TarjetaBase(
      onTap: () => ir<void>(context, ReporteDetalleView(reporteId: r.id)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AvatarCuadrado(
              texto: a?.formato.etiqueta ?? '?',
              color: a?.formato.color ?? AppColores.textoSuave,
              tamano: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a?.tema ?? 'Apunte',
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text('Motivo: ${r.motivo.etiqueta}',
                    style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColores.error)),
                Text(
                    'Reportado por ${store.primerNombre(r.reportanteId)} · ${hace(r.fecha)}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColores.textoSuave)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Etiqueta(r.estado.etiqueta, color: r.estado.color),
                    if (r.resolucion != null)
                      Etiqueta(r.resolucion!.etiqueta,
                          color: AppColores.grafito),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColores.textoSuave),
        ],
      ),
    );
  }
}

class _Bitacora extends StatelessWidget {
  const _Bitacora();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final lista = store.bitacoraReciente;
        if (lista.isEmpty) {
          return const EstadoVacio('Aún no hay acciones registradas',
              icono: Icons.history);
        }
        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 16),
          itemCount: lista.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final b = lista[i];
            final a = b.apunteId == null ? null : store.apuntePorId(b.apunteId!);
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.gavel_outlined),
              title: Text(b.accion,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text([
                'Por ${store.nombreUsuario(b.actorId)}',
                if (a != null) 'Apunte: ${a.tema}',
                if (b.usuarioId != null)
                  'Usuario: ${store.nombreUsuario(b.usuarioId)}',
                if (b.detalle.isNotEmpty) b.detalle,
                fechaHora(b.fecha),
              ].join('\n')),
              onTap: a == null ? null : () => abrirApunte(context, a),
            );
          },
        );
      },
    );
  }
}

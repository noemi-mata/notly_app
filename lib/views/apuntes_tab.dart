import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/apunte.dart';
import '../modelos/materia.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';
import 'navegacion.dart';

class _Eleccion<T> {
  const _Eleccion(this.valor);

  final T? valor;
}

/// Lista de apuntes de todas mis clases.
/// Muestra tema, materia, autor, tipo, origen, fecha y estado; se puede
/// buscar y filtrar por materia, tema, tipo, origen y estado.
class ApuntesTab extends StatefulWidget {
  const ApuntesTab({super.key});

  @override
  State<ApuntesTab> createState() => _ApuntesTabState();
}

class _ApuntesTabState extends State<ApuntesTab> {
  final _buscar = TextEditingController();
  Materia? _materia;
  TipoApunte? _tipo;
  OrigenApunte? _origen;
  EstadoApunte? _estado;

  @override
  void dispose() {
    _buscar.dispose();
    super.dispose();
  }

  bool get _hayFiltros =>
      _materia != null || _tipo != null || _origen != null || _estado != null;

  Future<void> _elegir<T>({
    required String titulo,
    required List<T> opciones,
    required String Function(T) etiqueta,
    required T? actual,
    required void Function(T?) alElegir,
  }) async {
    final r = await showModalBottomSheet<_Eleccion<T>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.7),
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(titulo,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              ListTile(
                title: const Text('Todos'),
                trailing: actual == null
                    ? const Icon(Icons.check, color: AppColores.primario)
                    : null,
                onTap: () => Navigator.pop(ctx, _Eleccion<T>(null)),
              ),
              for (final o in opciones)
                ListTile(
                  title: Text(etiqueta(o)),
                  trailing: actual == o
                      ? const Icon(Icons.check, color: AppColores.primario)
                      : null,
                  onTap: () => Navigator.pop(ctx, _Eleccion<T>(o)),
                ),
            ],
          ),
        ),
      ),
    );
    if (r != null && mounted) setState(() => alElegir(r.valor));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final materias = [
          for (final c in store.misClases)
            ...store.materiasDe(c.id, incluirArchivadas: true),
        ];
        if (_materia != null && !materias.contains(_materia)) _materia = null;

        String nombreMateria(Materia m) =>
            '${m.nombre} · ${store.clasePorId(m.claseId)?.nombre ?? ''}';

        final q = _buscar.text.trim().toLowerCase();
        final apuntes = store.apuntesAccesibles.where((a) {
          if (_materia != null && a.materiaId != _materia!.id) return false;
          if (_tipo != null && a.tipo != _tipo) return false;
          if (_origen != null && a.origen != _origen) return false;
          if (_estado != null && a.estado != _estado) return false;
          if (q.isEmpty) return true;
          final materia = store.materiaPorId(a.materiaId)?.nombre ?? '';
          return a.tema.toLowerCase().contains(q) ||
              a.descripcion.toLowerCase().contains(q) ||
              materia.toLowerCase().contains(q) ||
              store.nombreUsuario(a.autorId).toLowerCase().contains(q);
        }).toList();

        Widget chip(String nombre, String? valor, VoidCallback onTap) =>
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text(valor == null ? nombre : '$nombre: $valor'),
                selected: valor != null,
                onSelected: (_) => onTap(),
              ),
            );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloPagina('Apuntes'),
            const SizedBox(height: 16),
            CampoBusqueda(
              controller: _buscar,
              hint: 'Buscar por tema, materia o autor…',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  chip(
                    'Materia',
                    _materia?.nombre,
                    () => _elegir<Materia>(
                      titulo: 'Materia',
                      opciones: materias,
                      etiqueta: nombreMateria,
                      actual: _materia,
                      alElegir: (v) => _materia = v,
                    ),
                  ),
                  chip(
                    'Tipo',
                    _tipo?.etiqueta,
                    () => _elegir<TipoApunte>(
                      titulo: 'Tipo de apunte',
                      opciones: TipoApunte.values,
                      etiqueta: (t) => t.etiqueta,
                      actual: _tipo,
                      alElegir: (v) => _tipo = v,
                    ),
                  ),
                  chip(
                    'Origen',
                    _origen?.etiqueta,
                    () => _elegir<OrigenApunte>(
                      titulo: 'Origen',
                      opciones: OrigenApunte.values,
                      etiqueta: (o) => o.etiqueta,
                      actual: _origen,
                      alElegir: (v) => _origen = v,
                    ),
                  ),
                  chip(
                    'Estado',
                    _estado?.etiqueta,
                    () => _elegir<EstadoApunte>(
                      titulo: 'Estado',
                      opciones: EstadoApunte.values
                          .where((e) => e != EstadoApunte.retirado)
                          .toList(),
                      etiqueta: (e) => e.etiqueta,
                      actual: _estado,
                      alElegir: (v) => _estado = v,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(plural(apuntes.length, 'apunte', 'apuntes'),
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColores.textoSuave)),
                ),
                if (_hayFiltros || q.isNotEmpty)
                  TextButton(
                    onPressed: () => setState(() {
                      _materia = null;
                      _tipo = null;
                      _origen = null;
                      _estado = null;
                      _buscar.clear();
                    }),
                    child: const Text('Limpiar filtros'),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Expanded(
              child: apuntes.isEmpty
                  ? EstadoVacio(
                      store.apuntesAccesibles.isEmpty
                          ? 'Aún no hay apuntes en tus clases.'
                          : 'Ningún apunte coincide con los filtros.',
                      icono: Icons.description_outlined)
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 96),
                      itemCount: apuntes.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final a = apuntes[i];
                        return TarjetaApunte(
                          apunte: a,
                          mostrarClase: true,
                          onTap: () => abrirApunte(context, a),
                          onDescargar: () => descargarApunte(context, a),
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

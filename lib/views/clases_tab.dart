import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/clase.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import 'clase_form_view.dart';
import 'miembros_view.dart';
import 'navegacion.dart';
import 'unirse_clase_view.dart';

class _Grupo {
  const _Grupo(this.rol, this.titulo, this.descripcion, this.icono, this.color);

  final RolClase rol;
  final String titulo;
  final String descripcion;
  final IconData icono;
  final Color color;
}

/// Mis clases, en orden: donde soy Administrador, donde soy Moderador y
/// donde soy Miembro. Dentro de cada grupo, primero las visibles y luego
/// las ocultas. (Las clases no se archivan: solo se ocultan.)
class ClasesTab extends StatefulWidget {
  const ClasesTab({super.key});

  @override
  State<ClasesTab> createState() => _ClasesTabState();
}

class _ClasesTabState extends State<ClasesTab> {
  final _buscar = TextEditingController();
  final Set<RolClase> _cerrados = {};
  final Set<RolClase> _ocultasAbiertas = {};

  static const _grupos = [
    _Grupo(RolClase.administrador, 'Donde soy administrador',
        'Las creaste o te nombraron administrador: editas la clase y gestionas a sus miembros.',
        Icons.admin_panel_settings_outlined, AppColores.texto),
    _Grupo(RolClase.moderador, 'Donde soy moderador',
        'Gestionas materias, revisas apuntes y ves el código.',
        Icons.shield_outlined, AppColores.morado),
    _Grupo(RolClase.miembro, 'Donde soy miembro',
        'Ves, subes, descargas y reportas apuntes.',
        Icons.school_outlined, AppColores.primario),
  ];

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
        final q = _buscar.text.trim().toLowerCase();
        final clases = store.misClases
            .where((c) =>
                c.nombre.toLowerCase().contains(q) ||
                c.grupo.toLowerCase().contains(q))
            .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloPagina('Mis clases'),
            const SizedBox(height: 16),
            CampoBusqueda(
              controller: _buscar,
              hint: 'Buscar por nombre o grupo…',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        ir<void>(context, const UnirseClaseView()),
                    icon: const Icon(Icons.login, size: 18),
                    label: const Text('Unirme'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 44)),
                    onPressed: () => ir<void>(context, const ClaseFormView()),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Crear clase'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: clases.isEmpty
                  ? EstadoVacio(
                      q.isNotEmpty
                          ? 'Ninguna clase coincide con tu búsqueda.'
                          : 'No tienes clases todavía. Únete con un código o crea una.',
                      icono: Icons.menu_book_outlined)
                  : RefreshIndicator(
                      onRefresh: store.recargar,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 16),
                        children: [
                          for (final g in _grupos)
                            ..._seccion(
                              context,
                              g,
                              clases
                                  .where((c) => store.rolEn(c) == g.rol)
                                  .toList(),
                            ),
                        ],
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  /// Grupo plegable con sus clases visibles y, aparte, las ocultas.
  List<Widget> _seccion(BuildContext context, _Grupo g, List<Clase> lista) {
    if (lista.isEmpty) return const [];
    final store = AppStore.instance;
    final abierto = !_cerrados.contains(g.rol);
    final visibles = lista.where((c) => !store.estaOculta(c)).toList();
    final ocultas = lista.where(store.estaOculta).toList();
    final verOcultas = _ocultasAbiertas.contains(g.rol);

    return [
      InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => setState(() {
          if (abierto) {
            _cerrados.add(g.rol);
          } else {
            _cerrados.remove(g.rol);
          }
        }),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Icon(g.icono, size: 20, color: g.color),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${g.titulo} (${lista.length})',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: g.color)),
                    Text(g.descripcion,
                        style: const TextStyle(
                            fontSize: 12, color: AppColores.textoSuave)),
                  ],
                ),
              ),
              Icon(abierto ? Icons.expand_less : Icons.expand_more,
                  color: AppColores.textoSuave),
            ],
          ),
        ),
      ),
      if (abierto) ...[
        _subtitulo('Visibles (${visibles.length})', Icons.visibility_outlined),
        if (visibles.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: TextoSuave('Todas las clases de este grupo están ocultas.'),
          ),
        for (final c in visibles) ...[
          _tarjeta(context, c),
          const SizedBox(height: 10),
        ],
        if (ocultas.isNotEmpty) ...[
          InkWell(
            onTap: () => setState(() {
              if (verOcultas) {
                _ocultasAbiertas.remove(g.rol);
              } else {
                _ocultasAbiertas.add(g.rol);
              }
            }),
            child: _subtitulo(
                'Ocultas (${ocultas.length})', Icons.visibility_off_outlined,
                flecha: verOcultas ? Icons.expand_less : Icons.expand_more),
          ),
          if (verOcultas)
            for (final c in ocultas) ...[
              Opacity(opacity: 0.75, child: _tarjeta(context, c)),
              const SizedBox(height: 10),
            ],
        ],
      ],
      const Divider(height: 20),
    ];
  }

  Widget _subtitulo(String texto, IconData icono, {IconData? flecha}) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8, top: 2),
      child: Row(
        children: [
          Icon(icono, size: 16, color: AppColores.textoSuave),
          const SizedBox(width: 6),
          Expanded(
            child: Text(texto,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColores.textoSuave)),
          ),
          if (flecha != null)
            Icon(flecha, size: 20, color: AppColores.textoSuave),
        ],
      ),
    );
  }

  Widget _tarjeta(BuildContext context, Clase c) {
    final store = AppStore.instance;
    final oculta = store.estaOculta(c);
    return TarjetaClase(
      clase: c,
      onTap: () => abrirClase(context, c),
      trailing: PopupMenuButton<String>(
        tooltip: 'Más opciones',
        icon: const Icon(Icons.more_vert),
        onSelected: (v) {
          switch (v) {
            case 'abrir':
              abrirClase(context, c);
            case 'miembros':
              ir<void>(context, MiembrosView(claseId: c.id));
            case 'ocultar':
              store.alternarOculta(c);
              mostrarMensaje(
                context,
                oculta ? 'Clase visible otra vez' : 'Clase oculta',
                accion: 'Deshacer',
                alAccion: () => store.alternarOculta(c),
              );
          }
        },
        itemBuilder: (_) => [
          const PopupMenuItem(
            value: 'abrir',
            child: ListTile(
                leading: Icon(Icons.open_in_new), title: Text('Abrir clase')),
          ),
          const PopupMenuItem(
            value: 'miembros',
            child: ListTile(
                leading: Icon(Icons.people_outline), title: Text('Miembros')),
          ),
          PopupMenuItem(
            value: 'ocultar',
            child: ListTile(
              leading: Icon(oculta
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined),
              title: Text(oculta ? 'Mostrar clase' : 'Ocultar clase'),
            ),
          ),
        ],
      ),
    );
  }
}

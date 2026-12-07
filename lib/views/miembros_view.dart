import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/clase.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';

/// Lista de miembros como pantalla independiente.
class MiembrosView extends StatelessWidget {
  const MiembrosView({super.key, required this.claseId});

  final String claseId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final c = AppStore.instance.clasePorId(claseId);
        return PaginaSecundaria(
          titulo: c == null ? 'Miembros' : 'Miembros · ${c.nombre}',
          tamanoTitulo: 19,
          cuerpo: ListaMiembros(claseId: claseId),
        );
      },
    );
  }
}

/// Usuario, rol dentro de la clase y fecha de ingreso.
/// El administrador de la clase puede cambiar roles o retirar miembros.
class ListaMiembros extends StatefulWidget {
  const ListaMiembros({super.key, required this.claseId});

  final String claseId;

  @override
  State<ListaMiembros> createState() => _ListaMiembrosState();
}

class _ListaMiembrosState extends State<ListaMiembros> {
  final _buscar = TextEditingController();

  @override
  void dispose() {
    _buscar.dispose();
    super.dispose();
  }

  /// Formulario de membresía para cambiar un rol autorizado.
  Future<void> _cambiarRol(Clase c, Membresia m) async {
    final store = AppStore.instance;
    final nuevo = await showDialog<RolClase>(
      context: context,
      builder: (ctx) {
        var elegido = m.rol;
        return StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            title: Text('Rol de ${store.nombreUsuario(m.usuarioId)}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final r in RolClase.values)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    onTap: () => setLocal(() => elegido = r),
                    leading: Icon(
                      r == elegido
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: r == elegido
                          ? AppColores.primario
                          : AppColores.textoSuave,
                    ),
                    title: Text(r.etiqueta,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(r.descripcion),
                  ),
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancelar')),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, elegido),
                  child: const Text('Guardar')),
            ],
          ),
        );
      },
    );
    if (nuevo == null || !mounted) return;
    final e = store.cambiarRol(c, m.usuarioId, nuevo);
    mostrarMensaje(context, e ?? 'Rol actualizado a ${nuevo.etiqueta}');
  }

  Future<void> _retirar(Clase c, Membresia m) async {
    final store = AppStore.instance;
    final ok = await confirmar(context,
        titulo: 'Retirar de la clase',
        mensaje:
            '¿Retirar a ${store.nombreUsuario(m.usuarioId)} de "${c.nombre}"? Sus apuntes se conservan.',
        textoAccion: 'Retirar',
        peligro: true);
    if (!ok || !mounted) return;
    final e = store.retirarMiembro(c, m.usuarioId);
    mostrarMensaje(context, e ?? 'Miembro retirado');
  }

  void _consultar(Clase c, Membresia m) {
    final store = AppStore.instance;
    final u = store.usuarioPorId(m.usuarioId);
    final publicados = store
        .apuntesDeClase(c.id)
        .where((a) => a.autorId == m.usuarioId)
        .length;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(u?.nombre ?? 'Cuenta eliminada',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              FilaDato('Rol en la clase', m.rol.etiqueta),
              FilaDato('Ingresó', fechaCorta(m.fechaIngreso)),
              FilaDato('Apuntes aquí', '$publicados'),
              if (c.docenteId == m.usuarioId)
                const FilaDato('Docente', 'Sí, de esta clase'),
              const SizedBox(height: 8),
              TextoSuave(m.rol.descripcion),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final c = store.clasePorId(widget.claseId);
    if (c == null) return const EstadoVacio('La clase ya no existe');
    final edita = store.puedeEditarClase(c);
    final yo = store.membresia(c.id);
    final q = _buscar.text.trim().toLowerCase();
    final miembros = store
        .miembrosDe(c)
        .where((m) => store.nombreUsuario(m.usuarioId).toLowerCase().contains(q))
        .toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 88),
      children: [
        if (yo != null) ...[
          TarjetaBase(
            borde: AppColores.primario,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tu membresía',
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                    '${yo.rol.etiqueta} desde el ${fechaCorta(yo.fechaIngreso)}',
                    style: const TextStyle(color: AppColores.textoSuave)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    if (!c.archivada)
                      OutlinedButton.icon(
                        onPressed: () {
                          store.alternarOculta(c);
                          mostrarMensaje(
                              context,
                              store.estaOculta(c)
                                  ? 'Clase oculta de tu lista'
                                  : 'Clase visible en tu lista');
                        },
                        icon: Icon(
                            yo.oculta
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 18),
                        label: Text(yo.oculta ? 'Mostrar' : 'Ocultar'),
                      ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: AppColores.error,
                          side: const BorderSide(
                              color: AppColores.error, width: 1.5)),
                      onPressed: () async {
                        final nav = Navigator.of(context);
                        final ok = await confirmar(context,
                            titulo: 'Salir de la clase',
                            mensaje:
                                'Dejarás de ver los apuntes de "${c.nombre}".',
                            textoAccion: 'Salir',
                            peligro: true);
                        if (!ok || !mounted) return;
                        final e = store.salirDeClase(c);
                        if (e != null) {
                          mostrarMensaje(this.context, e);
                        } else {
                          nav.popUntil((r) => r.isFirst);
                        }
                      },
                      icon: const Icon(Icons.logout, size: 18),
                      label: const Text('Salir'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        CampoBusqueda(
          controller: _buscar,
          hint: 'Buscar por nombre…',
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        if (miembros.isEmpty)
          const EstadoVacio('Nadie coincide con tu búsqueda'),
        for (final m in miembros) ...[
          TarjetaBase(
            onTap: () => _consultar(c, m),
            child: Row(
              children: [
                AvatarCuadrado(
                  texto: store.usuarioPorId(m.usuarioId)?.iniciales ?? '?',
                  color: m.rol == RolClase.administrador
                      ? AppColores.texto
                      : m.rol == RolClase.moderador
                          ? AppColores.morado
                          : AppColores.primario,
                  tamano: 40,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.usuarioId == store.usuarioActual?.id
                            ? '${store.nombreUsuario(m.usuarioId)} (tú)'
                            : store.nombreUsuario(m.usuarioId),
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                          '${m.rol.etiqueta} · desde ${fechaCorta(m.fechaIngreso)}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColores.textoSuave)),
                      if (c.docenteId == m.usuarioId) ...[
                        const SizedBox(height: 4),
                        const Etiqueta('Docente', color: AppColores.verde),
                      ],
                    ],
                  ),
                ),
                if (edita && m.usuarioId != store.usuarioActual?.id)
                  PopupMenuButton<String>(
                    tooltip: 'Acciones',
                    onSelected: (v) => v == 'rol'
                        ? _cambiarRol(c, m)
                        : _retirar(c, m),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'rol',
                        child: ListTile(
                            leading: Icon(Icons.badge_outlined),
                            title: Text('Cambiar rol')),
                      ),
                      PopupMenuItem(
                        value: 'retirar',
                        child: ListTile(
                            leading: Icon(Icons.person_remove_outlined,
                                color: AppColores.error),
                            title: Text('Retirar de la clase',
                                style: TextStyle(color: AppColores.error))),
                      ),
                    ],
                  )
                else if (edita)
                  IconButton(
                    tooltip: 'Cambiar mi rol',
                    icon: const Icon(Icons.badge_outlined),
                    onPressed: () => _cambiarRol(c, m),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

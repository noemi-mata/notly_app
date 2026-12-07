import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/usuario.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';
import 'navegacion.dart';
import 'usuario_detalle_view.dart';

/// Filtro de estado compartido (el Dashboard abre la lista de suspendidos).
/// null = todos, false = activos, true = suspendidos.
final ValueNotifier<bool?> filtroEstadoUsuarios = ValueNotifier(null);

/// Administración de usuarios: búsqueda por nombre o correo y filtros por
/// rol global y estado.
class UsuariosTab extends StatefulWidget {
  const UsuariosTab({super.key});

  @override
  State<UsuariosTab> createState() => _UsuariosTabState();
}

class _UsuariosTabState extends State<UsuariosTab> {
  final _buscar = TextEditingController();
  RolGlobal? _rol;

  @override
  void dispose() {
    _buscar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([AppStore.instance, filtroEstadoUsuarios]),
      builder: (context, _) {
        final store = AppStore.instance;
        final q = _buscar.text.trim().toLowerCase();
        final estado = filtroEstadoUsuarios.value;
        final lista = store.usuariosActivos.where((u) {
          final okTexto = q.isEmpty ||
              u.nombre.toLowerCase().contains(q) ||
              u.correo.toLowerCase().contains(q);
          final okRol = _rol == null || u.rol == _rol;
          final okEstado = estado == null || u.suspendido == estado;
          return okTexto && okRol && okEstado;
        }).toList()
          ..sort((a, b) => a.nombre.compareTo(b.nombre));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TituloPagina('Usuarios',
                derecha: store.esAdministrador
                    ? const Insignia('ADMIN')
                    : const Insignia('MODERADOR', color: AppColores.morado)),
            const SizedBox(height: 12),
            CampoBusqueda(
              controller: _buscar,
              hint: 'Buscar por nombre o correo…',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            FiltroChips<RolGlobal>(
              opciones: RolGlobal.values,
              valor: _rol,
              etiqueta: (r) => r.etiqueta,
              textoTodos: 'Todos los roles',
              onChanged: (r) => setState(() => _rol = r),
            ),
            const SizedBox(height: 6),
            FiltroChips<bool>(
              opciones: const [false, true],
              valor: estado,
              etiqueta: (s) => s ? 'Suspendidos' : 'Activos',
              textoTodos: 'Cualquier estado',
              onChanged: (s) => filtroEstadoUsuarios.value = s,
            ),
            const SizedBox(height: 8),
            Text(plural(lista.length, 'usuario', 'usuarios'),
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: AppColores.textoSuave)),
            const SizedBox(height: 8),
            Expanded(
              child: lista.isEmpty
                  ? const EstadoVacio('Nadie coincide con la búsqueda',
                      icono: Icons.person_search_outlined)
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: lista.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final u = lista[i];
                        return TarjetaBase(
                          onTap: () => ir<void>(
                              context, UsuarioDetalleView(usuarioId: u.id)),
                          child: Row(
                            children: [
                              AvatarCuadrado(
                                texto: u.iniciales,
                                color: u.suspendido
                                    ? AppColores.error
                                    : u.rol == RolGlobal.usuario
                                        ? AppColores.primario
                                        : AppColores.morado,
                                tamano: 44,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        u.id == store.usuarioActual?.id
                                            ? '${u.nombre} (tú)'
                                            : u.nombre,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700)),
                                    Text(u.correo,
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColores.textoSuave)),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 6,
                                      children: [
                                        Etiqueta(u.rol.etiqueta,
                                            color: u.rol == RolGlobal.usuario
                                                ? AppColores.primario
                                                : AppColores.morado),
                                        Etiqueta(
                                            u.suspendido
                                                ? 'Suspendido'
                                                : 'Activo',
                                            color: u.suspendido
                                                ? AppColores.error
                                                : AppColores.exito),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right,
                                  color: AppColores.textoSuave),
                            ],
                          ),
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

import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/usuario.dart';
import 'app_tema.dart';

/// Secciones del menú inferior.
/// Usuario: Inicio, Mis clases, Apuntes, Favoritos, Descargas, Perfil
/// (subir/escanear va en el botón flotante y en los accesos rápidos).
/// Moderación: Panel, Cola, Clases, Reportes, Usuarios, Perfil.
enum Seccion {
  inicio,
  clases,
  apuntes,
  favoritos,
  descargas,
  perfil,
  panel,
  cola,
  clasesMod,
  reportes,
  usuarios,
}

/// Sección activa (compartida por todas las pantallas).
final ValueNotifier<Seccion> seccionActual = ValueNotifier(Seccion.inicio);

extension SeccionX on Seccion {
  String get etiqueta => switch (this) {
        Seccion.inicio => 'Inicio',
        Seccion.clases => 'Clases',
        Seccion.apuntes => 'Apuntes',
        Seccion.favoritos => 'Favoritos',
        Seccion.descargas => 'Descargas',
        Seccion.perfil => 'Perfil',
        Seccion.panel => 'Panel',
        Seccion.cola => 'Cola',
        Seccion.clasesMod => 'Clases',
        Seccion.reportes => 'Reportes',
        Seccion.usuarios => 'Usuarios',
      };

  IconData get icono => switch (this) {
        Seccion.inicio => Icons.home_outlined,
        Seccion.clases => Icons.menu_book_outlined,
        Seccion.apuntes => Icons.description_outlined,
        Seccion.favoritos => Icons.star_border,
        Seccion.descargas => Icons.file_download_outlined,
        Seccion.perfil => Icons.person_outline,
        Seccion.panel => Icons.space_dashboard_outlined,
        Seccion.cola => Icons.pending_actions_outlined,
        Seccion.clasesMod => Icons.school_outlined,
        Seccion.reportes => Icons.flag_outlined,
        Seccion.usuarios => Icons.group_outlined,
      };
}

List<Seccion> seccionesDisponibles() => AppStore.instance.enModeracion
    ? const [
        Seccion.panel,
        Seccion.cola,
        Seccion.clasesMod,
        Seccion.reportes,
        Seccion.usuarios,
        Seccion.perfil,
      ]
    : const [
        Seccion.inicio,
        Seccion.clases,
        Seccion.apuntes,
        Seccion.favoritos,
        Seccion.descargas,
        Seccion.perfil,
      ];

/// Si la sección guardada no existe en la vista actual, usa la primera.
Seccion seccionValida() {
  final lista = seccionesDisponibles();
  return lista.contains(seccionActual.value) ? seccionActual.value : lista.first;
}

void irASeccion(BuildContext context, Seccion s) {
  seccionActual.value = s;
  Navigator.of(context).popUntil((r) => r.isFirst);
}

class MenuInferior extends StatelessWidget {
  const MenuInferior({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([AppStore.instance, seccionActual]),
      builder: (context, _) {
        if (AppStore.instance.usuarioActual == null) {
          return const SizedBox.shrink();
        }
        final secciones = seccionesDisponibles();
        final actual = seccionValida();
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              top: BorderSide(color: AppColores.bordeTarjeta, width: 1.5),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                for (final s in secciones)
                  Expanded(
                    child: _ItemMenu(
                      seccion: s,
                      activo: s == actual,
                      onTap: () => irASeccion(context, s),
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

class _ItemMenu extends StatelessWidget {
  const _ItemMenu({
    required this.seccion,
    required this.activo,
    required this.onTap,
  });

  final Seccion seccion;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = activo ? AppColores.primario : AppColores.textoSuave;
    return Semantics(
      selected: activo,
      button: true,
      label: seccion.etiqueta,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 62,
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: activo ? AppColores.primario : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(seccion.icono, size: 22, color: color),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  seccion.etiqueta,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: color,
                    fontWeight: activo ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Menú secundario de la esquina: solo para moderadores y administradores.
/// Cambia entre la vista de usuario y la vista de moderación.
class MenuEsquina extends StatelessWidget {
  const MenuEsquina({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final u = store.usuarioActual;
        if (u == null || !store.puedeModerar) return const SizedBox.shrink();

        String nombre(Vista v) =>
            v == Vista.usuario ? 'Usuario' : u.rol.etiqueta;

        return PopupMenuButton<Vista>(
          tooltip: 'Cambiar de vista',
          icon: const Icon(Icons.manage_accounts_outlined,
              color: AppColores.texto),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          onSelected: (nueva) {
            final nav = Navigator.of(context);
            store.cambiarVista(nueva);
            seccionActual.value = seccionesDisponibles().first;
            nav.popUntil((r) => r.isFirst);
          },
          itemBuilder: (_) => [
            const PopupMenuItem<Vista>(
              enabled: false,
              child: Text('Usar la app como…',
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColores.primario)),
            ),
            const PopupMenuDivider(),
            for (final v in Vista.values)
              PopupMenuItem<Vista>(
                value: v,
                child: Row(
                  children: [
                    Icon(
                      v == store.vista
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: v == store.vista
                          ? AppColores.primario
                          : AppColores.textoSuave,
                    ),
                    const SizedBox(width: 12),
                    Text(nombre(v),
                        style: TextStyle(
                            fontWeight: v == store.vista
                                ? FontWeight.w800
                                : FontWeight.w600)),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

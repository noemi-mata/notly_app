import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../data/push_service.dart';
import '../widgets/componentes.dart';
import '../widgets/menu_inferior.dart';
import 'admin_clases_view.dart';
import 'apuntes_tab.dart';
import 'clases_tab.dart';
import 'cola_moderacion_tab.dart';
import 'dashboard_moderacion_tab.dart';
import 'dashboard_usuario_tab.dart';
import 'descargas_tab.dart';
import 'favoritos_tab.dart';
import 'navegacion.dart';
import 'notificaciones_view.dart';
import 'perfil_tab.dart';
import 'reportes_tab.dart';
import 'usuarios_tab.dart';

/// Pantalla base con el menú inferior. Cada pestaña es un widget.
class ShellView extends StatefulWidget {
  const ShellView({super.key});

  @override
  State<ShellView> createState() => _ShellViewState();
}

class _ShellViewState extends State<ShellView> {
  @override
  void initState() {
    super.initState();
    seccionActual.value = seccionesDisponibles().first;
    AppStore.instance.errores.addListener(_mostrarError);
    PushService.mensajePrimerPlano.addListener(_mensajeRecibido);
    PushService.mensajeAbierto.addListener(_mensajeTocado);
    // Si la app se abrió tocando una notificación.
    WidgetsBinding.instance.addPostFrameCallback((_) => _mensajeTocado());
  }

  @override
  void dispose() {
    AppStore.instance.errores.removeListener(_mostrarError);
    PushService.mensajePrimerPlano.removeListener(_mensajeRecibido);
    PushService.mensajeAbierto.removeListener(_mensajeTocado);
    super.dispose();
  }

  void _mostrarError() {
    final e = AppStore.instance.errores.value;
    if (e == null || !mounted) return;
    AppStore.instance.errores.value = null;
    mostrarMensaje(context, e);
  }

  /// Push recibido con la app abierta: aviso arriba y datos al día.
  void _mensajeRecibido() {
    final m = PushService.mensajePrimerPlano.value;
    if (m == null || !mounted) return;
    AppStore.instance.recargar();
    final titulo = m.notification?.title ?? 'Notly';
    final cuerpo = m.notification?.body ?? '';
    final tipo = (m.data['tipo'] ?? '') as String;
    final id = m.data['id'] as String?;
    mostrarMensaje(context, cuerpo.isEmpty ? titulo : '$titulo: $cuerpo',
        accion: id == null ? null : 'Ver',
        alAccion: () => abrirDestino(context, tipo, id));
  }

  /// Se tocó una notificación del sistema.
  void _mensajeTocado() {
    final m = PushService.mensajeAbierto.value;
    if (m == null || !mounted) return;
    PushService.mensajeAbierto.value = null;
    abrirDestino(context, (m.data['tipo'] ?? '') as String,
        m.data['id'] as String?);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([seccionActual, AppStore.instance]),
      builder: (context, _) {
        final seccion = seccionValida();
        final cuerpo = switch (seccion) {
          Seccion.inicio => const DashboardUsuarioTab(),
          Seccion.clases => const ClasesTab(),
          Seccion.apuntes => const ApuntesTab(),
          Seccion.favoritos => const FavoritosTab(),
          Seccion.descargas => const DescargasTab(),
          Seccion.perfil => const PerfilTab(),
          Seccion.panel => const DashboardModeracionTab(),
          Seccion.cola => const ColaModeracionTab(),
          Seccion.clasesMod => const AdminClasesView(comoPestana: true),
          Seccion.reportes => const ReportesTab(),
          Seccion.usuarios => const UsuariosTab(),
        };
        final conBotonSubir =
            seccion == Seccion.inicio || seccion == Seccion.apuntes;
        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: cuerpo,
            ),
          ),
          floatingActionButton: conBotonSubir
              ? FloatingActionButton.extended(
                  heroTag: 'subir',
                  onPressed: () => abrirSubirApunte(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Subir apunte'),
                )
              : null,
          bottomNavigationBar: const MenuInferior(),
        );
      },
    );
  }
}

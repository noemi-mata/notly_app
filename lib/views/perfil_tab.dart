import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/apunte.dart';
import '../modelos/usuario.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';
import '../widgets/menu_inferior.dart';
import 'cuenta_views.dart';
import 'mis_apuntes_view.dart';
import 'navegacion.dart';
import 'politicas_view.dart';
import 'reportes_usuario_view.dart';

/// Perfil: datos, contraseña, apuntes propios, reportes, cierre de sesión
/// y eliminación de cuenta.
class PerfilTab extends StatelessWidget {
  const PerfilTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final u = store.usuarioActual;
        if (u == null) return const SizedBox.shrink();

        Widget opcion(IconData icono, String texto, VoidCallback onTap,
                {Color? color, String? detalle}) =>
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: Icon(icono, color: color ?? AppColores.texto),
              title: Text(texto,
                  style: TextStyle(
                      fontWeight: FontWeight.w700, color: color)),
              subtitle: detalle == null ? null : Text(detalle),
              trailing: const Icon(Icons.chevron_right),
              onTap: onTap,
            );

        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const TituloPagina('Perfil'),
            const SizedBox(height: 16),
            Center(
              child: Column(
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: AppColores.texto,
                        borderRadius: BorderRadius.circular(22)),
                    child: Text(u.iniciales,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(height: 12),
                  Text(u.nombre,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(u.correo,
                      style: const TextStyle(color: AppColores.textoSuave)),
                  const SizedBox(height: 8),
                  Insignia('ROL GLOBAL: ${u.rol.etiqueta.toUpperCase()}',
                      color: u.rol == RolGlobal.usuario
                          ? AppColores.primario
                          : AppColores.morado),
                  const SizedBox(height: 4),
                  Text('Miembro desde ${fechaCorta(u.creadoEn)}',
                      style: const TextStyle(
                          fontSize: 12, color: AppColores.textoSuave)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            RejillaMetricas(metricas: [
              MetricaCard(
                valor: '${store.misClases.length}',
                etiqueta: 'Clases',
                onTap: () => irASeccion(context, Seccion.clases),
              ),
              MetricaCard(
                valor: '${store.misApuntes.where((a) => a.estado != EstadoApunte.retirado).length}',
                etiqueta: 'Mis apuntes',
                onTap: () => ir<void>(context, const MisApuntesView()),
              ),
              MetricaCard(
                valor: '${store.favoritosDelUsuario.length}',
                etiqueta: 'Favoritos',
                onTap: () => irASeccion(context, Seccion.favoritos),
              ),
              MetricaCard(
                valor: '${store.historialDescargas.length}',
                etiqueta: 'Descargas',
                onTap: () => irASeccion(context, Seccion.descargas),
              ),
            ]),
            const SizedBox(height: 16),
            const TextoSeccion('Cuenta'),
            opcion(Icons.edit_outlined, 'Editar nombre y correo',
                () => ir<void>(context, const EditarPerfilView())),
            opcion(Icons.lock_outline, 'Cambiar contraseña',
                () => ir<void>(context, const CambiarContrasenaView())),
            const Divider(),
            const TextoSeccion('Mi actividad'),
            opcion(Icons.description_outlined, 'Mis apuntes',
                () => ir<void>(context, const MisApuntesView()),
                detalle: 'Publicados, pendientes, rechazados y retirados'),
            opcion(Icons.flag_outlined, 'Mis reportes',
                () => ir<void>(context, const MisReportesView()),
                detalle: '${store.misReportes.length} enviados'),
            opcion(Icons.policy_outlined, 'Políticas de uso',
                () => ir<void>(context, const PoliticasView())),
            const Divider(),
            const SizedBox(height: 8),
            BotonAncho(
              texto: 'Cerrar sesión',
              icono: Icons.logout,
              contorno: true,
              peligro: true,
              onPressed: () async {
                final ok = await confirmar(context,
                    titulo: 'Cerrar sesión',
                    mensaje: '¿Quieres salir de tu cuenta?',
                    textoAccion: 'Cerrar sesión');
                if (ok) store.cerrarSesion();
              },
            ),
            if (store.puedeEliminarCuenta) ...[
              const SizedBox(height: 4),
              Center(
                child: TextButton(
                  style: TextButton.styleFrom(
                      foregroundColor: AppColores.error),
                  onPressed: () =>
                      ir<void>(context, const EliminarCuentaView()),
                  child: const Text('Eliminar mi cuenta'),
                ),
              ),
            ] else ...[
              const SizedBox(height: 10),
              const TextoSuave(
                  'La cuenta de administrador no se puede eliminar.',
                  centrado: true),
            ],
          ],
        );
      },
    );
  }
}

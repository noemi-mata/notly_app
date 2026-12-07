import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/usuario.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';
import 'admin_clases_view.dart';

/// Consultar una cuenta, suspenderla/reactivarla o cambiar su rol global.
class UsuarioDetalleView extends StatelessWidget {
  const UsuarioDetalleView({super.key, required this.usuarioId});

  final String usuarioId;

  Future<void> _cambiarRol(BuildContext context, Usuario u) async {
    final nuevo = await showDialog<RolGlobal>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Rol global de ${u.nombre}'),
        children: [
          for (final r in RolGlobal.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, r),
              child: Row(
                children: [
                  Icon(
                    r == u.rol
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: r == u.rol
                        ? AppColores.primario
                        : AppColores.textoSuave,
                  ),
                  const SizedBox(width: 12),
                  Text(r.etiqueta),
                ],
              ),
            ),
        ],
      ),
    );
    if (nuevo == null || nuevo == u.rol || !context.mounted) return;
    final ok = await confirmar(context,
        titulo: 'Cambiar rol global',
        mensaje:
            '${u.nombre} pasará de ${u.rol.etiqueta} a ${nuevo.etiqueta}. Esto cambia sus permisos en toda la plataforma (no en sus clases).',
        textoAccion: 'Cambiar');
    if (!ok || !context.mounted) return;
    final e = AppStore.instance.cambiarRolGlobal(u, nuevo);
    mostrarMensaje(context, e ?? 'Rol actualizado');
    // Al nombrar a un moderador, el administrador le asigna sus clases.
    if (e == null && nuevo == RolGlobal.moderador && context.mounted) {
      await elegirClasesDeModerador(context, u);
    }
  }

  Future<void> _suspender(BuildContext context, Usuario u) async {
    final motivo = await pedirTexto(context,
        titulo: 'Suspender cuenta',
        etiqueta: 'Motivo (se le mostrará al iniciar sesión)',
        mensaje: '${u.nombre} no podrá iniciar sesión hasta que la reactiven.',
        textoAccion: 'Suspender',
        peligro: true);
    if (motivo == null || !context.mounted) return;
    final e = AppStore.instance.suspender(u, motivo);
    mostrarMensaje(context, e ?? 'Cuenta suspendida');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final u = store.usuarioPorId(usuarioId);
        if (u == null || !store.puedeModerar) {
          return const PaginaNoDisponible(
              titulo: 'Usuario',
              texto: 'Solo moderación puede consultar cuentas.');
        }
        final antecedentes = store.antecedentesDe(u.id);
        final reportesRecibidos = store.reportes
            .where((r) => store.apuntePorId(r.apunteId)?.autorId == u.id)
            .length;
        final esYo = u.id == store.usuarioActual?.id;

        return PaginaSecundaria(
          titulo: 'Cuenta',
          desplazable: true,
          cuerpo: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AvatarCuadrado(
                      texto: u.iniciales,
                      color: u.suspendido ? AppColores.error : AppColores.texto,
                      tamano: 60),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(u.nombre,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w800)),
                        Text(u.correo,
                            style:
                                const TextStyle(color: AppColores.textoSuave)),
                        const SizedBox(height: 6),
                        Wrap(spacing: 6, children: [
                          Etiqueta('Rol global: ${u.rol.etiqueta}',
                              color: AppColores.morado),
                          Etiqueta(u.suspendido ? 'Suspendido' : 'Activo',
                              color: u.suspendido
                                  ? AppColores.error
                                  : AppColores.exito),
                        ]),
                      ],
                    ),
                  ),
                ],
              ),
              if (u.suspendido && u.motivoSuspension.isNotEmpty) ...[
                const SizedBox(height: 12),
                Aviso('Motivo de suspensión: ${u.motivoSuspension}',
                    color: AppColores.error, icono: Icons.block),
              ],
              const SizedBox(height: 16),
              RejillaMetricas(metricas: [
                MetricaCard(
                    valor: '${store.clasesDe(u.id)}', etiqueta: 'Clases'),
                MetricaCard(
                    valor: '${store.apuntesPublicadosDe(u.id)}',
                    etiqueta: 'Apuntes publicados'),
                MetricaCard(
                    valor: '$reportesRecibidos',
                    etiqueta: 'Reportes a sus apuntes',
                    color: AppColores.aviso),
                MetricaCard(
                    valor: '${antecedentes.length}',
                    etiqueta: 'Acciones de moderación',
                    color: AppColores.error),
              ]),
              const SizedBox(height: 12),
              FilaDato('Cuenta creada', fechaCorta(u.creadoEn)),
              if (u.rol == RolGlobal.moderador) ...[
                const SizedBox(height: 12),
                TituloBloque(
                    'Clases que modera (${store.clasesAsignadasA(u.id).length})',
                    accion: store.esAdministrador ? 'Asignar' : null,
                    onAccion: () => elegirClasesDeModerador(context, u)),
                if (store.clasesAsignadasA(u.id).isEmpty)
                  TextoSuave(store.esAdministrador
                      ? 'Aún no modera ninguna clase. Toca "Asignar".'
                      : 'Aún no modera ninguna clase.')
                else
                  for (final id in store.clasesAsignadasA(u.id))
                    if (store.clasePorId(id) case final c?)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                    color: c.color, shape: BoxShape.circle)),
                            const SizedBox(width: 8),
                            Expanded(
                                child: Text('${c.nombre} · ${c.grupo}')),
                          ],
                        ),
                      ),
              ],
              const SizedBox(height: 12),
              const TituloBloque('Antecedentes'),
              if (antecedentes.isEmpty)
                const TextoSuave('Sin acciones de moderación registradas.')
              else
                for (final b in antecedentes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                        '• ${b.accion} · ${fechaCorta(b.fecha)} · por ${store.primerNombre(b.actorId)}${b.detalle.isEmpty ? '' : '\n   ${b.detalle}'}',
                        style: const TextStyle(fontSize: 13)),
                  ),
              const SizedBox(height: 20),
              if (esYo)
                const Aviso(
                    'Es tu propia cuenta: no puedes suspenderte ni cambiar tu rol.')
              else ...[
                if (store.puedeSuspender(u))
                  BotonAncho(
                    texto: u.suspendido ? 'Reactivar cuenta' : 'Suspender cuenta',
                    icono: u.suspendido ? Icons.lock_open : Icons.block,
                    contorno: !u.suspendido,
                    peligro: !u.suspendido,
                    onPressed: () {
                      if (u.suspendido) {
                        final e = store.reactivar(u);
                        mostrarMensaje(context, e ?? 'Cuenta reactivada');
                      } else {
                        _suspender(context, u);
                      }
                    },
                  )
                else
                  const TextoSuave(
                      'Solo un administrador puede suspender a moderadores o administradores.'),
                const SizedBox(height: 10),
                if (store.esAdministrador)
                  BotonAncho(
                    texto: 'Cambiar rol global',
                    icono: Icons.admin_panel_settings_outlined,
                    contorno: true,
                    onPressed: () => _cambiarRol(context, u),
                  )
                else
                  const TextoSuave(
                      'Cambiar el rol global requiere ser administrador.'),
              ],
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}

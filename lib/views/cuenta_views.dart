import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';

/// Editar nombre completo y correo.
class EditarPerfilView extends StatefulWidget {
  const EditarPerfilView({super.key});

  @override
  State<EditarPerfilView> createState() => _EditarPerfilViewState();
}

class _EditarPerfilViewState extends State<EditarPerfilView> {
  late final _nombre =
      TextEditingController(text: AppStore.instance.usuarioActual?.nombre);
  late final _correo =
      TextEditingController(text: AppStore.instance.usuarioActual?.correo);
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    super.dispose();
  }

  bool _ocupado = false;

  Future<void> _guardar() async {
    final store = AppStore.instance;
    final cambioCorreo = _correo.text.trim().toLowerCase() !=
        (store.usuarioActual?.correo ?? '').toLowerCase();
    setState(() => _ocupado = true);
    final e = await store.actualizarPerfil(_nombre.text, _correo.text);
    if (!mounted) return;
    setState(() => _ocupado = false);
    if (e != null) {
      setState(() => _error = e);
      return;
    }
    mostrarMensaje(
        context,
        cambioCorreo
            ? 'Te enviamos un enlace a tu nuevo correo. El cambio se aplica al confirmarlo'
            : 'Perfil actualizado');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PaginaSecundaria(
      titulo: 'Editar perfil',
      desplazable: true,
      cuerpo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CampoTexto(etiqueta: 'Nombre completo', controller: _nombre),
          const SizedBox(height: 16),
          CampoTexto(
              etiqueta: 'Correo',
              controller: _correo,
              teclado: TextInputType.emailAddress),
          const SizedBox(height: 8),
          const TextoSuave(
              'El correo es tu usuario para iniciar sesión. Si lo cambias, te llegará un enlace al correo nuevo para confirmarlo.'),
          if (_error != null) ...[
            const SizedBox(height: 12),
            MensajeError(_error!),
          ],
          const SizedBox(height: 24),
          BotonAncho(
              texto: _ocupado ? 'Guardando…' : 'Guardar cambios',
              onPressed: _ocupado ? null : _guardar),
        ],
      ),
    );
  }
}

/// Cambio de contraseña (pide la actual).
class CambiarContrasenaView extends StatefulWidget {
  const CambiarContrasenaView({super.key});

  @override
  State<CambiarContrasenaView> createState() => _CambiarContrasenaViewState();
}

class _CambiarContrasenaViewState extends State<CambiarContrasenaView> {
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _nueva2 = TextEditingController();
  String? _error;
  bool _ocupado = false;

  @override
  void dispose() {
    _actual.dispose();
    _nueva.dispose();
    _nueva2.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    setState(() => _ocupado = true);
    final e = await AppStore.instance
        .cambiarContrasena(_actual.text, _nueva.text, _nueva2.text);
    if (!mounted) return;
    if (e != null) {
      setState(() {
        _error = e;
        _ocupado = false;
      });
      return;
    }
    mostrarMensaje(context, 'Contraseña actualizada');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PaginaSecundaria(
      titulo: 'Cambiar contraseña',
      desplazable: true,
      cuerpo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CampoTexto(
              etiqueta: 'Contraseña actual', controller: _actual, oculto: true),
          const SizedBox(height: 16),
          CampoTexto(
              etiqueta: 'Nueva contraseña',
              controller: _nueva,
              oculto: true,
              hint: 'Mínimo 8 caracteres, letras y números'),
          const SizedBox(height: 16),
          CampoTexto(
              etiqueta: 'Confirmar nueva contraseña',
              controller: _nueva2,
              oculto: true),
          if (_error != null) ...[
            const SizedBox(height: 12),
            MensajeError(_error!),
          ],
          const SizedBox(height: 24),
          BotonAncho(
              texto: _ocupado ? 'Guardando…' : 'Cambiar contraseña',
              onPressed: _ocupado ? null : _guardar),
        ],
      ),
    );
  }
}

/// Eliminar la cuenta con confirmación y una regla clara para los apuntes.
class EliminarCuentaView extends StatefulWidget {
  const EliminarCuentaView({super.key});

  @override
  State<EliminarCuentaView> createState() => _EliminarCuentaViewState();
}

class _EliminarCuentaViewState extends State<EliminarCuentaView> {
  final _pass = TextEditingController();
  bool _retirarApuntes = false;
  bool _entiendo = false;
  String? _error;

  @override
  void dispose() {
    _pass.dispose();
    super.dispose();
  }

  Future<void> _eliminar() async {
    final ok = await confirmar(context,
        titulo: '¿Eliminar tu cuenta?',
        mensaje: 'Esta acción no se puede deshacer.',
        textoAccion: 'Eliminar',
        peligro: true);
    if (!ok || !mounted) return;
    final nav = Navigator.of(context);
    final e = await AppStore.instance
        .eliminarCuenta(_pass.text, retirarApuntes: _retirarApuntes);
    if (!mounted) return;
    if (e != null) {
      setState(() => _error = e);
      return;
    }
    // La raíz ya muestra el inicio de sesión; se cierran las pantallas abiertas.
    nav.popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    if (!store.puedeEliminarCuenta) {
      return const PaginaNoDisponible(
          titulo: 'Eliminar cuenta',
          texto:
              'La cuenta de administrador no se puede eliminar: Notly siempre necesita un administrador.');
    }
    final publicados = store.usuarioActual == null
        ? 0
        : store.apuntesPublicadosDe(store.usuarioActual!.id);

    return PaginaSecundaria(
      titulo: 'Eliminar cuenta',
      desplazable: true,
      cuerpo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Aviso(
            'Qué pasará:\n'
            '• Se borran tus favoritos, tu historial de descargas y tus membresías.\n'
            '• Tu cuenta se da de baja y tu correo queda libre.\n'
            '• Tus apuntes publicados se conservan como "Cuenta eliminada" para no afectar a tus compañeros, salvo que elijas retirarlos.',
            color: AppColores.error,
            icono: Icons.warning_amber_rounded,
          ),
          const SizedBox(height: 16),
          Text('Tienes $publicados apuntes publicados.',
              style: const TextStyle(fontWeight: FontWeight.w700)),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _retirarApuntes,
            onChanged: (v) => setState(() => _retirarApuntes = v),
            title: const Text('Retirar también todos mis apuntes'),
            subtitle: const Text(
                'Si lo activas, tus apuntes dejarán de verse en todas las clases.'),
          ),
          const SizedBox(height: 8),
          CampoTexto(
              etiqueta: 'Escribe tu contraseña para confirmar',
              controller: _pass,
              oculto: true,
              onChanged: (_) => setState(() {})),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _entiendo,
            onChanged: (v) => setState(() => _entiendo = v ?? false),
            title: const Text('Entiendo que esta acción es permanente'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            MensajeError(_error!),
          ],
          const SizedBox(height: 16),
          BotonAncho(
            texto: 'Eliminar mi cuenta',
            peligro: true,
            onPressed: (_entiendo && _pass.text.isNotEmpty) ? _eliminar : null,
          ),
        ],
      ),
    );
  }
}

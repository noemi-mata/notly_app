import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../widgets/componentes.dart';

/// Recuperación de acceso en dos pasos:
/// 1) Supabase manda por correo un código de 6 dígitos (la respuesta es la
///    misma exista o no la cuenta, para no revelar nada);
/// 2) se escribe el código y la nueva contraseña.
class RecuperarView extends StatefulWidget {
  const RecuperarView({super.key, this.correo = ''});

  final String correo;

  @override
  State<RecuperarView> createState() => _RecuperarViewState();
}

class _RecuperarViewState extends State<RecuperarView> {
  late final _correo = TextEditingController(text: widget.correo);
  final _codigo = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  int _paso = 1;
  String? _error;
  bool _ocupado = false;

  @override
  void dispose() {
    _correo.dispose();
    _codigo.dispose();
    _pass.dispose();
    _pass2.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    setState(() {
      _ocupado = true;
      _error = null;
    });
    final e = await AppStore.instance.solicitarRecuperacion(_correo.text);
    if (!mounted) return;
    setState(() {
      _ocupado = false;
      _error = e;
      if (e == null) _paso = 2;
    });
  }

  Future<void> _restablecer() async {
    setState(() {
      _ocupado = true;
      _error = null;
    });
    final e = await AppStore.instance.restablecerContrasena(
      correo: _correo.text,
      codigo: _codigo.text,
      nueva: _pass.text,
      confirmacion: _pass2.text,
    );
    if (!mounted) return;
    setState(() => _ocupado = false);
    if (e != null) {
      setState(() => _error = e);
      return;
    }
    mostrarMensaje(context, 'Contraseña actualizada. Ya puedes iniciar sesión');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PaginaSecundaria(
      titulo: 'Recuperar acceso',
      conMenu: false,
      conMenuEsquina: false,
      desplazable: true,
      cuerpo: _paso == 1 ? _pasoUno() : _pasoDos(),
    );
  }

  Widget _pasoUno() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TextoSuave(
            'Escribe el correo de tu cuenta. Te enviaremos un código de 6 dígitos para crear una nueva contraseña.'),
        const SizedBox(height: 20),
        CampoTexto(
          etiqueta: 'Correo',
          controller: _correo,
          hint: 'tucorreo@gmail.com',
          teclado: TextInputType.emailAddress,
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          MensajeError(_error!),
        ],
        const SizedBox(height: 20),
        BotonAncho(
          texto: _ocupado ? 'Enviando…' : 'Enviar código a mi correo',
          onPressed: _ocupado ? null : _enviar,
        ),
      ],
    );
  }

  Widget _pasoDos() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Mismo mensaje exista o no la cuenta: no se revela nada.
        Aviso(
          'Si existe una cuenta con ${_correo.text.trim()}, le llegará un correo con un código de 6 dígitos. Revisa también spam.',
          icono: Icons.mark_email_read_outlined,
        ),
        const SizedBox(height: 20),
        CampoTexto(
          etiqueta: 'Código de 6 dígitos',
          controller: _codigo,
          teclado: TextInputType.number,
          hint: '000000',
        ),
        const SizedBox(height: 16),
        CampoTexto(
          etiqueta: 'Nueva contraseña',
          controller: _pass,
          oculto: true,
          hint: 'Mínimo 8 caracteres, letras y números',
        ),
        const SizedBox(height: 16),
        CampoTexto(
          etiqueta: 'Confirmar nueva contraseña',
          controller: _pass2,
          oculto: true,
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          MensajeError(_error!),
        ],
        const SizedBox(height: 20),
        BotonAncho(
          texto: _ocupado ? 'Guardando…' : 'Cambiar contraseña',
          onPressed: _ocupado ? null : _restablecer,
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: _ocupado ? null : _enviar,
            child: const Text('Reenviar código'),
          ),
        ),
        Center(
          child: TextButton(
            onPressed: () => setState(() {
              _paso = 1;
              _error = null;
              _codigo.clear();
            }),
            child: const Text('Usar otro correo'),
          ),
        ),
      ],
    );
  }
}

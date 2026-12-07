import 'dart:async';

import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';

/// Verificación del correo: Supabase manda un código de 6 dígitos al
/// registrarse; sin verificarlo no se puede iniciar sesión.
class VerificarCorreoView extends StatefulWidget {
  const VerificarCorreoView(
      {super.key, required this.correo, this.reenviarAlAbrir = false});

  final String correo;

  /// Al venir del inicio de sesión se manda un código nuevo.
  final bool reenviarAlAbrir;

  @override
  State<VerificarCorreoView> createState() => _VerificarCorreoViewState();
}

class _VerificarCorreoViewState extends State<VerificarCorreoView> {
  final _codigo = TextEditingController();
  String? _error;
  bool _ocupado = false;
  int _espera = 0;
  Timer? _reloj;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.reenviarAlAbrir) {
        _reenviar();
      } else {
        _iniciarEspera();
      }
    });
  }

  @override
  void dispose() {
    _reloj?.cancel();
    _codigo.dispose();
    super.dispose();
  }

  void _iniciarEspera() {
    _reloj?.cancel();
    setState(() => _espera = 60);
    _reloj = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _espera <= 1) {
        t.cancel();
        if (mounted) setState(() => _espera = 0);
        return;
      }
      setState(() => _espera--);
    });
  }

  Future<void> _reenviar() async {
    final e = await AppStore.instance.reenviarVerificacion(widget.correo);
    if (!mounted) return;
    if (e != null) {
      setState(() => _error = e);
    } else {
      mostrarMensaje(context, 'Te enviamos un código nuevo');
      _iniciarEspera();
    }
  }

  Future<void> _verificar() async {
    setState(() {
      _ocupado = true;
      _error = null;
    });
    final e =
        await AppStore.instance.verificarCorreo(widget.correo, _codigo.text);
    if (!mounted) return;
    if (e != null) {
      setState(() {
        _ocupado = false;
        _error = e;
      });
      return;
    }
    // Ya inició sesión: la raíz muestra el Dashboard.
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return PaginaSecundaria(
      titulo: 'Verifica tu correo',
      conMenu: false,
      conMenuEsquina: false,
      desplazable: true,
      cuerpo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.mark_email_unread_outlined,
              size: 56, color: AppColores.primario),
          const SizedBox(height: 12),
          Text('Enviamos un código de 6 dígitos a ${widget.correo}.',
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const TextoSuave(
              'Revisa también la carpeta de spam. El código vence en una hora.'),
          const SizedBox(height: 20),
          CampoTexto(
            etiqueta: 'Código',
            controller: _codigo,
            teclado: TextInputType.number,
            hint: '000000',
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            MensajeError(_error!),
          ],
          const SizedBox(height: 20),
          BotonAncho(
            texto: _ocupado ? 'Verificando…' : 'Verificar y entrar',
            onPressed: _ocupado ? null : _verificar,
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: _espera > 0 ? null : _reenviar,
              child: Text(_espera > 0
                  ? 'Reenviar código en $_espera s'
                  : 'Reenviar código'),
            ),
          ),
        ],
      ),
    );
  }
}

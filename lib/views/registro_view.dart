import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../widgets/componentes.dart';
import 'politicas_view.dart';
import 'verificar_correo_view.dart';

class RegistroView extends StatefulWidget {
  const RegistroView({super.key});

  @override
  State<RegistroView> createState() => _RegistroViewState();
}

class _RegistroViewState extends State<RegistroView> {
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  bool _acepta = false;
  bool _creando = false;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _pass.dispose();
    _pass2.dispose();
    super.dispose();
  }

  Future<void> _crear() async {
    setState(() => _creando = true);
    final store = AppStore.instance;
    final e = await store.registrar(
      nombre: _nombre.text,
      correo: _correo.text,
      contrasena: _pass.text,
      confirmacion: _pass2.text,
      aceptaPoliticas: _acepta,
    );
    if (!mounted) return;
    if (e != null) {
      setState(() {
        _error = e;
        _creando = false;
      });
      return;
    }
    if (store.usuarioActual != null) {
      // Supabase no pide verificación: ya inició sesión.
      Navigator.of(context).popUntil((r) => r.isFirst);
      return;
    }
    // Se envió el código de verificación al correo.
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => VerificarCorreoView(correo: _correo.text.trim()),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return PaginaSecundaria(
      titulo: 'Crea tu cuenta',
      conMenu: false,
      conMenuEsquina: false,
      desplazable: true,
      cuerpo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TextoSuave(
              'Con una sola cuenta puedes estudiar, crear tus propias clases y administrarlas.'),
          const SizedBox(height: 20),
          CampoTexto(
              etiqueta: 'Nombre completo',
              controller: _nombre,
              hint: 'Ej. Noemi Mata Ruiz'),
          const SizedBox(height: 16),
          CampoTexto(
              etiqueta: 'Correo',
              controller: _correo,
              hint: 'tucorreo@gmail.com',
              teclado: TextInputType.emailAddress),
          const SizedBox(height: 16),
          CampoTexto(
              etiqueta: 'Contraseña',
              controller: _pass,
              oculto: true,
              hint: 'Mínimo 8 caracteres, letras y números'),
          const SizedBox(height: 16),
          CampoTexto(
              etiqueta: 'Confirmar contraseña',
              controller: _pass2,
              oculto: true,
              hint: 'Escríbela otra vez'),
          const SizedBox(height: 8),
          const TextoSuave(
              'Te enviaremos un código a tu correo para verificarlo. Tu contraseña se guarda cifrada: nadie, ni la administración, puede leerla.'),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _acepta,
            onChanged: (v) => setState(() => _acepta = v ?? false),
            title: const Text('Acepto las políticas de uso de Notly',
                style: TextStyle(fontSize: 14)),
            subtitle: GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PoliticasView()),
              ),
              child: const Text('Leer políticas',
                  style: TextStyle(
                      decoration: TextDecoration.underline,
                      fontWeight: FontWeight.w600)),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            MensajeError(_error!),
          ],
          const SizedBox(height: 20),
          BotonAncho(
              texto: _creando ? 'Creando cuenta…' : 'Crear cuenta',
              onPressed: _creando ? null : _crear),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('¿Ya tienes cuenta? Inicia sesión'),
            ),
          ),
        ],
      ),
    );
  }
}

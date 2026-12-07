import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import 'recuperar_view.dart';
import 'registro_view.dart';
import 'verificar_correo_view.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _correo = TextEditingController();
  final _pass = TextEditingController();
  String? _error;
  bool _suspendida = false;
  bool _verPass = false;
  bool _entrando = false;

  @override
  void dispose() {
    _correo.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    setState(() => _entrando = true);
    final store = AppStore.instance;
    final e = await store.iniciarSesion(_correo.text, _pass.text);
    if (!mounted) return;
    setState(() {
      _entrando = false;
      _error = e;
      _suspendida = store.ultimoIntentoSuspendido;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: AppColores.primario,
                    borderRadius: BorderRadius.circular(14)),
                child: const Text('N',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 24)),
              ),
              const SizedBox(height: 16),
              const Text('Notly',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const TextoSuave(
                  'Comparte y encuentra los apuntes de tu grupo en segundos.'),
              const SizedBox(height: 24),
              CampoTexto(
                etiqueta: 'Correo',
                controller: _correo,
                hint: 'tucorreo@gmail.com',
                teclado: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              const Text('Contraseña',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColores.texto)),
              const SizedBox(height: 6),
              TextField(
                controller: _pass,
                obscureText: !_verPass,
                onSubmitted: (_) => _entrar(),
                decoration: InputDecoration(
                  hintText: 'Tu contraseña',
                  suffixIcon: IconButton(
                    tooltip: _verPass ? 'Ocultar contraseña' : 'Ver contraseña',
                    icon: Icon(_verPass
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined),
                    onPressed: () => setState(() => _verPass = !_verPass),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => RecuperarView(correo: _correo.text),
                    ),
                  ),
                  child: const Text('¿Olvidaste tu contraseña?'),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 4),
                _suspendida
                    ? Aviso(_error!,
                        color: AppColores.error, icono: Icons.block)
                    : MensajeError(_error!),
                if (AppStore.instance.correoPorVerificar != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => VerificarCorreoView(
                              correo: AppStore.instance.correoPorVerificar!,
                              reenviarAlAbrir: true),
                        ),
                      ),
                      icon: const Icon(Icons.mark_email_read_outlined),
                      label: const Text('Verificar mi correo'),
                    ),
                  ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _entrando ? null : _entrar,
                  child: _entrando
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5, color: Colors.white))
                      : const Text('Iniciar sesión'),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RegistroView()),
                  ),
                  child: const Text('¿No tienes cuenta? Crear cuenta'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

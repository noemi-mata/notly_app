import 'package:flutter/material.dart';

<<<<<<< HEAD
import '../config.dart';
import '../data/app_store.dart';
import '../widgets/app_tema.dart';
import 'login_view.dart';
import 'shell_view.dart';

/// Splash: muestra el logotipo mientras se restaura la sesión de Supabase y
/// luego pasa al inicio de sesión o, si hay una sesión activa, al Dashboard.
=======
import '../widgets/app_tema.dart';

/// Pantalla de bienvenida: logo de Notly con una animación corta.
>>>>>>> 144bfa32d04b7b7609575258d6b948bbdce75a6f
class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView>
    with SingleTickerProviderStateMixin {
<<<<<<< HEAD
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  bool _listo = false;

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    final espera = Future<void>.delayed(const Duration(milliseconds: 1400));
    if (Config.configurado) {
      try {
        await AppStore.instance.iniciar();
      } catch (_) {}
    }
    await espera;
    if (mounted) setState(() => _listo = true);
  }

  @override
  void dispose() {
    _anim.dispose();
=======
  late final AnimationController _control = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  late final Animation<double> _escala =
      CurvedAnimation(parent: _control, curve: Curves.elasticOut);
  late final Animation<double> _opacidad =
      CurvedAnimation(parent: _control, curve: const Interval(0.3, 1));

  @override
  void dispose() {
    _control.dispose();
>>>>>>> 144bfa32d04b7b7609575258d6b948bbdce75a6f
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
<<<<<<< HEAD
    if (_listo && !Config.configurado) return const _FaltaConfiguracion();
    if (_listo) {
      // A partir de aquí la raíz cambia sola al iniciar o cerrar sesión.
      return ListenableBuilder(
        listenable: AppStore.instance,
        builder: (context, _) => AppStore.instance.usuarioActual == null
            ? const LoginView()
            : const ShellView(),
      );
    }

    final curva = CurvedAnimation(parent: _anim, curve: Curves.easeOutBack);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: curva,
              child: Container(
                width: 96,
                height: 96,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColores.primario,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: AppColores.primario.withValues(alpha: 0.35),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: const Text('N',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 48,
                        fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(height: 20),
            FadeTransition(
              opacity: _anim,
              child: const Column(
                children: [
                  Text('Notly',
                      style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: AppColores.texto)),
                  SizedBox(height: 6),
                  Text('Comparte y encuentra los apuntes de tu grupo',
                      style: TextStyle(color: AppColores.textoSuave)),
                ],
              ),
            ),
            const SizedBox(height: 40),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
=======
    return Scaffold(
      backgroundColor: AppColores.fondo,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ScaleTransition(
                      scale: _escala,
                      child: Container(
                        width: 112,
                        height: 112,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColores.primario,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: AppColores.primario.withValues(alpha: 0.3),
                              blurRadius: 28,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: const Text(
                          'N',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 28 * 2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    FadeTransition(
                      opacity: _opacidad,
                      child: const Column(
                        children: [
                          Text(
                            'Notly',
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                              color: AppColores.texto,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Comparte y encuentra los apuntes de tu grupo',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColores.textoSuave,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 36),
              child: SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
            ),
>>>>>>> 144bfa32d04b7b7609575258d6b948bbdce75a6f
          ],
        ),
      ),
    );
  }
}
<<<<<<< HEAD


/// Aviso si todavía no se pusieron las llaves de Supabase en config.dart.
class _FaltaConfiguracion extends StatelessWidget {
  const _FaltaConfiguracion();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud_off_outlined,
                    size: 56, color: AppColores.textoSuave),
                SizedBox(height: 16),
                Text('Falta conectar Supabase',
                    style:
                        TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                SizedBox(height: 8),
                Text(
                  'Abre lib/config.dart y pon la Project URL y la anon key '
                  'de tu proyecto (pasos en GUIA_SUPABASE.md).',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColores.textoSuave),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
=======
>>>>>>> 144bfa32d04b7b7609575258d6b948bbdce75a6f

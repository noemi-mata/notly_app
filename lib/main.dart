import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart' show pdfrxFlutterInitialize;
import 'package:supabase_flutter/supabase_flutter.dart';

<<<<<<< HEAD
import 'config.dart';
import 'data/push_service.dart';
=======
import 'data/app_store.dart';
import 'views/login_view.dart';
import 'views/shell_view.dart';
>>>>>>> 144bfa32d04b7b7609575258d6b948bbdce75a6f
import 'views/splash_view.dart';
import 'widgets/app_tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  pdfrxFlutterInitialize();
  if (Config.configurado) {
    await Supabase.initialize(
      url: Config.supabaseUrl,
      anonKey: Config.supabaseAnonKey,
    );
  }
  await PushService.iniciar();
  runApp(const NotlyApp());
}

/// Para navegar desde fuera de una pantalla (al tocar una notificación).
final GlobalKey<NavigatorState> navegadorRaiz = GlobalKey<NavigatorState>();

class NotlyApp extends StatelessWidget {
  const NotlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notly',
      navigatorKey: navegadorRaiz,
      debugShowCheckedModeBanner: false,
      theme: AppTema.claro,
<<<<<<< HEAD
      // El Splash restaura la sesión y decide: inicio de sesión o Dashboard.
      home: const SplashView(),
=======
      // Si hay sesión muestra la app; si no, el inicio de sesión.
      home: const _Raiz(),
    );
  }
}

/// Muestra la pantalla de bienvenida un par de segundos y después la app.
class _Raiz extends StatefulWidget {
  const _Raiz();

  @override
  State<_Raiz> createState() => _RaizState();
}

class _RaizState extends State<_Raiz> {
  bool _splash = true;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => _splash = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_splash) return const SplashView();
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) => AppStore.instance.usuarioActual == null
          ? const LoginView()
          : const ShellView(),
>>>>>>> 144bfa32d04b7b7609575258d6b948bbdce75a6f
    );
  }
}

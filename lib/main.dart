import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart' show pdfrxFlutterInitialize;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'data/push_service.dart';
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
      // El Splash restaura la sesión y decide: inicio de sesión o Dashboard.
      home: const SplashView(),
    );
  }
}

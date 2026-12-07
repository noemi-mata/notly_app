import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Notificaciones push reales con Firebase Cloud Messaging (Android).
///
/// - Con la app cerrada o en segundo plano, Android muestra la notificación
///   solo (la manda la Edge Function "enviar-push").
/// - Con la app abierta, se avisa con [mensajePrimerPlano] (la app lo muestra
///   como un aviso arriba de la pantalla).
class PushService {
  static bool _listo = false;
  static String? _token;
  static StreamSubscription<String>? _refresco;
  static StreamSubscription<RemoteMessage>? _mensajes;

  /// Último mensaje recibido con la app abierta.
  static final ValueNotifier<RemoteMessage?> mensajePrimerPlano =
      ValueNotifier(null);

  /// Notificación que el usuario tocó para abrir la app.
  static final ValueNotifier<RemoteMessage?> mensajeAbierto =
      ValueNotifier(null);

  static Future<void> iniciar() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await Firebase.initializeApp();
      _listo = true;
      FirebaseMessaging.onMessageOpenedApp
          .listen((m) => mensajeAbierto.value = m);
      final inicial = await FirebaseMessaging.instance.getInitialMessage();
      if (inicial != null) mensajeAbierto.value = inicial;
    } catch (e) {
      // Sin google-services.json la app funciona, pero sin push.
      debugPrint('Firebase no está configurado: $e');
    }
  }

  /// Pide permiso y guarda el token del teléfono para este usuario.
  static Future<void> registrar(String usuarioId) async {
    if (!_listo) return;
    try {
      final fcm = FirebaseMessaging.instance;
      await fcm.requestPermission(alert: true, badge: true, sound: true);
      _token = await fcm.getToken();
      if (_token != null) await _guardar(usuarioId, _token!);
      await _refresco?.cancel();
      _refresco = fcm.onTokenRefresh.listen((t) {
        _token = t;
        _guardar(usuarioId, t);
      });
      await _mensajes?.cancel();
      _mensajes = FirebaseMessaging.onMessage
          .listen((m) => mensajePrimerPlano.value = m);
    } catch (e) {
      debugPrint('No se pudo registrar el dispositivo: $e');
    }
  }

  static Future<void> _guardar(String usuarioId, String token) async {
    await Supabase.instance.client.from('dispositivos').upsert({
      'token': token,
      'usuario_id': usuarioId,
      'plataforma': 'android',
      'actualizado_en': DateTime.now().toUtc().toIso8601String(),
    });
  }

  /// Al cerrar sesión el teléfono deja de recibir avisos de esa cuenta.
  static Future<void> quitar() async {
    await _refresco?.cancel();
    await _mensajes?.cancel();
    final t = _token;
    if (!_listo || t == null) return;
    try {
      await Supabase.instance.client
          .from('dispositivos')
          .delete()
          .eq('token', t);
    } catch (_) {}
  }
}

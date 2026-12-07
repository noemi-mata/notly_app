import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../data/archivos_service.dart';
import '../modelos/apunte.dart';
import '../modelos/clase.dart';
import '../widgets/componentes.dart';
import 'apunte_descargado_view.dart';
import 'apunte_detalle_view.dart';
import 'apunte_form_view.dart';
import 'clase_detalle_view.dart';

Future<T?> ir<T>(BuildContext context, Widget pantalla, {String? nombre}) =>
    Navigator.of(context).push<T>(MaterialPageRoute(
      settings: RouteSettings(name: nombre),
      builder: (_) => pantalla,
    ));

/// La ruta se llama "clase" para poder regresar a ella después de subir.
void abrirClase(BuildContext context, Clase clase) =>
    ir<void>(context, ClaseDetalleView(claseId: clase.id), nombre: 'clase');

void volverAClase(NavigatorState nav) {
  nav.popUntil((r) => r.settings.name == 'clase' || r.isFirst);
}

void abrirApunte(BuildContext context, Apunte apunte) =>
    ir<void>(context, ApunteDetalleView(apunteId: apunte.id));

/// Formulario de apunte. Sin clase, el usuario la elige en el formulario.
void abrirSubirApunte(BuildContext context,
    {String? claseId, String? materiaId, bool escanear = false}) {
  final store = AppStore.instance;
  final disponibles = store.misClases;
  if (disponibles.isEmpty) {
    mostrarMensaje(
        context, 'Primero únete a una clase o crea una para subir apuntes');
    return;
  }
  ir<void>(
    context,
    ApunteFormView(
      claseId: claseId,
      materiaId: materiaId,
      iniciarEscaneo: escanear,
    ),
  );
}

/// Descarga: registra la descarga en Notly (historial) y además guarda
/// el archivo de verdad en el dispositivo.
Future<void> descargarApunte(BuildContext context, Apunte apunte) async {
  final store = AppStore.instance;
  if (!store.puedeVerApunte(apunte)) {
    mostrarMensaje(context, 'No tienes acceso a este apunte');
    return;
  }
  final nav = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(
      const SnackBar(content: Text('Descargando…'), duration: Duration(seconds: 1)));
  String? error;
  try {
    final locales = await ArchivosService.locales(apunte.rutas);
    error = await ArchivosService.guardarEnDispositivo(
        apunte.nombreArchivo, locales);
  } catch (_) {
    error = 'No se pudo descargar el archivo. Revisa tu conexión.';
  }
  if (error == null) await store.registrarDescarga(apunte);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
        content: Text(error ?? 'Apunte guardado en tu dispositivo')));
  nav.push(MaterialPageRoute(
      builder: (_) => ApunteDescargadoView(apunteId: apunte.id)));
}

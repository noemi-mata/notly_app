import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/apunte.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';
import 'apunte_detalle_view.dart';
import 'apunte_form_view.dart';
import 'navegacion.dart';

/// Confirmación de subida.
class ApunteSubidoView extends StatelessWidget {
  const ApunteSubidoView({super.key, required this.apunteId, this.editado = false});

  final String apunteId;
  final bool editado;

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final apunte = store.apuntePorId(apunteId);
    final clase = apunte == null ? null : store.clasePorId(apunte.claseId);
    final pendiente = apunte?.estado == EstadoApunte.pendiente;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
          child: Column(
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                    color: pendiente ? AppColores.aviso : AppColores.exito,
                    shape: BoxShape.circle),
                child: Icon(pendiente ? Icons.hourglass_top : Icons.check,
                    color: Colors.white, size: 52),
              ),
              const SizedBox(height: 24),
              Text(
                  editado
                      ? '¡Cambios guardados!'
                      : pendiente
                          ? 'Apunte enviado a revisión'
                          : '¡Apunte subido!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              TextoSuave(
                pendiente
                    ? '${clase?.nombre ?? 'La clase'} revisa los apuntes antes de publicarlos. Te avisaremos su estado en "Mis apuntes".'
                    : 'Ya está disponible para tus compañeros de ${clase?.nombre ?? 'la clase'}.',
                centrado: true,
              ),
              const SizedBox(height: 20),
              if (apunte != null)
                TarjetaArchivo(
                  nombre: apunte.nombreArchivo,
                  detalle:
                      '${plural(apunte.paginas, 'página', 'páginas')} · ${tamanoLegible(apunte.tamanoBytes)} · ${apunte.origen.etiqueta}',
                  trailing: Etiqueta(apunte.estado.etiqueta,
                      color: apunte.estado.color),
                ),
              const Spacer(),
              BotonAncho(
                texto: 'Ver apunte',
                onPressed: apunte == null
                    ? null
                    : () => Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                              builder: (_) =>
                                  ApunteDetalleView(apunteId: apunte.id)),
                        ),
              ),
              const SizedBox(height: 10),
              BotonAncho(
                texto: 'Volver a la clase',
                contorno: true,
                onPressed: () => volverAClase(Navigator.of(context)),
              ),
              if (!editado) ...[
                const SizedBox(height: 10),
                BotonAncho(
                  texto: 'Subir otro apunte',
                  contorno: true,
                  onPressed: apunte == null
                      ? null
                      : () => Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => ApunteFormView(
                                  claseId: apunte.claseId,
                                  materiaId: apunte.materiaId),
                            ),
                          ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

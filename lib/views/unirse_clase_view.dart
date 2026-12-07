import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/solicitud.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';
import 'clase_detalle_view.dart';

/// Unirse a una clase: se escribe el código y se muestra la clase
/// encontrada ANTES de confirmar (formulario de membresía).
class UnirseClaseView extends StatefulWidget {
  const UnirseClaseView({super.key});

  @override
  State<UnirseClaseView> createState() => _UnirseClaseViewState();
}

class _UnirseClaseViewState extends State<UnirseClaseView> {
  final _codigo = TextEditingController();
  ClaseEncontrada? _encontrada;
  String? _error;
  bool _ocupado = false;

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  Future<void> _buscar() async {
    setState(() {
      _ocupado = true;
      _error = null;
    });
    final r = await AppStore.instance.buscarPorCodigo(_codigo.text);
    if (!mounted) return;
    setState(() {
      _ocupado = false;
      _encontrada = r.clase;
      _error = r.error;
    });
  }

  Future<void> _confirmar(ClaseEncontrada c) async {
    setState(() => _ocupado = true);
    final r = await AppStore.instance.unirse(c);
    if (!mounted) return;
    setState(() => _ocupado = false);
    if (r.error != null) {
      setState(() => _error = r.error);
      return;
    }
    if (r.resultado == 'solicitud') {
      mostrarMensaje(context,
          'Solicitud enviada. Te llegará una notificación cuando la respondan');
      setState(() => _error = null);
      return;
    }
    mostrarMensaje(context, 'Te uniste a ${c.nombre} como miembro');
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      settings: const RouteSettings(name: 'clase'),
      builder: (_) => ClaseDetalleView(claseId: c.id),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final c = _encontrada;
    final yaEsta = c != null && store.clasePorId(c.id) != null &&
        store.membresia(c.id) != null;
    final sol = c == null ? null : store.solicitudDe(c.id);
    final pendiente = !yaEsta && sol?.estado == EstadoSolicitud.pendiente;
    final rechazada = !yaEsta && sol?.estado == EstadoSolicitud.rechazada;

    String textoBoton = 'Confirmar y unirme';
    if (c != null) {
      if (yaEsta) {
        textoBoton = 'Ya perteneces a esta clase';
      } else if (pendiente) {
        textoBoton = 'Solicitud enviada';
      } else if (c.privada) {
        textoBoton = rechazada ? 'Volver a solicitar' : 'Enviar solicitud';
      }
    }

    return PaginaSecundaria(
      titulo: 'Unirme a una clase',
      desplazable: true,
      cuerpo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TextoSuave(
              'Pide el código de invitación a tu docente o a la administración de la clase.'),
          const SizedBox(height: 16),
          CampoTexto(
            etiqueta: 'Código de invitación',
            controller: _codigo,
            hint: 'Ej. K7PX-29QM',
          ),
          const SizedBox(height: 16),
          BotonAncho(
              texto: _ocupado && c == null ? 'Buscando…' : 'Buscar clase',
              onPressed: _ocupado ? null : _buscar),
          if (_error != null) ...[
            const SizedBox(height: 16),
            MensajeError(_error!),
          ],
          if (c != null) ...[
            const SizedBox(height: 20),
            const TextoSeccion('¿Es esta tu clase?'),
            const SizedBox(height: 8),
            TarjetaBase(
              child: Row(
                children: [
                  AvatarCuadrado(texto: c.iniciales, color: c.color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.nombre,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(
                            'Grupo ${c.grupo}${c.docente.isEmpty ? '' : ' · Doc. ${c.docente}'}',
                            style: const TextStyle(
                                fontSize: 12, color: AppColores.textoSuave)),
                        const SizedBox(height: 4),
                        Text(plural(c.miembros, 'miembro', 'miembros'),
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColores.primario)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(c.privada ? Icons.lock_outline : Icons.public,
                    size: 18, color: AppColores.textoSuave),
                const SizedBox(width: 6),
                Expanded(
                  child: TextoSuave(c.privada
                      ? 'Clase privada: la administración debe aprobar tu solicitud.'
                      : 'Clase pública: entrarás como miembro al confirmar.'),
                ),
              ],
            ),
            if (pendiente) ...[
              const SizedBox(height: 12),
              const Aviso(
                  'Tu solicitud está pendiente. Te llegará una notificación cuando la respondan.',
                  icono: Icons.hourglass_top),
            ],
            if (rechazada) ...[
              const SizedBox(height: 12),
              const Aviso(
                  'Tu solicitud anterior fue rechazada. Puedes volver a intentarlo.',
                  color: AppColores.error,
                  icono: Icons.block),
            ],
            const SizedBox(height: 16),
            BotonAncho(
              texto: textoBoton,
              onPressed: (yaEsta || pendiente || _ocupado)
                  ? null
                  : () => _confirmar(c),
            ),
          ],
        ],
      ),
    );
  }
}

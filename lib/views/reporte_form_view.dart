import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/reporte.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';

/// Formulario de reporte (se abre desde el detalle del apunte).
/// Reportante, apunte y fecha se asignan solos.
class ReporteFormView extends StatefulWidget {
  const ReporteFormView({super.key, required this.apunteId});

  final String apunteId;

  @override
  State<ReporteFormView> createState() => _ReporteFormViewState();
}

class _ReporteFormViewState extends State<ReporteFormView> {
  final _comentario = TextEditingController();
  MotivoReporte? _motivo;
  String? _error;

  @override
  void dispose() {
    _comentario.dispose();
    super.dispose();
  }

  void _enviar() {
    final store = AppStore.instance;
    final a = store.apuntePorId(widget.apunteId);
    if (a == null) return;
    final motivo = _motivo;
    if (motivo == null) {
      setState(() => _error = 'Elige el motivo del reporte');
      return;
    }
    final e = store.reportar(a, motivo, _comentario.text);
    if (e != null) {
      setState(() => _error = e);
      return;
    }
    mostrarMensaje(context,
        'Reporte enviado. Puedes ver su seguimiento en Perfil › Mis reportes');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final a = store.apuntePorId(widget.apunteId);
    if (a == null || !store.puedeVerApunte(a)) {
      return const PaginaNoDisponible(
          titulo: 'Reportar', texto: 'No puedes reportar este apunte.');
    }

    return PaginaSecundaria(
      titulo: 'Reportar apunte',
      desplazable: true,
      cuerpo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TarjetaApunte(apunte: a),
          const SizedBox(height: 10),
          FilaDato('Reportante', store.usuarioActual?.nombre ?? ''),
          FilaDato('Fecha', fechaCorta(DateTime.now())),
          const SizedBox(height: 16),
          const TextoSeccion('Motivo'),
          const SizedBox(height: 4),
          for (final m in MotivoReporte.values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              onTap: () => setState(() => _motivo = m),
              leading: Icon(
                m == _motivo
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color:
                    m == _motivo ? AppColores.primario : AppColores.textoSuave,
              ),
              title: Text(m.etiqueta, style: const TextStyle(fontSize: 14)),
            ),
          const SizedBox(height: 8),
          CampoTexto(
            etiqueta: _motivo == MotivoReporte.otro
                ? 'Comentario (obligatorio)'
                : 'Comentario (opcional)',
            controller: _comentario,
            hint: 'Cuéntale a moderación qué viste',
            lineas: 3,
          ),
          const SizedBox(height: 8),
          const TextoSuave(
              'Tu reporte es confidencial: el autor no ve quién lo envió.'),
          if (_error != null) ...[
            const SizedBox(height: 12),
            MensajeError(_error!),
          ],
          const SizedBox(height: 20),
          BotonAncho(
              texto: 'Enviar reporte',
              icono: Icons.flag_outlined,
              onPressed: _enviar),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

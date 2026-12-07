import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app_store.dart';
import '../modelos/clase.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/formato.dart';

/// Código de invitación: copiar, compartir, renovar o revocar.
/// Solo lo ven administradores y moderadores de la clase.
void mostrarCodigoClase(BuildContext context, Clase clase) {
  if (!AppStore.instance.puedeVerCodigo(clase)) {
    mostrarMensaje(context,
        'Solo la administración de la clase puede ver el código de invitación');
    return;
  }
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => ListenableBuilder(
      listenable: AppStore.instance,
      builder: (ctx, _) {
        final store = AppStore.instance;
        final vigente = clase.codigoVigente;
        final estado = !clase.codigoActivo
            ? 'Revocado: nadie puede unirse con él'
            : vigente
                ? 'Vigente hasta el ${fechaCorta(clase.codigoVenceEn)}'
                : 'Vencido el ${fechaCorta(clase.codigoVenceEn)}';
        final enlace = 'notly://unirse/${clase.codigo}';

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Código de invitación',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(clase.nombre,
                    style: const TextStyle(color: AppColores.textoSuave)),
                const SizedBox(height: 4),
                TextoSuave(clase.privada
                    ? 'Clase privada: quien use el código enviará una solicitud.'
                    : 'Clase pública: quien use el código entra al instante.'),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: vigente ? AppColores.primario : AppColores.borde,
                        width: 1.5),
                  ),
                  child: SelectableText(clase.codigo,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2,
                          color: vigente
                              ? AppColores.texto
                              : AppColores.textoSuave,
                          decoration:
                              vigente ? null : TextDecoration.lineThrough)),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(vigente ? Icons.check_circle_outline : Icons.block,
                        size: 16,
                        color: vigente ? AppColores.exito : AppColores.error),
                    const SizedBox(width: 6),
                    Text(estado,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color:
                                vigente ? AppColores.exito : AppColores.error)),
                  ],
                ),
                const SizedBox(height: 12),
                if (vigente)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48)),
                          onPressed: () async {
                            await Clipboard.setData(
                                ClipboardData(text: clase.codigo));
                            if (ctx.mounted) {
                              mostrarMensaje(ctx, 'Código copiado');
                            }
                          },
                          child: const Text('Copiar código'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 48)),
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(
                                text:
                                    'Únete a "${clase.nombre}" en Notly con el código ${clase.codigo}\n$enlace'));
                            if (ctx.mounted) {
                              mostrarMensaje(
                                  ctx, 'Invitación copiada para compartir');
                            }
                          },
                          child: const Text('Compartir',
                              style: TextStyle(fontSize: 15)),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        onPressed: () async {
                          final ok = await confirmar(ctx,
                              titulo: 'Renovar código',
                              mensaje:
                                  'Se creará un código nuevo y el actual dejará de funcionar.',
                              textoAccion: 'Renovar');
                          if (ok) store.renovarCodigo(clase);
                        },
                        icon: const Icon(Icons.autorenew),
                        label: const Text('Renovar'),
                      ),
                    ),
                    if (clase.codigoActivo)
                      Expanded(
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                              foregroundColor: AppColores.error),
                          onPressed: () async {
                            final ok = await confirmar(ctx,
                                titulo: 'Revocar código',
                                mensaje:
                                    'Nadie podrá unirse con este código hasta que lo renueves.',
                                textoAccion: 'Revocar',
                                peligro: true);
                            if (ok) store.revocarCodigo(clase);
                          },
                          icon: const Icon(Icons.block),
                          label: const Text('Revocar'),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

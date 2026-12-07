import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/apunte.dart';
import '../widgets/componentes.dart';
import 'apunte_form_view.dart';
import 'navegacion.dart';

/// Apuntes propios con su estado; desde aquí se editan o retiran.
class MisApuntesView extends StatefulWidget {
  const MisApuntesView({super.key});

  @override
  State<MisApuntesView> createState() => _MisApuntesViewState();
}

class _MisApuntesViewState extends State<MisApuntesView> {
  EstadoApunte? _estado;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final store = AppStore.instance;
        final lista = store.misApuntes
            .where((a) => _estado == null || a.estado == _estado)
            .toList();
        return PaginaSecundaria(
          titulo: 'Mis apuntes',
          cuerpo: Column(
            children: [
              FiltroChips<EstadoApunte>(
                opciones: EstadoApunte.values,
                valor: _estado,
                etiqueta: (e) => e.etiqueta,
                onChanged: (e) => setState(() => _estado = e),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: lista.isEmpty
                    ? const EstadoVacio('No hay apuntes en esta lista',
                        icono: Icons.description_outlined)
                    : ListView.separated(
                        itemCount: lista.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final a = lista[i];
                          return TarjetaApunte(
                            apunte: a,
                            mostrarClase: true,
                            onTap: store.puedeVerApunte(a)
                                ? () => abrirApunte(context, a)
                                : null,
                            trailing: store.puedeEditarApunte(a)
                                ? IconButton(
                                    tooltip: 'Editar',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => ir<void>(context,
                                        ApunteFormView(apunteId: a.id)),
                                  )
                                : null,
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

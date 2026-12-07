import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../widgets/app_tema.dart';
import '../widgets/componentes.dart';

/// Políticas de uso: derechos de autor, contenido inapropiado, menores,
/// privacidad, moderación y eliminación de cuenta.
class PoliticasView extends StatelessWidget {
  const PoliticasView({super.key});

  static const _secciones = [
    (
      'Derechos de autor',
      'Sube solo apuntes propios o material que tengas permiso de compartir. '
          'No subas libros completos, exámenes oficiales ni material de pago. '
          'Los apuntes que infrinjan derechos de autor se retiran.'
    ),
    (
      'Contenido inapropiado',
      'No se permite contenido ofensivo, violento, discriminatorio o sin relación con la clase. '
          'Cualquier miembro puede reportarlo y la moderación decide si se conserva, se oculta o se retira.'
    ),
    (
      'Menores de edad y datos personales',
      'No subas fotos de personas, datos personales (teléfonos, direcciones, matrículas de otros) '
          'ni contenido que identifique a menores de edad. Si un apunte los muestra, recórtalo antes de subirlo.'
    ),
    (
      'Privacidad',
      'Solo los miembros de una clase ven sus apuntes. Tu contraseña se guarda como hash seguro. '
          'Las descargas registran el apunte y la fecha, sin datos del dispositivo.'
    ),
    (
      'Moderación',
      'Cada reporte queda registrado con quién lo revisó, qué acción tomó y cuándo. '
          'Las clases y los apuntes con historial no se borran físicamente: se archivan o se retiran (baja lógica).'
    ),
    (
      'Eliminar tu cuenta',
      'Al eliminar tu cuenta se borran tus favoritos, descargas y membresías. '
          'Tus apuntes publicados se conservan como "Cuenta eliminada" para no afectar a tus compañeros, '
          'a menos que elijas retirarlos todos.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final conSesion = AppStore.instance.usuarioActual != null;
    return PaginaSecundaria(
      titulo: 'Políticas de uso',
      conMenu: conSesion,
      conMenuEsquina: conSesion,
      cuerpo: ListView.separated(
        itemCount: _secciones.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final (titulo, texto) = _secciones[i];
          return TarjetaBase(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColores.texto)),
                const SizedBox(height: 6),
                TextoSuave(texto),
              ],
            ),
          );
        },
      ),
    );
  }
}

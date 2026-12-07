import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../modelos/apunte.dart';
import '../modelos/clase.dart';
import 'app_tema.dart';
import 'campana.dart';
import 'formato.dart';
import 'menu_inferior.dart';

// ====================================================================== Diálogos

void mostrarMensaje(BuildContext context, String texto,
    {String? accion, VoidCallback? alAccion}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(texto),
        action: accion == null
            ? null
            : SnackBarAction(label: accion, onPressed: alAccion ?? () {}),
      ),
    );
}

Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  required String textoAccion,
  bool peligro = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: Text(mensaje),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(textoAccion,
              style: TextStyle(
                  color: peligro ? AppColores.error : AppColores.primario,
                  fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Pide un texto (motivo, nota…). Devuelve null si se canceló.
Future<String?> pedirTexto(
  BuildContext context, {
  required String titulo,
  required String etiqueta,
  required String textoAccion,
  String mensaje = '',
  bool obligatorio = true,
  bool oculto = false,
  bool peligro = false,
}) {
  return showDialog<String>(
    context: context,
    builder: (ctx) => _DialogoTexto(
      titulo: titulo,
      etiqueta: etiqueta,
      textoAccion: textoAccion,
      mensaje: mensaje,
      obligatorio: obligatorio,
      oculto: oculto,
      peligro: peligro,
    ),
  );
}

class _DialogoTexto extends StatefulWidget {
  const _DialogoTexto({
    required this.titulo,
    required this.etiqueta,
    required this.textoAccion,
    required this.mensaje,
    required this.obligatorio,
    required this.oculto,
    required this.peligro,
  });

  final String titulo;
  final String etiqueta;
  final String textoAccion;
  final String mensaje;
  final bool obligatorio;
  final bool oculto;
  final bool peligro;

  @override
  State<_DialogoTexto> createState() => _DialogoTextoState();
}

class _DialogoTextoState extends State<_DialogoTexto> {
  final _texto = TextEditingController();

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final listo = !widget.obligatorio || _texto.text.trim().isNotEmpty;
    return AlertDialog(
      title: Text(widget.titulo),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.mensaje.isNotEmpty) ...[
            Text(widget.mensaje),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _texto,
            autofocus: true,
            obscureText: widget.oculto,
            maxLines: widget.oculto ? 1 : 3,
            minLines: 1,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: widget.etiqueta),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar')),
        TextButton(
          onPressed:
              listo ? () => Navigator.pop(context, _texto.text.trim()) : null,
          child: Text(widget.textoAccion,
              style: TextStyle(
                  color: !listo
                      ? AppColores.textoSuave
                      : widget.peligro
                          ? AppColores.error
                          : AppColores.primario,
                  fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

// ====================================================================== Estructura

class BotonAtras extends StatelessWidget {
  const BotonAtras({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColores.borde, width: 1.5),
      ),
      child: IconButton(
        tooltip: 'Volver',
        padding: EdgeInsets.zero,
        icon: const Icon(Icons.chevron_left, color: AppColores.texto),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}

class Encabezado extends StatelessWidget {
  const Encabezado({
    super.key,
    required this.titulo,
    this.tamano = 22,
    this.acciones = const [],
    this.conMenuEsquina = true,
  });

  final String titulo;
  final double tamano;
  final List<Widget> acciones;
  final bool conMenuEsquina;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const BotonAtras(),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            titulo,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: tamano,
              fontWeight: FontWeight.w800,
              color: AppColores.texto,
              height: 1.2,
            ),
          ),
        ),
        ...acciones,
        if (conMenuEsquina) const MenuEsquina(),
      ],
    );
  }
}

class TituloPagina extends StatelessWidget {
  const TituloPagina(this.texto, {super.key, this.derecha});

  final String texto;
  final Widget? derecha;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            texto,
            style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColores.texto),
          ),
        ),
        if (derecha != null) derecha!,
        const Campana(),
        const MenuEsquina(),
      ],
    );
  }
}

/// Estructura común de las pantallas secundarias: encabezado con botón
/// atrás, contenido, pie opcional (botones) y el menú inferior.
class PaginaSecundaria extends StatelessWidget {
  const PaginaSecundaria({
    super.key,
    required this.titulo,
    required this.cuerpo,
    this.acciones = const [],
    this.pie,
    this.tamanoTitulo = 22,
    this.desplazable = false,
    this.conMenu = true,
    this.conMenuEsquina = true,
  });

  final String titulo;
  final Widget cuerpo;
  final List<Widget> acciones;
  final Widget? pie;
  final double tamanoTitulo;
  final bool desplazable;
  final bool conMenu;
  final bool conMenuEsquina;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Encabezado(
                titulo: titulo,
                tamano: tamanoTitulo,
                acciones: acciones,
                conMenuEsquina: conMenuEsquina,
              ),
              const SizedBox(height: 16),
              Expanded(
                child: desplazable
                    ? SingleChildScrollView(child: cuerpo)
                    : cuerpo,
              ),
              if (pie != null) ...[
                const SizedBox(height: 12),
                pie!,
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: conMenu ? const MenuInferior() : null,
    );
  }
}

/// Pantalla para un elemento que ya no existe o no se puede ver.
class PaginaNoDisponible extends StatelessWidget {
  const PaginaNoDisponible({super.key, required this.titulo, required this.texto});

  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return PaginaSecundaria(
      titulo: titulo,
      cuerpo: EstadoVacio(texto, icono: Icons.lock_outline),
    );
  }
}

class BotonAncho extends StatelessWidget {
  const BotonAncho({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icono,
    this.contorno = false,
    this.peligro = false,
  });

  final String texto;
  final VoidCallback? onPressed;
  final IconData? icono;
  final bool contorno;
  final bool peligro;

  @override
  Widget build(BuildContext context) {
    final hijo = icono == null
        ? Text(texto)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icono, size: 20),
              const SizedBox(width: 8),
              Flexible(child: Text(texto)),
            ],
          );
    return SizedBox(
      width: double.infinity,
      child: contorno
          ? OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 52),
                foregroundColor: peligro ? AppColores.error : null,
                side: BorderSide(
                    color: peligro ? AppColores.error : AppColores.primario,
                    width: 1.5),
              ),
              onPressed: onPressed,
              child: hijo,
            )
          : FilledButton(
              style: peligro
                  ? FilledButton.styleFrom(backgroundColor: AppColores.error)
                  : null,
              onPressed: onPressed,
              child: hijo,
            ),
    );
  }
}

// ====================================================================== Textos

class TextoSeccion extends StatelessWidget {
  const TextoSeccion(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Text(texto,
        style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColores.texto));
  }
}

class TextoSuave extends StatelessWidget {
  const TextoSuave(this.texto, {super.key, this.centrado = false});

  final String texto;
  final bool centrado;

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      textAlign: centrado ? TextAlign.center : TextAlign.start,
      style: const TextStyle(
          fontSize: 14, height: 1.4, color: AppColores.textoSuave),
    );
  }
}

/// Título de un bloque con un botón opcional "Ver todo".
class TituloBloque extends StatelessWidget {
  const TituloBloque(this.texto, {super.key, this.accion, this.onAccion});

  final String texto;
  final String? accion;
  final VoidCallback? onAccion;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(texto,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColores.texto)),
        ),
        if (accion != null)
          TextButton(onPressed: onAccion, child: Text(accion!)),
      ],
    );
  }
}

/// Fila "Etiqueta: valor" para detalles.
class FilaDato extends StatelessWidget {
  const FilaDato(this.etiqueta, this.valor, {super.key});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(etiqueta,
                style: const TextStyle(
                    fontSize: 13, color: AppColores.textoSuave)),
          ),
          Expanded(
            child: Text(valor,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColores.texto)),
          ),
        ],
      ),
    );
  }
}

// ====================================================================== Etiquetas

class Insignia extends StatelessWidget {
  const Insignia(this.texto, {super.key, this.color = AppColores.texto});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
      child: Text(
        texto,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Etiqueta suave (fondo claro, texto de color).
class Etiqueta extends StatelessWidget {
  const Etiqueta(this.texto, {super.key, this.color = AppColores.textoSuave, this.icono});

  final String texto;
  final Color color;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icono != null) ...[
            Icon(icono, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(texto,
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}

class AvatarCuadrado extends StatelessWidget {
  const AvatarCuadrado({
    super.key,
    required this.texto,
    required this.color,
    this.tamano = 48,
  });

  final String texto;
  final Color color;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      alignment: Alignment.center,
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
      child: Text(
        texto,
        style: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
      ),
    );
  }
}

/// Caja de aviso con color (información, advertencia, error).
class Aviso extends StatelessWidget {
  const Aviso(
    this.texto, {
    super.key,
    this.color = AppColores.primario,
    this.icono = Icons.info_outline,
    this.accion,
    this.onAccion,
  });

  final String texto;
  final Color color;
  final IconData icono;
  final String? accion;
  final VoidCallback? onAccion;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(12, 10, accion == null ? 12 : 4, 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(icono, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(texto,
                style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                    color: color)),
          ),
          if (accion != null)
            TextButton(onPressed: onAccion, child: Text(accion!)),
        ],
      ),
    );
  }
}

class MensajeError extends StatelessWidget {
  const MensajeError(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Aviso(texto,
        color: AppColores.error, icono: Icons.error_outline);
  }
}

class EstadoVacio extends StatelessWidget {
  const EstadoVacio(this.texto, {super.key, this.icono = Icons.inbox_outlined});

  final String texto;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 40, color: AppColores.textoSuave),
            const SizedBox(height: 12),
            TextoSuave(texto, centrado: true),
          ],
        ),
      ),
    );
  }
}

// ====================================================================== Campos

class CampoTexto extends StatelessWidget {
  const CampoTexto({
    super.key,
    required this.etiqueta,
    required this.controller,
    this.hint,
    this.oculto = false,
    this.teclado,
    this.onChanged,
    this.enabled = true,
    this.lineas = 1,
    this.ayuda,
  });

  final String etiqueta;
  final TextEditingController controller;
  final String? hint;
  final bool oculto;
  final TextInputType? teclado;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final int lineas;
  final String? ayuda;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(etiqueta,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColores.texto)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: oculto,
          keyboardType: lineas > 1 ? TextInputType.multiline : teclado,
          onChanged: onChanged,
          enabled: enabled,
          maxLines: oculto ? 1 : lineas,
          minLines: 1,
          decoration: InputDecoration(hintText: hint, helperText: ayuda),
        ),
      ],
    );
  }
}

class CampoBusqueda extends StatelessWidget {
  const CampoBusqueda({
    super.key,
    required this.controller,
    required this.hint,
    this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search, color: AppColores.textoSuave),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Borrar búsqueda',
                icon: const Icon(Icons.close),
                onPressed: () {
                  controller.clear();
                  onChanged?.call('');
                },
              ),
      ),
    );
  }
}

/// Selector de color para clases y materias.
class SelectorColor extends StatelessWidget {
  const SelectorColor({super.key, required this.valor, required this.onChanged});

  final Color valor;
  final ValueChanged<Color> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final c in AppColores.paleta)
          Semantics(
            button: true,
            selected: c.toARGB32() == valor.toARGB32(),
            label: 'Color',
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => onChanged(c),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: c.toARGB32() == valor.toARGB32()
                        ? AppColores.texto
                        : Colors.white,
                    width: 3,
                  ),
                ),
                child: c.toARGB32() == valor.toARGB32()
                    ? const Icon(Icons.check, color: Colors.white, size: 20)
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}

/// Fila horizontal de chips de selección única.
class FiltroChips<T> extends StatelessWidget {
  const FiltroChips({
    super.key,
    required this.opciones,
    required this.valor,
    required this.etiqueta,
    required this.onChanged,
    this.textoTodos = 'Todos',
  });

  final List<T> opciones;
  final T? valor;
  final String Function(T) etiqueta;
  final ValueChanged<T?> onChanged;
  final String textoTodos;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(textoTodos),
              selected: valor == null,
              onSelected: (_) => onChanged(null),
            ),
          ),
          for (final o in opciones)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(etiqueta(o)),
                selected: valor == o,
                onSelected: (_) => onChanged(o),
              ),
            ),
        ],
      ),
    );
  }
}

// ====================================================================== Tarjetas

class TarjetaBase extends StatelessWidget {
  const TarjetaBase({super.key, required this.child, this.onTap, this.borde});

  final Widget child;
  final VoidCallback? onTap;
  final Color? borde;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: borde ?? AppColores.bordeTarjeta, width: 1.5),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(14), child: child),
      ),
    );
  }
}

class TarjetaClase extends StatelessWidget {
  const TarjetaClase({
    super.key,
    required this.clase,
    this.onTap,
    this.trailing,
    this.detalleExtra,
  });

  final Clase clase;
  final VoidCallback? onTap;
  final Widget? trailing;
  final String? detalleExtra;

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final total = store.apuntesDeClase(clase.id).length;
    final extra = detalleExtra ?? plural(total, 'apunte', 'apuntes');
    final docente = clase.docenteId == null
        ? 'Sin docente asignado'
        : 'Doc. ${store.nombreUsuario(clase.docenteId)}';
    final rol = store.rolEn(clase);

    return TarjetaBase(
      onTap: onTap,
      child: Row(
        children: [
          AvatarCuadrado(texto: clase.iniciales, color: clase.color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(clase.nombre,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColores.texto)),
                const SizedBox(height: 2),
                Text('Grupo ${clase.grupo} · $docente',
                    style: const TextStyle(
                        fontSize: 12, color: AppColores.textoSuave)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(extra,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColores.primario)),
                    if (rol == RolClase.administrador)
                      const Insignia('ADMIN')
                    else if (rol == RolClase.moderador)
                      const Insignia('MODERADOR', color: AppColores.morado),
                    if (clase.privada)
                      const Etiqueta('Privada', icono: Icons.lock_outline),
                    if (clase.archivada)
                      const Etiqueta('Archivada',
                          icono: Icons.archive_outlined,
                          color: AppColores.aviso),
                    if (clase.eliminada)
                      const Etiqueta('Eliminada', color: AppColores.error),
                  ],
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class TarjetaApunte extends StatelessWidget {
  const TarjetaApunte({
    super.key,
    required this.apunte,
    this.onTap,
    this.onDescargar,
    this.trailing,
    this.mostrarClase = false,
    this.subtitulo,
  });

  final Apunte apunte;
  final VoidCallback? onTap;
  final VoidCallback? onDescargar;
  final Widget? trailing;
  final bool mostrarClase;

  /// Reemplaza la línea de fecha (por ejemplo, "Descargado ayer").
  final String? subtitulo;

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final materia = store.materiaPorId(apunte.materiaId)?.nombre ?? '—';
    final clase = store.clasePorId(apunte.claseId)?.nombre ?? '';

    return TarjetaBase(
      onTap: onTap,
      child: Row(
        children: [
          AvatarCuadrado(
              texto: apunte.formato.etiqueta,
              color: apunte.formato.color,
              tamano: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(apunte.tema,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColores.texto)),
                    ),
                    if (store.esFavorito(apunte)) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.star, size: 14, color: Color(0xFFD99A00)),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text('$materia · ${store.primerNombre(apunte.autorId)}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColores.textoSuave)),
                if (mostrarClase && clase.isNotEmpty)
                  Text(clase,
                      style: const TextStyle(
                          fontSize: 12, color: AppColores.textoSuave)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Etiqueta(apunte.tipo.etiqueta, color: AppColores.primario),
                    Etiqueta(apunte.origen.etiqueta, icono: apunte.origen.icono),
                    Etiqueta(subtitulo ?? fechaCorta(apunte.fecha)),
                    if (apunte.estado != EstadoApunte.publicado)
                      Etiqueta(apunte.estado.etiqueta,
                          color: apunte.estado.color),
                  ],
                ),
              ],
            ),
          ),
          if (onDescargar != null)
            Container(
              width: 44,
              height: 44,
              margin: const EdgeInsets.only(left: 8),
              decoration: BoxDecoration(
                  color: AppColores.azulSuave,
                  borderRadius: BorderRadius.circular(12)),
              child: IconButton(
                tooltip: 'Descargar',
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.file_download_outlined,
                    color: AppColores.primario),
                onPressed: onDescargar,
              ),
            ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class TarjetaArchivo extends StatelessWidget {
  const TarjetaArchivo({
    super.key,
    required this.nombre,
    required this.detalle,
    this.onTap,
    this.trailing,
  });

  final String nombre;
  final String detalle;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tipo = tipoDesdeNombre(nombre);
    return TarjetaBase(
      onTap: onTap,
      child: Row(
        children: [
          AvatarCuadrado(texto: tipo.etiqueta, color: tipo.color, tamano: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nombre,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColores.texto)),
                const SizedBox(height: 2),
                Text(detalle,
                    style: const TextStyle(
                        fontSize: 12, color: AppColores.textoSuave)),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class TarjetaOpcion extends StatelessWidget {
  const TarjetaOpcion({
    super.key,
    required this.icono,
    required this.color,
    required this.titulo,
    required this.subtitulo,
    required this.onTap,
  });

  final IconData icono;
  final Color color;
  final String titulo;
  final String subtitulo;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return TarjetaBase(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(12)),
            child: Icon(icono, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColores.texto)),
                const SizedBox(height: 2),
                Text(subtitulo,
                    style: const TextStyle(
                        fontSize: 12, color: AppColores.textoSuave)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColores.textoSuave),
        ],
      ),
    );
  }
}

class MetricaCard extends StatelessWidget {
  const MetricaCard({
    super.key,
    required this.valor,
    required this.etiqueta,
    this.color = AppColores.primario,
    this.onTap,
  });

  final String valor;
  final String etiqueta;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColores.bordeTarjeta, width: 1.5),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(valor,
                  style: TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w800, color: color)),
              Text(etiqueta,
                  maxLines: 2,
                  style: const TextStyle(
                      fontSize: 12.5, color: AppColores.textoSuave)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dos métricas por fila.
class RejillaMetricas extends StatelessWidget {
  const RejillaMetricas({super.key, required this.metricas});

  final List<MetricaCard> metricas;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < metricas.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: metricas[i]),
                const SizedBox(width: 10),
                Expanded(
                  child: i + 1 < metricas.length
                      ? metricas[i + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

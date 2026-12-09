import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/data/empresa.dart';
import '../../core/logic/reglas.dart';
import '../../core/models/modelos.dart';
import '../../core/theme/paleta.dart';

/// Llave global para mostrar avisos desde servicios (notificaciones en tiempo real).
final GlobalKey<ScaffoldMessengerState> mensajeroGlobal = GlobalKey<ScaffoldMessengerState>();

enum TipoAviso { exito, info, alerta, pedido }

/// Momento (reloj de cuadros) en que se mostró el aviso actual.
Duration? _avisoDesde;
Duration get _ahoraCuadro => SchedulerBinding.instance.currentSystemFrameTimeStamp;

/// Animación corta de entrada/salida de los avisos.
const animacionAviso = AnimationStyle(duration: Duration(milliseconds: 180), reverseDuration: Duration(milliseconds: 120));

/// Muestra un aviso abajo. Nunca hace fila: el nuevo reemplaza al anterior al instante,
/// así varios avisos seguidos no tardan ni se ven "saltar".
void mostrarAviso(String titulo, {String? detalle, TipoAviso tipo = TipoAviso.info, SnackBarAction? accion, Duration? duracion}) {
  final m = mensajeroGlobal.currentState;
  if (m == null) return;
  m.removeCurrentSnackBar();
  _avisoDesde = _ahoraCuadro;
  final color = switch (tipo) {
    TipoAviso.exito => Paleta.olivo,
    TipoAviso.alerta => Paleta.peligro,
    TipoAviso.pedido => Paleta.naranja,
    TipoAviso.info => Paleta.ambar,
  };
  final icono = switch (tipo) {
    TipoAviso.exito => Icons.check_circle_outline,
    TipoAviso.alerta => Icons.warning_amber_rounded,
    TipoAviso.pedido => Icons.local_shipping_outlined,
    TipoAviso.info => Icons.info_outline,
  };
  m.showSnackBar(snackBarAnimationStyle: animacionAviso, SnackBar(
    backgroundColor: Paleta.carbonMarca,
    behavior: SnackBarBehavior.floating,
    dismissDirection: DismissDirection.horizontal,
    duration: duracion ?? (tipo == TipoAviso.alerta || accion != null ? const Duration(seconds: 4) : const Duration(milliseconds: 2800)),
    action: accion,
    // En Material 3 un aviso con botón se queda fijo por defecto; aquí siempre se oculta solo
    persist: false,
    content: Row(children: [
      Container(
        width: 4,
        height: 36,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
      ),
      Icon(icono, color: color),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white)),
          if (detalle != null) Text(detalle, style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 13)),
        ]),
      ),
    ]),
  ));
}

/// Al cambiar de pantalla se quita el aviso que ya se leyó (casi 1 s en pantalla),
/// para que no se quede "flotando" ni se vuelva a animar en la vista nueva.
void limpiarAvisoAlNavegar() {
  final desde = _avisoDesde;
  if (desde == null || _ahoraCuadro - desde < const Duration(milliseconds: 900)) return;
  _avisoDesde = null;
  mensajeroGlobal.currentState?.removeCurrentSnackBar();
}

String mensajeDeError(Object e) => e is ApiException ? e.mensaje : 'Ocurrió un error inesperado.';

/// Imagen con cadena de respaldo: imagen del producto (ilustración local o URL que puso el
/// administrador) → ilustración del SKU → ilustración de la categoría → ícono.
class FotoRed extends StatefulWidget {
  const FotoRed({super.key, required this.url, required this.semilla, this.categoria, this.icono = Icons.inventory_2_outlined, this.fit = BoxFit.cover, this.banner = false});
  final String? url;

  /// SKU (o nombre) del producto: sirve para buscar su ilustración local.
  final String semilla;
  final String? categoria;
  final IconData icono;
  final BoxFit fit;

  /// Banners: el respaldo es un degradado cálido oscuro (el texto encima es blanco).
  final bool banner;

  @override
  State<FotoRed> createState() => _FotoRedState();
}

class _FotoRedState extends State<FotoRed> {
  late List<String> _fuentes;
  int _i = 0;

  @override
  void initState() {
    super.initState();
    _preparar();
  }

  @override
  void didUpdateWidget(covariant FotoRed old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url || old.semilla != widget.semilla) _preparar();
  }

  void _preparar() {
    final principal = Fotos.resolver(widget.url);
    final categoria = widget.categoria == null ? null : Fotos.deCategoria[widget.categoria];
    _fuentes = <String>{
      ?principal,
      if (!widget.banner) Fotos.deSku(widget.semilla),
      ?categoria,
    }.toList();
    _i = 0;
  }

  void _siguiente() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _i++);
    });
  }

  @override
  Widget build(BuildContext context) {
    final fondo = context.cx.superficie2;
    if (_i >= _fuentes.length) {
      if (widget.banner) {
        return const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Paleta.carbonMarca, Color(0xFF5A3A22), Color(0xFFB7531A)],
            ),
          ),
        );
      }
      return ColoredBox(color: fondo, child: Center(child: Icon(widget.icono, size: 48, color: Paleta.grisCalido)));
    }
    final fuente = _fuentes[_i];
    Widget error(BuildContext c, Object e, StackTrace? s) {
      _siguiente();
      return const SizedBox.expand();
    }

    return ColoredBox(
      color: fondo,
      child: fuente.startsWith('asset:')
          ? Image.asset(fuente.substring(6), key: ValueKey(fuente), fit: widget.fit, width: double.infinity, height: double.infinity, errorBuilder: error)
          : Image.network(
              fuente,
              key: ValueKey(fuente),
              fit: widget.fit,
              width: double.infinity,
              height: double.infinity,
              loadingBuilder: (c, child, p) => p == null ? child : const SizedBox.expand(),
              errorBuilder: error,
            ),
    );
  }
}

IconData iconoCategoria(String categoria) => switch (categoria) {
      'Cementantes' => Icons.shopping_bag_outlined,
      'Acero' => Icons.straighten,
      'Mampostería' => Icons.view_module_outlined,
      'Agregados' => Icons.landscape_outlined,
      'Madera y cimbra' => Icons.forest_outlined,
      _ => Icons.inventory_2_outlined,
    };

class Pastilla extends StatelessWidget {
  const Pastilla(this.texto, {super.key, required this.color, required this.fondo, this.punto = true});
  final String texto;
  final Color color, fondo;
  final bool punto;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(99)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (punto) ...[Icon(Icons.circle, size: 8, color: color), const SizedBox(width: 6)],
          Text(texto, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
      );
}

class ChipEstadoPedido extends StatelessWidget {
  const ChipEstadoPedido(this.estado, {super.key});
  final EstadoPedido estado;

  @override
  Widget build(BuildContext context) {
    final cx = context.cx;
    return switch (estado) {
      EstadoPedido.pendiente => Pastilla('Pendiente', color: cx.ambar, fondo: cx.ambarSuave),
      EstadoPedido.enRuta => Pastilla('En ruta', color: context.cs.primary, fondo: cx.naranjaSuave),
      EstadoPedido.entregado => Pastilla('Entregado', color: cx.olivo, fondo: cx.olivoSuave),
    };
  }
}

class ChipDisponibilidad extends StatelessWidget {
  const ChipDisponibilidad(this.d, {super.key});
  final Disponibilidad d;

  @override
  Widget build(BuildContext context) {
    final cx = context.cx;
    final (texto, color) = switch (d) {
      Disponibilidad.disponible => ('En existencia', cx.olivo),
      Disponibilidad.pocas => ('Pocas piezas', cx.ambar),
      Disponibilidad.agotado => ('Agotado', cx.peligro),
    };
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.circle, size: 8, color: color),
      const SizedBox(width: 5),
      Flexible(
        child: Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
      ),
    ]);
  }
}

class Encabezado extends StatelessWidget {
  const Encabezado(this.titulo, {super.key, this.eyebrow, this.subtitulo, this.accion});
  final String titulo;
  final String? eyebrow, subtitulo;
  final Widget? accion;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (eyebrow != null)
                Text(eyebrow!.toUpperCase(),
                    style: TextStyle(fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.w700, color: context.cx.textoSuave)),
              Text(titulo, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
              if (subtitulo != null) Text(subtitulo!, style: TextStyle(color: context.cx.textoSuave)),
            ]),
          ),
          ?accion,
        ]),
      );
}

class Vacio extends StatelessWidget {
  const Vacio({super.key, required this.icono, required this.texto, this.accion});
  final IconData icono;
  final String texto;
  final Widget? accion;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(40),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icono, size: 48, color: Paleta.grisCalido),
          const SizedBox(height: 10),
          Text(texto, textAlign: TextAlign.center, style: TextStyle(color: context.cx.textoSuave)),
          if (accion != null) ...[const SizedBox(height: 14), accion!],
        ]),
      );
}

class ErrorVista extends StatelessWidget {
  const ErrorVista({super.key, required this.error, required this.reintentar});
  final Object error;
  final VoidCallback reintentar;

  @override
  Widget build(BuildContext context) => Vacio(
        icono: error is ApiException && (error as ApiException).sinConexion ? Icons.wifi_off : Icons.error_outline,
        texto: mensajeDeError(error),
        accion: OutlinedButton.icon(onPressed: reintentar, icon: const Icon(Icons.refresh), label: const Text('Reintentar')),
      );
}

/// Carga asíncrona con estado de carga, error con reintento y "jalar para actualizar".
class Cargador<T> extends StatefulWidget {
  const Cargador({super.key, required this.cargar, required this.builder, this.recargarCon});
  final Future<T> Function() cargar;
  final Widget Function(BuildContext context, T datos, Future<void> Function() recargar) builder;

  /// Si emite, se vuelve a cargar (p. ej. eventos de Socket.io).
  final Stream<Object?>? recargarCon;

  @override
  State<Cargador<T>> createState() => _CargadorState<T>();
}

class _CargadorState<T> extends State<Cargador<T>> {
  T? _datos;
  Object? _error;
  bool _cargando = true;
  StreamSubscription<Object?>? _sub;

  @override
  void initState() {
    super.initState();
    _recargar();
    _escuchar();
  }

  void _escuchar() {
    _sub = widget.recargarCon?.listen((_) {
      if (mounted) _recargar();
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _recargar() async {
    setState(() => _cargando = _datos == null);
    try {
      final d = await widget.cargar();
      if (!mounted) return;
      setState(() {
        _datos = d;
        _error = null;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) return const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()));
    if (_datos == null) return ErrorVista(error: _error ?? 'Sin datos', reintentar: _recargar);
    return RefreshIndicator(onRefresh: _recargar, child: widget.builder(context, _datos as T, _recargar));
  }
}

/// Tarjeta simple con borde sutil.
class Tarjeta extends StatelessWidget {
  const Tarjeta({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color, this.alTocar});
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) => Card(
        color: color,
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: alTocar, child: Padding(padding: padding, child: child)),
      );
}

class Kpi extends StatelessWidget {
  const Kpi({super.key, required this.etiqueta, required this.valor, this.detalle, this.color, this.fondo});
  final String etiqueta, valor;
  final String? detalle;
  final Color? color, fondo;

  @override
  Widget build(BuildContext context) => Tarjeta(
        color: fondo,
        // Se adapta al alto disponible: nunca desborda aunque el usuario use letra grande
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(etiqueta.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.5, letterSpacing: 0.8, fontWeight: FontWeight.w700, color: context.cx.textoSuave)),
          const SizedBox(height: 4),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(valor, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: color)),
            ),
          ),
          if (detalle != null)
            Text(detalle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: context.cx.textoSuave)),
        ]),
      );
}

/// Precio grande + unidad.
class PrecioTexto extends StatelessWidget {
  const PrecioTexto(this.precio, this.unidad, {super.key, this.tamano = 20});
  final double precio;
  final String unidad;
  final double tamano;

  @override
  Widget build(BuildContext context) => Text.rich(TextSpan(children: [
        TextSpan(text: mxn(precio), style: TextStyle(fontSize: tamano, fontWeight: FontWeight.w800, color: context.cs.primary)),
        TextSpan(text: '  / $unidad', style: TextStyle(fontSize: 13, color: context.cx.textoSuave)),
      ]));
}

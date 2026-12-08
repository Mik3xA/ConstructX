import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/shells.dart';
import '../../core/api/api_exception.dart';
import '../../core/api/constructx_api.dart';
import '../../core/data/empresa.dart';
import '../../core/logic/reglas.dart';
import '../../core/models/modelos.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/carrito_service.dart';
import '../../core/services/socket_service.dart';
import '../../core/services/sync_service.dart';
import '../../core/services/tema_service.dart';
import '../../core/theme/paleta.dart';
import '../comun/widgets.dart';

// =====================================================================
//  Tarjeta de producto
// =====================================================================
class ProductoCard extends StatelessWidget {
  const ProductoCard({super.key, required this.m, this.etiqueta});
  final MaterialCx m;
  final String? etiqueta;

  @override
  Widget build(BuildContext context) {
    final agotado = m.disponibilidad == Disponibilidad.agotado;
    return Card(
      key: ValueKey('producto-${m.sku}'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/producto/${Uri.encodeComponent(m.sku)}'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: Stack(fit: StackFit.expand, children: [
              Opacity(opacity: agotado ? 0.5 : 1, child: FotoRed(url: m.imagenUrl, semilla: m.sku, categoria: m.categoria, icono: iconoCategoria(m.categoria))),
              if (etiqueta != null)
                Positioned(
                  left: 8,
                  top: 8,
                  child: Pastilla(etiqueta!, color: Colors.white, fondo: context.cs.primary, punto: false),
                ),
            ]),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(m.categoria.toUpperCase(),
                    style: TextStyle(fontSize: 10, letterSpacing: 0.8, fontWeight: FontWeight.w800, color: context.cx.ambar)),
                const SizedBox(height: 2),
                Text(m.nombre, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, height: 1.2)),
                const Spacer(),
                PrecioTexto(m.precio, m.unidad, tamano: 17),
                const SizedBox(height: 2),
                ChipDisponibilidad(m.disponibilidad),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: ValueKey('agregar-${m.sku}'),
                    style: FilledButton.styleFrom(minimumSize: const Size(40, 40), padding: EdgeInsets.zero),
                    onPressed: agotado ? null : () => agregarAlCarrito(context, m, 1),
                    icon: const Icon(Icons.add_shopping_cart, size: 18),
                    label: Text(agotado ? 'Agotado' : 'Agregar'),
                  ),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

void agregarAlCarrito(BuildContext context, MaterialCx m, int cantidad) {
  context.read<CarritoService>().agregar(m, cantidad);
  mostrarAviso('Agregado al carrito',
      detalle: '$cantidad ${m.unidad} · ${m.nombre}',
      tipo: TipoAviso.exito,
      duracion: const Duration(seconds: 2),
      accion: SnackBarAction(label: 'Ver carrito', textColor: Colors.white, onPressed: () => context.go('/carrito')));
}

/// Cuadrícula adaptable de productos.
class GrillaProductos extends StatelessWidget {
  const GrillaProductos({super.key, required this.productos, this.etiquetarPrimeros = 0});
  final List<MaterialCx> productos;
  final int etiquetarPrimeros;

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 260,
            mainAxisExtent: 332,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          delegate: SliverChildBuilderDelegate(
            (c, i) => ProductoCard(m: productos[i], etiqueta: i < etiquetarPrimeros ? 'Más vendido' : null),
            childCount: productos.length,
          ),
        ),
      );
}

PreferredSizeWidget barraTienda(BuildContext context, {String? titulo}) {
  final tema = context.watch<TemaService>();
  return AppBar(
    title: titulo == null ? const LogoConstructx() : Text(titulo),
    actions: [
      IconButton(
        tooltip: 'Cambiar tema',
        onPressed: () => tema.alternar(Theme.of(context).brightness),
        icon: Icon(Theme.of(context).brightness == Brightness.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
      ),
      const SizedBox(width: 4),
    ],
  );
}

// =====================================================================
//  Inicio
// =====================================================================
class InicioPage extends StatefulWidget {
  const InicioPage({super.key});
  @override
  State<InicioPage> createState() => _InicioPageState();
}

class _InicioPageState extends State<InicioPage> {
  final _pagina = PageController();
  Timer? _timer;
  int _slide = 0;

  static const _slides = [
    ('FLETES A TU OBRA', 'Material de construcción, directo a tu obra', 'Cemento, varilla, block y agregados con entrega programada.', null),
    ('CEMENTANTES', 'Cemento y mortero al mejor precio', 'Bultos de 50 kg siempre en existencia. Flete gratis desde \$25,000.', 'Cementantes'),
    ('ACERO DE REFUERZO', 'Varilla, malla y alambre', 'Acero grado 42 en piezas de 12 m para tus armados.', 'Acero'),
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!_pagina.hasClients) return;
      _pagina.animateToPage((_slide + 1) % _slides.length, duration: const Duration(milliseconds: 600), curve: Curves.easeOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pagina.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final api = context.read<ConstructxApi>();
    return Scaffold(
      appBar: barraTienda(context),
      body: Cargador<Catalogo>(
        cargar: () => api.catalogoPublico(),
        builder: (context, cat, _) {
          final vendidos = [...cat.materiales]..sort((a, b) => b.vendidos.compareTo(a.vendidos));
          return CustomScrollView(slivers: [
            SliverToBoxAdapter(child: _carrusel(context)),
            SliverToBoxAdapter(child: _beneficios(context)),
            const SliverToBoxAdapter(child: Encabezado('Compra por categoría', eyebrow: 'Todo para tu obra negra')),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 150,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: Empresa.categorias.length,
                  separatorBuilder: (c, i) => const SizedBox(width: 10),
                  itemBuilder: (c, i) => _categoria(context, Empresa.categorias[i]),
                ),
              ),
            ),
            Encabezado('Más vendidos',
                eyebrow: 'Lo que más piden nuestros clientes',
                accion: TextButton(onPressed: () => context.go('/catalogo'), child: const Text('Ver todo'))).sliver,
            GrillaProductos(productos: vendidos.take(6).toList(), etiquetarPrimeros: 3),
            SliverToBoxAdapter(child: _pasos(context)),
            SliverToBoxAdapter(child: _ctaRegistro(context)),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ]);
        },
      ),
    );
  }

  Widget _carrusel(BuildContext context) => SizedBox(
        height: 340,
        child: Stack(children: [
          PageView.builder(
            controller: _pagina,
            itemCount: _slides.length,
            onPageChanged: (i) => setState(() => _slide = i),
            itemBuilder: (c, i) {
              final (eyebrow, titulo, texto, categoria) = _slides[i];
              return Stack(fit: StackFit.expand, children: [
                FotoRed(url: Fotos.hero[i], semilla: 'hero$i', banner: true),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [Color(0xEB191410), Color(0x40191410)]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [
                    Pastilla(eyebrow, color: Colors.white, fondo: Paleta.naranja, punto: false),
                    const SizedBox(height: 10),
                    Text(titulo,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, height: 1.1)),
                    const SizedBox(height: 6),
                    Text(texto, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xD9FFFFFF))),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: () => context.go(categoria == null ? '/catalogo' : '/catalogo?categoria=${Uri.encodeComponent(categoria)}'),
                      child: Text(categoria == null ? 'Ver catálogo' : 'Comprar ${categoria.toLowerCase()}'),
                    ),
                  ]),
                ),
              ]);
            },
          ),
          Positioned(
            bottom: 14,
            left: 0,
            right: 0,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < _slides.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _slide ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(color: i == _slide ? Paleta.naranja : Colors.white54, borderRadius: BorderRadius.circular(9)),
                ),
            ]),
          ),
        ]),
      );

  Widget _beneficios(BuildContext context) {
    const items = [
      (Icons.local_shipping_outlined, 'Entrega en obra', 'Camión propio y fecha programada'),
      (Icons.sell_outlined, 'Precios de mayoreo', 'Mejores precios por volumen'),
      (Icons.payments_outlined, 'Pago contra entrega', 'Pagas al recibir tu material'),
      (Icons.wifi_off_outlined, 'Pide sin señal', 'Se envía solo al reconectar'),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Wrap(spacing: 10, runSpacing: 10, children: [
        for (final (icono, t, d) in items)
          SizedBox(
            width: MediaQuery.sizeOf(context).width >= 700 ? 300 : double.infinity,
            child: Tarjeta(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: context.cx.naranjaSuave, borderRadius: BorderRadius.circular(10)),
                  child: Icon(icono, color: context.cs.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(d, style: TextStyle(fontSize: 12.5, color: context.cx.textoSuave)),
                  ]),
                ),
              ]),
            ),
          ),
      ]),
    );
  }

  Widget _categoria(BuildContext context, String c) => SizedBox(
        width: 130,
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.go('/catalogo?categoria=${Uri.encodeComponent(c)}'),
            child: Stack(fit: StackFit.expand, children: [
              FotoRed(url: Fotos.categoria[c], semilla: 'cat$c', banner: true),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xE0191410)]),
                ),
              ),
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: Text(c, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
              ),
            ]),
          ),
        ),
      );

  Widget _pasos(BuildContext context) {
    const pasos = [
      ('Elige tu material', 'Arma tu carrito sin necesidad de cuenta.'),
      ('Crea tu cuenta', 'Solo tus datos y la dirección de tu obra.'),
      ('Confirma tu pedido', 'Ves el flete al instante y recibes tu recibo.'),
      ('Recibe en obra', 'Sigue tu flete en vivo hasta la entrega.'),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Encabezado('¿Cómo pedir tu flete?', eyebrow: 'Así de fácil'),
      for (var i = 0; i < pasos.length; i++)
        ListTile(
          leading: CircleAvatar(
            backgroundColor: context.cs.primary,
            foregroundColor: context.cs.onPrimary,
            child: Text('${i + 1}', style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
          title: Text(pasos[i].$1, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(pasos[i].$2),
        ),
    ]);
  }

  Widget _ctaRegistro(BuildContext context) {
    final auth = context.watch<AuthService>();
    if (auth.autenticado) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Tarjeta(
        color: context.cx.naranjaSuave,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Crea tu cuenta y pide en minutos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('Guarda la dirección de tu obra, sigue tus fletes y recibe tus recibos por correo.'),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => context.go('/acceso?modo=registro'), child: const Text('Crear cuenta gratis')),
        ]),
      ),
    );
  }
}

extension on Widget {
  Widget get sliver => SliverToBoxAdapter(child: this);
}

// =====================================================================
//  Catálogo
// =====================================================================
enum Orden { masVendidos, precioAsc, precioDesc, nombre }

class CatalogoPage extends StatefulWidget {
  const CatalogoPage({super.key, this.categoria, this.busqueda});
  final String? categoria, busqueda;

  @override
  State<CatalogoPage> createState() => _CatalogoPageState();
}

class _CatalogoPageState extends State<CatalogoPage> {
  late final _buscar = TextEditingController(text: widget.busqueda ?? '');
  Orden _orden = Orden.masVendidos;

  @override
  void dispose() {
    _buscar.dispose();
    super.dispose();
  }

  List<MaterialCx> _ordenar(List<MaterialCx> l) {
    final r = [...l];
    switch (_orden) {
      case Orden.masVendidos:
        r.sort((a, b) => b.vendidos.compareTo(a.vendidos));
      case Orden.precioAsc:
        r.sort((a, b) => a.precio.compareTo(b.precio));
      case Orden.precioDesc:
        r.sort((a, b) => b.precio.compareTo(a.precio));
      case Orden.nombre:
        r.sort((a, b) => a.nombre.compareTo(b.nombre));
    }
    return r;
  }

  void _ir({String? categoria, String? q}) {
    final params = {
      if ((categoria ?? '').isNotEmpty) 'categoria': categoria!,
      if ((q ?? '').isNotEmpty) 'q': q!,
    };
    context.go(Uri(path: '/catalogo', queryParameters: params.isEmpty ? null : params).toString());
  }

  @override
  Widget build(BuildContext context) {
    final api = context.read<ConstructxApi>();
    return Scaffold(
      appBar: barraTienda(context, titulo: widget.categoria ?? 'Catálogo'),
      body: Cargador<Catalogo>(
        key: ValueKey('${widget.categoria}|${widget.busqueda}'),
        cargar: () => api.catalogoPublico(categoria: widget.categoria, q: widget.busqueda),
        builder: (context, cat, _) => CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                key: const ValueKey('buscar'),
                controller: _buscar,
                textInputAction: TextInputAction.search,
                onSubmitted: (q) => _ir(categoria: widget.categoria, q: q.trim()),
                decoration: InputDecoration(
                  hintText: '¿Qué necesitas para tu obra?',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: widget.busqueda == null
                      ? null
                      : IconButton(tooltip: 'Borrar búsqueda', icon: const Icon(Icons.close), onPressed: () => _ir(categoria: widget.categoria)),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 52,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), children: [
                ChoiceChip(label: const Text('Todo'), selected: widget.categoria == null, onSelected: (_) => _ir(q: widget.busqueda)),
                for (final c in cat.categorias) ...[
                  const SizedBox(width: 6),
                  ChoiceChip(label: Text(c), selected: widget.categoria == c, onSelected: (_) => _ir(categoria: c, q: widget.busqueda)),
                ],
              ]),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(children: [
                Expanded(
                  child: Text(
                    '${cat.materiales.length} producto(s)${widget.busqueda != null ? ' para «${widget.busqueda}»' : ''}',
                    style: TextStyle(color: context.cx.textoSuave),
                  ),
                ),
                DropdownButton<Orden>(
                  value: _orden,
                  underline: const SizedBox(),
                  onChanged: (o) => setState(() => _orden = o!),
                  items: const [
                    DropdownMenuItem(value: Orden.masVendidos, child: Text('Más vendidos')),
                    DropdownMenuItem(value: Orden.precioAsc, child: Text('Precio ↑')),
                    DropdownMenuItem(value: Orden.precioDesc, child: Text('Precio ↓')),
                    DropdownMenuItem(value: Orden.nombre, child: Text('Nombre')),
                  ],
                ),
              ]),
            ),
          ),
          if (cat.materiales.isEmpty)
            const SliverToBoxAdapter(child: Vacio(icono: Icons.search_off, texto: 'No encontramos productos con esos filtros.'))
          else
            GrillaProductos(productos: _ordenar(cat.materiales)),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ]),
      ),
    );
  }
}

// =====================================================================
//  Ficha de producto
// =====================================================================
class ProductoPage extends StatefulWidget {
  const ProductoPage({super.key, required this.sku});
  final String sku;
  @override
  State<ProductoPage> createState() => _ProductoPageState();
}

class _ProductoPageState extends State<ProductoPage> {
  int _cantidad = 1;

  @override
  Widget build(BuildContext context) {
    final api = context.read<ConstructxApi>();
    return Scaffold(
      appBar: AppBar(title: const Text('Producto')),
      body: Cargador(
        key: ValueKey(widget.sku),
        cargar: () => api.producto(widget.sku),
        builder: (context, d, _) {
          final p = d.producto;
          final agotado = p.disponibilidad == Disponibilidad.agotado;
          return ListView(padding: EdgeInsets.zero, children: [
            AspectRatio(aspectRatio: 16 / 11, child: FotoRed(url: p.imagenUrl, semilla: p.sku, categoria: p.categoria, icono: iconoCategoria(p.categoria))),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.categoria.toUpperCase(), style: TextStyle(color: context.cx.ambar, fontWeight: FontWeight.w800, fontSize: 12)),
                Text(p.nombre, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.15)),
                Text('SKU ${p.sku}', style: TextStyle(color: context.cx.textoSuave)),
                const SizedBox(height: 10),
                PrecioTexto(p.precio, '${p.unidad} · sin IVA', tamano: 28),
                const SizedBox(height: 4),
                ChipDisponibilidad(p.disponibilidad),
                if (p.descripcion != null) ...[const SizedBox(height: 10), Text(p.descripcion!, style: const TextStyle(height: 1.5))],
                const SizedBox(height: 16),
                Row(children: [
                  IconButton.outlined(
                    key: const ValueKey('menos'),
                    onPressed: _cantidad > 1 ? () => setState(() => _cantidad--) : null,
                    icon: const Icon(Icons.remove),
                  ),
                  SizedBox(width: 48, child: Text('$_cantidad', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                  IconButton.outlined(key: const ValueKey('mas'), onPressed: () => setState(() => _cantidad++), icon: const Icon(Icons.add)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('agregar-ficha'),
                      onPressed: agotado ? null : () => agregarAlCarrito(context, p, _cantidad),
                      child: Text('Agregar · ${mxn(p.precio * _cantidad)}'),
                    ),
                  ),
                ]),
                const SizedBox(height: 16),
                Tarjeta(
                  color: context.cx.superficie2,
                  child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('✓  Flete gratis en pedidos desde \$25,000'),
                    SizedBox(height: 4),
                    Text('✓  Pago contra entrega con factura electrónica'),
                    SizedBox(height: 4),
                    Text('✓  Entrega programada en la zona metropolitana'),
                  ]),
                ),
              ]),
            ),
            if (d.relacionados.isNotEmpty) ...[
              const Encabezado('También te puede interesar', eyebrow: 'Completa tu pedido'),
              SizedBox(
                height: 350,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: d.relacionados.length,
                  separatorBuilder: (c, i) => const SizedBox(width: 12),
                  itemBuilder: (c, i) => SizedBox(width: 220, child: ProductoCard(m: d.relacionados[i])),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ]);
        },
      ),
    );
  }
}

// =====================================================================
//  Carrito
// =====================================================================
class CarritoPage extends StatefulWidget {
  const CarritoPage({super.key});
  @override
  State<CarritoPage> createState() => _CarritoPageState();
}

class _CarritoPageState extends State<CarritoPage> {
  late final CarritoService _carrito = context.read<CarritoService>();
  late final AuthService _auth = context.read<AuthService>();
  late final ConstructxApi _api = context.read<ConstructxApi>();
  late final _direccion = TextEditingController(text: _auth.usuario?.direccion ?? '');
  late final _telefono = TextEditingController(text: _auth.usuario?.telefono ?? '');
  final _notas = TextEditingController();

  Cotizacion? _cot;
  TarifaFlete _tarifa = const TarifaFlete();
  bool _cotizando = false, _enviando = false;
  String? _error;
  Pedido? _confirmado;
  bool _enCola = false;
  String? _uuidPendiente;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    // Los avisos de "agregado" no deben tapar el botón de confirmar
    WidgetsBinding.instance.addPostFrameCallback((_) => mensajeroGlobal.currentState?.clearSnackBars());
    _carrito.addListener(_alCambiar);
    _api.info().then((i) {
      if (mounted) setState(() => _tarifa = i.tarifa);
    }).catchError((_) {});
    if (_auth.esCliente) {
      // Precios y existencias exactas del catálogo autenticado
      _api.catalogo().then((c) => _carrito.refrescar(c.materiales)).catchError((_) {});
      _cotizar();
    }
  }

  @override
  void dispose() {
    _carrito.removeListener(_alCambiar);
    _debounce?.cancel();
    _direccion.dispose();
    _telefono.dispose();
    _notas.dispose();
    super.dispose();
  }

  void _alCambiar() {
    _uuidPendiente = null; // el contenido cambió: es otro pedido
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _cotizar);
  }

  Future<void> _cotizar() async {
    if (!_auth.esCliente || _carrito.vacio) {
      if (mounted) setState(() => _cot = null);
      return;
    }
    setState(() => _cotizando = true);
    try {
      final c = await _api.cotizar(_carrito.lineasApi);
      if (mounted) setState(() => _cot = c);
    } catch (_) {
      // sin conexión: se usa la estimación local
    } finally {
      if (mounted) setState(() => _cotizando = false);
    }
  }

  Faltante? _faltante(String id) => _cot?.faltantes.where((f) => f.materialId == id).firstOrNull;

  Future<void> _confirmar() async {
    if (_direccion.text.trim().isEmpty) {
      setState(() => _error = 'Escribe la dirección de entrega.');
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    _uuidPendiente ??= SyncService.nuevoUuid();
    final datos = {
      'uuid': _uuidPendiente,
      'items': _carrito.lineasApi,
      'direccion_entrega': _direccion.text.trim(),
      if (_telefono.text.trim().isNotEmpty) 'telefono_contacto': _telefono.text.trim(),
      if (_notas.text.trim().isNotEmpty) 'notas': _notas.text.trim(),
      'timestamp': DateTime.now().toUtc().toIso8601String(),
    };
    final sync = context.read<SyncService>();
    try {
      Pedido? p;
      final r = await sync.enviarOEncolar(
        tipo: 'pedido',
        datos: datos,
        descripcion: 'Pedido de ${_carrito.lineas} material(es)',
        enLinea: () async => p = await _api.crearPedido(datos),
      );
      setState(() {
        _confirmado = p;
        _enCola = r == ResultadoEnvio.enCola;
        _uuidPendiente = null;
      });
      _carrito.vaciar();
    } on ApiException catch (e) {
      setState(() => _error = e.mensaje);
      if (e.status < 500) _uuidPendiente = null;
      if (e.status == 409) _cotizar();
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final carrito = context.watch<CarritoService>();
    final auth = context.watch<AuthService>();
    if (_confirmado != null || _enCola) return Scaffold(appBar: AppBar(title: const Text('Pedido')), body: _exito(context));

    return Scaffold(
      appBar: barraTienda(context, titulo: 'Tu carrito'),
      body: carrito.vacio
          ? Vacio(
              icono: Icons.shopping_cart_outlined,
              texto: 'Tu carrito está vacío.',
              accion: FilledButton(onPressed: () => context.go('/catalogo'), child: const Text('Ir al catálogo')),
            )
          : ListView(padding: const EdgeInsets.all(16), children: [
              for (final i in carrito.items) _linea(context, i),
              const SizedBox(height: 12),
              if (auth.esCliente) ..._formularioCliente(context) else _gateRegistro(context, carrito),
            ]),
    );
  }

  Widget _linea(BuildContext context, ItemCarrito i) {
    final f = _faltante(i.material.id);
    return Padding(
      key: ValueKey('linea-${i.material.sku}'),
      padding: const EdgeInsets.only(bottom: 10),
      child: Tarjeta(
        padding: const EdgeInsets.all(10),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(width: 64, height: 64, child: FotoRed(url: i.material.imagenUrl, semilla: i.material.sku, categoria: i.material.categoria, icono: iconoCategoria(i.material.categoria))),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(i.material.nombre, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('${mxn(i.material.precio)} / ${i.material.unidad}', style: TextStyle(color: context.cx.textoSuave, fontSize: 12.5)),
              if (f != null)
                Text('Solo hay ${numero(f.disponible)} disponibles', style: TextStyle(color: context.cx.peligro, fontSize: 12.5, fontWeight: FontWeight.w700)),
              Row(children: [
                IconButton(
                  tooltip: 'Quitar uno',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _carrito.fijar(i.material, i.cantidad - 1),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text('${i.cantidad}', key: ValueKey('cantidad-${i.material.sku}'), style: const TextStyle(fontWeight: FontWeight.w800)),
                IconButton(
                  tooltip: 'Agregar uno',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _carrito.fijar(i.material, i.cantidad + 1),
                  icon: const Icon(Icons.add_circle_outline),
                ),
                Flexible(child: Text(i.material.unidad, overflow: TextOverflow.ellipsis, style: TextStyle(color: context.cx.textoSuave, fontSize: 12))),
              ]),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(mxn(i.importe), style: const TextStyle(fontWeight: FontWeight.w800)),
            IconButton(
              tooltip: 'Quitar',
              onPressed: () => _carrito.quitar(i.material.id),
              icon: Icon(Icons.delete_outline, color: context.cx.peligro),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _filaTotal(String etiqueta, String valor, {bool grande = false, Key? clave}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(etiqueta, style: TextStyle(fontWeight: grande ? FontWeight.w800 : FontWeight.w500))),
          Text(valor,
              key: clave,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: grande ? 22 : 15,
                color: grande ? Theme.of(context).colorScheme.primary : null,
              )),
        ]),
      );

  Widget _gateRegistro(BuildContext context, CarritoService carrito) {
    final flete = calcularFlete(carrito.subtotal, _tarifa);
    return Tarjeta(
      key: const ValueKey('gate-registro'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _filaTotal('Subtotal materiales', mxn(carrito.subtotal)),
        _filaTotal('Flete estimado', flete == 0 ? 'Gratis' : mxn(flete), clave: const ValueKey('flete-estimado')),
        const Divider(height: 20),
        _filaTotal('Total estimado', mxn(carrito.subtotal + flete), grande: true),
        const SizedBox(height: 14),
        const Text('Crea tu cuenta para hacer tu pedido', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        Text('Tu carrito se conserva. Solo te pedimos tus datos y la dirección de tu obra.', style: TextStyle(color: context.cx.textoSuave)),
        const SizedBox(height: 12),
        FilledButton(
          key: const ValueKey('crear-cuenta-carrito'),
          onPressed: () => context.go('/acceso?modo=registro&volver=%2Fcarrito'),
          child: const Text('Crear cuenta y continuar'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: () => context.go('/acceso?volver=%2Fcarrito'), child: const Text('Ya tengo cuenta · Ingresar')),
      ]),
    );
  }

  List<Widget> _formularioCliente(BuildContext context) {
    final c = _cot;
    final carrito = context.watch<CarritoService>();
    final flete = c?.costoFlete ?? calcularFlete(carrito.subtotal, _tarifa);
    final total = c?.total ?? carrito.subtotal + flete;
    final hayFaltantes = c?.faltantes.isNotEmpty ?? false;
    return [
      const Text('Entrega', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      TextField(key: const ValueKey('direccion'), controller: _direccion, maxLines: 2, decoration: const InputDecoration(labelText: 'Dirección de entrega')),
      const SizedBox(height: 10),
      TextField(controller: _telefono, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono de contacto')),
      const SizedBox(height: 10),
      TextField(key: const ValueKey('notas'), controller: _notas, decoration: const InputDecoration(labelText: 'Notas para el chofer (opcional)')),
      const SizedBox(height: 14),
      Opacity(
        opacity: _cotizando ? 0.6 : 1,
        child: Tarjeta(
          child: Column(children: [
            _filaTotal('Subtotal materiales', mxn(c?.subtotal ?? carrito.subtotal)),
            _filaTotal('Costo del flete', flete == 0 ? 'Gratis' : mxn(flete), clave: const ValueKey('costo-flete')),
            const Divider(height: 20),
            _filaTotal('Total a pagar', mxn(total), grande: true, clave: const ValueKey('total')),
            if (c == null)
              Text('Estimación: se confirmará con el servidor.', style: TextStyle(fontSize: 12, color: context.cx.textoSuave)),
          ]),
        ),
      ),
      if (hayFaltantes) ...[
        const SizedBox(height: 10),
        _banner(context, 'Ajusta las cantidades marcadas: no hay suficiente existencia.'),
      ],
      if (_error != null) ...[const SizedBox(height: 10), _banner(context, _error!, clave: const ValueKey('error-pedido'))],
      const SizedBox(height: 14),
      FilledButton(
        key: const ValueKey('confirmar'),
        onPressed: _enviando || _cotizando || hayFaltantes ? null : _confirmar,
        child: Text(_enviando ? 'Confirmando…' : 'Confirmar pedido de flete'),
      ),
      const SizedBox(height: 6),
      Text('Pago contra entrega. Si no tienes señal, el pedido se guarda y se envía solo.',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: context.cx.textoSuave)),
    ];
  }

  Widget _banner(BuildContext context, String texto, {Key? clave}) => Container(
        key: clave,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: context.cx.peligroSuave, borderRadius: BorderRadius.circular(12)),
        child: Text(texto, style: TextStyle(color: context.cx.peligro, fontWeight: FontWeight.w600)),
      );

  Widget _exito(BuildContext context) {
    final p = _confirmado;
    return ListView(padding: const EdgeInsets.all(24), children: [
      Icon(_enCola ? Icons.cloud_upload_outlined : Icons.check_circle, size: 72, color: _enCola ? context.cx.ambar : context.cx.olivo),
      const SizedBox(height: 12),
      Text(
        _enCola ? 'Pedido guardado sin conexión' : '¡Listo! Tu flete está en preparación',
        key: const ValueKey('pedido-confirmado'),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      Text(
        _enCola
            ? 'Se enviará automáticamente en cuanto tengas señal. No se duplicará aunque se reintente.'
            : 'Enviamos el recibo a ${p!.clienteEmail ?? 'tu correo'}. Te avisaremos cuando salga a ruta.',
        textAlign: TextAlign.center,
      ),
      if (p != null) ...[
        const SizedBox(height: 20),
        Tarjeta(
          child: Column(children: [
            _filaTotal('Folio', p.folio, clave: const ValueKey('folio')),
            _filaTotal('Materiales', '${p.detalles.length}'),
            _filaTotal('Flete', p.costoFlete == 0 ? 'Gratis' : mxn(p.costoFlete)),
            const Divider(height: 20),
            _filaTotal('Total', mxn(p.total), grande: true),
          ]),
        ),
      ],
      const SizedBox(height: 20),
      if (p != null) FilledButton(onPressed: () => context.go('/pedido/${p.uuid}'), child: const Text('Seguir mi pedido')),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: () => context.go('/catalogo'), child: const Text('Seguir comprando')),
    ]);
  }
}

// =====================================================================
//  Cuenta (visitante / cliente)
// =====================================================================
class CuentaTiendaPage extends StatelessWidget {
  const CuentaTiendaPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final u = auth.usuario;
    return Scaffold(
      appBar: barraTienda(context, titulo: u == null ? 'Cuenta' : 'Mi cuenta'),
      body: ListView(children: [
        if (u == null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Tarjeta(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('Bienvenido a ConstructX', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('Clientes y equipo interno (administración, bodega y obra) entran con su correo y contraseña.'),
                const SizedBox(height: 14),
                FilledButton(key: const ValueKey('ir-ingresar'), onPressed: () => context.go('/acceso'), child: const Text('Ingresar')),
                const SizedBox(height: 8),
                OutlinedButton(onPressed: () => context.go('/acceso?modo=registro'), child: const Text('Crear cuenta de cliente')),
              ]),
            ),
          )
        else ...[
          ListTile(
            leading: CircleAvatar(backgroundColor: Paleta.naranja, foregroundColor: Colors.white, child: Text(u.nombre[0])),
            title: Text(u.nombre, style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text('${u.empresa ?? 'Cliente ConstructX'} · ${u.email}'),
          ),
          const MisPedidosLista(),
          ListTile(leading: const Icon(Icons.badge_outlined), title: const Text('Mi perfil'), onTap: () => context.go('/perfil')),
        ],
        const Divider(),
        ListTile(leading: const Icon(Icons.info_outline), title: const Text('Sobre nosotros'), onTap: () => context.go('/nosotros')),
        ListTile(leading: const Icon(Icons.help_outline), title: const Text('Preguntas frecuentes'), onTap: () => context.go('/faq')),
        ListTile(leading: const Icon(Icons.mail_outline), title: const Text('Contacto'), onTap: () => context.go('/contacto')),
        if (u != null) ...[
          const Divider(),
          ListTile(
            key: const ValueKey('cerrar-sesion'),
            leading: Icon(Icons.logout, color: context.cx.peligro),
            title: Text('Cerrar sesión', style: TextStyle(color: context.cx.peligro)),
            onTap: () => auth.logout(),
          ),
        ],
        const SizedBox(height: 24),
      ]),
    );
  }
}

/// Lista de pedidos del cliente (se actualiza en vivo con `flete_actualizado`).
class MisPedidosLista extends StatelessWidget {
  const MisPedidosLista({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.read<ConstructxApi>();
    final socket = context.read<SocketService>();
    return Cargador<List<Pedido>>(
      cargar: () => api.pedidos(),
      recargarCon: socket.on('flete_actualizado'),
      builder: (context, pedidos, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Encabezado('Mis pedidos', subtitulo: 'El estado se actualiza automáticamente'),
        if (pedidos.isEmpty)
          const Vacio(icono: Icons.local_shipping_outlined, texto: 'Aún no has hecho pedidos.')
        else
          for (final p in pedidos)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Tarjeta(
                key: ValueKey('mi-pedido-${p.folio}'),
                alTocar: () => context.go('/pedido/${p.uuid}'),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Folio ${p.folio}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text(fechaCorta(p.timestamp), style: TextStyle(color: context.cx.textoSuave, fontSize: 12.5)),
                      const SizedBox(height: 6),
                      ChipEstadoPedido(p.estado),
                    ]),
                  ),
                  Text(mxn(p.total), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const Icon(Icons.chevron_right),
                ]),
              ),
            ),
      ]),
    );
  }
}

// =====================================================================
//  Nosotros, FAQ y Contacto
// =====================================================================
class NosotrosPage extends StatelessWidget {
  const NosotrosPage({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.read<ConstructxApi>();
    final anios = DateTime.now().year - Empresa.fundacion;
    return Scaffold(
      appBar: AppBar(title: const Text('Sobre nosotros')),
      body: ListView(children: [
        SizedBox(
          height: 220,
          child: Stack(fit: StackFit.expand, children: [
            FotoRed(url: Fotos.camion, semilla: 'nosotros', banner: true),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(0xE6191410), Color(0x33191410)]))),
            const Padding(
              padding: EdgeInsets.all(20),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text('Abastecemos las obras que construyen la ciudad',
                    style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, height: 1.15)),
              ),
            ),
          ]),
        ),
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'ConstructX nació como un patio de materiales en la zona industrial de Monterrey. Sumamos camiones propios, un almacén '
            'central y asesores que conocen la obra. Hoy combinamos ese conocimiento con tecnología: tu pedido, tu flete y tu recibo '
            'en línea, y para las constructoras, control de materiales por obra para evitar mermas.',
            style: TextStyle(height: 1.6),
          ),
        ),
        FutureBuilder(
          future: api.info(),
          builder: (c, s) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              Expanded(child: Kpi(etiqueta: 'Años', valor: '+$anios')),
              const SizedBox(width: 10),
              Expanded(child: Kpi(etiqueta: 'Fletes entregados', valor: s.hasData ? '${s.data!.fletes}' : '—')),
              const SizedBox(width: 10),
              Expanded(child: Kpi(etiqueta: 'Municipios', valor: '${Empresa.zonas.length}')),
            ]),
          ),
        ),
        for (final (t, d) in const [
          ('Misión', 'Abastecer cada obra con material de calidad, a tiempo y al mejor precio.'),
          ('Visión', 'Ser la plataforma de materiales de mayor confianza del noreste, con servicio cercano y tecnología.'),
          ('Compromiso', 'Cuidar cada bulto de tu presupuesto: entregas completas, precios claros y control de mermas.'),
        ])
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Tarjeta(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
              const SizedBox(height: 4),
              Text(d, style: TextStyle(color: context.cx.textoSuave)),
            ])),
          ),
        const Encabezado('Zonas de entrega'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final z in Empresa.zonas) Chip(avatar: Icon(Icons.place_outlined, size: 18, color: context.cs.primary), label: Text(z)),
          ]),
        ),
        const SizedBox(height: 24),
      ]),
    );
  }
}

class FaqPage extends StatefulWidget {
  const FaqPage({super.key});
  @override
  State<FaqPage> createState() => _FaqPageState();
}

class _FaqPageState extends State<FaqPage> {
  String _filtro = '';

  @override
  Widget build(BuildContext context) {
    final f = _filtro.toLowerCase();
    final lista = preguntasFrecuentes.where((q) => f.isEmpty || '${q.p} ${q.r}'.toLowerCase().contains(f)).toList();
    final temas = {for (final q in lista) q.tema};
    return Scaffold(
      appBar: AppBar(title: const Text('Preguntas frecuentes')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          key: const ValueKey('buscar-faq'),
          onChanged: (v) => setState(() => _filtro = v),
          decoration: const InputDecoration(hintText: 'Busca tu duda: flete, factura…', prefixIcon: Icon(Icons.search)),
        ),
        for (final t in temas) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 18, 0, 6),
            child: Text(t, style: TextStyle(fontWeight: FontWeight.w800, color: context.cs.primary)),
          ),
          for (final q in lista.where((q) => q.tema == t))
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ExpansionTile(
                shape: const Border(),
                title: Text(q.p, style: const TextStyle(fontWeight: FontWeight.w700)),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                children: [Text(q.r, style: TextStyle(color: context.cx.textoSuave, height: 1.5))],
              ),
            ),
        ],
        if (lista.isEmpty) Vacio(icono: Icons.help_outline, texto: 'No encontramos preguntas con «$_filtro».'),
      ]),
    );
  }
}

class ContactoPage extends StatefulWidget {
  const ContactoPage({super.key});
  @override
  State<ContactoPage> createState() => _ContactoPageState();
}

class _ContactoPageState extends State<ContactoPage> {
  final _form = GlobalKey<FormState>();
  late final _u = context.read<AuthService>().usuario;
  late final _nombre = TextEditingController(text: _u?.nombre ?? '');
  late final _email = TextEditingController(text: _u?.email ?? '');
  final _mensaje = TextEditingController();
  String _asunto = 'Cotización por volumen';
  bool _enviando = false;
  String? _enviadoA, _error;

  @override
  void dispose() {
    _nombre.dispose();
    _email.dispose();
    _mensaje.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await context.read<ConstructxApi>().contacto(
          nombre: _nombre.text.trim(), email: _email.text.trim(), asunto: _asunto, mensaje: _mensaje.text.trim());
      setState(() => _enviadoA = _nombre.text.trim().split(' ').first);
      _mensaje.clear();
    } catch (e) {
      setState(() => _error = mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Contacto')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          if (_enviadoA != null)
            Tarjeta(
              key: const ValueKey('contacto-ok'),
              color: context.cx.olivoSuave,
              child: Text('¡Mensaje enviado! Gracias, $_enviadoA. Un asesor te contactará pronto.',
                  style: TextStyle(color: context.cx.olivo, fontWeight: FontWeight.w700)),
            ),
          const SizedBox(height: 8),
          Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextFormField(
                controller: _nombre,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe tu nombre' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Correo'),
                validator: (v) => emailValido(v ?? '') ? null : 'Correo inválido',
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _asunto,
                decoration: const InputDecoration(labelText: 'Asunto'),
                items: [
                  for (final a in const ['Cotización por volumen', 'Duda sobre un pedido', 'Facturación', 'Información general'])
                    DropdownMenuItem(value: a, child: Text(overflow: TextOverflow.ellipsis, a)),
                ],
                onChanged: (v) => setState(() => _asunto = v!),
              ),
              const SizedBox(height: 10),
              TextFormField(
                key: const ValueKey('mensaje'),
                controller: _mensaje,
                maxLines: 5,
                decoration: const InputDecoration(labelText: 'Mensaje', alignLabelWithHint: true),
                validator: (v) => (v ?? '').trim().length < 10 ? 'Mínimo 10 caracteres' : null,
              ),
              if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: TextStyle(color: context.cx.peligro))),
              const SizedBox(height: 14),
              FilledButton(onPressed: _enviando ? null : _enviar, child: Text(_enviando ? 'Enviando…' : 'Enviar mensaje')),
            ]),
          ),
          const SizedBox(height: 20),
          for (final (i, t, v) in const [
            (Icons.phone_outlined, 'Teléfono', Empresa.telefono),
            (Icons.chat_outlined, 'WhatsApp', Empresa.whatsapp),
            (Icons.mail_outline, 'Correo', Empresa.email),
            (Icons.warehouse_outlined, 'Almacén', Empresa.direccion),
            (Icons.schedule, 'Horario', Empresa.horario),
          ])
            ListTile(leading: Icon(i, color: context.cs.primary), title: Text(t), subtitle: Text(v)),
        ]),
      );
}

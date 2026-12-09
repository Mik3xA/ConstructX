import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api/constructx_api.dart';
import '../../core/data/empresa.dart';
import '../../core/logic/reglas.dart';
import '../../core/models/modelos.dart';
import '../../core/services/almacen.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/socket_service.dart';
import '../../core/services/sync_service.dart';
import '../comun/widgets.dart';
import '../../core/theme/paleta.dart';

Widget _grid(BuildContext context, List<Widget> hijos) {
  final ancho = MediaQuery.sizeOf(context).width;
  final cols = ancho >= 1100 ? 4 : 2;
  return GridView.count(
    crossAxisCount: cols,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    crossAxisSpacing: 10,
    mainAxisSpacing: 10,
    childAspectRatio: cols == 4 ? 2.2 : 1.55,
    children: hijos,
  );
}

// =====================================================================
//  Dashboard
// =====================================================================
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.read<ConstructxApi>();
    final socket = context.read<SocketService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Panel de control')),
      body: Cargador<Dashboard>(
        cargar: () => api.dashboard(),
        recargarCon: socket.stream.where((e) => e.nombre != 'inventario_actualizado'),
        builder: (context, d, recargar) => ListView(padding: const EdgeInsets.all(16), children: [
          _grid(context, [
            Kpi(etiqueta: 'Ventas del mes', valor: mxn(d.ventasMes, sinCentavos: true), detalle: '${d.pedidosHoy} pedido(s) hoy', color: context.cs.primary),
            Kpi(key: const ValueKey('kpi-pendientes'), etiqueta: 'Fletes pendientes', valor: '${d.pedidosPendientes}', detalle: '${d.pedidosEnRuta} en ruta'),
            Kpi(etiqueta: 'Avance de obra', valor: '${d.avanceGlobal.toStringAsFixed(0)}%'),
            Kpi(
              etiqueta: 'Alertas de merma',
              valor: '${d.alertas.length}',
              color: d.alertas.isEmpty ? null : context.cx.peligro,
              fondo: d.alertas.isEmpty ? null : context.cx.peligroSuave,
              detalle: d.alertas.isEmpty ? 'Consumo dentro de tolerancia' : 'Revisar consumo vs. avance',
            ),
          ]),
          const SizedBox(height: 12),
          // Atención requerida
          for (final (n, t, ruta) in [
            (d.stockBajo.length, d.stockBajo.isEmpty ? 'Inventario en niveles sanos' : 'Bajo mínimo: ${d.stockBajo.map((s) => s.nombre).take(3).join(', ')}', '/panel/inventario'),
            (d.solicitudesPendientes, 'Solicitudes de obra pendientes', '/panel/solicitudes'),
            (d.mensajesSinLeer, 'Mensajes de contacto sin leer', '/panel/mensajes'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Tarjeta(
                padding: const EdgeInsets.all(12),
                alTocar: () => context.go(ruta),
                child: Row(children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: n > 0 ? context.cx.naranjaSuave : context.cx.superficie2,
                    child: Text('$n', style: TextStyle(fontWeight: FontWeight.w800, color: n > 0 ? context.cs.primary : null)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis)),
                  const Icon(Icons.chevron_right),
                ]),
              ),
            ),
          const Encabezado('Alertas de desviación', subtitulo: 'Regla: Consumo % > Avance % + 5'),
          if (d.alertas.isEmpty)
            const Vacio(icono: Icons.verified_outlined, texto: 'Sin desviaciones. El consumo está alineado con el avance.')
          else
            for (final a in d.alertas)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Tarjeta(
                  key: ValueKey('alerta-${a.id}'),
                  color: context.cx.peligroSuave,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Posible merma o robo en ${a.tarea}: ${a.material}', style: TextStyle(fontWeight: FontWeight.w800, color: context.cx.peligro)),
                    Text(a.proyecto, style: TextStyle(color: context.cx.textoSuave)),
                    const SizedBox(height: 6),
                    Text('Consumo ${a.consumo.toStringAsFixed(1)}% · Avance ${a.avance.toStringAsFixed(1)}% · Desviación +${a.desviacion.toStringAsFixed(1)}%'),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () async {
                          await api.revisarAlerta(a.id);
                          await recargar();
                        },
                        child: const Text('Marcar revisada'),
                      ),
                    ),
                  ]),
                ),
              ),
          Encabezado('Pedidos recientes', accion: TextButton(onPressed: () => context.go('/panel/fletes'), child: const Text('Ver todos'))),
          for (final p in d.recientes)
            ListTile(
              key: ValueKey('reciente-${p.folio}'),
              contentPadding: EdgeInsets.zero,
              title: Text('${p.folio} · ${p.clienteNombre}', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(fechaCorta(p.timestamp)),
              trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(mxn(p.total), style: const TextStyle(fontWeight: FontWeight.w800)),
                ChipEstadoPedido(p.estado),
              ]),
            ),
        ]),
      ),
    );
  }
}

// =====================================================================
//  Reportes de ventas (gráfica de una serie)
// =====================================================================
class ReportesPage extends StatefulWidget {
  const ReportesPage({super.key});
  @override
  State<ReportesPage> createState() => _ReportesPageState();
}

class _ReportesPageState extends State<ReportesPage> {
  int _dias = 14;
  bool _tabla = false;
  int? _sel;

  @override
  Widget build(BuildContext context) {
    final api = context.read<ConstructxApi>();
    return Scaffold(
      appBar: AppBar(title: const Text('Reportes de ventas')),
      body: Cargador<Reporte>(
        key: ValueKey(_dias),
        cargar: () => api.reporteVentas(_dias),
        builder: (context, r, _) => ListView(padding: const EdgeInsets.all(16), children: [
          SegmentedButton<int>(
            segments: const [ButtonSegment(value: 7, label: Text('7 días')), ButtonSegment(value: 14, label: Text('14 días')), ButtonSegment(value: 30, label: Text('30 días'))],
            selected: {_dias},
            onSelectionChanged: (s) => setState(() {
              _dias = s.first;
              _sel = null;
            }),
          ),
          const SizedBox(height: 12),
          _grid(context, [
            Kpi(etiqueta: 'Ventas', valor: mxn(r.ventas, sinCentavos: true), detalle: '${r.pedidos} pedidos', color: context.cs.primary),
            Kpi(etiqueta: 'Ticket promedio', valor: mxn(r.ticket, sinCentavos: true)),
            Kpi(etiqueta: 'Ingresos por flete', valor: mxn(r.ingresosFlete, sinCentavos: true)),
            Kpi(etiqueta: 'Días con venta', valor: '${r.serie.where((p) => p.pedidos > 0).length}/${r.serie.length}'),
          ]),
          const SizedBox(height: 12),
          Tarjeta(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Expanded(child: Text('Ventas por día', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                TextButton(onPressed: () => setState(() => _tabla = !_tabla), child: Text(_tabla ? 'Ver gráfica' : 'Ver tabla')),
              ]),
              if (_sel != null && !_tabla)
                Text(
                  '${fechaDia(r.serie[_sel!].fecha)}: ${mxn(r.serie[_sel!].total)} · ${r.serie[_sel!].pedidos} pedido(s)',
                  key: const ValueKey('tooltip-barra'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                )
              else if (!_tabla)
                Text('Toca una barra para ver el detalle', style: TextStyle(color: context.cx.textoSuave, fontSize: 12.5)),
              const SizedBox(height: 8),
              if (_tabla)
                for (final p in r.serie.reversed)
                  ListTile(dense: true, contentPadding: EdgeInsets.zero, title: Text(fechaDia(p.fecha)), subtitle: Text('${p.pedidos} pedido(s)'), trailing: Text(mxn(p.total)))
              else
                SizedBox(height: 220, child: _Grafica(serie: r.serie, seleccion: _sel, alTocar: (i) => setState(() => _sel = i))),
            ]),
          ),
          const Encabezado('Materiales más vendidos'),
          for (final t in r.top)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(t.nombre, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${numero(t.cantidad)} ${t.unidad}'),
              trailing: Text(mxn(t.importe, sinCentavos: true), style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
        ]),
      ),
    );
  }
}

/// Barras de una sola serie: un solo tono (validado), extremos redondeados, eje recesivo y selección por toque.
class _Grafica extends StatelessWidget {
  const _Grafica({required this.serie, required this.seleccion, required this.alTocar});
  final List<PuntoVenta> serie;
  final int? seleccion;
  final ValueChanged<int> alTocar;

  @override
  Widget build(BuildContext context) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (c, box) => GestureDetector(
        key: const ValueKey('grafica'),
        onTapDown: (d) => alTocar((d.localPosition.dx / box.maxWidth * serie.length).floor().clamp(0, serie.length - 1)),
        child: CustomPaint(
          size: Size(box.maxWidth, box.maxHeight),
          painter: _Barras(
            serie: serie,
            seleccion: seleccion,
            color: oscuro ? const Color(0xFFE06A22) : const Color(0xFFE2600F),
            rejilla: context.cx.borde,
            texto: context.cx.textoSuave,
          ),
        ),
      ),
    );
  }
}

class _Barras extends CustomPainter {
  _Barras({required this.serie, required this.seleccion, required this.color, required this.rejilla, required this.texto});
  final List<PuntoVenta> serie;
  final int? seleccion;
  final Color color, rejilla, texto;

  @override
  void paint(Canvas canvas, Size size) {
    final maxV = serie.fold<double>(1, (m, p) => p.total > m ? p.total : m);
    const abajo = 18.0;
    final alto = size.height - abajo;
    final linea = Paint()
      ..color = rejilla
      ..strokeWidth = 1;
    for (final f in [0.0, 0.5, 1.0]) {
      final y = alto - f * (alto - 6);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linea);
    }
    final paso = size.width / serie.length;
    final ancho = (paso * 0.6).clamp(2.0, 26.0);
    for (var i = 0; i < serie.length; i++) {
      final h = serie[i].total / maxV * (alto - 6);
      if (h <= 0) continue;
      final x = paso * i + (paso - ancho) / 2;
      final p = Paint()..color = (seleccion != null && seleccion != i) ? color.withValues(alpha: 0.45) : color;
      canvas.drawRRect(
        RRect.fromRectAndCorners(Rect.fromLTWH(x, alto - h, ancho, h), topLeft: const Radius.circular(4), topRight: const Radius.circular(4)),
        p,
      );
    }
    void etiqueta(String s, double x, TextAlign a) {
      final tp = TextPainter(text: TextSpan(text: s, style: TextStyle(color: texto, fontSize: 11)), textDirection: TextDirection.ltr)..layout();
      canvas.translate(0, 0);
      tp.paint(canvas, Offset(a == TextAlign.left ? x : x - tp.width, size.height - tp.height));
    }

    if (serie.isNotEmpty) {
      etiqueta(fechaDia(serie.first.fecha), 0, TextAlign.left);
      etiqueta(fechaDia(serie.last.fecha), size.width, TextAlign.right);
    }
  }

  @override
  bool shouldRepaint(covariant _Barras old) => old.serie != serie || old.seleccion != seleccion || old.color != color;
}

// =====================================================================
//  Gestión (menú del admin)
// =====================================================================
class GestionPage extends StatelessWidget {
  const GestionPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Gestión')),
        body: ListView(padding: const EdgeInsets.all(8), children: [
          for (final (i, t, d, r) in const [
            (Icons.sell_outlined, 'Productos y precios', 'Precios, fotos y visibilidad en la tienda', '/panel/productos'),
            (Icons.people_outline, 'Usuarios', 'Clientes, equipo interno y cuentas desactivadas', '/panel/usuarios'),
            (Icons.mail_outline, 'Mensajes de contacto', 'Cotizaciones y dudas desde la tienda', '/panel/mensajes'),
            (Icons.warehouse_outlined, 'Inventario', 'Stock, puntos de reorden, entradas y envíos', '/panel/inventario'),
            (Icons.assignment_outlined, 'Solicitudes de obra', 'Material pedido por los residentes', '/panel/solicitudes'),
            (Icons.engineering_outlined, 'Reporte de campo', 'Consumo y avance de la obra', '/panel/campo'),
          ])
            Card(
              margin: const EdgeInsets.all(6),
              child: ListTile(leading: Icon(i, color: context.cs.primary), title: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text(d), trailing: const Icon(Icons.chevron_right), onTap: () => context.go(r)),
            ),
          const SizedBox(height: 12),
          Card(
            margin: const EdgeInsets.all(6),
            child: ListTile(
              key: const ValueKey('restablecer-demo'),
              leading: Icon(Icons.restart_alt, color: context.cs.error),
              title: const Text('Restablecer datos de demostración', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Regresa precios, stock, pedidos y cuentas a como venían al instalar'),
              onTap: () => _restablecer(context),
            ),
          ),
        ]),
      );

  Future<void> _restablecer(BuildContext context) async {
    final auth = context.read<AuthService>();
    final sync = context.read<SyncService>();
    final almacen = context.read<Almacen>();
    final api = context.read<ConstructxApi>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.restart_alt),
        title: const Text('¿Empezar de cero?'),
        content: const Text('Se borran los pedidos, clientes nuevos y cambios de precios o stock. '
            'Todo vuelve a los datos de demostración y todas las cuentas tendrán que volver a entrar.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(key: const ValueKey('confirmar-restablecer'), onPressed: () => Navigator.pop(c, true), child: const Text('Sí, restablecer')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await api.restablecerDemo();
      await cerrarPorRestablecer(auth: auth, sync: sync, almacen: almacen);
    } catch (e) {
      mostrarAviso('No se pudo restablecer', detalle: mensajeDeError(e), tipo: TipoAviso.alerta);
    }
  }
}

// =====================================================================
//  Productos (precios, visibilidad, alta)
// =====================================================================
class ProductosAdminPage extends StatefulWidget {
  const ProductosAdminPage({super.key});
  @override
  State<ProductosAdminPage> createState() => _ProductosAdminPageState();
}

class _ProductosAdminPageState extends State<ProductosAdminPage> {
  late final ConstructxApi _api = context.read<ConstructxApi>();
  int _version = 0;

  Future<void> _precio(ItemInventario i) async {
    final ctrl = TextEditingController(text: i.material.precio.toStringAsFixed(2));
    final v = await showDialog<double>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(i.material.nombre),
        content: TextField(
          key: const ValueKey('precio-nuevo'),
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Precio (MXN) por ${i.material.unidad}', prefixText: r'$ '),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
          FilledButton(key: const ValueKey('guardar-precio'), onPressed: () => Navigator.pop(c, double.tryParse(ctrl.text)), child: const Text('Guardar')),
        ],
      ),
    );
    if (v == null) return;
    await _guardar(i.material.id, {'precio_unitario': v}, 'Precio actualizado: ${mxn(v)}');
  }

  Future<void> _guardar(String id, Map<String, dynamic> cambios, String ok) async {
    try {
      await _api.actualizarMaterial(id, cambios);
      mostrarAviso(ok, tipo: TipoAviso.exito);
      setState(() => _version++);
    } catch (e) {
      mostrarAviso('No se pudo guardar', detalle: mensajeDeError(e), tipo: TipoAviso.alerta);
    }
  }

  Future<void> _nuevo() async {
    final sku = TextEditingController(), nombre = TextEditingController(), unidad = TextEditingController(text: 'pieza');
    final precio = TextEditingController(), foto = TextEditingController();
    var categoria = Empresa.categorias.first;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('Nuevo producto'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: sku, decoration: const InputDecoration(labelText: 'SKU')),
              const SizedBox(height: 8),
              TextField(controller: nombre, decoration: const InputDecoration(labelText: 'Nombre')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: categoria,
                decoration: const InputDecoration(labelText: 'Categoría'),
                items: [for (final x in Empresa.categorias) DropdownMenuItem(value: x, child: Text(overflow: TextOverflow.ellipsis, x))],
                onChanged: (v) => set(() => categoria = v!),
              ),
              const SizedBox(height: 8),
              TextField(controller: unidad, decoration: const InputDecoration(labelText: 'Unidad')),
              const SizedBox(height: 8),
              TextField(controller: precio, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Precio (MXN)')),
              const SizedBox(height: 8),
              TextField(controller: foto, decoration: const InputDecoration(labelText: 'URL de foto (opcional)')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Crear')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await _api.crearMaterial({
        'codigo_sku': sku.text.trim(),
        'nombre': nombre.text.trim(),
        'unidad': unidad.text.trim(),
        'categoria': categoria,
        'precio_unitario': double.tryParse(precio.text) ?? 0,
        if (foto.text.trim().isNotEmpty) 'imagen_url': foto.text.trim(),
      });
      mostrarAviso('Producto creado', detalle: 'Se crea con stock 0; la bodega registra la entrada.', tipo: TipoAviso.exito);
      setState(() => _version++);
    } catch (e) {
      mostrarAviso('No se pudo crear', detalle: mensajeDeError(e), tipo: TipoAviso.alerta);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Productos y precios')),
        floatingActionButton: FloatingActionButton.extended(onPressed: _nuevo, icon: const Icon(Icons.add), label: const Text('Nuevo producto')),
        body: Cargador<List<ItemInventario>>(
          key: ValueKey(_version),
          cargar: () => _api.inventario(),
          builder: (context, lista, _) => ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
            itemCount: lista.length,
            separatorBuilder: (c, i) => const SizedBox(height: 8),
            itemBuilder: (c, idx) {
              final i = lista[idx];
              return Opacity(
                opacity: i.activo ? 1 : 0.55,
                child: Tarjeta(
                  key: ValueKey('admin-prod-${i.material.sku}'),
                  padding: const EdgeInsets.all(10),
                  child: Row(children: [
                    ClipRRect(borderRadius: BorderRadius.circular(8), child: SizedBox(width: 52, height: 52, child: FotoRed(url: i.material.imagenUrl, semilla: i.material.sku))),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(i.material.nombre, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text('${i.material.sku} · stock ${numero(i.stockActual)}', style: TextStyle(color: context.cx.textoSuave, fontSize: 12)),
                        InkWell(
                          onTap: () => _precio(i),
                          child: Text('${mxn(i.material.precio)} / ${i.material.unidad}  ✎',
                              style: TextStyle(color: context.cs.primary, fontWeight: FontWeight.w800)),
                        ),
                      ]),
                    ),
                    Column(children: [
                      Switch(
                        value: i.activo,
                        onChanged: (v) => _guardar(i.material.id, {'activo': v}, v ? 'Visible en la tienda' : 'Oculto de la tienda'),
                      ),
                      Text('En tienda', style: TextStyle(fontSize: 11, color: context.cx.textoSuave)),
                    ]),
                  ]),
                ),
              );
            },
          ),
        ),
      );
}

// =====================================================================
//  Usuarios
// =====================================================================
class UsuariosPage extends StatefulWidget {
  const UsuariosPage({super.key});
  @override
  State<UsuariosPage> createState() => _UsuariosPageState();
}

class _UsuariosPageState extends State<UsuariosPage> {
  late final ConstructxApi _api = context.read<ConstructxApi>();
  int _version = 0;

  Future<void> _alternar(Usuario u) async {
    try {
      await _api.actualizarUsuario(u.id, {'activo': !u.activo});
      mostrarAviso(u.activo ? 'Cuenta desactivada' : 'Cuenta reactivada', detalle: u.email);
      setState(() => _version++);
    } catch (e) {
      mostrarAviso('No se pudo cambiar', detalle: mensajeDeError(e), tipo: TipoAviso.alerta);
    }
  }

  Future<void> _alta() async {
    final nombre = TextEditingController(), email = TextEditingController(), pass = TextEditingController();
    var rol = Rol.bodeguero;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('Alta de empleado'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: nombre, decoration: const InputDecoration(labelText: 'Nombre')),
              const SizedBox(height: 8),
              TextField(controller: email, decoration: const InputDecoration(labelText: 'Correo')),
              const SizedBox(height: 8),
              DropdownButtonFormField<Rol>(
                isExpanded: true,
                initialValue: rol,
                decoration: const InputDecoration(labelText: 'Rol'),
                items: const [
                  DropdownMenuItem(value: Rol.bodeguero, child: Text('Bodeguero')),
                  DropdownMenuItem(value: Rol.residente, child: Text('Residente de obra')),
                  DropdownMenuItem(value: Rol.admin, child: Text('Administrador')),
                ],
                onChanged: (v) => set(() => rol = v!),
              ),
              const SizedBox(height: 8),
              TextField(controller: pass, obscureText: true, decoration: const InputDecoration(labelText: 'Contraseña inicial (mín. 8)')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Crear cuenta')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await _api.crearEmpleado({'nombre': nombre.text.trim(), 'email': email.text.trim(), 'password': pass.text, 'rol': rol.name});
      mostrarAviso('Empleado creado', detalle: '${nombre.text} (${rol.etiqueta})', tipo: TipoAviso.exito);
      setState(() => _version++);
    } catch (e) {
      mostrarAviso('No se pudo crear', detalle: mensajeDeError(e), tipo: TipoAviso.alerta);
    }
  }

  @override
  Widget build(BuildContext context) {
    final yo = context.read<AuthService>().usuario?.id;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(title: const Text('Usuarios'), bottom: const TabBar(tabs: [Tab(text: 'Clientes'), Tab(text: 'Equipo interno')])),
        floatingActionButton: FloatingActionButton.extended(onPressed: _alta, icon: const Icon(Icons.person_add_alt), label: const Text('Empleado')),
        body: Cargador<List<Usuario>>(
          key: ValueKey(_version),
          cargar: () => _api.usuarios(),
          builder: (context, lista, _) {
            Widget tabla(List<Usuario> us) => ListView(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 90),
                  children: [
                    for (final u in us)
                      Opacity(
                        opacity: u.activo ? 1 : 0.55,
                        child: ListTile(
                          key: ValueKey('usuario-${u.email}'),
                          leading: CircleAvatar(child: Text(u.nombre[0])),
                          title: Text(u.nombre, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(u.rol == Rol.cliente ? '${u.email}\n${u.totalPedidos} pedido(s) · ${mxn(u.totalComprado, sinCentavos: true)}' : '${u.email}\n${u.rol.etiqueta}'),
                          isThreeLine: true,
                          trailing: u.id == yo
                              ? const Text('Tú')
                              : TextButton(onPressed: () => _alternar(u), child: Text(u.activo ? 'Desactivar' : 'Reactivar')),
                        ),
                      ),
                  ],
                );
            return TabBarView(children: [
              tabla(lista.where((u) => u.rol == Rol.cliente).toList()),
              tabla(lista.where((u) => u.rol != Rol.cliente).toList()),
            ]);
          },
        ),
      ),
    );
  }
}

// =====================================================================
//  Mensajes de contacto
// =====================================================================
class MensajesPage extends StatefulWidget {
  const MensajesPage({super.key});
  @override
  State<MensajesPage> createState() => _MensajesPageState();
}

class _MensajesPageState extends State<MensajesPage> {
  int _version = 0;

  @override
  Widget build(BuildContext context) {
    final api = context.read<ConstructxApi>();
    final socket = context.read<SocketService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Mensajes de contacto')),
      body: Cargador<List<Mensaje>>(
        key: ValueKey(_version),
        cargar: () => api.mensajes(),
        recargarCon: socket.on('mensaje_contacto'),
        builder: (context, lista, _) => lista.isEmpty
            ? ListView(children: const [Vacio(icono: Icons.mail_outline, texto: 'No hay mensajes todavía.')])
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: lista.length,
                separatorBuilder: (c, i) => const SizedBox(height: 8),
                itemBuilder: (c, i) {
                  final m = lista[i];
                  return Tarjeta(
                    key: ValueKey('mensaje-${m.id}'),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        if (!m.leido) Padding(padding: const EdgeInsets.only(right: 6), child: Icon(Icons.circle, size: 10, color: context.cs.primary)),
                        Expanded(child: Text('${m.nombre} · ${m.asunto}', style: const TextStyle(fontWeight: FontWeight.w800))),
                        Text(fechaCorta(m.fecha), style: TextStyle(fontSize: 12, color: context.cx.textoSuave)),
                      ]),
                      const SizedBox(height: 6),
                      Text(m.mensaje, style: const TextStyle(height: 1.5)),
                      const SizedBox(height: 6),
                      SelectableText('${m.email}${m.telefono != null ? ' · ${m.telefono}' : ''}', style: TextStyle(color: context.cx.textoSuave)),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () async {
                            await api.marcarMensaje(m.id, !m.leido);
                            setState(() => _version++);
                          },
                          child: Text(m.leido ? 'Marcar como no leído' : 'Marcar como leído'),
                        ),
                      ),
                    ]),
                  );
                },
              ),
      ),
    );
  }
}

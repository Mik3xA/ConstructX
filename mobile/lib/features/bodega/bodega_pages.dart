import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/constructx_api.dart';
import '../../core/logic/reglas.dart';
import '../../core/models/modelos.dart';
import '../../core/services/socket_service.dart';
import '../../core/services/sync_service.dart';
import '../comun/widgets.dart';
import '../../core/theme/paleta.dart';

// =====================================================================
//  Pedidos de flete (Bodeguero / Admin) — en tiempo real
// =====================================================================
class FletesPage extends StatefulWidget {
  const FletesPage({super.key});
  @override
  State<FletesPage> createState() => _FletesPageState();
}

class _FletesPageState extends State<FletesPage> {
  static const choferes = ['Jorge Ramírez', 'Luis Martínez', 'Pedro Sánchez'];
  static const vehiculos = ['Torton NL-4521', 'Rabón NL-3307', 'Camioneta 3.5 t NL-1180'];

  late final ConstructxApi _api = context.read<ConstructxApi>();
  EstadoPedido? _filtro = EstadoPedido.pendiente;
  final Set<String> _nuevos = {};
  StreamSubscription<EventoServidor>? _sub;
  int _version = 0;

  @override
  void initState() {
    super.initState();
    _sub = context.read<SocketService>().on('nuevo_flete').listen((e) {
      final uuid = (e.datos as Map)['uuid'] as String;
      setState(() => _nuevos.add(uuid));
      Timer(const Duration(seconds: 8), () {
        if (mounted) setState(() => _nuevos.remove(uuid));
      });
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _recargar() => setState(() => _version++);

  Future<void> _despachar(Pedido p) async {
    var chofer = choferes.first, vehiculo = vehiculos.first;
    var fecha = DateTime.now().add(const Duration(days: 1));
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text('Despachar ${p.folio}'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${p.clienteNombre} · ${p.direccion}', style: TextStyle(color: c.cx.textoSuave)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              isExpanded: true,
              key: const ValueKey('chofer'),
              initialValue: chofer,
              decoration: const InputDecoration(labelText: 'Chofer'),
              items: [for (final x in choferes) DropdownMenuItem(value: x, child: Text(overflow: TextOverflow.ellipsis, x))],
              onChanged: (v) => set(() => chofer = v!),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: vehiculo,
              decoration: const InputDecoration(labelText: 'Unidad'),
              items: [for (final x in vehiculos) DropdownMenuItem(value: x, child: Text(overflow: TextOverflow.ellipsis, x))],
              onChanged: (v) => set(() => vehiculo = v!),
            ),
            const SizedBox(height: 10),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Entrega estimada'),
              subtitle: Text(fecha.toIso8601String().substring(0, 10)),
              trailing: const Icon(Icons.calendar_today_outlined),
              onTap: () async {
                final f = await showDatePicker(context: c, initialDate: fecha, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 60)));
                if (f != null) set(() => fecha = f);
              },
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
            FilledButton(key: const ValueKey('confirmar-despacho'), onPressed: () => Navigator.pop(c, true), child: const Text('Salida a ruta')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await _cambiar(p, EstadoPedido.enRuta, chofer: chofer, vehiculo: vehiculo, fecha: fecha.toIso8601String().substring(0, 10));
  }

  Future<void> _cambiar(Pedido p, EstadoPedido e, {String? chofer, String? vehiculo, String? fecha}) async {
    try {
      await _api.cambiarEstado(p.uuid, e, chofer: chofer, vehiculo: vehiculo, fechaEstimada: fecha);
      mostrarAviso('Pedido ${p.folio}: ${e.etiqueta.toLowerCase()}', tipo: TipoAviso.exito);
      _recargar();
    } catch (err) {
      mostrarAviso('No se pudo actualizar', detalle: mensajeDeError(err), tipo: TipoAviso.alerta);
    }
  }

  void _detalle(Pedido resumen) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (c, scroll) => FutureBuilder<Pedido>(
          future: _api.pedido(resumen.uuid),
          builder: (c, s) {
            if (!s.hasData) return const Center(child: CircularProgressIndicator());
            final p = s.data!;
            return ListView(controller: scroll, padding: const EdgeInsets.all(20), children: [
              Row(children: [
                Expanded(child: Text('Pedido ${p.folio}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
                ChipEstadoPedido(p.estado),
              ]),
              const SizedBox(height: 8),
              Text('${p.clienteNombre} · ${p.clienteEmail ?? ''}'),
              Text('Entrega: ${p.direccion}'),
              if (p.telefono != null) Text('Tel. ${p.telefono}'),
              if (p.notas != null) Text('Notas: ${p.notas}'),
              if (p.chofer != null) Text('Chofer: ${p.chofer} · ${p.vehiculo}'),
              Text(p.reciboEnviadoAt != null ? 'Recibo enviado por correo' : 'Recibo pendiente', style: TextStyle(color: c.cx.textoSuave)),
              const Divider(height: 24),
              for (final d in p.detalles)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(d.nombre),
                  subtitle: Text('${numero(d.cantidad)} ${d.unidad}'),
                  trailing: Text(mxn(d.subtotal)),
                ),
              const Divider(),
              ListTile(contentPadding: EdgeInsets.zero, title: const Text('Flete'), trailing: Text(p.costoFlete == 0 ? 'Gratis' : mxn(p.costoFlete))),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Total', style: TextStyle(fontWeight: FontWeight.w800)),
                trailing: Text(mxn(p.total), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
              ),
            ]);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final socket = context.watch<SocketService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Pedidos de flete'), actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Pastilla(socket.conectado ? 'En vivo' : 'Reconectando…',
              color: socket.conectado ? context.cx.olivo : Colors.grey, fondo: socket.conectado ? context.cx.olivoSuave : context.cx.superficie2),
        ),
      ]),
      body: Cargador<List<Pedido>>(
        key: ValueKey(_version),
        cargar: () => _api.pedidos(),
        recargarCon: socket.stream.where((e) => e.nombre == 'nuevo_flete' || e.nombre == 'flete_actualizado'),
        builder: (context, todos, _) {
          int n(EstadoPedido? e) => todos.where((p) => e == null || p.estado == e).length;
          final vis = todos.where((p) => _filtro == null || p.estado == _filtro).toList();
          return Column(children: [
            SizedBox(
              height: 54,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), children: [
                for (final (e, t) in const [
                  (EstadoPedido.pendiente, 'Pendientes'),
                  (EstadoPedido.enRuta, 'En ruta'),
                  (EstadoPedido.entregado, 'Entregados'),
                  (null, 'Todos'),
                ]) ...[
                  ChoiceChip(label: Text('$t (${n(e)})'), selected: _filtro == e, onSelected: (_) => setState(() => _filtro = e)),
                  const SizedBox(width: 6),
                ],
              ]),
            ),
            Expanded(
              child: vis.isEmpty
                  ? ListView(children: const [Vacio(icono: Icons.local_shipping_outlined, texto: 'No hay pedidos en esta vista.')])
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: vis.length,
                      separatorBuilder: (c, i) => const SizedBox(height: 10),
                      itemBuilder: (c, i) => _fila(context, vis[i]),
                    ),
            ),
          ]);
        },
      ),
    );
  }

  Widget _fila(BuildContext context, Pedido p) {
    final siguiente = siguienteEstado(p.estado);
    final nuevo = _nuevos.contains(p.uuid);
    // Resaltado barato (solo el borde): sin sombras animadas, que se traban en teléfonos.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: nuevo ? context.cs.primary : Colors.transparent, width: 2),
      ),
      child: Tarjeta(
        key: ValueKey('flete-${p.folio}'),
        alTocar: () => _detalle(p),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(p.folio, style: TextStyle(fontWeight: FontWeight.w800, color: context.cs.primary)),
            if (nuevo) ...[const SizedBox(width: 8), Pastilla('Nuevo', color: Colors.white, fondo: context.cs.primary, punto: false)],
            const Spacer(),
            ChipEstadoPedido(p.estado),
          ]),
          const SizedBox(height: 4),
          Text(p.clienteNombre + (p.clienteEmpresa != null ? ' · ${p.clienteEmpresa}' : ''), style: const TextStyle(fontWeight: FontWeight.w700)),
          Text(p.direccion, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: context.cx.textoSuave, fontSize: 12.5)),
          if (p.chofer != null && p.estado == EstadoPedido.enRuta)
            Text('${p.chofer} · ${p.vehiculo}', style: TextStyle(color: context.cx.textoSuave, fontSize: 12.5)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: Text(mxn(p.total), overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
            if (siguiente == EstadoPedido.enRuta)
              FilledButton(key: ValueKey('despachar-${p.folio}'), onPressed: () => _despachar(p), child: const Text('Despachar'))
            else if (siguiente == EstadoPedido.entregado)
              FilledButton.tonal(
                key: ValueKey('entregar-${p.folio}'),
                onPressed: () => _cambiar(p, EstadoPedido.entregado),
                child: const Text('Marcar entregado'),
              ),
          ]),
        ]),
      ),
    );
  }
}

// =====================================================================
//  Inventario (Bodeguero / Admin)
// =====================================================================
class InventarioPage extends StatefulWidget {
  const InventarioPage({super.key});
  @override
  State<InventarioPage> createState() => _InventarioPageState();
}

class _InventarioPageState extends State<InventarioPage> {
  late final ConstructxApi _api = context.read<ConstructxApi>();
  int _version = 0;

  void _recargar() => setState(() => _version++);

  Future<void> _minimo(ItemInventario i) async {
    final ctrl = TextEditingController(text: numero(i.stockMinimo));
    final v = await showDialog<double>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Punto de reorden · ${i.material.nombre}'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: 'Stock mínimo', suffixText: i.material.unidad),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(c, double.tryParse(ctrl.text.replaceAll(',', ''))), child: const Text('Guardar')),
        ],
      ),
    );
    if (v == null) return;
    try {
      await _api.fijarStockMinimo(i.material.id, v);
      mostrarAviso('Punto de reorden actualizado', detalle: '${i.material.nombre}: ${numero(v)} ${i.material.unidad}', tipo: TipoAviso.exito);
      _recargar();
    } catch (e) {
      mostrarAviso('No se pudo guardar', detalle: mensajeDeError(e), tipo: TipoAviso.alerta);
    }
  }

  Future<void> _movimiento(List<ItemInventario> inv) async {
    final ok = await showModalBottomSheet<bool>(context: context, isScrollControlled: true, builder: (c) => _Movimiento(inventario: inv));
    if (ok == true) _recargar();
  }

  @override
  Widget build(BuildContext context) {
    final socket = context.read<SocketService>();
    return Cargador<List<ItemInventario>>(
      key: ValueKey(_version),
      cargar: () => _api.inventario(),
      recargarCon: socket.on('inventario_actualizado'),
      builder: (context, inv, _) {
        final bajos = inv.where((i) => i.stockBajo).length;
        return Scaffold(
          appBar: AppBar(title: const Text('Inventario'), actions: [
            if (bajos > 0)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Pastilla('$bajos bajo mínimo', key: const ValueKey('bajo-minimo'), color: context.cx.peligro, fondo: context.cx.peligroSuave),
              ),
          ]),
          floatingActionButton: FloatingActionButton.extended(
            key: const ValueKey('nuevo-movimiento'),
            onPressed: () => _movimiento(inv),
            icon: const Icon(Icons.swap_vert),
            label: const Text('Entrada / Envío'),
          ),
          body: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
            itemCount: inv.length,
            separatorBuilder: (c, i) => const SizedBox(height: 8),
            itemBuilder: (c, idx) {
              final i = inv[idx];
              return Tarjeta(
                key: ValueKey('inv-${i.material.sku}'),
                color: i.stockBajo ? context.cx.peligroSuave : null,
                alTocar: () => _minimo(i),
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(i.material.nombre, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${i.material.sku} · mínimo ${numero(i.stockMinimo)}', style: TextStyle(color: context.cx.textoSuave, fontSize: 12.5)),
                    ]),
                  ),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('${numero(i.stockActual)} ${i.material.unidad}',
                        style: TextStyle(fontWeight: FontWeight.w800, color: i.stockBajo ? context.cx.peligro : null)),
                    if (i.stockBajo) Text('Reordenar', style: TextStyle(color: context.cx.peligro, fontSize: 12, fontWeight: FontWeight.w700)),
                  ]),
                ]),
              );
            },
          ),
        );
      },
    );
  }
}

class _Movimiento extends StatefulWidget {
  const _Movimiento({required this.inventario});
  final List<ItemInventario> inventario;
  @override
  State<_Movimiento> createState() => _MovimientoState();
}

class _MovimientoState extends State<_Movimiento> {
  late final ConstructxApi _api = context.read<ConstructxApi>();
  late final Future<List<Proyecto>> _proyectos = _api.proyectos();
  String _tipo = 'INGRESO_BODEGA';
  String? _material, _proyecto;
  final _cantidad = TextEditingController();
  String? _uuid; // se conserva en reintentos: el servidor no duplica
  String? _error;
  bool _enviando = false;

  @override
  void dispose() {
    _cantidad.dispose();
    super.dispose();
  }

  Future<void> _registrar() async {
    final n = double.tryParse(_cantidad.text.replaceAll(',', '.')) ?? 0;
    if (_material == null || n <= 0 || (_tipo == 'ENVIO_OBRA' && _proyecto == null)) {
      setState(() => _error = 'Completa material, cantidad${_tipo == 'ENVIO_OBRA' ? ' y obra' : ''}.');
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    _uuid ??= SyncService.nuevoUuid();
    try {
      await _api.registrarMovimiento({
        'uuid': _uuid,
        'tipo': _tipo,
        'material_id': _material,
        'cantidad': n,
        if (_tipo == 'ENVIO_OBRA') 'proyecto_id': _proyecto,
        'timestamp': DateTime.now().toUtc().toIso8601String(),
      });
      if (!mounted) return;
      mostrarAviso(_tipo == 'INGRESO_BODEGA' ? 'Entrada registrada' : 'Envío autorizado', tipo: TipoAviso.exito);
      Navigator.pop(context, true);
    } catch (e) {
      setState(() {
        _error = mensajeDeError(e);
        _enviando = false;
        // Rechazo de negocio (4xx, p. ej. sin stock): el servidor no guardó nada y el siguiente intento es otro
        // movimiento. Sin señal o error del servidor: pudo haberse aplicado, así que se reintenta con el MISMO UUID.
        if (e is ApiException && e.status >= 400 && e.status < 500) _uuid = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'INGRESO_BODEGA', label: Text('Entrada de proveedor')),
              ButtonSegment(value: 'ENVIO_OBRA', label: Text('Envío a obra')),
            ],
            selected: {_tipo},
            onSelectionChanged: (s) => setState(() => _tipo = s.first),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            key: const ValueKey('material-mov'),
            initialValue: _material,
            decoration: const InputDecoration(labelText: 'Material'),
            items: [
              for (final i in widget.inventario)
                DropdownMenuItem(value: i.material.id, child: Text(overflow: TextOverflow.ellipsis, '${i.material.nombre} — ${numero(i.stockActual)} ${i.material.unidad}')),
            ],
            onChanged: (v) => setState(() => _material = v),
          ),
          if (_tipo == 'ENVIO_OBRA') ...[
            const SizedBox(height: 10),
            FutureBuilder(
              future: _proyectos,
              builder: (c, s) => DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _proyecto,
                decoration: const InputDecoration(labelText: 'Obra destino'),
                items: [for (final p in s.data ?? <Proyecto>[]) DropdownMenuItem(value: p.id, child: Text(overflow: TextOverflow.ellipsis, p.nombre))],
                onChanged: (v) => setState(() => _proyecto = v),
              ),
            ),
          ],
          const SizedBox(height: 10),
          TextField(key: const ValueKey('cantidad-mov'), controller: _cantidad, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Cantidad')),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, key: const ValueKey('error-mov'), style: TextStyle(color: context.cx.peligro, fontWeight: FontWeight.w600))),
          const SizedBox(height: 14),
          FilledButton(
            key: const ValueKey('registrar-mov'),
            onPressed: _enviando ? null : _registrar,
            child: Text(_enviando ? 'Registrando…' : (_tipo == 'INGRESO_BODEGA' ? 'Registrar entrada' : 'Autorizar envío')),
          ),
        ]),
      );
}

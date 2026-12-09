import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/constructx_api.dart';
import '../../core/logic/reglas.dart';
import '../../core/models/modelos.dart';
import '../../core/services/almacen.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/socket_service.dart';
import '../../core/services/sync_service.dart';
import '../comun/widgets.dart';
import '../../core/theme/paleta.dart';

// =====================================================================
//  Reporte de campo (Residente) — funciona sin señal
// =====================================================================
class CampoPage extends StatefulWidget {
  const CampoPage({super.key});
  @override
  State<CampoPage> createState() => _CampoPageState();
}

class _CampoPageState extends State<CampoPage> {
  static const _claveCache = 'cx_cache_obra';

  late final ConstructxApi _api = context.read<ConstructxApi>();
  late final Almacen _almacen = context.read<Almacen>();

  Proyecto? _proyecto;
  String? _faseId, _tareaId;
  final Map<String, TextEditingController> _consumos = {};
  double _avance = 0;
  bool _cargando = true, _enviando = false, _desdeCache = false;
  String? _error;

  Fase? get _fase => _proyecto?.fases.where((f) => f.id == _faseId).firstOrNull;
  Tarea? get _tarea => _fase?.tareas.where((t) => t.id == _tareaId).firstOrNull;

  late final SyncService _sync = context.read<SyncService>();
  int _pendientesAntes = 0;

  @override
  void initState() {
    super.initState();
    _pendientesAntes = _sync.pendientes;
    _sync.addListener(_alCambiarCola);
    _cargar();
  }

  /// Cuando la cola sin conexión se vacía (volvió la señal), se recarga con los datos del servidor.
  void _alCambiarCola() {
    final n = _sync.pendientes;
    if (_pendientesAntes > 0 && n == 0 && mounted && !_enviando) _cargar();
    _pendientesAntes = n;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _sync.removeListener(_alCambiarCola);
    for (final c in _consumos.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _cargar() async {
    // Si ya hay datos en pantalla, se recarga sin parpadeo (sin pantalla de carga).
    if (_proyecto == null) setState(() => _cargando = true);
    try {
      final lista = await _api.proyectos();
      if (lista.isEmpty) throw ApiException(404, 'No tienes obras asignadas.');
      final p = await _api.proyecto(_proyecto?.id ?? lista.first.id);
      await _almacen.guardar(_claveCache, p.toJson()); // para trabajar sin señal
      _aplicar(p, cache: false);
    } on ApiException catch (e) {
      final cache = _almacen.leer(_claveCache);
      if (e.sinConexion && cache is Map<String, dynamic>) {
        _aplicar(Proyecto.fromJson(cache), cache: true);
      } else {
        setState(() {
          _error = e.mensaje;
          _cargando = false;
        });
      }
    }
  }

  void _aplicar(Proyecto p, {required bool cache}) {
    setState(() {
      _proyecto = p;
      _desdeCache = cache;
      _faseId = p.fases.where((f) => f.id == _faseId).firstOrNull?.id ?? p.fases.firstOrNull?.id;
      _tareaId = _fase?.tareas.where((t) => t.id == _tareaId).firstOrNull?.id ?? _fase?.tareas.firstOrNull?.id;
      _avance = _fase?.avance ?? 0;
      _cargando = false;
      _error = null;
    });
  }

  TextEditingController _ctrl(String materialId) => _consumos.putIfAbsent(materialId, () {
        final c = TextEditingController();
        c.addListener(() => setState(() {}));
        return c;
      });

  double _hoy(String materialId) => double.tryParse(_consumos[materialId]?.text.replaceAll(',', '.') ?? '') ?? 0;

  bool get _hayCambios => _consumos.values.any((c) => (double.tryParse(c.text) ?? 0) > 0) || (_fase != null && _avance != _fase!.avance);

  Future<void> _enviar() async {
    final tarea = _tarea, fase = _fase, proyecto = _proyecto;
    if (tarea == null || fase == null || proyecto == null) return;
    final sync = context.read<SyncService>();
    setState(() => _enviando = true);
    var enCola = 0, enviados = 0;
    try {
      for (final l in tarea.bom) {
        final cantidad = _hoy(l.materialId);
        if (cantidad <= 0) continue;
        final mov = {
          'uuid': SyncService.nuevoUuid(),
          'tipo': 'CONSUMO_OBRA',
          'material_id': l.materialId,
          'cantidad': cantidad,
          'tarea_id': tarea.id,
          'proyecto_id': proyecto.id,
          'timestamp': DateTime.now().toUtc().toIso8601String(),
        };
        final r = await sync.enviarOEncolar(
          tipo: 'movimiento',
          datos: mov,
          descripcion: 'Consumo: ${numero(cantidad)} ${l.unidad} de ${l.nombre}',
          enLinea: () => _api.registrarMovimiento(mov),
        );
        r == ResultadoEnvio.enCola ? enCola++ : enviados++;
      }
      if (_avance != fase.avance) {
        final ahora = DateTime.now().toUtc().toIso8601String();
        final av = {'fase_id': fase.id, 'porcentaje_avance_real': _avance, 'updated_at': ahora};
        final r = await sync.enviarOEncolar(
          tipo: 'avance',
          datos: {...av, 'uuid': SyncService.nuevoUuid()},
          descripcion: 'Avance de ${fase.nombre}: ${_avance.round()}%',
          enLinea: () => _api.actualizarAvance(fase.id, _avance, updatedAt: ahora),
        );
        r == ResultadoEnvio.enCola ? enCola++ : enviados++;
      }
      for (final c in _consumos.values) {
        c.clear();
      }
      mostrarAviso(
        enCola > 0 ? 'Guardado sin conexión' : 'Reporte enviado',
        detalle: enCola > 0 ? '$enCola registro(s) se enviarán solos al recuperar la señal.' : '$enviados registro(s) enviados.',
        tipo: enCola > 0 ? TipoAviso.info : TipoAviso.exito,
      );
      if (enCola == 0) await _cargar();
    } catch (e) {
      mostrarAviso('No se pudo enviar', detalle: mensajeDeError(e), tipo: TipoAviso.alerta);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_proyecto == null) {
      return Scaffold(appBar: AppBar(title: const Text('Reporte de campo')), body: ErrorVista(error: ApiException(0, _error ?? ''), reintentar: _cargar));
    }
    final p = _proyecto!, fase = _fase, tarea = _tarea;
    final enRiesgo = tarea?.bom.where((l) => evaluarDesviacion(consumido: l.consumido + _hoy(l.materialId), presupuestado: l.presupuestado, avancePct: _avance).alerta).length ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Reporte de campo'), actions: [IconButton(tooltip: 'Actualizar', onPressed: _cargar, icon: const Icon(Icons.refresh))]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (_desdeCache || _sync.pendientes > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              key: const ValueKey('aviso-sin-senal'),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: context.cx.ambarSuave, borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                Icon(_desdeCache ? Icons.wifi_off : Icons.cloud_upload_outlined, color: context.cx.ambar, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    [
                      if (_desdeCache) 'Sin señal: puedes seguir trabajando con la última información guardada.',
                      if (_sync.pendientes > 0) '${_sync.pendientes} registro(s) esperando señal; se envían solos.',
                    ].join(' '),
                    style: TextStyle(color: context.cx.ambar, fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              ]),
            ),
          ),
        Text(p.nombre, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        if (p.ubicacion != null) Text(p.ubicacion!, style: TextStyle(color: context.cx.textoSuave)),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: _faseId,
          decoration: const InputDecoration(labelText: 'Fase'),
          items: [for (final f in p.fases) DropdownMenuItem(value: f.id, child: Text(overflow: TextOverflow.ellipsis, f.nombre))],
          onChanged: (v) => setState(() {
            _faseId = v;
            _tareaId = _fase?.tareas.firstOrNull?.id;
            _avance = _fase?.avance ?? 0;
          }),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          isExpanded: true,
          key: ValueKey(_faseId),
          initialValue: _tareaId,
          decoration: const InputDecoration(labelText: 'Tarea'),
          items: [for (final t in fase?.tareas ?? <Tarea>[]) DropdownMenuItem(value: t.id, child: Text(overflow: TextOverflow.ellipsis, t.nombre))],
          onChanged: (v) => setState(() => _tareaId = v),
        ),
        const Encabezado('Consumo del día', subtitulo: 'Material vertido hoy en la tarea'),
        for (final l in tarea?.bom ?? <LineaBom>[]) _linea(context, l),
        const SizedBox(height: 8),
        Tarjeta(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('AVANCE REAL · ${fase?.nombre ?? ''}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: context.cx.textoSuave)),
            Text('${_avance.round()}%', key: const ValueKey('avance'), style: TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: context.cs.primary)),
            Slider(value: _avance, min: 0, max: 100, divisions: 100, label: '${_avance.round()}%', onChanged: (v) => setState(() => _avance = v)),
            if (fase != null && _avance != fase.avance)
              Text('Último reportado: ${fase.avance.round()}%', style: TextStyle(color: context.cx.textoSuave, fontSize: 12)),
          ]),
        ),
        if (enRiesgo > 0) ...[
          const SizedBox(height: 10),
          Container(
            key: const ValueKey('aviso-merma'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: context.cx.peligroSuave, borderRadius: BorderRadius.circular(12)),
            child: Text('$enRiesgo material(es) superarían el avance + 5%. Se notificará al Administrador como posible merma.',
                style: TextStyle(color: context.cx.peligro, fontWeight: FontWeight.w600)),
          ),
        ],
        const SizedBox(height: 14),
        FilledButton(
          key: const ValueKey('enviar-reporte'),
          style: enRiesgo > 0 ? FilledButton.styleFrom(backgroundColor: context.cx.peligro) : null,
          onPressed: _hayCambios && !_enviando ? _enviar : null,
          child: Text(_enviando ? 'Enviando…' : 'Enviar reporte'),
        ),
        const SizedBox(height: 6),
        Text('Si no hay señal, el reporte se guarda en el teléfono y se envía solo.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: context.cx.textoSuave)),
      ]),
    );
  }

  Widget _linea(BuildContext context, LineaBom l) {
    final r = evaluarDesviacion(consumido: l.consumido + _hoy(l.materialId), presupuestado: l.presupuestado, avancePct: _avance);
    final color = r.alerta ? context.cx.peligro : context.cx.ambar;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Tarjeta(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.nombre, style: TextStyle(fontWeight: FontWeight.w700, color: r.alerta ? context.cx.peligro : null)),
                Text('${numero(l.consumido)} / ${numero(l.presupuestado)} ${l.unidad}', style: TextStyle(color: context.cx.textoSuave, fontSize: 12.5)),
              ]),
            ),
            SizedBox(
              width: 110,
              child: TextField(
                key: ValueKey('consumo-${l.sku}'),
                controller: _ctrl(l.materialId),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textAlign: TextAlign.right,
                decoration: InputDecoration(hintText: '0', suffixText: l.unidad, isDense: true),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: LinearProgressIndicator(value: (r.consumoPct / 100).clamp(0, 1), minHeight: 8, color: color, backgroundColor: context.cx.borde),
              ),
            ),
            const SizedBox(width: 10),
            Text('${r.consumoPct.toStringAsFixed(1)}%', style: TextStyle(fontWeight: FontWeight.w700, color: color)),
          ]),
        ]),
      ),
    );
  }
}

// =====================================================================
//  Solicitudes de material (Residente pide · Bodega aprueba/rechaza)
// =====================================================================
class SolicitudesPage extends StatefulWidget {
  const SolicitudesPage({super.key});
  @override
  State<SolicitudesPage> createState() => _SolicitudesPageState();
}

class _SolicitudesPageState extends State<SolicitudesPage> {
  late final ConstructxApi _api = context.read<ConstructxApi>();
  late final bool _residente = context.read<AuthService>().rol == Rol.residente;
  EstadoSolicitud? _filtro;
  int _version = 0;

  @override
  void initState() {
    super.initState();
    _filtro = _residente ? null : EstadoSolicitud.pendiente;
  }

  void _recargar() => setState(() => _version++);

  Future<void> _nueva() async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (c) => const _NuevaSolicitud(),
    );
    if (ok == true) _recargar();
  }

  Future<void> _rechazar(Solicitud s) async {
    final ctrl = TextEditingController();
    final motivo = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Rechazar solicitud'),
        content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'Motivo del rechazo')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(c, ctrl.text.trim()), child: const Text('Rechazar')),
        ],
      ),
    );
    if (motivo == null || motivo.isEmpty) return;
    try {
      await _api.rechazarSolicitud(s.id, motivo);
      _recargar();
    } catch (e) {
      mostrarAviso('No se pudo rechazar', detalle: mensajeDeError(e), tipo: TipoAviso.alerta);
    }
  }

  Future<void> _aprobar(Solicitud s) async {
    try {
      await _api.aprobarSolicitud(s.id);
      mostrarAviso('Solicitud aprobada', detalle: 'Salieron ${numero(s.cantidad)} ${s.unidad} de ${s.materialNombre}', tipo: TipoAviso.exito);
      _recargar();
    } catch (e) {
      mostrarAviso('No se pudo aprobar', detalle: mensajeDeError(e), tipo: TipoAviso.alerta);
    }
  }

  @override
  Widget build(BuildContext context) {
    final socket = context.read<SocketService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Solicitudes de material')),
      floatingActionButton: _residente
          ? FloatingActionButton.extended(
              key: const ValueKey('nueva-solicitud'),
              onPressed: _nueva,
              icon: const Icon(Icons.add),
              label: const Text('Pedir material'),
            )
          : null,
      body: Column(children: [
        SizedBox(
          height: 54,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), children: [
            for (final (v, t) in const [
              (EstadoSolicitud.pendiente, 'Pendientes'),
              (EstadoSolicitud.aprobada, 'Aprobadas'),
              (EstadoSolicitud.rechazada, 'Rechazadas'),
              (null, 'Todas'),
            ]) ...[
              ChoiceChip(label: Text(t), selected: _filtro == v, onSelected: (_) => setState(() => _filtro = v)),
              const SizedBox(width: 6),
            ],
          ]),
        ),
        Expanded(
          child: Cargador<List<Solicitud>>(
            key: ValueKey(_version),
            cargar: () => _api.solicitudes(),
            recargarCon: socket.stream.where((e) => e.nombre.startsWith('solicitud')),
            builder: (context, lista, _) {
              final vis = lista.where((s) => _filtro == null || s.estado == _filtro).toList();
              if (vis.isEmpty) return ListView(children: const [Vacio(icono: Icons.assignment_outlined, texto: 'No hay solicitudes en esta vista.')]);
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                itemCount: vis.length,
                separatorBuilder: (c, i) => const SizedBox(height: 10),
                itemBuilder: (c, i) => _tarjeta(context, vis[i]),
              );
            },
          ),
        ),
      ]),
    );
  }

  Widget _tarjeta(BuildContext context, Solicitud s) {
    final cx = context.cx;
    final chip = switch (s.estado) {
      EstadoSolicitud.pendiente => Pastilla('Pendiente', color: cx.ambar, fondo: cx.ambarSuave),
      EstadoSolicitud.aprobada => Pastilla('Aprobada', color: cx.olivo, fondo: cx.olivoSuave),
      EstadoSolicitud.rechazada => Pastilla('Rechazada', color: cx.peligro, fondo: cx.peligroSuave),
    };
    final alcanza = s.stockDisponible >= s.cantidad;
    return Tarjeta(
      key: ValueKey('solicitud-${s.id}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('${numero(s.cantidad)} ${s.unidad} · ${s.materialNombre}', style: const TextStyle(fontWeight: FontWeight.w800))),
          chip,
        ]),
        Text('${s.proyectoNombre} · pidió ${s.solicitante} · ${fechaCorta(s.creada)}', style: TextStyle(color: cx.textoSuave, fontSize: 12.5)),
        if (s.notas != null) Text('“${s.notas}”'),
        if (s.estado == EstadoSolicitud.rechazada) Text('Motivo: ${s.motivoRechazo}', style: TextStyle(color: cx.peligro)),
        if (s.estado == EstadoSolicitud.aprobada && s.atendidoPor != null) Text('Aprobada por ${s.atendidoPor}', style: TextStyle(color: cx.textoSuave)),
        if (!_residente && s.estado == EstadoSolicitud.pendiente) ...[
          const SizedBox(height: 8),
          Text('Stock en bodega: ${numero(s.stockDisponible)} ${s.unidad}', style: TextStyle(color: alcanza ? cx.olivo : cx.peligro, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: FilledButton(
                key: ValueKey('aprobar-${s.id}'),
                onPressed: alcanza ? () => _aprobar(s) : null,
                child: const Text('Aprobar y enviar'),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(onPressed: () => _rechazar(s), child: const Text('Rechazar')),
          ]),
        ],
      ]),
    );
  }
}

class _NuevaSolicitud extends StatefulWidget {
  const _NuevaSolicitud();
  @override
  State<_NuevaSolicitud> createState() => _NuevaSolicitudState();
}

class _NuevaSolicitudState extends State<_NuevaSolicitud> {
  late final ConstructxApi _api = context.read<ConstructxApi>();
  late final Future<(List<Proyecto>, List<MaterialCx>)> _datos = _cargarDatos();

  Future<(List<Proyecto>, List<MaterialCx>)> _cargarDatos() async => (await _api.proyectos(), await _api.materiales());
  String? _proyecto, _material;
  final _cantidad = TextEditingController(text: '1');
  final _notas = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _cantidad.dispose();
    _notas.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final n = double.tryParse(_cantidad.text.replaceAll(',', '.')) ?? 0;
    if (_proyecto == null || _material == null || n <= 0) {
      mostrarAviso('Completa obra, material y una cantidad mayor a 0', tipo: TipoAviso.alerta);
      return;
    }
    setState(() => _enviando = true);
    try {
      final s = await _api.crearSolicitud({
        'proyecto_id': _proyecto,
        'material_id': _material,
        'cantidad': n,
        if (_notas.text.trim().isNotEmpty) 'notas': _notas.text.trim(),
      });
      if (!mounted) return;
      mostrarAviso('Solicitud enviada a bodega', detalle: '${numero(s.cantidad)} ${s.unidad} de ${s.materialNombre}', tipo: TipoAviso.exito);
      Navigator.pop(context, true);
    } catch (e) {
      mostrarAviso('No se pudo enviar', detalle: mensajeDeError(e), tipo: TipoAviso.alerta);
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: FutureBuilder(
          future: _datos,
          builder: (c, s) {
            if (!s.hasData) {
              return SizedBox(height: 200, child: s.hasError ? ErrorVista(error: s.error!, reintentar: () {}) : const Center(child: CircularProgressIndicator()));
            }
            final (proyectos, materiales) = s.data!;
            _proyecto ??= proyectos.firstOrNull?.id;
            return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Pedir material a bodega', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _proyecto,
                decoration: const InputDecoration(labelText: 'Obra'),
                items: [for (final p in proyectos) DropdownMenuItem(value: p.id, child: Text(overflow: TextOverflow.ellipsis, p.nombre))],
                onChanged: (v) => setState(() => _proyecto = v),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                isExpanded: true,
                key: const ValueKey('material-solicitud'),
                initialValue: _material,
                decoration: const InputDecoration(labelText: 'Material'),
                items: [for (final m in materiales) DropdownMenuItem(value: m.id, child: Text(overflow: TextOverflow.ellipsis, '${m.nombre} (${m.unidad})'))],
                onChanged: (v) => setState(() => _material = v),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const ValueKey('cantidad-solicitud'),
                controller: _cantidad,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Cantidad'),
              ),
              const SizedBox(height: 10),
              TextField(controller: _notas, decoration: const InputDecoration(labelText: 'Notas (opcional)')),
              const SizedBox(height: 14),
              FilledButton(
                key: const ValueKey('enviar-solicitud'),
                onPressed: _enviando ? null : _enviar,
                child: Text(_enviando ? 'Enviando…' : 'Enviar solicitud a bodega'),
              ),
            ]);
          },
        ),
      );
}

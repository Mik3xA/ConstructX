import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api/constructx_api.dart';
import '../../core/logic/reglas.dart';
import '../../core/models/modelos.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/carrito_service.dart';
import '../../core/services/socket_service.dart';
import '../comun/widgets.dart';
import '../../core/theme/paleta.dart';

/// Detalle de un pedido del cliente con seguimiento en vivo.
class PedidoDetallePage extends StatelessWidget {
  const PedidoDetallePage({super.key, required this.uuid});
  final String uuid;

  Future<void> _repetir(BuildContext context, Pedido p) async {
    final api = context.read<ConstructxApi>();
    final carrito = context.read<CarritoService>();
    final router = GoRouter.of(context);
    try {
      final cat = await api.catalogo();
      for (final d in p.detalles) {
        final m = cat.materiales.where((x) => x.id == d.materialId).firstOrNull;
        if (m != null && m.disponibilidad != Disponibilidad.agotado) carrito.agregar(m, d.cantidad.round());
      }
      router.go('/carrito');
    } catch (e) {
      mostrarAviso('No se pudo repetir el pedido', detalle: mensajeDeError(e), tipo: TipoAviso.alerta);
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = context.read<ConstructxApi>();
    final socket = context.read<SocketService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Mi pedido')),
      body: Cargador<Pedido>(
        cargar: () => api.pedido(uuid),
        recargarCon: socket.on('flete_actualizado').where((e) => (e.datos as Map)['uuid'] == uuid),
        builder: (context, p, _) {
          final pasos = EstadoPedido.values;
          return ListView(padding: const EdgeInsets.all(16), children: [
            Row(children: [
              Expanded(child: Text('Folio ${p.folio}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
              ChipEstadoPedido(p.estado),
            ]),
            Text(fechaCorta(p.timestamp), style: TextStyle(color: context.cx.textoSuave)),
            const SizedBox(height: 16),
            // Línea de seguimiento
            Row(children: [
              for (var i = 0; i < pasos.length; i++) ...[
                Column(children: [
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: p.estado.index >= i ? context.cs.primary : context.cx.borde,
                    child: Icon(Icons.check, size: 15, color: p.estado.index >= i ? Colors.white : Colors.transparent),
                  ),
                  const SizedBox(height: 4),
                  Text(i == 0 ? 'Recibido' : pasos[i].etiqueta,
                      style: TextStyle(fontSize: 12, fontWeight: p.estado.index == i ? FontWeight.w800 : FontWeight.w500)),
                ]),
                if (i < pasos.length - 1)
                  Expanded(
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.only(bottom: 18),
                      color: p.estado.index > i ? context.cs.primary : context.cx.borde,
                    ),
                  ),
              ],
            ]),
            if (p.chofer != null) ...[
              const SizedBox(height: 12),
              Tarjeta(
                key: const ValueKey('chofer'),
                color: context.cx.naranjaSuave,
                child: Row(children: [
                  Icon(Icons.local_shipping, color: context.cs.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Chofer: ${p.chofer} · ${p.vehiculo}'
                      '${p.fechaEstimada != null && p.estado != EstadoPedido.entregado ? '\nEntrega estimada: ${p.fechaEstimada}' : ''}'
                      '${p.entregadoAt != null ? '\nEntregado: ${fechaCorta(p.entregadoAt!)}' : ''}',
                    ),
                  ),
                ]),
              ),
            ],
            const Encabezado('Materiales'),
            for (final d in p.detalles)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(width: 48, height: 48, child: FotoRed(url: d.imagenUrl, semilla: d.nombre)),
                ),
                title: Text(d.nombre),
                subtitle: Text('${numero(d.cantidad)} ${d.unidad} × ${mxn(d.precio)}'),
                trailing: Text(mxn(d.subtotal), style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            const Divider(height: 24),
            _fila('Subtotal', mxn(p.subtotal)),
            _fila('Flete', p.costoFlete == 0 ? 'Gratis' : mxn(p.costoFlete)),
            _fila('Total', mxn(p.total), grande: true),
            const SizedBox(height: 8),
            Text('Entrega: ${p.direccion}', style: TextStyle(color: context.cx.textoSuave)),
            if (p.notas != null) Text('Notas: ${p.notas}', style: TextStyle(color: context.cx.textoSuave)),
            Text(p.reciboEnviadoAt != null ? 'Recibo enviado a tu correo.' : 'El recibo se está enviando a tu correo.',
                style: TextStyle(color: context.cx.textoSuave)),
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              key: const ValueKey('repetir'),
              onPressed: () => _repetir(context, p),
              icon: const Icon(Icons.replay),
              label: const Text('Volver a pedir'),
            ),
          ]);
        },
      ),
    );
  }

  Widget _fila(String a, String b, {bool grande = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Expanded(child: Text(a, style: TextStyle(fontWeight: grande ? FontWeight.w800 : FontWeight.w500))),
          Text(b, style: TextStyle(fontWeight: FontWeight.w800, fontSize: grande ? 20 : 15)),
        ]),
      );
}

/// Perfil del cliente: datos de contacto, dirección predeterminada y contraseña.
class PerfilPage extends StatefulWidget {
  const PerfilPage({super.key});
  @override
  State<PerfilPage> createState() => _PerfilPageState();
}

class _PerfilPageState extends State<PerfilPage> {
  late final _u = context.read<AuthService>().usuario!;
  late final _nombre = TextEditingController(text: _u.nombre);
  late final _empresa = TextEditingController(text: _u.empresa ?? '');
  late final _telefono = TextEditingController(text: _u.telefono ?? '');
  late final _direccion = TextEditingController(text: _u.direccion ?? '');
  final _actual = TextEditingController();
  final _nueva = TextEditingController();

  @override
  void dispose() {
    for (final c in [_nombre, _empresa, _telefono, _direccion, _actual, _nueva]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar(Map<String, dynamic> cambios, String ok) async {
    try {
      await context.read<AuthService>().actualizarPerfil(cambios);
      mostrarAviso(ok, tipo: TipoAviso.exito);
    } catch (e) {
      mostrarAviso('No se pudo guardar', detalle: mensajeDeError(e), tipo: TipoAviso.alerta);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Mi perfil')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('Datos de contacto y entrega', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          TextField(controller: _nombre, decoration: const InputDecoration(labelText: 'Nombre')),
          const SizedBox(height: 10),
          TextField(controller: _empresa, decoration: const InputDecoration(labelText: 'Empresa')),
          const SizedBox(height: 10),
          TextField(key: const ValueKey('telefono'), controller: _telefono, decoration: const InputDecoration(labelText: 'Teléfono')),
          const SizedBox(height: 10),
          TextField(controller: _direccion, decoration: const InputDecoration(labelText: 'Dirección de entrega predeterminada')),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => _guardar({
              'nombre': _nombre.text.trim(),
              'empresa': _empresa.text.trim(),
              'telefono': _telefono.text.trim(),
              'direccion': _direccion.text.trim(),
            }, 'Perfil actualizado'),
            child: const Text('Guardar cambios'),
          ),
          const Divider(height: 40),
          const Text('Cambiar contraseña', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          TextField(controller: _actual, obscureText: true, decoration: const InputDecoration(labelText: 'Contraseña actual')),
          const SizedBox(height: 10),
          TextField(controller: _nueva, obscureText: true, decoration: const InputDecoration(labelText: 'Nueva contraseña (mín. 8)')),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () async {
              if (!passwordValida(_nueva.text)) {
                mostrarAviso('La nueva contraseña debe tener al menos 8 caracteres', tipo: TipoAviso.alerta);
                return;
              }
              await _guardar({'password_actual': _actual.text, 'password_nueva': _nueva.text}, 'Contraseña actualizada');
              _actual.clear();
              _nueva.clear();
            },
            child: const Text('Actualizar contraseña'),
          ),
        ]),
      );
}

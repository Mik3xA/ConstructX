import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/logic/reglas.dart';
import '../../core/models/modelos.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/socket_service.dart';
import '../../core/services/sync_service.dart';
import '../../core/services/tema_service.dart';
import '../../core/theme/paleta.dart';
import 'widgets.dart';

/// Qué puede hacer cada rol (se muestra en la cuenta y en la documentación).
String descripcionRol(Rol r) => switch (r) {
      Rol.admin => 'Acceso total: dashboard, reportes de ventas, productos y precios, usuarios, mensajes, alertas de merma, '
          'y todas las pantallas de bodega y obra.',
      Rol.bodeguero => 'Recibe los pedidos de los clientes en vivo y los despacha con chofer; registra entradas de proveedor y '
          'envíos a obra, define puntos de reorden y aprueba o rechaza las solicitudes de los residentes.',
      Rol.residente => 'Reporta el consumo diario y el avance de su obra (también sin señal) y pide material a la bodega.',
      Rol.cliente => 'Compra material, pide fletes a su obra y sigue sus pedidos en vivo.',
    };

/// Cuenta del personal: datos, estado de conexión, cola sin conexión, tema y cierre de sesión.
class CuentaPanelPage extends StatelessWidget {
  const CuentaPanelPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final sync = context.watch<SyncService>();
    final socket = context.watch<SocketService>();
    final tema = context.read<TemaService>();
    final u = auth.usuario!;
    return Scaffold(
      appBar: AppBar(title: const Text('Mi cuenta')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Tarjeta(
          child: Row(children: [
            CircleAvatar(radius: 26, backgroundColor: Paleta.naranja, foregroundColor: Colors.white, child: Text(u.nombre[0], style: const TextStyle(fontSize: 22))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(u.nombre, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                Text('${u.rol.etiqueta} · ${u.email}', style: TextStyle(color: context.cx.textoSuave)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 10),
        Tarjeta(color: context.cx.superficie2, child: Text(descripcionRol(u.rol), style: const TextStyle(height: 1.5))),
        const SizedBox(height: 10),
        ListTile(
          leading: Icon(Icons.circle, size: 14, color: socket.conectado ? context.cx.olivo : Colors.grey),
          title: Text(socket.conectado ? 'En vivo' : 'Sin conexión en tiempo real'),
          subtitle: const Text('Avisos instantáneos de pedidos, solicitudes y alertas'),
        ),
        const Divider(),
        ListTile(
          key: const ValueKey('cola-offline'),
          leading: Badge(
            isLabelVisible: sync.pendientes > 0,
            label: Text('${sync.pendientes}'),
            child: const Icon(Icons.cloud_sync_outlined),
          ),
          title: Text(sync.pendientes == 0 ? 'Todo sincronizado' : '${sync.pendientes} operación(es) sin enviar'),
          subtitle: Text(sync.ultimaSync == null ? 'Lo que registres sin señal se envía solo al reconectar' : 'Última sincronización: ${fechaCorta(sync.ultimaSync!)}'),
          trailing: FilledButton.tonal(
            onPressed: sync.sincronizando || sync.pendientes == 0
                ? null
                : () async {
                    final n = await sync.sincronizar();
                    mostrarAviso(n > 0 ? '$n operación(es) enviadas' : 'Sin conexión: se reintentará', tipo: n > 0 ? TipoAviso.exito : TipoAviso.info);
                  },
            child: Text(sync.sincronizando ? 'Enviando…' : 'Sincronizar'),
          ),
        ),
        for (final p in sync.mios)
          ListTile(dense: true, leading: const Icon(Icons.schedule, size: 18), title: Text(p.descripcion.isEmpty ? p.tipo : p.descripcion), subtitle: Text(fechaCorta(p.creado))),
        for (final e in sync.errores)
          ListTile(dense: true, leading: Icon(Icons.error_outline, color: context.cx.peligro), title: Text('Rechazado por el servidor: $e')),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.dark_mode_outlined),
          title: const Text('Cambiar tema claro / oscuro'),
          onTap: () => tema.alternar(Theme.of(context).brightness),
        ),
        ListTile(
          key: const ValueKey('cerrar-sesion'),
          leading: Icon(Icons.logout, color: context.cx.peligro),
          title: Text('Cerrar sesión', style: TextStyle(color: context.cx.peligro)),
          subtitle: sync.pendientes > 0 ? const Text('Tus operaciones sin enviar se guardan y se enviarán cuando vuelvas a entrar.') : null,
          onTap: () => auth.logout(),
        ),
      ]),
    );
  }
}

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/models/modelos.dart';
import '../core/services/auth_service.dart';
import '../core/services/carrito_service.dart';
import '../core/services/socket_service.dart';
import '../core/services/sync_service.dart';

class Destino {
  const Destino(this.ruta, this.etiqueta, this.icono, this.iconoActivo, {this.prefijos = const []});
  final String ruta, etiqueta;
  final IconData icono, iconoActivo;

  /// Rutas que también marcan este destino como activo.
  final List<String> prefijos;

  bool activo(String ubicacion) =>
      ubicacion == ruta || (ruta != '/' && ubicacion.startsWith(ruta)) || prefijos.any(ubicacion.startsWith);
}

/// Navegación adaptable: barra inferior en teléfono, riel lateral en tablet/escritorio.
class NavegacionAdaptable extends StatelessWidget {
  const NavegacionAdaptable({super.key, required this.destinos, required this.child, this.badges = const {}, this.pie});
  final List<Destino> destinos;
  final Widget child;
  final Map<String, int> badges;
  final Widget? pie;

  @override
  Widget build(BuildContext context) {
    final ubicacion = GoRouterState.of(context).uri.path;
    var indice = destinos.lastIndexWhere((d) => d.activo(ubicacion));
    if (indice < 0) indice = 0;
    final ancho = MediaQuery.sizeOf(context).width;

    Widget icono(Destino d, IconData i) {
      final n = badges[d.ruta] ?? 0;
      return n > 0 ? Badge(label: Text('$n'), child: Icon(i)) : Icon(i);
    }

    void ir(int i) => context.go(destinos[i].ruta);

    if (ancho >= 840) {
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            extended: ancho >= 1200,
            selectedIndex: indice,
            onDestinationSelected: ir,
            leading: const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: LogoConstructx(compacto: true)),
            trailing: pie,
            destinations: [
              for (final d in destinos)
                NavigationRailDestination(icon: icono(d, d.icono), selectedIcon: icono(d, d.iconoActivo), label: Text(d.etiqueta)),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: child),
        ]),
      );
    }
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: indice,
        onDestinationSelected: ir,
        destinations: [
          for (final d in destinos) NavigationDestination(icon: icono(d, d.icono), selectedIcon: icono(d, d.iconoActivo), label: d.etiqueta),
        ],
      ),
    );
  }
}

class LogoConstructx extends StatelessWidget {
  const LogoConstructx({super.key, this.compacto = false, this.claro = false});
  final bool compacto, claro;

  @override
  Widget build(BuildContext context) {
    final marca = Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, borderRadius: BorderRadius.circular(9)),
      child: const Icon(Icons.close_rounded, color: Colors.white, size: 26),
    );
    if (compacto) return marca;
    final texto = claro ? Colors.white : Theme.of(context).colorScheme.onSurface;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      marca,
      const SizedBox(width: 8),
      Text.rich(TextSpan(children: [
        TextSpan(text: 'Construct', style: TextStyle(color: texto)),
        TextSpan(text: 'X', style: TextStyle(color: Theme.of(context).colorScheme.primary)),
      ]), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
    ]);
  }
}

/// Tienda (visitante y cliente).
class TiendaShell extends StatelessWidget {
  const TiendaShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final carrito = context.watch<CarritoService>();
    final auth = context.watch<AuthService>();
    return NavegacionAdaptable(
      badges: {'/carrito': carrito.lineas},
      destinos: [
        const Destino('/', 'Inicio', Icons.home_outlined, Icons.home),
        const Destino('/catalogo', 'Catálogo', Icons.grid_view_outlined, Icons.grid_view_rounded, prefijos: ['/producto']),
        const Destino('/carrito', 'Carrito', Icons.shopping_cart_outlined, Icons.shopping_cart),
        Destino('/cuenta', auth.autenticado ? 'Mi cuenta' : 'Cuenta', Icons.person_outline, Icons.person,
            prefijos: const ['/pedido', '/perfil', '/nosotros', '/faq', '/contacto']),
      ],
      child: child,
    );
  }
}

/// Panel interno. Las pestañas dependen del rol.
class PanelShell extends StatelessWidget {
  const PanelShell({super.key, required this.child});
  final Widget child;

  static List<Destino> destinosDe(Rol rol) => switch (rol) {
        Rol.admin => const [
            Destino('/panel/dashboard', 'Dashboard', Icons.space_dashboard_outlined, Icons.space_dashboard),
            Destino('/panel/fletes', 'Fletes', Icons.local_shipping_outlined, Icons.local_shipping),
            Destino('/panel/reportes', 'Reportes', Icons.bar_chart_outlined, Icons.bar_chart),
            Destino('/panel/gestion', 'Gestión', Icons.tune_outlined, Icons.tune, prefijos: [
              '/panel/productos', '/panel/usuarios', '/panel/mensajes', '/panel/inventario', '/panel/solicitudes', '/panel/campo'
            ]),
            Destino('/panel/cuenta', 'Cuenta', Icons.person_outline, Icons.person),
          ],
        Rol.bodeguero => const [
            Destino('/panel/fletes', 'Fletes', Icons.local_shipping_outlined, Icons.local_shipping),
            Destino('/panel/inventario', 'Inventario', Icons.warehouse_outlined, Icons.warehouse),
            Destino('/panel/solicitudes', 'Solicitudes', Icons.assignment_outlined, Icons.assignment),
            Destino('/panel/cuenta', 'Cuenta', Icons.person_outline, Icons.person),
          ],
        Rol.residente => const [
            Destino('/panel/campo', 'Campo', Icons.engineering_outlined, Icons.engineering),
            Destino('/panel/solicitudes', 'Solicitudes', Icons.assignment_outlined, Icons.assignment),
            Destino('/panel/cuenta', 'Cuenta', Icons.person_outline, Icons.person),
          ],
        Rol.cliente => const [],
      };

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final sync = context.watch<SyncService>();
    final socket = context.watch<SocketService>();
    final rol = auth.rol ?? Rol.admin;
    return NavegacionAdaptable(
      destinos: destinosDe(rol),
      badges: {'/panel/cuenta': sync.pendientes},
      pie: Padding(
        padding: const EdgeInsets.all(12),
        child: Tooltip(
          message: socket.conectado ? 'Conectado en tiempo real' : 'Sin conexión en tiempo real',
          child: Icon(Icons.circle, size: 12, color: socket.conectado ? const Color(0xFF66753A) : Colors.grey),
        ),
      ),
      child: child,
    );
  }
}

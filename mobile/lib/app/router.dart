import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/models/modelos.dart';
import '../core/services/auth_service.dart';
import '../features/admin/admin_pages.dart';
import '../features/auth/acceso_page.dart';
import '../features/bodega/bodega_pages.dart';
import '../features/cliente/cliente_pages.dart';
import '../features/comun/cuenta_panel_page.dart';
import '../features/residente/residente_pages.dart';
import '../features/tienda/tienda_pages.dart';
import 'shells.dart';

/// Quién puede abrir cada pantalla del panel (igual que verifyRole en el backend: el admin pasa siempre).
const permisosPanel = <String, Set<Rol>>{
  '/panel/dashboard': {Rol.admin},
  '/panel/reportes': {Rol.admin},
  '/panel/gestion': {Rol.admin},
  '/panel/productos': {Rol.admin},
  '/panel/usuarios': {Rol.admin},
  '/panel/mensajes': {Rol.admin},
  '/panel/fletes': {Rol.admin, Rol.bodeguero},
  '/panel/inventario': {Rol.admin, Rol.bodeguero},
  '/panel/solicitudes': {Rol.admin, Rol.bodeguero, Rol.residente},
  '/panel/campo': {Rol.admin, Rol.residente},
  '/panel/cuenta': {Rol.admin, Rol.bodeguero, Rol.residente},
};

/// Reglas de redirección (función pura para poder probarla).
String? redireccion(AuthService auth, Uri uri) {
  final ruta = uri.path;
  final usuario = auth.usuario;

  if (ruta == '/acceso') return usuario == null ? null : AuthService.inicioDe(usuario.rol);

  if (ruta.startsWith('/panel')) {
    if (usuario == null) return '/acceso?volver=${Uri.encodeComponent(uri.toString())}';
    if (usuario.rol == Rol.cliente) return '/';
    final permitidos = permisosPanel[ruta];
    if (permitidos != null && !permitidos.contains(usuario.rol)) return AuthService.inicioDe(usuario.rol);
    return null;
  }

  // Tienda: el personal trabaja en su panel
  if (usuario != null && usuario.rol.esPersonal) return AuthService.inicioDe(usuario.rol);

  // Área del cliente
  if (ruta.startsWith('/pedido') || ruta == '/perfil') {
    if (usuario == null) return '/acceso?volver=${Uri.encodeComponent(uri.toString())}';
  }
  return null;
}

GoRouter crearRouter(AuthService auth) => GoRouter(
      initialLocation: '/',
      refreshListenable: auth,
      redirect: (context, state) => redireccion(auth, state.uri),
      routes: [
        GoRoute(
          path: '/acceso',
          builder: (c, s) => AccesoPage(
            registro: s.uri.queryParameters['modo'] == 'registro',
            volver: s.uri.queryParameters['volver'],
          ),
        ),
        ShellRoute(
          builder: (c, s, child) => TiendaShell(child: child),
          routes: [
            GoRoute(path: '/', builder: (c, s) => const InicioPage()),
            GoRoute(
              path: '/catalogo',
              builder: (c, s) => CatalogoPage(categoria: s.uri.queryParameters['categoria'], busqueda: s.uri.queryParameters['q']),
            ),
            GoRoute(path: '/producto/:sku', builder: (c, s) => ProductoPage(sku: s.pathParameters['sku']!)),
            GoRoute(path: '/carrito', builder: (c, s) => const CarritoPage()),
            GoRoute(path: '/cuenta', builder: (c, s) => const CuentaTiendaPage()),
            GoRoute(path: '/nosotros', builder: (c, s) => const NosotrosPage()),
            GoRoute(path: '/faq', builder: (c, s) => const FaqPage()),
            GoRoute(path: '/contacto', builder: (c, s) => const ContactoPage()),
            GoRoute(path: '/pedido/:uuid', builder: (c, s) => PedidoDetallePage(uuid: s.pathParameters['uuid']!)),
            GoRoute(path: '/perfil', builder: (c, s) => const PerfilPage()),
          ],
        ),
        ShellRoute(
          builder: (c, s, child) => PanelShell(child: child),
          routes: [
            GoRoute(path: '/panel', redirect: (c, s) => AuthService.inicioDe(auth.rol)),
            GoRoute(path: '/panel/dashboard', builder: (c, s) => const DashboardPage()),
            GoRoute(path: '/panel/reportes', builder: (c, s) => const ReportesPage()),
            GoRoute(path: '/panel/gestion', builder: (c, s) => const GestionPage()),
            GoRoute(path: '/panel/productos', builder: (c, s) => const ProductosAdminPage()),
            GoRoute(path: '/panel/usuarios', builder: (c, s) => const UsuariosPage()),
            GoRoute(path: '/panel/mensajes', builder: (c, s) => const MensajesPage()),
            GoRoute(path: '/panel/fletes', builder: (c, s) => const FletesPage()),
            GoRoute(path: '/panel/inventario', builder: (c, s) => const InventarioPage()),
            GoRoute(path: '/panel/solicitudes', builder: (c, s) => const SolicitudesPage()),
            GoRoute(path: '/panel/campo', builder: (c, s) => const CampoPage()),
            GoRoute(path: '/panel/cuenta', builder: (c, s) => const CuentaPanelPage()),
          ],
        ),
      ],
      errorBuilder: (c, s) => const Scaffold(body: Center(child: Text('Página no encontrada'))),
    );

# ConstructX — App móvil (Flutter)

App para Android, iOS y web con **todos los roles**: cliente (tienda, carrito, pedidos), residente de obra, bodeguero y administrador. Usa el **mismo backend** que la web (API REST + Socket.io), así que web y app siempre están sincronizadas.

| Qué | Cómo |
|-----|------|
| Lenguaje | Dart 3 / Flutter 3.50 (Material 3 vía `material_ui`) |
| Estado | `provider` + `ChangeNotifier` (auth, carrito, sincronización, socket, tema) |
| Navegación | `go_router` con permisos por rol (`lib/app/router.dart`) |
| Tiempo real | `socket_io_client` con el JWT de la sesión |
| Sin señal | Cola offline con UUID → `POST /api/sync` (`lib/core/services/sync_service.dart`) |
| Almacenamiento local | `shared_preferences` (sesión, carrito, cola, caché de la obra) |

## Requisitos

- Flutter 3.50 o superior (`flutter --version`). Si tienes una versión anterior, `flutter pub get` dice *"requires SDK version ^3.14.0"*: corre `flutter upgrade`.
- El backend corriendo (`cd backend && npm start`).

## Correr la app

```bash
cd mobile
flutter pub get
```

| Dónde | Comando | Backend que usa |
|-------|---------|-----------------|
| Emulador Android | `flutter run` | `http://10.0.2.2:3000` (tu computadora vista desde el emulador) |
| Simulador iOS / escritorio | `flutter run` | `http://localhost:3000` |
| Navegador (Chrome) | `flutter run -d chrome` | `http://localhost:3000` |
| **Teléfono físico** | `flutter run --dart-define=API_URL=http://<IP-de-tu-PC>:3000` | Tu PC en la misma red Wi-Fi |

> **iPhone/Android sin cable (por Wi-Fi):** compila la web con `flutter build web --dart-define=API_URL=http://<IP-de-tu-PC>:3000` y sírvela con `python3 -m http.server 8080 --bind 0.0.0.0 --directory build/web`; en el teléfono abre `http://<IP-de-tu-PC>:8080`. En desarrollo el backend acepta orígenes de la red local (192.168.x.x, 10.x.x.x, 172.16–31.x.x).

> Para un teléfono físico: tu computadora y el teléfono deben estar en la misma red, y usa la IP local de tu PC (p. ej. `192.168.1.50`). Las compilaciones de prueba (debug/profile) ya permiten HTTP; para publicar en tienda usa un backend con HTTPS.

Cuentas de prueba (contraseña `ConstructX123!`): `cliente@`, `admin@`, `bodega@`, `residente@constructx.mx`. En la pantalla de acceso hay botones que llenan cada cuenta.

## Pruebas

```bash
flutter analyze                 # análisis estático (debe decir "No issues found!")
flutter test                    # 54: 36 de lógica + 18 de pantallas (sin backend)
tool/test_integracion.sh        # 8 de integración contra el BACKEND REAL (BD temporal)
tool/test_recorrido_web.sh      # la APP REAL en el navegador, manejada con clics: 19 pasos con los 4 roles a la vez
```

| Archivo | Qué prueba |
|---------|-----------|
| `test/unit/reglas_test.dart` | Flete, regla de merma (Consumo% > Avance% + 5), estados, validaciones, formato MXN |
| `test/unit/modelos_test.dart` | Lectura de las respuestas reales del backend |
| `test/unit/carrito_test.dart` | Carrito: agrupar, límite de stock, persistencia, vaciado |
| `test/unit/sesion_sync_test.dart` | Login, 401, **carrito en cero al cerrar sesión**, cola offline por usuario |
| `test/unit/router_test.dart` | Qué puede abrir cada rol |
| `test/widget/app_test.dart` | La app completa en tamaño teléfono: tienda, carrito, login, pestañas por rol, pedido, modo sin señal |
| `test/widget/paneles_test.dart` | Bodega (despacho, inventario, reintentos sin duplicar, solicitudes), admin (precios, usuarios, reportes, mensajes) y seguimiento del cliente |
| `test/integracion/backend_real_test.dart` | Con el backend real: roles (403), pedido en vivo por Socket.io, despacho con chofer, sin stock (409), sincronización offline sin duplicados, solicitudes de obra, admin |
| `tool/recorrido_web.js` | Tour completo con la app compilada: registro desde el carrito, pedido, bodega en vivo, despacho, entrega, carrito en 0 al salir, residente sin señal, alerta naranja |

Tutorial manual paso a paso con los datos a capturar: [`docs/tutorial_app.md`](../docs/tutorial_app.md).

## Publicar como app de iPhone (gratis)

Netlify compila esta carpeta con `tool/netlify_build.sh` (necesita la variable `API_URL`, p. ej. `https://constructx-api.onrender.com`, **sin** `/api` al final) y publica `build/web` como PWA. En el iPhone: Safari → Compartir → Agregar a pantalla de inicio. Al arrancar, `ApiClient.despertar()` hace ping a `/api/health` para despertar el servidor gratuito, y cada petición tiene un límite de 30 s con un mensaje claro. Guía completa: [`docs/publicar_gratis.md`](../docs/publicar_gratis.md). La guía visual para usuarios queda en `/guia.html`.

## Estructura

```
lib/
├── main.dart                 # arranque
├── app/                      # app.dart (dependencias, notificaciones en vivo), router.dart (roles), shells.dart (navegación)
├── core/
│   ├── api/                  # ApiClient (JWT, errores) y ConstructxApi (todos los endpoints)
│   ├── models/               # modelos que corresponden a las respuestas del backend
│   ├── logic/reglas.dart     # reglas puras: flete, merma (vista previa), estados, formatos
│   ├── services/             # auth, carrito, socket, sync (offline), tema, almacén local
│   ├── theme/                # paleta ConstructX (light / dark matte)
│   └── data/                 # datos de la empresa, fotos y preguntas frecuentes
└── features/
    ├── tienda/               # inicio, catálogo, producto, carrito, cuenta, nosotros, FAQ, contacto
    ├── auth/                 # acceso y registro
    ├── cliente/              # detalle de pedido y perfil
    ├── residente/            # reporte de campo (funciona sin señal) y solicitudes
    ├── bodega/               # fletes (despacho con chofer) e inventario
    ├── admin/                # dashboard, reportes, gestión, productos, usuarios, mensajes
    └── comun/                # widgets compartidos y cuenta del personal
```

## Reglas importantes

- El **backend es la fuente de verdad**: precios, stock, flete y la regla de merma se calculan allá. La app muestra vistas previas (`core/logic/reglas.dart`) y el servidor confirma.
- Todo pedido y movimiento lleva un **UUID generado en la app**: reintentar (o sincronizar dos veces) nunca duplica nada.
- La cola sin conexión es **por usuario**: lo que un residente guardó sin señal no se envía con la sesión de otra persona.
- Al **cerrar sesión** se borran token, usuario y carrito del teléfono.

# Contexto y Reglas para Agentes de IA (Claude, Cursor, Copilot, etc.)

**Proyecto:** ConstructX
**Objetivo:** Plataforma integral que funciona como **ERP de control de obras** (BOM vs. consumo real) y como **Portal de Clientes** para pedir fletes de materiales de construcción.

Cualquier IA que lea este repositorio **debe acatar estrictamente** las siguientes reglas antes de sugerir o generar código. Lee también `docs/estructura.md`, `docs/flujo_negocio.md` y `docs/api.md`.

---

## ✅ Lo que SÍ puedes hacer

### Backend (Node.js)
- Escribir **JavaScript puro con CommonJS** (`require` / `module.exports`).
- Usar **Express** para rutas, **better-sqlite3** para **SQLite (`dev.db`)**, **Socket.io** para tiempo real y **Nodemailer** para correos.
- Escribir **SQL nativo** con sentencias preparadas (`db.prepare(...)`) en `src/modelos/`.
- Envolver operaciones que modifiquen varias tablas en `db.transaction(...)` (p. ej. el motor de pedidos).
- Generar **UUIDv4** (`crypto.randomUUID()`) para `movimientos` y `pedidos_fletes` cuando el cliente no lo envíe.
- Respetar el UUID enviado por el cliente y tratar reenvíos como **idempotentes**.
- Guardar fechas como **ISO-8601 UTC** y mantener `created_at` / `updated_at` en toda tabla nueva.
- Proteger cada ruta nueva con `verifyToken` y `verifyRole(...)`.
- Emitir eventos en tiempo real **solo** a través de `servicios/socket.service.js` (`emitir(salas, evento, payload)`).
- Poner la lógica de negocio en `src/servicios/`, no en los controladores.
- Añadir pruebas en `backend/test/` (`npm test`) para toda regla de negocio nueva.
- Documentar endpoints y eventos nuevos en `docs/api.md`.

### Frontend (Angular)
- Usar **componentes standalone** de Angular y **SCSS puro**.
- Usar **solo variables CSS del tema** para colores: `var(--bg-color)`, `var(--surface)`, `var(--text)`, `var(--primary-orange)`, `var(--accent-amber)`, etc. (definidas en `src/styles/_theme.scss`).
- Manejar estado con **RxJS `BehaviorSubject`** dentro de servicios en `core/`.
- Escuchar eventos de Socket.io mediante `SocketService.on('evento')`.
- Crear componentes reutilizables en `shared/` y vistas en `features/`.
- Mantener un diseño de **página web** (scroll natural del documento, contenido con ancho máximo), moderno y cálido, con bordes sutiles. Debe adaptarse a pantallas chicas, pero **sin** patrones de app móvil (barra de navegación inferior, contenedores con scroll propio).

### App móvil (Flutter, carpeta `mobile/`)
- Usar **Flutter 3.50+ / Dart 3** con `package:material_ui/material_ui.dart` (no `flutter/material.dart`, que está obsoleto).
- Consumir **la misma API y Socket.io** que la web a través de `core/api/constructx_api.dart`; nunca construir URLs a mano en pantallas.
- Estado con `provider` + `ChangeNotifier` en `core/services/`; navegación con `go_router` y permisos en `app/router.dart` (deben coincidir con `verifyRole` del backend).
- Generar el **UUID en la app** para pedidos y movimientos, y usar `SyncService.enviarOEncolar` para lo que deba funcionar sin señal.
- Colores solo desde `core/theme/` (paleta ConstructX); nada de negro puro.
- Reglas puras en `core/logic/reglas.dart` con pruebas en `test/unit/`.
- `DropdownButtonFormField` siempre con `isExpanded: true` y textos con `overflow: TextOverflow.ellipsis` (pantallas angostas y letra grande).
- Al reintentar un envío conservar el **mismo UUID**; solo generar uno nuevo tras un rechazo de negocio (4xx), nunca tras un error de red.
- Antes de entregar: `flutter analyze` sin issues y `flutter test` en verde; si cambia la API o un flujo, también `tool/test_integracion.sh` y `tool/test_recorrido_web.sh`.

### Documentación
- Actualizar `docs/*.md` cuando cambie el esquema, un endpoint, un evento o el flujo.

---

## ❌ Lo que NO puedes hacer

### Lenguajes y stack
- **PROHIBIDO** usar Python, Java, PHP, Go, C# u otro lenguaje en el backend.
- **PROHIBIDO** cambiar de SQLite a otra base (Postgres, MySQL, Mongo) sin autorización humana.
- **NO** escribir código Dart/Flutter fuera de `mobile/`, ni otro framework móvil (React Native, Kotlin, Swift nativo) sin autorización humana.
- **NO** introducir TypeScript en el backend ni mezclar ES Modules con CommonJS.

### Datos y seguridad
- **NO** usar IDs autoincrementales para `movimientos` ni `pedidos_fletes`: siempre UUIDv4.
- **NO** crear rutas sin JWT + rol. Las **únicas** rutas públicas son `POST /api/auth/login`, `POST /api/auth/registro` (siempre crea rol `cliente`) y las de solo lectura/contacto bajo `/api/public/*` (catálogo sin cifras exactas de stock, info y formulario de contacto).
- **NO** aceptar precios ni totales enviados por el cliente: el backend los calcula desde `catalogo_materiales`.
- **NO** descontar inventario fuera de una transacción, ni permitir `stock_actual` negativo.
- **NO** permitir registrar `SALIDA_FLETE` manualmente: solo lo genera `pedidos.service.js`.
- **NO** mostrar a un cliente pedidos de otro cliente ni datos internos del ERP (obras, inventario, alertas, solicitudes).
- **NO** exponer al público la cifra exacta de inventario: `/api/public/*` solo devuelve `disponibilidad` (DISPONIBLE / POCAS / AGOTADO).
- **NO** aprobar una solicitud de material sin descontar stock en la misma transacción (genera un `ENVIO_OBRA`).
- **NO** guardar contraseñas en texto plano (siempre `bcrypt`) ni devolver `password_hash`.
- **NO** concatenar valores del usuario dentro de SQL ni de HTML de correos (escapar siempre).
- **NO** versionar `dev.db`, `.env`, `correos/` ni secretos (SMTP incluido).
- **NO** borrar movimientos (son un libro contable); las correcciones se hacen con movimientos compensatorios.
- **NO** hacer que un fallo del correo revierta un pedido: el recibo se envía después del commit.

### Frontend
- **NO** usar librerías de componentes pesadas (Angular Material, Bootstrap, PrimeNG…) a menos que el humano lo pida.
- **NO** escribir colores fijos (`#hex`) en componentes: usar las variables CSS del tema.
- **NO** fijar `html`/`body` con `overflow: hidden` ni meter la página en un contenedor con scroll propio: el sitio es una página web.
- **NO** usar ilustraciones/íconos como imagen de producto mientras haya fotos: las fotos se definen en `backend/src/config/fotos.js` y el frontend usa la cadena de respaldo de `cx-material-img`.
- **NO** usar negro puro `#000000` en ningún modo. El modo oscuro es **matte** (`#121212` / `#1E1E1E`).
- **NO** usar NgRx / Akita / otras librerías de estado; usar `BehaviorSubject`.
- **NO** confiar en cálculos del frontend (carrito, desviación): son vista previa; el backend es la fuente de verdad.

### App móvil
- **NO** reimplementar en la app reglas que decide el servidor (stock, precios, flete definitivo, alerta de merma): solo vistas previas.
- **NO** guardar inventario "propio" en el teléfono ni descontar stock localmente.
- **NO** enviar la cola sin conexión de un usuario con la sesión de otro (la cola va etiquetada por usuario).
- **NO** dejar datos de la sesión al cerrar sesión: token, usuario y carrito se borran.
- **NO** usar `SnackBar` con acción sin `persist: false` (en Material 3 se quedaría fijo tapando la pantalla).

---

## 🎨 Paleta ConstructX (estricta)

| Token | Light (por defecto) | Dark (matte) | Uso |
|-------|--------------------|--------------|-----|
| `--bg-color` | `#F7F3ED` beige claro | `#121212` carbón mate | Fondo de la app |
| `--surface` | `#FFFFFF` | `#1E1E1E` | Tarjetas |
| `--text` | `#2A241F` | `#F1ECE4` blanco hueso | Texto |
| `--primary-orange` | `#E2600F` | `#F07A30` | Botones, CTA, iconos activos |
| `--accent-amber` | `#B7801F` | `#DDB054` | Amarillo tostado (acento) |
| `--accent-gray` | `#8C8279` | `#A69C91` | Gris cálido |
| `--danger` | `#B93A0B` | `#FF8A5C` | Alertas de merma / errores |

El tema sigue `prefers-color-scheme` y el usuario puede fijarlo con el toggle (`<html data-theme>`).

---

## 🔒 Lógica de Negocio Intocable

1. **Cálculo de Desviación:** `Consumo_Real% > (Avance_Obra% + 5%)  ⇒  ALERTA NARANJA`
   (en `backend/src/servicios/alertas.service.js`). Puedes refactorizar, pero el resultado debe ser idéntico.
2. **Motor de pedidos:** verificar stock → restar inventario → crear pedido + detalles + movimientos `SALIDA_FLETE`, **todo en una transacción**. Si falta stock de cualquier línea, no se modifica nada (HTTP 409).
3. **Estados de flete** solo avanzan: `PENDIENTE → EN_RUTA → ENTREGADO`. Pasar a `EN_RUTA` exige chofer y vehículo.
4. **Cuentas desactivadas** (`users.activo = 0`) no pueden iniciar sesión y sus tokens abiertos dejan de valer de inmediato.

## Roles (RBAC)

| Rol | Valor en BD | Permisos |
|-----|-------------|----------|
| Administrador | `admin` | Acceso total. Dashboard, reportes de ventas, productos/precios, usuarios, mensajes, alertas y notificaciones en vivo. |
| Bodeguero | `bodeguero` | Inventario y puntos de reorden, `INGRESO_BODEGA`, `ENVIO_OBRA`, despachar fletes (chofer/unidad), aprobar o rechazar solicitudes de obra. |
| Residente de Obra | `residente` | `CONSUMO_OBRA`, avance de fases, solicitudes de material a bodega. |
| Cliente | `cliente` | Catálogo, cotizar, pedir fletes, ver **sus** pedidos y recibos, editar su perfil. |

## Rutas del frontend

- **Tienda pública** (`/`, `/catalogo`, `/producto/:sku`, `/nosotros`, `/preguntas-frecuentes`, `/contacto`, `/carrito`): sin sesión. El carrito exige registrarse **solo al confirmar**.
- **Cliente**: `/mi-cuenta` (pedidos y perfil).
- **Panel interno** (`/panel/*`): solo admin, bodeguero y residente (`staffGuard`).
- **Acceso**: `/acceso` (login y registro, con `?modo=registro&volver=/carrito`).

## Imágenes de productos

- Las imágenes son **ilustraciones propias** (`mobile/tool/ilustraciones/dibujar.py` → PNG), copiadas en `mobile/assets/materiales|banners` y `frontend/src/assets/materiales/productos|banners`.
- `imagen_url` del seed es relativa (`/materiales/<sku-en-minúsculas>.png`); cada app la resuelve con su copia local. NO volver a usar servicios de fotos aleatorias (LoremFlickr, Picsum): muestran fotos que no corresponden al material.
- Para un producto nuevo: agrega su dibujo en `dibujar.py`, regenera los PNG y cópialos a las dos apps (la prueba del backend verifica que existan).

# Estructura del Directorio - ConstructX

Este documento define la estructura de carpetas **estricta** que el proyecto debe seguir. Backend (Node.js) y Frontend (Angular) viven en el mismo repositorio, claramente separados.

```
constructx/
├── backend/                  # Servidor Node.js + Express + Socket.io
│   ├── src/
│   │   ├── config/           # BD (SQLite), esquema, seed y variables de entorno
│   │   ├── controladores/    # Lógica de las rutas (auth, pedidos, catálogo, sync, proyectos, inventario)
│   │   ├── middlewares/      # Validaciones de JWT y Roles (RBAC), errores
│   │   ├── modelos/          # Consultas SQL nativas para SQLite
│   │   ├── rutas/            # Definición de Endpoints
│   │   ├── servicios/        # Lógica de negocio dura (pedidos, alertas, socket, email)
│   │   │   └── plantillas/   # Plantillas HTML de correo (recibo)
│   │   └── app.js            # Inicialización de Express
│   ├── test/                 # Pruebas automáticas (node:test) — npm test
│   ├── correos/              # Recibos HTML en modo desarrollo (no versionado)
│   ├── dev.db                # Base de datos SQLite local (no versionada)
│   ├── package.json
│   └── server.js             # Punto de entrada: HTTP + Socket.io
│
├── frontend/                 # Aplicación Angular Web
│   ├── src/
│   │   ├── app/
│   │   │   ├── core/         # Guards, Interceptors (Token), Servicios HTTP, Socket, Tema, Carrito
│   │   │   ├── shared/       # Componentes reusables (Shell, Toasts, Tarjetas, Barras, Imagen de material)
│   │   │   ├── features/
│   │   │   │   ├── tienda/       # Tienda pública: layout, inicio, catálogo, producto, nosotros, FAQ, contacto, mi cuenta
│   │   │   │   ├── panel/        # Panel interno: reportes, productos, usuarios, mensajes, solicitudes
│   │   │   │   └── ...           # carrito, fletes, dashboard, bodega, field-report, auth
│   │   │   └── app.routes.ts # Enrutamiento principal
│   │   ├── assets/           # Logo e ilustraciones de respaldo de materiales
│   │   ├── environments/     # URL de la API (dev / e2e)
│   │   ├── styles/           # SCSS: _theme (Light/Dark), _variables, _mixins, _base, _components
│   │   └── styles.scss       # Importación principal de estilos
│   ├── angular.json
│   └── package.json
│
├── mobile/                   # App Flutter (Android, iOS y web) con todos los roles
│   ├── lib/
│   │   ├── app/              # Arranque, rutas con permisos por rol, navegación adaptable
│   │   ├── core/             # api/, models/, logic/ (reglas puras), services/ (auth, carrito, socket, sync offline), theme/, data/
│   │   └── features/         # tienda/, auth/, cliente/, residente/, bodega/, admin/, comun/
│   ├── test/                 # unit/, widget/ (app completa con backend simulado), integracion/ (backend real)
│   ├── assets/               # materiales/ (ilustración de cada producto) y banners/ (inicio y categorías)
│   ├── tool/                 # test_integracion.sh, test_recorrido_web.sh, netlify_build.sh e ilustraciones/ (genera los PNG)
│   ├── web/                  # index.html (PWA, pantalla de carga, espacio para el sello de Netlify), flutter_bootstrap.js, sw.js (service worker: abre la app sin internet), manifest, íconos y guia.html
│   └── pubspec.yaml
│
├── e2e/                      # Pruebas end-to-end con Playwright (levantan backend + frontend)
│
├── docs/                     # Documentación del sistema
│   ├── agents.md             # Instrucciones para IAs asistentes (qué sí / qué no)
│   ├── estructura.md         # Este archivo
│   ├── flujo_negocio.md      # Ciclo de vida de materiales, pedidos y algoritmo auditor
│   ├── tour_pruebas.md       # Guía paso a paso para demostrar todo el sistema
│   ├── tutorial_app.md       # Tutorial completo de la app Flutter con datos de prueba
│   ├── guia_usuario.md       # Guía fácil para cualquier persona (misiones paso a paso)
│   ├── publicar_gratis.md    # Publicar gratis: backend en Render, app PWA en Netlify, iPhone
│   └── api.md                # Endpoints REST y eventos de Socket.io
│
├── netlify.toml              # Netlify: compila mobile/ como PWA (base, comando, publish, cabeceras)
├── render.yaml               # Render Blueprint: backend en el plan gratuito
├── .gitignore
└── README.md
```

## Detalle de archivos clave

### Backend

| Ruta | Responsabilidad |
|------|-----------------|
| `src/config/env.js` | Variables de entorno: puerto, JWT, BD, tarifa de flete, SMTP. |
| `src/config/database.js` | Conexión SQLite (`better-sqlite3`), WAL, FKs, control de versión de esquema. |
| `src/config/schema.sql` | DDL de todas las tablas. |
| `src/config/seed.js` | Datos de ejemplo: usuarios, catálogo con precios/fotos, obra, pedidos. |
| `src/config/fotos.js` | Foto real de cada producto (palabras clave + número fijo). |
| `src/config/init-db.js` | `npm run db:init` / `db:reset`. |
| `src/middlewares/auth.middleware.js` | `verifyToken` y `verifyRole(...roles)`. |
| `src/servicios/pedidos.service.js` | **Motor de pedidos** transaccional (stock, totales, flete, eventos, recibo). |
| `src/servicios/socket.service.js` | Socket.io con autenticación JWT y salas por rol/usuario. |
| `src/servicios/email.service.js` | Nodemailer (SMTP real o archivo `.html` en desarrollo). |
| `src/servicios/demo.service.js` | Restablece los datos de demostración (vacía tablas y vuelve a sembrar). |
| `src/servicios/plantillas/recibo.html.js` | HTML del recibo (estilos en línea, apto para clientes de correo). |
| `src/servicios/alertas.service.js` | Algoritmo auditor (Consumo vs. Avance). |
| `src/servicios/movimientos.service.js` | Libro de movimientos e inventario de obra. |
| `test/*.test.js` | Pruebas de API, RBAC, pedidos, sockets, email y auditor. |

### Frontend

| Ruta | Responsabilidad |
|------|-----------------|
| `core/services/theme.service.ts` | Tema Light/Dark (`prefers-color-scheme` + toggle persistente). |
| `core/services/socket.service.ts` | Conexión Socket.io autenticada; `on('nuevo_flete')`, etc. |
| `core/services/notificaciones.service.ts` | Convierte eventos en toasts y actualiza listas sin recargar. |
| `core/services/carrito.service.ts` | Carrito de fletes (BehaviorSubject + localStorage). |
| `core/services/pedidos.service.ts` | Cotizar, crear y cambiar estado de pedidos. |
| `shared/components/toast-container/` | Toasts animados. |
| `shared/components/material-img/` | Foto del producto con ilustración de respaldo. |
| `features/tienda/` | Tienda pública (raíz `/`): inicio, catálogo, ficha de producto, nosotros, FAQ, contacto, mi cuenta. |
| `features/panel/` | Panel interno: reportes de ventas, productos, usuarios, mensajes, solicitudes de material. |
| `core/data/` | Datos de la empresa y fotografías (un solo lugar para cambiarlos). |
| `features/carrito/` | Carrito con cotización del servidor y confirmación. |
| `features/mis-pedidos/` | Historial del cliente con seguimiento en vivo. |
| `features/fletes/` | Tablero de pedidos para Admin/Bodeguero (tiempo real). |
| `features/dashboard/` | Panel del Admin: ventas, pedidos en vivo, obras y alertas. |
| `features/bodega/`, `features/field-report/` | ERP de obra (Bodeguero / Residente). |

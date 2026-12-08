# Tutorial completo · App ConstructX (Flutter)

Guía paso a paso para instalar, abrir y **probar toda la app** con los 4 roles. Cada paso dice **qué capturar** y **qué debes ver**. Los números corresponden a la base de datos de ejemplo recién creada (`npm run db:reset`).

> La app usa **el mismo servidor** que la página web. Lo que hagas en el teléfono aparece en la web al instante, y al revés. Puedes tener la app en una mano y la web abierta en la computadora para verlo.

---

## 0 · Lo que necesitas instalado

| Programa | Versión | Para qué |
|----------|---------|----------|
| Node.js | 18 o superior | El servidor (backend) |
| Flutter | 3.50 o superior (`flutter --version`) | La app |
| Android Studio | con un emulador creado (Device Manager → *Create device*) | Probar en Android |
| Google Chrome | cualquiera reciente | Probar la app en el navegador (lo más rápido) |

---

## 1 · Encender el servidor (una sola vez por sesión)

Terminal 1:

```bash
cd backend
cp .env.example .env      # solo la primera vez
npm install               # solo la primera vez
npm run db:reset          # deja la base con los datos de ejemplo (puedes repetirlo para empezar de cero)
npm start
```

Debe decir que la API está en `http://localhost:3000`. **Deja esta terminal abierta.**

---

## 2 · Abrir la app

Terminal 2:

```bash
cd mobile
flutter pub get           # solo la primera vez
```

Elige **una** opción:

| Dónde | Comando |
|-------|---------|
| **Navegador** (lo más rápido) | `flutter run -d chrome` |
| **Emulador Android** (ábrelo antes desde Android Studio) | `flutter run` |
| **Simulador iPhone** (solo en Mac) | `flutter run` |
| **Tu teléfono** (misma red Wi-Fi que la PC) | `flutter run --dart-define=API_URL=http://TU-IP:3000` |

**¿Cuál es TU-IP?** En Windows: `ipconfig` → "Dirección IPv4" (p. ej. `192.168.1.50`). En Mac/Linux: `ipconfig getifaddr en0` o `hostname -I`. El teléfono Android debe tener la *depuración USB* activada y estar conectado por cable la primera vez.

> 💡 En Chrome, para ver la app del tamaño de un teléfono: `F12` → icono de celular (Toggle device toolbar).

---

## 3 · Cuentas de prueba

Contraseña de **todas**: `ConstructX123!`

| Rol | Correo | Nombre | Al entrar ve |
|-----|--------|--------|--------------|
| Cliente | `cliente@constructx.mx` | Carlos Cliente | La tienda (pestañas Inicio · Catálogo · Carrito · Mi cuenta) |
| Cliente 2 | `maria@obrasgarza.mx` | María Garza | Igual que el cliente |
| Administrador | `admin@constructx.mx` | Ana Admin | Dashboard · Fletes · Reportes · Gestión · Cuenta |
| Bodeguero | `bodega@constructx.mx` | Bruno Bodega | Fletes · Inventario · Solicitudes · Cuenta |
| Residente de obra | `residente@constructx.mx` | Rita Residente | Campo · Solicitudes · Cuenta |

En la pantalla de acceso hay botones **Cliente / Admin / Bodega / Residente** que llenan el correo y la contraseña por ti.

### Qué hace cada rol

- **Cliente:** ve el catálogo con fotos y precios, arma su carrito, pide fletes de material a su obra, sigue el camión en vivo, ve su recibo y edita su perfil.
- **Bodeguero:** recibe los pedidos en vivo, los despacha con chofer y unidad, los marca entregados; registra entradas de proveedor y envíos a obra; aprueba o rechaza lo que pide el residente.
- **Residente de obra:** reporta el material que se usó y el avance de la obra **aunque no haya señal**; pide material a la bodega.
- **Administrador:** ve ventas, pedidos, alertas de merma, reportes con gráfica; cambia precios, oculta productos, da de alta empleados y desactiva cuentas; lee los mensajes de contacto.

### Datos de ejemplo que vas a usar

| Producto | Precio | Existencias | Mínimo |
|----------|--------|-------------|--------|
| Cemento gris CPC 30R | $245.00 / bulto | 330 | 120 |
| Varilla corrugada 3/8" | $168.00 / pieza | 660 | 200 |
| Malla electrosoldada 6x6 10/10 | $1,650.00 / pieza | **38** | 45 ← ya está bajo mínimo |
| Polín de pino 4x4" x 8 ft | $135.00 / pieza | **26** | 35 ← ya está bajo mínimo |

**Obra:** Torre Residencial Norte (Monterrey). **Fase Cimentación al 20 %**. Tarea *Cimientos*:

| Material | Presupuesto | Ya usado | % usado |
|----------|-------------|----------|---------|
| Cemento gris CPC 30R | 100 bultos | 30 | 30 % ← ya tiene alerta (30 % > 20 % + 5) |
| Varilla corrugada 3/8" | 400 piezas | 80 | 20 % |
| Arena de río | 30 m³ | 7 | 23.3 % |

**Costo del flete:** $450 + 3 % del subtotal. **Gratis** desde $25,000.

---

## 4 · El tour (≈ 25 minutos)

> Para ver el **tiempo real** necesitas dos sesiones a la vez. Lo más fácil: la app en el emulador o el teléfono, y la **página web** (`http://localhost:4200`, ver el README) o una segunda ventana de Chrome con la app (`flutter run -d chrome`) en la computadora.

### Parte A · Visitante (sin cuenta)

| # | Haz esto | Debes ver |
|---|----------|-----------|
| A1 | Abre la app | **Inicio** de la tienda: carrusel de fotos, beneficios ("Entrega en obra", "Pide sin señal"…), categorías y **Más vendidos**. Abajo: Inicio · Catálogo · Carrito · Cuenta |
| A2 | Toca el ícono de luna/sol arriba a la derecha | Cambia a **modo oscuro mate** (gris carbón, nunca negro puro) y de regreso |
| A3 | Pestaña **Catálogo** | "13 producto(s)" con foto, categoría, precio y "En existencia" |
| A4 | Toca la categoría **Acero** | 4 productos: varilla 3/8", varilla 1/2", malla electrosoldada y alambre recocido |
| A5 | Toca **Todo**, escribe `cemento gris` en el buscador y presiona **Enter** | "1 producto(s) para «cemento gris»" |
| A6 | Toca **Agregar** 3 veces | Aviso "Agregado al carrito" y un **1** en la pestaña Carrito (cuenta productos distintos) |
| A7 | Pestaña **Carrito** | 3 bultos · Subtotal **$735.00** · Flete estimado **$472.05** · Total **$1,207.05** · Recuadro **"Crea tu cuenta para hacer tu pedido"**. No hay botón de confirmar todavía |
| A8 | Cuenta → **Sobre nosotros**, **Preguntas frecuentes** y **Contacto** | Páginas informativas. En Contacto llena **Nombre** `Laura Prueba` · **Correo** `laura@ejemplo.mx` · **Asunto** *Cotización por volumen* · **Mensaje** `Necesito 2,000 blocks para el lunes` → **Enviar mensaje** → "¡Mensaje enviado!" (el admin lo verá en el paso E9) |

### Parte B · Cliente nuevo (registro desde el carrito)

| # | Haz esto | Debes ver |
|---|----------|-----------|
| B1 | Carrito → **Crear cuenta y continuar** | Formulario "Crea tu cuenta de cliente" |
| B2 | Captura: **Nombre** `Laura Obra Prueba` · **Empresa** `Construcciones LP` · **Correo** `laura@ejemplo.mx` · **Teléfono** `81 5555 0101` · **Dirección de entrega** `Calle Roble 123, Col. Centro, Monterrey` · **Contraseña** `ObraSegura2026` → **Crear cuenta** | Regresas **al carrito con tus 3 bultos**. Ahora aparece la cotización oficial del servidor (**$1,207.05**) y el botón **Confirmar pedido** |
| B3 | Prueba el error: cierra sesión y entra con `laura@ejemplo.mx` y contraseña `incorrecta` | Mensaje rojo **"Credenciales inválidas"**. Vuelve a entrar con `ObraSegura2026` |
| B4 | *(Antes de confirmar)* en la otra pantalla entra como **bodega@constructx.mx** y quédate en **Fletes** | Arriba dice **"En vivo"** (verde) |
| B5 | En la app del cliente: **Confirmar pedido** | "¡Listo! Tu flete está en preparación" con **Folio** de 8 letras/números, total **$1,207.05** |
| B6 | Mira la pantalla de la bodega **sin recargar** | Aviso **"Nuevo pedido de flete · Laura Obra Prueba · $1,207.05"** y la tarjeta con la etiqueta **Nuevo** |
| B7 | Revisa el recibo | Sin SMTP configurado se guarda en `backend/correos/recibo-<folio>.html`; ábrelo en el navegador |
| B8 | Cliente: **Seguir mi pedido** | Línea de seguimiento: **Recibido** ● — En ruta — Entregado |

### Parte C · Bodeguero

| # | Haz esto | Debes ver |
|---|----------|-----------|
| C1 | Fletes → en el pedido de Laura toca **Despachar** | Diálogo con **Chofer** (`Jorge Ramírez`), **Unidad** (`Torton NL-4521`) y **Entrega estimada** (mañana). Cámbialos si quieres |
| C2 | **Salida a ruta** | El pedido pasa a la pestaña **En ruta (1)** |
| C3 | Mira la app del cliente **sin recargar** | Estado **En ruta** y tarjeta "Chofer: Jorge Ramírez · Torton NL-4521 · Entrega estimada …" |
| C4 | Bodega: filtro **En ruta** → **Marcar entregado** | Pasa a **Entregados**. El cliente ve **Entregado** con fecha y hora |
| C5 | Pestaña **Inventario** | Etiqueta roja **"2 bajo mínimo"**. Malla (38, mín. 45) y Polín (26, mín. 35) dicen **Reordenar**. El cemento muestra **327** (330 − 3 del pedido) |
| C6 | **Entrada / Envío** → *Entrada de proveedor* · Material **Malla electrosoldada** · Cantidad `20` → **Registrar entrada** | "Entrada registrada". Malla sube a **58** y ya no dice Reordenar |
| C7 | **Entrada / Envío** → *Envío a obra* · Material **Cemento** · Obra **Torre Residencial Norte** · Cantidad `5000` → **Autorizar envío** | Error en rojo **"Stock insuficiente en inventario central"**. La hoja no se cierra y no se descuenta nada |
| C8 | Toca la tarjeta del **Polín** | Diálogo "Punto de reorden": cambia el mínimo a `20` → Guardar. Ya no aparece como bajo |
| C9 | Pestaña **Solicitudes** | Solicitudes de la obra con "Stock en bodega" en verde (alcanza) o rojo (no alcanza) |

### Parte D · Residente de obra (incluye modo SIN SEÑAL)

| # | Haz esto | Debes ver |
|---|----------|-----------|
| D1 | Entra como `residente@constructx.mx` | **Reporte de campo** · Torre Residencial Norte · Fase **Cimentación** · Tarea **Cimientos**, con los 3 materiales y sus barras |
| D2 | **Quita la señal**: en el teléfono/emulador activa **modo avión**; en Chrome `F12` → pestaña *Network* → *Offline* | — |
| D3 | En **Varilla corrugada 3/8"** escribe `40` | La barra sube a **30.0 %** y aparece el aviso **"2 material(es) superarían el avance + 5 %. Se notificará al Administrador como posible merma."** (120 de 400 = 30 % y el avance es 20 %) |
| D4 | **Enviar reporte** | **"Guardado sin conexión · 1 registro(s) se enviarán solos al recuperar la señal"** y un **1** rojo en la pestaña Cuenta |
| D5 | Pestaña **Cuenta** | "1 operación(es) sin enviar" |
| D6 | **Regresa la señal** (quita modo avión / *No throttling*) | En segundos cambia a **"Todo sincronizado"** (o toca **Sincronizar**). El consumo se envió **una sola vez**: Varilla queda en 120 / 400 |
| D7 | **Ahora ve al admin y haz E1–E2** (verás la alerta de la varilla). Luego regresa: Campo → mueve el **Avance real** a `30 %` → **Enviar reporte** | "Reporte enviado". Con 30 % de avance, cemento y varilla (30 %) ya no superan 30 + 5 → **las alertas se resuelven solas** y desaparecen del dashboard |
| D8 | Pestaña **Solicitudes** → **Pedir material** → Obra **Torre Residencial Norte** · Material **Cemento gris CPC 30R** · Cantidad `50` · Notas `Para el firme del lunes` → **Enviar solicitud a bodega** | Aparece como **Pendiente**. La bodega la recibe **en vivo** |
| D9 | En la bodega: Solicitudes → **Aprobar y enviar** | La residente la ve **Aprobada** en vivo; el cemento en inventario baja 50 (327 → **277**) |
| D10 | Pide otra: Cemento `9999` · Bodega: **Aprobar** está desactivado (no alcanza) → **Rechazar** con motivo `No hay tanto, pide en dos partes` | La residente ve **Rechazada · Motivo: No hay tanto, pide en dos partes** |

### Parte E · Administrador

| # | Haz esto | Debes ver |
|---|----------|-----------|
| E1 | Entra como `admin@constructx.mx` | **Panel de control**: Ventas del mes, Fletes pendientes, Avance de obra, Alertas de merma; tarjetas de stock bajo, solicitudes y mensajes sin leer |
| E2 | Baja a **Alertas de desviación** | **"Posible merma o robo en Cimientos: Varilla corrugada 3/8"** · Consumo 30.0 % · Avance 20.0 % · **Desviación +10.0 %** (la regla: Consumo % > Avance % + 5). Toca **Marcar revisada** |
| E3 | Pestaña **Reportes** | Totales y **gráfica de barras** de ventas. Cambia entre **7 / 14 / 30 días**; toca una barra para ver su valor; botón para verlo como tabla |
| E4 | **Gestión → Productos y precios** → toca el precio del **Cemento** ($245.00 ✎) → `259.90` → Guardar | "Precio actualizado". En la tienda (o la web) el cemento ya cuesta **$259.90** |
| E5 | En la misma lista apaga el interruptor **En tienda** del **Polín** | Desaparece del catálogo de los clientes. Vuelve a encenderlo |
| E6 | **Nuevo producto**: SKU `CLA-4` · Nombre `Clavo para madera 4"` · Categoría `Madera y cimbra` · Unidad `kg` · Precio `38` → Crear | "Producto creado (stock 0)". La bodega le da entrada para venderlo |
| E7 | **Gestión → Usuarios** → pestaña *Clientes* → **Desactivar** a María Garza | Queda en gris. Si intentas entrar como `maria@obrasgarza.mx` → **no puede entrar**. Vuelve a **Reactivar** |
| E8 | **Usuarios → Empleado** (botón) → **Nombre** `Pedro Almacén` · **Correo** `pedro@constructx.mx` · **Rol** *Bodeguero* · **Contraseña inicial** `Bodega2026!` → **Crear cuenta** | Aparece en *Equipo interno*. Puede entrar y solo ve el panel de bodega |
| E9 | **Gestión → Mensajes de contacto** | El mensaje de Laura del paso A8 → **Marcar como leído** |
| E10 | Intenta abrir una pantalla que no es tuya: entra como **bodega** y en el navegador escribe la dirección `#/panel/usuarios` | Te regresa a **Pedidos de flete**: cada rol solo ve lo suyo |

### Parte F · Cliente: cierre de sesión y extras

| # | Haz esto | Debes ver |
|---|----------|-----------|
| F1 | Entra como `cliente@constructx.mx` → **Mi cuenta** | Sus pedidos con estado, total y "El estado se actualiza automáticamente" |
| F2 | Abre un pedido entregado → **Volver a pedir** | Te lleva al carrito con los mismos productos |
| F3 | Mi cuenta → **Cerrar sesión** → pestaña Carrito | **"Tu carrito está vacío"** (el carrito se borra al salir, nadie más ve lo que llevabas) |
| F4 | **Flete gratis**: entra de nuevo → Catálogo → toca la foto de la **Malla electrosoldada** → con el botón **+** pon `16` → **Agregar · $26,400.00** → Carrito | Subtotal **$26,400.00** · Flete **Gratis** (desde $25,000). Con 15 mallas ($24,750) el flete sería $1,192.50 |
| F5 | Mi cuenta → **Mi perfil** → cambia el teléfono a `81 2222 3333` → **Guardar cambios** | "Perfil actualizado". En *Cambiar contraseña* puedes poner una nueva (mínimo 8 caracteres) |

✅ Si todo lo anterior se vio así, la app funciona completa.

---

## 5 · Pruebas automáticas (sin hacer clics)

Desde `mobile/`:

```bash
flutter analyze                 # 1) Análisis del código → "No issues found!"
flutter test                    # 2) 54 pruebas de lógica y de pantallas (sin servidor)
tool/test_integracion.sh        # 3) 8 pruebas contra el SERVIDOR REAL (base temporal)
tool/test_recorrido_web.sh      # 4) El tour de arriba hecho por un robot: 19 pasos, 4 roles a la vez
```

La 4) compila la app para navegador, levanta el servidor con una base temporal y la maneja con clics en 4 ventanas de teléfono a la vez. Requiere una sola vez:

```bash
cd ../e2e
npm install
npm run instalar-navegador
```

Resultado esperado:

```
✅ 1. Bodega inicia sesión y ve su panel "Pedidos de flete" con 3 pestañas
✅ 2. Bodega: indicador "En vivo" (Socket.io conectado)
…
✅ 18. Admin recibe la ALERTA NARANJA de merma (consumo > avance + 5%)
✅ 19. Ninguna ventana tuvo errores de JavaScript
```

Con `CONSERVAR=1 tool/test_recorrido_web.sh` se guardan las capturas de cada paso (la ruta se imprime al final).

---

## 6 · Si algo falla

| Síntoma | Causa y solución |
|---------|------------------|
| "No hay conexión con el servidor." al entrar | El backend no está corriendo (`npm start` en `backend/`) o la app apunta a otra dirección. En teléfono físico usa `--dart-define=API_URL=http://TU-IP:3000` y la misma red Wi-Fi |
| En el teléfono no conecta pero en la PC sí | El firewall de Windows bloquea el puerto 3000: permite Node.js en redes privadas |
| Dice "Reconectando…" en vez de "En vivo" | El tiempo real se reconecta solo; si persiste, revisa que el backend siga encendido |
| No se ven las fotos | Las fotos vienen de internet (LoremFlickr / Picsum). Sin internet se ve una ilustración en su lugar |
| Quieres empezar de cero | `cd backend && npm run db:reset` y vuelve a abrir la app (en la app: Cuenta → Cerrar sesión) |
| `flutter` dice que la versión es vieja | `flutter upgrade` (se necesita 3.50 o superior) |

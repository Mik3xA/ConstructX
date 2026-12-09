# Guía fácil de ConstructX 🏗️

Esta guía es para **cualquier persona**, sepa o no de computadoras.
Sigue los pasos **en orden**, uno por uno. En cada paso te decimos:

- 👉 **qué tocar**
- ✏️ **qué escribir** (cópialo tal cual)
- ✅ **qué debe aparecer** (si aparece, ¡vas bien!)

> 💬 **¿Qué es ConstructX?** Es una tienda de material de construcción (cemento, varilla, block…).
> Los **clientes** piden material y se lo llevan en camión a su obra.
> Los **trabajadores** de la empresa preparan los pedidos, cuidan el almacén y vigilan que no se pierda material.

> 📲 **¿La quieres en tu iPhone?** Si ya está publicada en internet, ábrela en **Safari** → toca **Compartir** (cuadrito con flecha) → **Agregar a pantalla de inicio** → **Agregar**. Versión con dibujos de esta guía: `/guia.html` dentro de la app publicada. Cómo publicarla gratis: [`publicar_gratis.md`](publicar_gratis.md).

---

## Parte 1 · Encender todo (lo hace quien instala, una sola vez)

Necesitas **dos ventanas de terminal** abiertas al mismo tiempo.

### Ventana 1: el "cerebro" (servidor)

✏️ Escribe esto, una línea a la vez, y presiona **Enter** después de cada una:

```bash
cd ~/Documents/ConstructX/ConstructX/backend
npm install
npm run db:reset
npm start
```

✅ Debe decir: **"ConstructX API escuchando en http://localhost:3000/api"**.
⚠️ **No cierres esta ventana.** Si la cierras, la app deja de funcionar.

### Ventana 2: la app

✏️ Abre otra ventana de terminal y escribe:

```bash
cd ~/Documents/ConstructX/ConstructX/mobile
flutter pub get
flutter run -d chrome
```

✅ Se abre **Google Chrome** con la tienda ConstructX (la primera vez tarda 1 o 2 minutos).

> 📱 Para verla como en un celular: presiona **F12** y toca el dibujito de un **celular** arriba a la izquierda.

> ❗ Si dice **"requires SDK version ^3.14.0"**, tu Flutter es viejo. Escribe `flutter upgrade`, espera a que termine y repite los comandos de la Ventana 2.

---

## Parte 2 · ¿Quién es quién?

En ConstructX hay **4 tipos de persona**. Cada una ve cosas distintas.

| Persona | ¿Qué hace? | Correo para entrar |
|---------|-----------|--------------------|
| 🧑 **Cliente** | Compra material y lo recibe en su obra | `cliente@constructx.mx` |
| 📦 **Bodeguero** | Prepara los pedidos y manda el camión. Cuida el almacén | `bodega@constructx.mx` |
| 👷 **Residente de obra** | Trabaja en la construcción. Anota cuánto material se usó | `residente@constructx.mx` |
| 👩‍💼 **Administrador** | La jefa. Ve todo: ventas, precios, empleados y alertas | `admin@constructx.mx` |

🔑 **La contraseña de todos es:** `ConstructX123!`
(con **C** y **X** mayúsculas y el signo **!** al final)

> 💡 **Atajo:** en la pantalla para entrar hay botones que dicen **Cliente · Admin · Bodega · Residente**. Tócalos y se llenan solos el correo y la contraseña.

### Cómo cambiar de cuenta (siempre igual, 4 toques)

1. **Salir:** toca **Cuenta** o **Mi cuenta** (el último botón de abajo, a la derecha) → baja hasta el final → **Cerrar sesión** (en rojo). Si nadie había entrado, sáltalo.
2. **Ir a entrar:** toca **Cuenta** → botón naranja **Ingresar**.
3. **Elegir la persona:** abajo, en **CUENTAS DE PRUEBA**, toca **Cliente**, **Admin**, **Bodega** o **Residente**. El correo y la contraseña se llenan solos.
4. **Entrar:** toca **Entrar**.

### ¿Cómo sé con qué cuenta estoy?

Mira los botones de abajo:

| Botones de abajo | Eres |
|---|---|
| Inicio · Catálogo · Carrito · Mi cuenta | Cliente |
| Fletes · Inventario · Solicitudes · Cuenta | Bodega |
| Campo · Solicitudes · Cuenta | Residente |
| Dashboard · Fletes · Reportes · Gestión · Cuenta | Admin |

### Empezar de cero

Si ya hiciste las misiones (precios, stock y pedidos cambiados, o Sofía ya existe):

1. Entra como **Admin**.
2. **Gestión** → baja hasta el final → **Restablecer datos de demostración** → **Sí, restablecer**.
3. ✅ "Sesión cerrada · Se restablecieron los datos de demostración". Todas las pantallas abiertas se salen solas y el Cemento vuelve a **$245.00** y **330** bultos.

En tu computadora también puedes usar `npm run db:reset` (con el servidor apagado).

---

## Parte 3 · Misiones para probar todo

Haz las misiones **en orden**. Cada una dura de 2 a 5 minutos.

> 🪟 **Para ver cosas "en vivo"** (que aparecen solas sin recargar) necesitas **dos ventanas de la app** abiertas a la vez, una al lado de la otra.
> Para abrir la segunda: **copia la dirección** de arriba de Chrome (algo como `http://localhost:12345`), presiona **Ctrl + Shift + N** (ventana de incógnito) y **pega** la dirección. Cada ventana tiene su propia sesión.
> Llamaremos **Ventana A** a la primera y **Ventana B** a la de incógnito.
> Si alguna vez una ventana se queda con la sesión de otra persona, toca **Cerrar sesión** y entra de nuevo.

---

### 🎯 Misión 1 · Pasear por la tienda (sin cuenta)

| Paso | 👉 Haz esto | ✅ Debe pasar |
|------|------------|---------------|
| 1 | Abre la app y **no entres** con ninguna cuenta | Ves fotos grandes, "Compra por categoría" y "Más vendidos" |
| 2 | Toca el **sol / luna** de arriba a la derecha | La app se pone **oscura**. Tócalo otra vez para volver a clara |
| 3 | Toca **Catálogo** (abajo) | Dice **"13 producto(s)"** |
| 4 | Toca el botón **Acero** | Solo quedan **4** productos (varillas, malla y alambre) |
| 5 | Toca **Todo** | Vuelven los 13 |
| 6 | Toca la caja **"¿Qué necesitas para tu obra?"**, ✏️ escribe `cemento gris` y presiona **Enter** | Queda **1 producto**: Cemento gris CPC 30R a **$245.00** |
| 7 | Toca **Agregar** **3 veces** | Sale el aviso **"Agregado al carrito"** |
| 8 | Toca **Carrito** (abajo) | Dice **3 bulto**, Total estimado **$1,207.05**, y un recuadro: **"Crea tu cuenta para hacer tu pedido"** |

💡 **¿Por qué $1,207.05?** 3 bultos × $245 = $735. El camión (flete) cuesta $450 + un poquito ($22.05) = $472.05. **¡Si compras $25,000 o más, el camión es gratis!**

---

### 🎯 Misión 2 · Mandar un mensaje a la tienda

| Paso | 👉 Haz esto | ✏️ Escribe |
|------|------------|-----------|
| 1 | Toca **Cuenta** → **Contacto** | — |
| 2 | Campo **Nombre** | `Sofía Martínez` |
| 3 | Campo **Correo** | `sofia@ejemplo.mx` |
| 4 | Campo **Asunto** (toca y elige) | **Cotización por volumen** |
| 5 | Campo **Mensaje** | `Necesito 2,000 blocks para el lunes` |
| 6 | Toca **Enviar mensaje** | — |

✅ Debe decir **"¡Mensaje enviado!"**. (La jefa lo leerá en la Misión 8).

---

### 🎯 Misión 3 · Hacerte cliente y pedir material

Sigue con el carrito de la Misión 1 (3 bultos de cemento).

**Ventana B (la otra):** entra como **Bodeguero** (`bodega@constructx.mx`). Debe decir **"Pedidos de flete"** y arriba **"En vivo"** en verde. Déjala a la vista.

**Ventana A:**

| Paso | 👉 Haz esto | ✏️ Escribe |
|------|------------|-----------|
| 1 | Toca **Carrito** → **Crear cuenta y continuar** | — |
| 2 | Campo **Nombre** | `Sofía Martínez` |
| 3 | Campo **Empresa (opcional)** | `Remodelaciones SM` |
| 4 | Campo **Correo** | `sofia@ejemplo.mx` |
| 5 | Campo **Teléfono** | `81 4444 2020` |
| 6 | Campo **Dirección de entrega** | `Av. Las Torres 450, Col. Contry, Monterrey` |
| 7 | Campo **Contraseña (mín. 8 caracteres)** | `Remodela2026` |
| 8 | Toca **Crear cuenta** | — |

✅ Regresas al carrito **con tus 3 bultos** y ahora hay un botón **Confirmar pedido**.

| Paso | 👉 Haz esto | ✅ Debe pasar |
|------|------------|---------------|
| 9 | Toca **Confirmar pedido** | Dice **"¡Listo! Tu flete está en preparación"** y un **Folio** (8 letras y números, por ejemplo `E3EDF151`). Anótalo ✍️ |
| 10 | Mira la **Ventana B** (bodega) **sin tocar nada** | Aparece solo el aviso **"Nuevo pedido de flete · Sofía Martínez · $1,207.05"** 🎉 |
| 11 | En la Ventana A toca **Seguir mi pedido** | Una línea con 3 pasos: **Recibido** ● — En ruta — Entregado |

🧾 **El recibo:** se guarda como archivo en `backend/correos/`. Ábrelo con doble clic y se ve en el navegador.

---

### 🎯 Misión 4 · Probar una contraseña equivocada

| Paso | 👉 Haz esto | ✏️ Escribe |
|------|------------|-----------|
| 1 | Ventana A: **Mi cuenta** → **Cerrar sesión** | — |
| 2 | **Cuenta** → **Ingresar** → **Correo** | `sofia@ejemplo.mx` |
| 3 | **Contraseña** (a propósito mal) | `incorrecta` |
| 4 | Toca **Entrar** | — |

✅ Sale en rojo **"Credenciales inválidas"**. Ahora escribe la correcta, `Remodela2026`, y entra.

---

### 🎯 Misión 5 · Ser bodeguero: mandar el camión

**Ventana B** (bodega):

| Paso | 👉 Haz esto | ✅ Debe pasar |
|------|------------|---------------|
| 1 | En el pedido de **Sofía Martínez** toca **Despachar** | Se abre una ventanita |
| 2 | Revisa: **Chofer** = `Jorge Ramírez`, **Unidad** = `Torton NL-4521`, **Entrega estimada** = mañana | (Puedes cambiarlos tocando cada uno) |
| 3 | Toca **Salida a ruta** | El pedido se mueve a la pestañita **"En ruta (1)"** |
| 4 | Mira la **Ventana A** (Sofía) sin tocar nada | Ahora dice **En ruta** y **"Chofer: Jorge Ramírez · Torton NL-4521"** 🚚 |
| 5 | Ventana B: toca **En ruta (1)** → **Marcar entregado** | Pasa a **Entregados** |
| 6 | Mira la Ventana A | Dice **Entregado** con la fecha y la hora ✅ |

---

### 🎯 Misión 6 · Ser bodeguero: el almacén

**Ventana B** → toca **Inventario** (abajo).

| Paso | 👉 Haz esto | ✏️ Escribe / ✅ Debe pasar |
|------|------------|---------------------------|
| 1 | Mira arriba | ✅ Etiqueta roja **"2 bajo mínimo"**. La **Malla** (38) y el **Polín** (26) dicen **Reordenar** (queda poco) |
| 2 | Busca el **Cemento** | ✅ Dice **327** (antes había 330; Sofía se llevó 3) |
| 3 | Toca **Entrada / Envío** → elige **Entrada de proveedor** | (Llegó un camión del proveedor) |
| 4 | Campo **Material** | Elige **Malla electrosoldada 6x6 10/10** |
| 5 | Campo **Cantidad** | ✏️ `20` |
| 6 | Toca **Registrar entrada** | ✅ "Entrada registrada". La malla sube a **58** y ya no dice Reordenar |
| 7 | Otra vez **Entrada / Envío** → **Envío a obra** | (Mandar material a la construcción) |
| 8 | **Material** = **Cemento gris CPC 30R** · **Obra destino** = **Torre Residencial Norte** · **Cantidad** | ✏️ `5000` (¡a propósito demasiado!) |
| 9 | Toca **Autorizar envío** | ✅ Sale en rojo **"Stock insuficiente en inventario central"**. No se pierde nada 👍. Cierra la ventanita |
| 10 | Toca la tarjeta del **Polín** | Se abre "Punto de reorden" |
| 11 | Campo del mínimo | ✏️ `20` → **Guardar** ✅ El Polín ya no dice Reordenar |

---

### 🎯 Misión 7 · Ser residente de obra (¡incluso sin internet!)

**Con internet**, cambia la **Ventana A** a **Residente** (Cerrar sesión → Cuenta → Ingresar → botón **Residente** → Entrar). Así la app guarda la obra en el teléfono.

✅ Ves **"Reporte de campo"**, la obra **Torre Residencial Norte**, la fase **Cimentación** y la tarea **Cimientos**, con 3 materiales y barritas de colores.

**Primero, quita el internet a propósito** 📵:
- En el **celular**: activa el **modo avión**.
- En **Chrome**: presiona **F12** → pestaña **Network** → donde dice **No throttling** elige **Offline**.

| Paso | 👉 Haz esto | ✏️ Escribe / ✅ Debe pasar |
|------|------------|---------------------------|
| 1 | En la cajita de **Varilla corrugada 3/8"** | ✏️ `40` |
| 2 | Mira | ✅ La barra sube a **30.0 %** y sale un aviso rojo: **"2 material(es) superarían el avance + 5 %…"** (se está usando más material del que avanzó la obra) |
| 3 | Toca **Enviar reporte** | ✅ **"Guardado sin conexión"**, un **1** rojo en **Cuenta** y arriba una franja amarilla: **"Sin señal… 1 registro(s) esperando señal"** |
| 3b | Sin internet, **cierra la app por completo** y vuelve a abrirla desde su ícono | ✅ Abre normal (ya no sale "Se perdió la conexión"): la obra y la franja amarilla siguen ahí |
| 4 | **Regresa el internet** (quita modo avión / elige **No throttling**) | ✅ En unos segundos la franja se va sola y en **Cuenta** dice **"Todo sincronizado"**. El reporte llega **una sola vez** |

> Si sin internet sale "No hay conexión": abre la app una vez **con** internet y espera 10 segundos (ahí se guarda en el teléfono). Si la agregaste a la pantalla de inicio antes de esta versión, bórrala y agrégala otra vez.

**Ahora pide material a la bodega:**

| Paso | 👉 Haz esto | ✏️ Escribe |
|------|------------|-----------|
| 5 | Toca **Solicitudes** → **Pedir material** | — |
| 6 | Campo **Obra** | Elige **Torre Residencial Norte** |
| 7 | Campo **Material** | Elige **Cemento gris CPC 30R (bulto)** |
| 8 | Campo **Cantidad** | `50` |
| 9 | Campo **Notas (opcional)** | `Para el firme del lunes` |
| 10 | Toca **Enviar solicitud a bodega** | ✅ Aparece como **Pendiente** |
| 11 | En la **Ventana B** (bodega) → **Solicitudes** → **Aprobar y enviar** | ✅ En la Ventana A cambia sola a **Aprobada** |

**Prueba un "no":**

| Paso | 👉 Haz esto | ✏️ Escribe |
|------|------------|-----------|
| 12 | Residente: **Pedir material** → Cemento → **Cantidad** | `9999` → **Enviar solicitud a bodega** |
| 13 | Bodega: el botón **Aprobar** está **gris** (no alcanza). Toca **Rechazar** → **Motivo del rechazo** | `No hay tanto, pide en dos partes` → **Rechazar** |
| 14 | Mira la Ventana A (residente) | ✅ **Rechazada · Motivo: No hay tanto, pide en dos partes** |

---

### 🎯 Misión 8 · Ser la administradora (la jefa)

En la **Ventana B**: **Cuenta** → **Cerrar sesión** → entra como **Admin** (`admin@constructx.mx`).

| Paso | 👉 Haz esto | ✏️ Escribe / ✅ Debe pasar |
|------|------------|---------------------------|
| 1 | Mira el **Panel de control** | ✅ Ventas del mes, fletes pendientes, avance de obra y **Alertas de merma** |
| 2 | Baja hasta **Alertas de desviación** | ✅ 🟠 **"Posible merma o robo en Cimientos: Varilla corrugada 3/8""** con **Desviación +10.0 %**. (Es por las 40 varillas de la Misión 7) |
| 3 | Toca **Marcar revisada** | ✅ La alerta queda revisada |
| 4 | Toca **Reportes** | ✅ Una **gráfica** de ventas. Toca **7 / 14 / 30 días** y toca una barra para ver su valor |
| 5 | **Gestión** → **Productos y precios** → toca el precio del **Cemento** (**$245.00 ✎**) | ✏️ `259.90` → **Guardar** ✅ "Precio actualizado" |
| 6 | Apaga el interruptor **En tienda** del **Polín** | ✅ Ya no aparece en la tienda. **Vuelve a encenderlo** |
| 7 | Toca **Nuevo producto** | ✏️ **SKU** `CLA-4` · **Nombre** `Clavo para madera 4"` · **Categoría** *Madera y cimbra* · **Unidad** `kg` · **Precio (MXN)** `38` · **URL de foto** (déjalo vacío) → **Crear** |
| 8 | **Gestión** → **Usuarios** → pestaña **Clientes** → en **María Garza** toca **Desactivar** | ✅ María queda en gris y **ya no puede entrar**. Toca **Reactivar** para devolverle el acceso |
| 9 | Toca el botón **Empleado** | ✏️ **Nombre** `Pedro Almacén` · **Correo** `pedro@constructx.mx` · **Rol** *Bodeguero* · **Contraseña inicial** `Bodega2026!` → **Crear cuenta** |
| 10 | **Gestión** → **Mensajes de contacto** | ✅ Está el mensaje de **Sofía Martínez** (Misión 2). Toca **Marcar como leído** |

**Bonus:** sal y entra como `pedro@constructx.mx` con `Bodega2026!` ✅ Ve **solo** lo de bodega.

---

### 🎯 Misión 9 · Que la alerta se arregle sola

1. Ventana A (residente) → **Campo**.
2. 👉 Mueve la barrita **AVANCE REAL** hasta **30 %**.
3. 👉 Toca **Enviar reporte**. ✅ "Reporte enviado".
4. Ventana B (admin): toca **Dashboard**. ✅ Las alertas **desaparecen solas**, porque ahora la obra avanzó lo mismo que el material usado.

---

### 🎯 Misión 10 · El cliente: perfil, carrito y camión gratis

Ventana A: cierra sesión y entra como **Cliente** (`cliente@constructx.mx`).

| Paso | 👉 Haz esto | ✏️ Escribe / ✅ Debe pasar |
|------|------------|---------------------------|
| 1 | Toca **Mi cuenta** | ✅ Sus pedidos con su estado |
| 2 | Abre un pedido **Entregado** → **Volver a pedir** | ✅ Te lleva al carrito con lo mismo |
| 3 | **Mi cuenta** → **Mi perfil** → **Teléfono** | ✏️ `81 2222 3333` → **Guardar cambios** ✅ "Perfil actualizado" |
| 4 | En **Cambiar contraseña**: **Contraseña actual** y **Nueva contraseña (mín. 8)** | ✏️ `ConstructX123!` y `NuevaClave2026` → **Actualizar contraseña**. (Recuerda que ahora entra con la nueva) |
| 5 | **Catálogo** → toca la foto de la **Malla electrosoldada** → toca **+** hasta que diga **16** → **Agregar** | — |
| 6 | Toca **Carrito** | ✅ Subtotal de más de $25,000 y **Flete: Gratis** 🎁 |
| 7 | **Mi cuenta** → **Cerrar sesión** → toca **Carrito** | ✅ **"Tu carrito está vacío"**: al salir se borra, para que nadie más vea tus compras |

---

## 🏁 ¡Terminaste!

Si todo lo marcado con ✅ apareció, **ConstructX funciona completo**. 🎉

¿Quieres empezar otra vez desde cero? En la Ventana 1 presiona **Ctrl + C** y escribe:

```bash
npm run db:reset
npm start
```

---

## 🆘 Si algo no sale

| Lo que ves | Qué hacer |
|------------|-----------|
| **"No hay conexión con el servidor."** | La Ventana 1 (servidor) está cerrada o apagada. Vuelve a hacer la Parte 1 |
| **"requires SDK version ^3.14.0"** | Escribe `flutter upgrade` y vuelve a intentar |
| Dice **"Reconectando…"** en vez de **"En vivo"** | Espera unos segundos. Si sigue, revisa que la Ventana 1 siga encendida |
| No se ven las fotos | Las fotos vienen de internet. Sin internet se ve un dibujito en su lugar |
| **"Credenciales inválidas"** | Revisa el correo y la contraseña: `ConstructX123!` lleva mayúsculas y el **!** |
| Un botón no responde | Desliza el aviso negro de abajo hacia un lado para quitarlo, o sube la pantalla |
| **"El email ya está registrado"** al crear a Sofía | Sofía quedó de una prueba anterior: haz **Empezar de cero** (Parte 2) y repite desde la misión 1 |
| **"Se restablecieron los datos de demostración"** | Alguien tocó Restablecer. Vuelve a entrar con un botón de cuenta de prueba |
| Algo raro y no sabes qué | Cierra sesión, vuelve a entrar. Si sigue: Ctrl + C en las dos ventanas y repite la Parte 1 |

# Publicar ConstructX gratis y usarlo como app en el iPhone

Resultado: un enlace como `https://constructx.netlify.app` que en el iPhone se **agrega a la pantalla de inicio** y se abre como una app (con su ícono, a pantalla completa). Sin App Store y sin pagar.

```
 iPhone / Android / PC                 Netlify (gratis)                  Render (gratis)
 ┌──────────────────┐   abre la app   ┌──────────────────┐   pide datos   ┌────────────────────────┐
 │ Ícono ConstructX │ ──────────────► │ App Flutter (web)│ ─────────────► │ Servidor Node + SQLite │
 │ en pantalla      │                 │ netlify.toml     │ ◄── en vivo ── │ + Socket.io            │
 └──────────────────┘                 └──────────────────┘                │ render.yaml            │
                                                                          └────────────────────────┘
```

**¿Por qué dos servicios?** Netlify solo guarda páginas (la app). El servidor necesita estar encendido, tener base de datos y tiempo real; eso lo hace Render.

## ¿Y las otras opciones?

| Opción | ¿Gratis? | Comentario |
|--------|----------|------------|
| **App web instalable (PWA) en Netlify** ✅ | Sí | La que usamos. Funciona en iPhone, Android y PC |
| App nativa en App Store | No | Apple cobra US$99 al año y se necesita una Mac |
| Instalar desde Xcode sin pagar | Casi | Necesita Mac y la app deja de abrir a los 7 días |
| Extensión de navegador | — | En iPhone las extensiones de Safari también van por la App Store; no sirve para esto |

---

## Paso 1 · El servidor en Render (10 minutos)

1. Entra a **https://render.com** y crea una cuenta gratis con tu GitHub.
2. Arriba: **New +** → **Blueprint**.
3. Conecta tu GitHub y elige el repositorio **ConstructX** y la rama **`claude/wonderful-hamilton-qvvqu3`** (o `main` si ya la uniste).
4. Render lee el archivo `render.yaml` y muestra el servicio **constructx-api** en plan **Free**. Toca **Apply** / **Deploy Blueprint**.
5. Espera a que diga **Live** (3–5 minutos). Copia su dirección, algo como `https://constructx-api.onrender.com` (si el nombre está ocupado, Render le agrega letras).
6. Pruébala en el navegador agregando `/api/health` al final: debe mostrar `{"status":"ok",...}`.

Ya viene configurado: modo producción, una clave secreta propia (`JWT_SECRET`) y permiso para que la app de Netlify lo use (`CORS_ORIGIN=https://*.netlify.app`).

> ⚠️ **Plan gratis de Render**
> - Si nadie lo usa en 15 minutos **se duerme**. La siguiente persona espera ~1 minuto: la app lo despierta sola y, si tarda, muestra "está despertando: espera un minuto y toca Reintentar".
> - Su disco no es permanente: al dormirse o redesplegar, **los datos vuelven a los de ejemplo** (las mismas cuentas de prueba). Perfecto para demostraciones; para guardar datos reales se necesita un plan con disco.

## Paso 2 · La app en Netlify (10 minutos)

1. Entra a **https://app.netlify.com** y crea una cuenta gratis con tu GitHub.
2. **Add new project** (o *Add new site*) → **Import an existing project** → **GitHub** → elige **ConstructX**.
3. **Branch to deploy:** `claude/wonderful-hamilton-qvvqu3` (o `main`). Lo demás lo toma de `netlify.toml` — no cambies nada.
4. En **Environment variables** agrega:
   - **Key:** `API_URL`
   - **Value:** la dirección de Render del paso 1, p. ej. `https://constructx-api.onrender.com`
5. Toca **Deploy**. La **primera vez tarda 5–10 minutos** porque descarga Flutter; las siguientes, menos.
6. Cuando diga **Published**, abre la dirección (p. ej. `https://constructx-123.netlify.app`). Puedes cambiarla en **Site configuration → Change site name**, p. ej. `constructx-tuobra`.

> Si olvidaste `API_URL`, el despliegue falla con el mensaje *"Falta la variable API_URL en Netlify"*. Agrégala en **Site configuration → Environment variables** y toca **Deploys → Trigger deploy**.

## Paso 3 · Ponerla en el iPhone 📱

1. Abre la dirección de Netlify en **Safari** (tiene que ser Safari).
2. Toca el botón **Compartir** (el cuadrito con flecha hacia arriba ⬆️).
3. Baja y toca **Agregar a pantalla de inicio** → **Agregar**.
4. Aparece el ícono naranja **CX · ConstructX**. Ábrelo: se ve a pantalla completa, sin barras de Safari. 🎉

**Android:** abre la dirección en **Chrome** → menú **⋮** → **Instalar app** (o *Agregar a pantalla principal*).
**Computadora:** en Chrome aparece un ícono de **instalar** en la barra de direcciones.

## Paso 4 · Actualizar

Cada vez que se suben cambios a GitHub en esa rama, Netlify y Render se actualizan solos. En el iPhone basta con cerrar y abrir la app.

## Si algo falla

| Problema | Solución |
|----------|----------|
| La app dice "No hay conexión con el servidor." | Revisa que `API_URL` en Netlify sea la dirección de Render **con https** y sin `/api` al final, y vuelve a desplegar |
| "El servidor tardó demasiado… está despertando" | Es normal tras 15 min sin uso: espera un minuto y toca **Reintentar** |
| Funciona en la PC pero el login falla desde tu dominio propio | Agrega tu dominio en Render → **Environment** → `CORS_ORIGIN` (separados por coma) |
| El despliegue de Netlify falla descargando Flutter | Vuelve a intentar (**Trigger deploy**). Para otra versión agrega la variable `FLUTTER_VERSION` |
| Quiero empezar con los datos de ejemplo | Render → tu servicio → **Manual Deploy** → *Deploy latest commit* |

## Para el equipo técnico

- `netlify.toml` → base `mobile/`, comando `tool/netlify_build.sh` (descarga Flutter 3.50.2 y compila con `--dart-define=API_URL`), publica `build/web`.
- `render.yaml` → `rootDir: backend`, `npm ci --omit=dev`, arranque `npm run db:init && npm start`, salud en `/api/health`.
- CORS acepta comodines de subdominio (`https://*.netlify.app`); localhost solo fuera de producción (`backend/src/config/cors.js`).
- Probado: compilación con el mismo script en un entorno sin Flutter, servidor en modo producción y el recorrido completo de 19 pasos (`tool/recorrido_web.js`) contra esa combinación.

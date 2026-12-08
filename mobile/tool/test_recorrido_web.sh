#!/usr/bin/env bash
# Recorrido completo de la APP FLUTTER real (compilada para web) contra el BACKEND REAL,
# operando la app con clics como lo haría una persona, con los 4 roles a la vez:
# cliente nuevo → pedido → bodega lo recibe en vivo y lo despacha → cliente lo ve en ruta →
# residente reporta sin señal → se sincroniza → admin recibe la alerta naranja.
#
# Usa una base de datos temporal (no toca tu dev.db). Requiere `cd e2e && npm install`
# y el navegador de Playwright (`cd e2e && npm run instalar-navegador`).
set -euo pipefail
cd "$(dirname "$0")/.."
RAIZ="$(cd .. && pwd)"
TMP="$(mktemp -d)"
export PUERTO_API="${PUERTO_API:-3400}" PUERTO_WEB="${PUERTO_WEB:-5400}"
export MAIL_DIR="$TMP/correos" CAPTURAS="${CAPTURAS:-$TMP/capturas}"

cleanup() { kill ${PID_API:-} ${PID_WEB:-} 2>/dev/null || true; [[ "${CONSERVAR:-}" == 1 ]] || rm -rf "$TMP"; }
trap cleanup EXIT

if [[ "${SIN_COMPILAR:-}" != 1 ]]; then
  echo "▶ Compilando la app Flutter para web (API en http://localhost:$PUERTO_API)…"
  flutter build web --no-web-resources-cdn --dart-define=API_URL="http://localhost:$PUERTO_API" >/dev/null
fi

echo "▶ Backend de prueba en http://localhost:$PUERTO_API (BD temporal)"
(
  cd "$RAIZ/backend"
  export PORT="$PUERTO_API" DB_PATH="$TMP/recorrido.db" ALERTA_INTERVALO_MIN=0 SMTP_HOST=
  node src/config/init-db.js --reset >/dev/null
  exec node server.js
) >"$TMP/backend.log" 2>&1 &
PID_API=$!

echo "▶ App en http://localhost:$PUERTO_WEB"
python3 -m http.server "$PUERTO_WEB" --directory build/web >"$TMP/web.log" 2>&1 &
PID_WEB=$!

for _ in $(seq 1 50); do
  curl -sf "http://localhost:$PUERTO_API/api/health" >/dev/null && curl -sf "http://localhost:$PUERTO_WEB/" >/dev/null && break
  sleep 0.2
done
curl -sf "http://localhost:$PUERTO_API/api/health" >/dev/null || { cat "$TMP/backend.log"; exit 1; }

NODE_PATH="$RAIZ/e2e/node_modules" node tool/recorrido_web.js

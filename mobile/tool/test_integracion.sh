#!/usr/bin/env bash
# Corre las pruebas de integración de la app Flutter contra el backend REAL.
# Levanta el backend en el puerto 3300 con una base de datos temporal (no toca tu dev.db).
set -euo pipefail
cd "$(dirname "$0")/.."
RAIZ="$(cd .. && pwd)"
TMP="$(mktemp -d)"
PUERTO="${PUERTO:-3300}"

cleanup() { [[ -n "${PID:-}" ]] && kill "$PID" 2>/dev/null || true; rm -rf "$TMP"; }
trap cleanup EXIT

echo "▶ Backend de prueba en http://localhost:$PUERTO (BD temporal)"
(
  cd "$RAIZ/backend"
  export PORT="$PUERTO" DB_PATH="$TMP/integracion.db" MAIL_DIR="$TMP/correos" ALERTA_INTERVALO_MIN=0 SMTP_HOST=
  node src/config/init-db.js --reset >/dev/null
  exec node server.js
) >"$TMP/backend.log" 2>&1 &
PID=$!

for _ in $(seq 1 50); do
  curl -sf "http://localhost:$PUERTO/api/health" >/dev/null && break
  sleep 0.2
done
curl -sf "http://localhost:$PUERTO/api/health" >/dev/null || { cat "$TMP/backend.log"; exit 1; }

flutter test test/integracion --dart-define=BACKEND_URL="http://localhost:$PUERTO" "$@"

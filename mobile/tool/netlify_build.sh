#!/usr/bin/env bash
# Compila la app Flutter para web en Netlify (lo llama netlify.toml).
# Netlify no trae Flutter: se descarga la versión fija FLUTTER_VERSION la primera vez.
#
# Variables de entorno (Netlify → Site configuration → Environment variables):
#   API_URL          (obligatoria) dirección del backend, p. ej. https://constructx-api.onrender.com
#   FLUTTER_VERSION  (opcional)    versión de Flutter; por defecto 3.50.2
set -euo pipefail
cd "$(dirname "$0")/.."

: "${API_URL:?Falta la variable API_URL en Netlify (la dirección del backend en Render, p. ej. https://constructx-api.onrender.com)}"
API_URL="${API_URL%/}"   # sin "/" final
API_URL="${API_URL%/api}" # sin "/api" final: la app lo agrega sola
FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.2}"

if ! command -v flutter >/dev/null 2>&1; then
  SDK="${NETLIFY_CACHE_DIR:-$HOME/.cache}/flutter-$FLUTTER_VERSION"
  if [[ ! -x "$SDK/bin/flutter" ]]; then
    echo "▶ Descargando Flutter $FLUTTER_VERSION…"
    rm -rf "$SDK"
    git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$SDK"
  fi
  export PATH="$SDK/bin:$PATH"
fi

flutter config --no-analytics >/dev/null
flutter --version
flutter pub get
echo "▶ Compilando con API_URL=$API_URL"
flutter build web --release --no-web-resources-cdn --no-wasm-dry-run --dart-define=API_URL="$API_URL"

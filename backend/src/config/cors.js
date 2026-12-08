/**
 * Orígenes permitidos para CORS (API y Socket.io).
 * - Los de CORS_ORIGIN (separados por coma). Acepta "*" como comodín de subdominio,
 *   p. ej. "https://*.netlify.app" (la app publicada en Netlify y sus vistas previas).
 * - En desarrollo, además, cualquier http://localhost:<puerto> o 127.0.0.1: el frontend Angular
 *   (4200), la app Flutter en web (puerto variable) y las pruebas.
 * Las apps móviles nativas no envían Origin, así que no les aplica.
 */
const { CORS_ORIGIN, NODE_ENV } = require('./env');

// Fuera de producción: localhost y la red de casa/oficina (para probar desde el teléfono por Wi-Fi).
const LOCAL = /^http:\/\/(localhost|127\.0\.0\.1|192\.168\.\d{1,3}\.\d{1,3}|10\.\d{1,3}\.\d{1,3}\.\d{1,3}|172\.(1[6-9]|2\d|3[01])\.\d{1,3}\.\d{1,3})(:\d+)?$/;

/** Convierte "https://*.netlify.app" en una expresión que solo acepta un subdominio (sin "/" ni ":"). */
function aPatron(origen) {
  const escapado = origen.replace(/\/+$/, '').replace(/[.+?^${}()|[\]\\]/g, '\\$&').replace(/\*/g, '[a-z0-9-]+');
  return new RegExp(`^${escapado}$`, 'i');
}

function crearValidador(lista, produccion) {
  const patrones = lista.split(',').map((o) => o.trim()).filter(Boolean).map(aPatron);
  return (origin) => !origin || patrones.some((p) => p.test(origin)) || (!produccion && LOCAL.test(origin));
}

const permitido = crearValidador(CORS_ORIGIN, NODE_ENV === 'production');

function origenPermitido(origin, cb) {
  return cb(null, permitido(origin));
}

module.exports = { origenPermitido, crearValidador };

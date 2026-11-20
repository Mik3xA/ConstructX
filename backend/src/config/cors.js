/**
 * Orígenes permitidos para CORS (API y Socket.io).
 * - Los de CORS_ORIGIN (separados por coma).
 * - En desarrollo, además, cualquier http://localhost:<puerto> o 127.0.0.1: el frontend Angular
 *   (4200), la app Flutter en web (puerto variable) y las pruebas.
 * Las apps móviles nativas no envían Origin, así que no les aplica.
 */
const { CORS_ORIGIN, NODE_ENV } = require('./env');

const lista = CORS_ORIGIN.split(',').map((o) => o.trim()).filter(Boolean);
const LOCAL = /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/;

function origenPermitido(origin, cb) {
  if (!origin || lista.includes(origin) || (NODE_ENV !== 'production' && LOCAL.test(origin))) return cb(null, true);
  return cb(null, false);
}

module.exports = { origenPermitido };

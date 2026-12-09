const { db } = require('../config/database');

/**
 * Restablece los DATOS DE DEMOSTRACIÓN: borra todo y vuelve a sembrar los valores iniciales
 * (precios, stock, productos, usuarios de prueba, obra y pedidos de ejemplo).
 * Sirve para repetir las misiones de la guía desde cero sin entrar al servidor.
 * Los usuarios se crean con ids nuevos, así que todas las sesiones abiertas se cierran.
 */
function restablecer() {
  const { sembrar } = require('../config/seed');
  const tablas = db
    .prepare("SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'")
    .all()
    .map((t) => t.name);
  db.pragma('foreign_keys = OFF');
  try {
    db.transaction(() => {
      for (const t of tablas) db.prepare(`DELETE FROM "${t}"`).run();
    })();
  } finally {
    db.pragma('foreign_keys = ON');
  }
  return sembrar();
}

module.exports = { restablecer };

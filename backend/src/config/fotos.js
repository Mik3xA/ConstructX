/**
 * Imágenes de los productos.
 *
 * Son ilustraciones propias de cada material (las genera mobile/tool/ilustraciones/dibujar.py)
 * y viajan dentro de cada app: Flutter en `assets/materiales/` y Angular en
 * `assets/materiales/productos/`. Por eso `imagen_url` guarda una ruta relativa
 * (`/materiales/<archivo>.png`) que cada cliente resuelve con su copia local: cargan al
 * instante, sin internet y siempre corresponden al material.
 *
 * Para usar una foto propia basta con poner una URL https en el producto desde el panel.
 */
const archivo = (sku) => sku.toLowerCase().replace(/[^a-z0-9]+/g, '-');

const urlFoto = (sku) => `/materiales/${archivo(sku)}.png`;

module.exports = { urlFoto, archivo };

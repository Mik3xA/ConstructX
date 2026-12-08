/**
 * Imágenes de banners y categorías: ilustraciones propias incluidas en la app
 * (src/assets/banners y src/assets/materiales/productos; se generan con
 * mobile/tool/ilustraciones/dibujar.py). No dependen de servicios de fotos externos.
 */
const banner = (n: string) => `assets/banners/${n}.png`;
const producto = (n: string) => `assets/materiales/productos/${n}.png`;

/** El servidor guarda `/materiales/<archivo>.png`: se resuelve con la copia local. */
export const resolverImagen = (url: string | null | undefined): string =>
  !url ? '' : url.startsWith('/materiales/') ? `assets/materiales/productos/${url.slice('/materiales/'.length)}` : url;

export const IMAGENES = {
  heroFletes: banner('hero-1'),
  heroCemento: banner('hero-2'),
  heroAcero: banner('hero-3'),
  camionesArena: banner('nosotros'),
  camionTierra: banner('nosotros'),
  revolvedora: banner('hero-1'),
  supervisor: banner('hero-3'),
  block: producto('blk-15'),
  ladrillo: producto('lad-rojo'),
  madera: producto('pol-4x4'),
  grava: producto('gra-m3'),
  arenaObra: producto('are-m3'),
};

/** Imagen representativa por categoría del catálogo. */
export const IMAGEN_CATEGORIA: Record<string, string> = {
  Cementantes: banner('cat-cementantes'),
  Acero: banner('cat-acero'),
  'Mampostería': banner('cat-mamposteria'),
  Agregados: banner('cat-agregados'),
  'Madera y cimbra': banner('cat-madera'),
};

/** Producto representativo de cada categoría (productos nuevos sin imagen). */
export const PRODUCTO_CATEGORIA: Record<string, string> = {
  Cementantes: producto('cem-50kg'),
  Acero: producto('var-3-8'),
  'Mampostería': producto('blk-15'),
  Agregados: producto('gra-m3'),
  'Madera y cimbra': producto('pol-4x4'),
};

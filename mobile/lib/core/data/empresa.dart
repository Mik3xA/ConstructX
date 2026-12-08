/// Datos de la empresa (los mismos de la tienda web).
class Empresa {
  static const nombre = 'ConstructX';
  static const lema = 'Todo el material para tu obra, entregado donde lo necesitas.';
  static const telefono = '81 1234 0000';
  static const whatsapp = '81 1234 0001';
  static const email = 'ventas@constructx.mx';
  static const direccion = 'Av. Industrial 1200, Parque Industrial, Monterrey, N.L.';
  static const horario = 'Lun a Vie 7:00–18:00 · Sáb 7:00–14:00';
  static const fundacion = 2012;
  static const zonas = [
    'Monterrey', 'San Pedro Garza García', 'San Nicolás', 'Guadalupe',
    'Apodaca', 'Escobedo', 'Santa Catarina', 'García',
  ];
  static const categorias = ['Cementantes', 'Acero', 'Mampostería', 'Agregados', 'Madera y cimbra'];
}

/// Ilustraciones propias que viajan dentro de la app (ver tool/ilustraciones/dibujar.py).
///
/// Una fuente que empieza con `asset:` se carga de los assets; cualquier otra es una URL.
class Fotos {
  static const _a = 'asset:assets';

  /// Nombre de archivo de un SKU: `VAR-3/8` → `var-3-8` (igual que backend/src/config/fotos.js).
  static String archivo(String sku) => sku.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');

  /// Ilustración del material por su SKU.
  static String deSku(String sku) => '$_a/materiales/${archivo(sku)}.png';

  /// El servidor guarda `/materiales/<archivo>.png`: se resuelve con la copia local.
  static String? resolver(String? url) {
    if (url == null || url.trim().isEmpty) return null;
    if (url.startsWith('/materiales/')) return '$_a$url';
    return url;
  }

  static const hero = ['$_a/banners/hero-1.png', '$_a/banners/hero-2.png', '$_a/banners/hero-3.png'];
  static const categoria = {
    'Cementantes': '$_a/banners/cat-cementantes.png',
    'Acero': '$_a/banners/cat-acero.png',
    'Mampostería': '$_a/banners/cat-mamposteria.png',
    'Agregados': '$_a/banners/cat-agregados.png',
    'Madera y cimbra': '$_a/banners/cat-madera.png',
  };

  /// Producto representativo de cada categoría (para productos nuevos sin imagen).
  static const deCategoria = {
    'Cementantes': '$_a/materiales/cem-50kg.png',
    'Acero': '$_a/materiales/var-3-8.png',
    'Mampostería': '$_a/materiales/blk-15.png',
    'Agregados': '$_a/materiales/gra-m3.png',
    'Madera y cimbra': '$_a/materiales/pol-4x4.png',
  };
  static const camion = '$_a/banners/nosotros.png';
}

class Pregunta {
  const Pregunta(this.tema, this.p, this.r);
  final String tema, p, r;
}

const preguntasFrecuentes = <Pregunta>[
  Pregunta('Pedidos', '¿Necesito una cuenta para comprar?', 'Puedes explorar el catálogo y armar tu carrito sin cuenta. Al confirmar te pedimos registrarte para guardar la dirección de tu obra, enviarte el recibo y que sigas tu flete.'),
  Pregunta('Pedidos', '¿Hay un pedido mínimo?', 'No hay mínimo. El costo del flete se calcula al instante y es gratis en pedidos desde \$25,000.'),
  Pregunta('Pedidos', '¿Puedo pedir sin internet?', 'Sí. Si confirmas sin conexión, el pedido se guarda en el teléfono y se envía solo al recuperar la señal (sin duplicarse).'),
  Pregunta('Entregas y fletes', '¿Cuánto cuesta el flete?', '\$450 más el 3% del valor de los materiales; gratis desde \$25,000. Siempre lo ves antes de confirmar.'),
  Pregunta('Entregas y fletes', '¿Cómo sigo mi flete?', 'En "Mi cuenta" ves el estado en tiempo real: Recibido, En ruta (con chofer y unidad) y Entregado.'),
  Pregunta('Pagos y facturación', '¿Cómo se paga?', 'Contra entrega: efectivo, transferencia o tarjeta con terminal.'),
  Pregunta('Pagos y facturación', '¿Los precios incluyen IVA?', 'Los precios se muestran sin IVA. Tu factura incluye el desglose.'),
  Pregunta('Productos', '¿Qué significa "Pocas piezas"?', 'Existencia limitada. Al confirmar, el sistema verifica el inventario en tiempo real.'),
  Pregunta('Productos', '¿Me ayudan a calcular material?', 'Sí, nuestros asesores te ayudan sin costo a cuantificar tu obra.'),
];

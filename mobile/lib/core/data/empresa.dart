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

/// Fotografías reales (Flickr por palabra clave, fijas con `lock`) con respaldo a Picsum.
class Fotos {
  static String flickr(String palabras, int lock, {int w = 1200, int h = 800}) =>
      'https://loremflickr.com/$w/$h/$palabras?lock=$lock';
  static String picsum(String semilla, {int w = 800, int h = 600}) =>
      'https://picsum.photos/seed/constructx-${Uri.encodeComponent(semilla)}/$w/$h';

  static final hero = [
    flickr('dump,truck,construction', 201, w: 1600, h: 900),
    flickr('cement,bags', 202, w: 1600, h: 900),
    flickr('rebar,construction,site', 203, w: 1600, h: 900),
  ];
  static final categoria = {
    'Cementantes': flickr('cement,bags,warehouse', 221, w: 900, h: 1100),
    'Acero': flickr('rebar,steel,bars', 222, w: 900, h: 1100),
    'Mampostería': flickr('bricks,wall,construction', 223, w: 900, h: 1100),
    'Agregados': flickr('gravel,sand,pile', 224, w: 900, h: 1100),
    'Madera y cimbra': flickr('lumber,wood,planks', 225, w: 900, h: 1100),
  };
  static final supervisor = flickr('construction,worker,helmet', 207);
  static final camion = flickr('construction,truck', 205);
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

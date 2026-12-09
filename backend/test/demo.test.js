const { describe, it, before, after } = require('node:test');
const assert = require('node:assert/strict');
const { iniciarServidor } = require('./helpers');
const env = require('../src/config/env');

// "Restablecer datos de demostración": después de hacer las misiones de la guía
// todo vuelve a los valores iniciales (stock, productos, usuarios, mínimos).
describe('Restablecer datos de demostración', () => {
  let srv;
  before(async () => { srv = await iniciarServidor(); });
  after(() => srv.cerrar());

  const cemento = async (token) => (await srv.api('GET', '/inventario', { token })).body.find((i) => i.codigo_sku === 'CEM-50KG');

  it('solo el administrador puede y debe confirmarlo', async () => {
    const bodega = await srv.login('bodega@constructx.mx');
    assert.equal((await srv.api('POST', '/admin/demo/restablecer', { token: bodega, body: { confirmar: 'RESTABLECER' } })).status, 403);
    const admin = await srv.login('admin@constructx.mx');
    assert.equal((await srv.api('POST', '/admin/demo/restablecer', { token: admin, body: {} })).status, 400);
  });

  it('borra lo que hicieron las misiones y deja los valores iniciales', async () => {
    let admin = await srv.login('admin@constructx.mx');
    let bodega = await srv.login('bodega@constructx.mx');
    const inicial = await cemento(bodega);

    // Lo que hace la guía: cliente nuevo con pedido, producto nuevo y mínimo cambiado
    const reg = await srv.api('POST', '/auth/registro', {
      body: { nombre: 'Sofía Prueba', email: 'sofia@ejemplo.mx', password: 'Remodela2026', telefono: '81 4444 2020', direccion: 'Av. Las Torres 450, Monterrey' },
    });
    assert.equal(reg.status, 201);
    const pedido = await srv.api('POST', '/pedidos', { token: reg.body.token, body: { items: [{ material_id: inicial.material_id, cantidad: 3 }], direccion_entrega: 'Av. Las Torres 450, Monterrey' } });
    assert.equal(pedido.status, 201, JSON.stringify(pedido.body));
    assert.equal((await cemento(bodega)).stock_actual, inicial.stock_actual - 3);
    assert.equal((await srv.api('POST', '/materiales', { token: admin, body: { codigo_sku: 'CLA-4', nombre: 'Clavo para madera 4"', unidad: 'kg', categoria: 'Madera y cimbra', precio_unitario: 38 } })).status, 201);
    await srv.api('PATCH', `/inventario/${inicial.material_id}/minimo`, { token: bodega, body: { stock_minimo: 1 } });

    const r = await srv.api('POST', '/admin/demo/restablecer', { token: admin, body: { confirmar: 'RESTABLECER' } });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.ok(r.body.usuarios.includes('cliente@constructx.mx'));

    // Las sesiones anteriores ya no sirven; las cuentas de prueba siguen igual
    assert.equal((await srv.api('GET', '/inventario', { token: bodega })).status, 401);
    admin = await srv.login('admin@constructx.mx');
    bodega = await srv.login('bodega@constructx.mx');
    const ahora = await cemento(bodega);
    assert.equal(ahora.stock_actual, inicial.stock_actual, 'stock inicial');
    assert.equal(ahora.stock_minimo, inicial.stock_minimo, 'punto de reorden inicial');
    const cat = (await srv.api('GET', '/public/catalogo')).body;
    const materiales = cat.materiales ?? cat;
    assert.equal(materiales.length, 13, 'sin el clavo');
    assert.ok(!materiales.some((m) => m.codigo_sku === 'CLA-4'));
    assert.equal((await srv.api('POST', '/auth/login', { body: { email: 'sofia@ejemplo.mx', password: 'Remodela2026' } })).status, 401, 'el cliente de prueba ya no existe');
    assert.equal((await srv.api('POST', '/auth/registro', { body: { nombre: 'Sofía Prueba', email: 'sofia@ejemplo.mx', password: 'Remodela2026' } })).status, 201, 'se puede volver a registrar');
  });

  it('se puede desactivar con DEMO_RESET=0', async () => {
    const admin = await srv.login('admin@constructx.mx');
    env.DEMO_RESET = false;
    try {
      const r = await srv.api('POST', '/admin/demo/restablecer', { token: admin, body: { confirmar: 'RESTABLECER' } });
      assert.equal(r.status, 403);
    } finally {
      env.DEMO_RESET = true;
    }
  });
});

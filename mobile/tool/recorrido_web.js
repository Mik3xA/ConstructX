// Recorrido real de la app Flutter (compilada para web) contra el backend REAL, con los 4 roles a la vez,
// cada uno en su propia ventana de 412×915 (tamaño de teléfono). Lo lanza tool/test_recorrido_web.sh.
const { chromium } = require('@playwright/test');
const WEB = `http://localhost:${process.env.PUERTO_WEB || 5400}/#`, API = `http://localhost:${process.env.PUERTO_API || 3400}/api`;
const SHOTS = process.env.CAPTURAS || __dirname + '/capturas';
const CORREOS = process.env.MAIL_DIR;
require('fs').mkdirSync(SHOTS, { recursive: true });

const resultados = [];
let paso = 0;
async function check(nombre, fn) {
  paso++;
  try { await fn(); resultados.push(`✅ ${paso}. ${nombre}`); }
  catch (e) { resultados.push(`❌ ${paso}. ${nombre}\n     ${String(e.message).split('\n')[0]}`); throw e; }
}
const ver = (p, loc, timeout = 10000) => loc.first().waitFor({ state: 'visible', timeout });

async function api(ruta, { token, method = 'GET', body } = {}) {
  const r = await fetch(API + ruta, { method, headers: { 'content-type': 'application/json', ...(token ? { authorization: 'Bearer ' + token } : {}) }, body: body && JSON.stringify(body) });
  return r.json();
}
const tokenDe = async (email) => (await api('/auth/login', { method: 'POST', body: { email, password: 'ConstructX123!' } })).token;

async function abrir(b, ruta = '/') {
  const ctx = await b.newContext({ viewport: { width: 412, height: 915 } });
  const p = await ctx.newPage();
  p.errores = [];
  p.on('pageerror', (e) => p.errores.push(e.message));
  await p.goto(WEB + ruta);
  await p.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: 20000 });
  await p.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
  await p.waitForTimeout(600);
  return p;
}
async function entrar(p, email) {
  await p.getByRole('tab', { name: 'Cuenta' }).click();
  await p.getByRole('button', { name: 'Ingresar' }).click();
  await escribir(p, p.getByRole('textbox', { name: 'Correo' }), email);
  await escribir(p, p.getByRole('textbox', { name: 'Contraseña' }), 'ConstructX123!');
  await p.getByRole('button', { name: 'Entrar' }).click();
}
async function escribir(p, loc, texto) { await loc.first().waitFor(); const bb = await loc.first().boundingBox(); await p.mouse.click(bb.x + bb.width / 2, bb.y + bb.height / 2); await p.waitForTimeout(150); await p.keyboard.press('Control+A'); await p.keyboard.type(texto, { delay: 15 }); await p.waitForTimeout(250); }
const txt = (p, x) => p.getByText(x).or(p.getByRole('group', { name: x })).or(p.getByRole('button', { name: x })).or(p.getByRole('checkbox', { name: x }));
async function tocar(p, loc) {
  await loc.first().waitFor();
  for (let i = 0; i < 10; i++) {
    const bb = await loc.first().boundingBox();
    if (bb && bb.y >= 60 && bb.y + bb.height <= 915 - 90) { await p.mouse.click(bb.x + bb.width / 2, bb.y + bb.height / 2); return; }
    await p.mouse.move(206, 450); await p.mouse.wheel(0, bb && bb.y < 60 ? -300 : 300); await p.waitForTimeout(400);
  }
  throw new Error('no se pudo llegar al elemento');
}
const foto = (p, n) => p.screenshot({ path: `${SHOTS}/${n}.png` });

(async () => {
  const b = await chromium.launch();
  const email = `sofia.${Date.now()}@ejemplo.mx`;
  let folio;
  const stockInicial = (await api('/inventario', { token: await tokenDe('bodega@constructx.mx') })).find((i) => i.codigo_sku === 'CEM-50KG').stock_actual;
  try {
    // ---------------- Personal conectado desde el inicio ----------------
    const bodega = await abrir(b);
    await check('Bodega inicia sesión y ve su panel "Pedidos de flete" con 3 pestañas', async () => {
      await entrar(bodega, 'bodega@constructx.mx');
      await ver(bodega, bodega.getByRole('heading', { name: 'Pedidos de flete' }));
      for (const t of ['Fletes', 'Inventario', 'Solicitudes']) await ver(bodega, bodega.getByRole('tab', { name: t }));
      if (await bodega.getByRole('tab', { name: 'Dashboard' }).count()) throw new Error('bodega ve Dashboard');
    });
    await check('Bodega: indicador "En vivo" (Socket.io conectado)', () => ver(bodega, txt(bodega, 'En vivo')));

    const admin = await abrir(b);
    await check('Admin inicia sesión: Dashboard con KPIs y alertas', async () => {
      await entrar(admin, 'admin@constructx.mx');
      await ver(admin, admin.getByRole('heading', { name: 'Panel de control' }));
      await ver(admin, txt(admin, /Fletes pendientes/i));
    });

    // ---------------- Cliente nuevo ----------------
    const cli = await abrir(b);
    await check('Visitante: busca "cemento" en el catálogo y agrega 3 bultos', async () => {
      await cli.getByRole('tab', { name: 'Catálogo' }).click();
      await escribir(cli, cli.getByRole('textbox', { name: /Qué necesitas/ }), 'cemento gris');
      await cli.keyboard.press('Enter');
      const card = cli.getByRole('group', { name: /Cemento gris CPC 30R/ });
      await ver(cli, card);
      for (let i = 0; i < 3; i++) { await card.getByRole('button', { name: 'Agregar' }).click(); await cli.waitForTimeout(300); }
      await ver(cli, cli.getByRole('tab', { name: '1 Carrito' }));
    });
    await check('Carrito sin cuenta: muestra estimado y pide crear cuenta (no deja confirmar)', async () => {
      await cli.getByRole('tab', { name: /Carrito/ }).click();
      await ver(cli, txt(cli, 'Crea tu cuenta para hacer tu pedido'));
      if (await cli.getByRole('button', { name: /Confirmar pedido/ }).count()) throw new Error('un visitante puede confirmar');
      await foto(cli, '01-carrito-visitante');
    });
    await check('Se registra desde el carrito y regresa al carrito con sus 3 bultos', async () => {
      await cli.getByRole('button', { name: /Crear (mi )?cuenta/ }).first().click();
      await escribir(cli, cli.getByRole('textbox', { name: 'Nombre' }), 'Sofía Martínez');
      await escribir(cli, cli.getByRole('textbox', { name: 'Correo' }), email);
      await escribir(cli, cli.getByRole('textbox', { name: 'Teléfono' }), '81 4444 2020');
      await escribir(cli, cli.getByRole('textbox', { name: 'Dirección de entrega' }), 'Av. Las Torres 450, Col. Contry, Monterrey');
      await escribir(cli, cli.getByRole('textbox', { name: /Contraseña/ }), 'Remodela2026');
      await cli.getByRole('button', { name: 'Crear cuenta' }).last().click();
      await ver(cli, cli.getByRole('button', { name: /Confirmar pedido/ }), 15000);
      await ver(cli, cli.getByRole('img', { name: /\$245\.00 \/ bulto/ }).or(txt(cli, '$245.00 / bulto')).first());
    });
    await check('Cotización oficial del servidor: subtotal $735 + flete $472.05 = $1,207.05', async () => {
      await ver(cli, txt(cli, '$1,207.05'));
    });
    await check('Confirma el pedido: pantalla de éxito con folio', async () => {
      await cli.getByRole('button', { name: /Confirmar pedido/ }).click();
      await ver(cli, txt(cli, /Folio\s+[0-9A-F]{8}/), 15000);
      folio = (await txt(cli, /Folio\s+[0-9A-F]{8}/).first().textContent()).match(/[0-9A-F]{8}/)[0];
      await foto(cli, '02-pedido-confirmado');
    });
    await check('Servidor: el pedido existe, inventario descontado y recibo generado', async () => {
      const t = await api('/auth/login', { method: 'POST', body: { email, password: 'Remodela2026' } });
      const peds = await api('/pedidos', { token: t.token });
      if (peds.length !== 1 || peds[0].estado !== 'PENDIENTE') throw new Error(JSON.stringify(peds));
      const inv = await api('/inventario', { token: await tokenDe('bodega@constructx.mx') });
      const cem = inv.find((i) => i.codigo_sku === 'CEM-50KG');
      if (cem.stock_actual !== stockInicial - 3) throw new Error(`stock ${stockInicial} → ${cem.stock_actual}`);
      resultados.push(`     stock de cemento: ${stockInicial} → ${cem.stock_actual} (−3 bultos)`);
      const correos = require('fs').readdirSync(CORREOS);
      if (!correos.some((f) => f.toUpperCase().includes(folio))) throw new Error('sin recibo: ' + correos.join(','));
      resultados.push(`     recibo: ${correos.find((f) => f.toUpperCase().includes(folio))}`);
    });

    // ---------------- Tiempo real: bodega ----------------
    await check(`Bodega recibe el pedido ${folio} EN VIVO (sin recargar)`, async () => {
      await ver(bodega, txt(bodega, folio), 15000);
      await foto(bodega, '03-bodega-nuevo-flete');
    });
    await check('Bodega despacha: elige chofer y unidad → "Salida a ruta"', async () => {
      const tarjeta = bodega.getByRole('group', { name: new RegExp(folio) }).last();
      await tarjeta.getByRole('button', { name: 'Despachar' }).click();
      await ver(bodega, txt(bodega, `Despachar ${folio}`));
      await foto(bodega, '04-dialogo-despacho');
      await bodega.getByRole('button', { name: 'Salida a ruta' }).click();
      await ver(bodega, txt(bodega, /en ruta/i));
    });
    await check('Cliente ve su pedido "En ruta" con chofer, en vivo', async () => {
      await cli.getByRole('button', { name: 'Seguir mi pedido' }).click();
      await ver(cli, txt(cli, /Chofer: /), 15000);
      await foto(cli, '05-cliente-en-ruta');
    });
    await check('Bodega marca entregado; el cliente lo ve "Entregado"', async () => {
      await bodega.getByRole('checkbox', { name: /En ruta/ }).click();
      const tarjeta = bodega.getByRole('group', { name: new RegExp(folio) }).last();
      await tarjeta.getByRole('button', { name: 'Marcar entregado' }).click();
      await ver(cli, txt(cli, /Entregado:/), 15000);
    });

    // ---------------- Cerrar sesión limpia el carrito ----------------
    await check('Cliente agrega algo, cierra sesión y el carrito queda en 0', async () => {
      await cli.getByRole('button', { name: 'Volver a pedir' }).click();
      await ver(cli, cli.getByRole('button', { name: /Confirmar pedido/ }));
      await cli.getByRole('tab', { name: /Mi cuenta|Cuenta/ }).click();
      await cli.getByRole('button', { name: /Cerrar sesión/ }).click();
      await cli.waitForTimeout(800);
      await cli.getByRole('tab', { name: /Carrito/ }).click();
      await ver(cli, txt(cli, /carrito está vacío/i));
    });

    // ---------------- Residente con merma y sin señal ----------------
    const res = await abrir(b);
    await check('Residente inicia sesión: Reporte de campo', async () => {
      await entrar(res, 'residente@constructx.mx');
      await ver(res, res.getByRole('heading', { name: 'Reporte de campo' }), 15000);
      // La app ya quedó guardada en el teléfono (service worker) para abrir sin internet
      await res.waitForFunction(() => window.cxSinInternet === true, null, { timeout: 30000 });
      await foto(res, '06-residente-campo');
    });
    await check('Residente sin señal: registra 40 varillas (aviso previo de merma); queda en cola', async () => {
      await res.context().setOffline(true);
      // Varilla 3/8": 80 de 400 piezas (20%) con avance 20%. +40 piezas = 30% > 20% + 5% => merma
      await escribir(res, res.getByRole('group', { name: /Varilla corrugada 3\/8/ }).getByRole('textbox'), '40');
      await ver(res, txt(res, /2 material\(es\) superarían/));
      await tocar(res, res.getByRole('button', { name: /Enviar reporte|Guardar/ }));
      await ver(res, txt(res, /sin señal|sin conexión|pendiente/i), 10000);
      await foto(res, '07-residente-sin-senal');
    });
    await check('Sin señal, la app se cierra y se vuelve a abrir: abre igual, con su obra y el pendiente', async () => {
      await res.reload(); // sigue en modo avión
      await res.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: 20000 });
      await res.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
      await ver(res, res.getByRole('heading', { name: 'Reporte de campo' }), 15000);
      await ver(res, txt(res, /Sin señal: puedes seguir trabajando/), 10000);
      await ver(res, txt(res, /1 registro\(s\) esperando señal/));
      await foto(res, '07b-residente-abre-sin-internet');
    });
    await check('Recupera señal → Sincronizar → cola vacía', async () => {
      await res.context().setOffline(false);
      await res.getByRole('tab', { name: 'Cuenta' }).click();
      const btn = res.getByRole('button', { name: /Sincronizar/ });
      if (await btn.count()) await tocar(res, btn);
      await ver(res, txt(res, /Todo sincronizado/), 25000);
      const t = await tokenDe('residente@constructx.mx');
      const proy = await api('/proyectos', { token: t });
      const det = await api('/proyectos/' + proy[0].id, { token: t });
      const varilla = det.fases.flatMap((f) => f.tareas).flatMap((t) => t.bom).find((l) => /Varilla corrugada 3\/8/.test(l.material_nombre));
      if (varilla.cantidad_consumida !== 120) throw new Error('consumo en servidor: ' + varilla.cantidad_consumida);
      resultados.push('     servidor: varilla consumida 80 → 120 (una sola vez, sin duplicar)');
    });
    await check('Admin recibe la ALERTA NARANJA de merma (consumo > avance + 5%)', async () => {
      const t = await tokenDe('admin@constructx.mx');
      const d = await api('/dashboard', { token: t });
      if (!d.alertas.some((a) => /Varilla/.test(a.material_nombre))) throw new Error('sin alerta de varilla: ' + JSON.stringify(d.alertas.map((a) => a.material_nombre)));
      await admin.reload(); await admin.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: 20000 });
      await admin.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
      await ver(admin, txt(admin, /Posible merma o robo en Cimientos: Varilla/), 15000);
      await foto(admin, '08-admin-alerta');
    });

    await check('Ninguna ventana tuvo errores de JavaScript', async () => {
      const todos = [bodega, admin, cli, res].flatMap((p) => p.errores);
      if (todos.length) throw new Error(todos.join(' | '));
    });
  } catch (e) {
    for (const [i, pg] of b.contexts().entries()) for (const p of pg.pages()) {
      await p.screenshot({ path: `${SHOTS}/fallo-${i}.png` }).catch(() => {});
      console.log(`--- ventana ${i}\n` + (await p.locator('body').ariaSnapshot().catch(() => '')).slice(0, 1500));
    }
    process.exitCode = 1;
  } finally {
    console.log(resultados.join('\n'));
    console.log(`\nCapturas: ${SHOTS}`);
    await b.close();
  }
})();

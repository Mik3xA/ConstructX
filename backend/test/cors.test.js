const test = require('node:test');
const assert = require('node:assert/strict');
const { crearValidador } = require('../src/config/cors');

test('CORS: lista exacta y comodín de subdominio', () => {
  const ok = crearValidador('https://constructx.netlify.app, https://*.netlify.app/', true);
  assert.equal(ok('https://constructx.netlify.app'), true);
  assert.equal(ok('https://deploy-preview-3--constructx.netlify.app'), true);
  assert.equal(ok('https://evil.com'), false);
  assert.equal(ok('https://netlify.app.evil.com'), false, 'el comodín no cruza dominios');
  assert.equal(ok('https://a.b.netlify.app'), false, 'un solo nivel de subdominio');
  assert.equal(ok('http://constructx.netlify.app'), false, 'respeta el esquema');
  assert.equal(ok(undefined), true, 'apps nativas y curl no envían Origin');
});

test('CORS: localhost solo fuera de producción', () => {
  assert.equal(crearValidador('', false)('http://localhost:5400'), true);
  assert.equal(crearValidador('', true)('http://localhost:5400'), false);
  assert.equal(crearValidador('http://localhost:5400', true)('http://localhost:5400'), true);
});

test('CORS: red local (Wi-Fi) solo fuera de producción', () => {
  const dev = crearValidador('', false);
  assert.equal(dev('http://192.168.1.50:8080'), true);
  assert.equal(dev('http://10.0.0.7:8080'), true);
  assert.equal(dev('http://172.20.10.2:8080'), true, 'hotspot del iPhone');
  assert.equal(dev('http://172.32.0.1:8080'), false, 'fuera del rango privado');
  assert.equal(dev('http://192.168.1.50.evil.com'), false);
  assert.equal(crearValidador('', true)('http://192.168.1.50:8080'), false);
});

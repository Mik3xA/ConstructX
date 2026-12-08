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

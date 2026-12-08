// Convierte los SVG de dibujar.py a PNG (usa el Chromium de Playwright).
// Uso: node tool/ilustraciones/a_png.js <carpeta_svg> <carpeta_png>
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

(async () => {
  const [origen, destino] = process.argv.slice(2);
  fs.mkdirSync(destino, { recursive: true });
  const navegador = await chromium.launch();
  const pagina = await navegador.newPage();
  for (const archivo of fs.readdirSync(origen).filter((f) => f.endsWith('.svg'))) {
    const svg = fs.readFileSync(path.join(origen, archivo), 'utf8');
    const [, w, h] = svg.match(/width="(\d+)" height="(\d+)"/);
    await pagina.setViewportSize({ width: +w, height: +h });
    await pagina.setContent(`<style>body{margin:0}</style>${svg}`);
    await pagina.screenshot({ path: path.join(destino, archivo.replace('.svg', '.png')) });
  }
  await navegador.close();
  console.log('PNG listos en', destino);
})();

// Convierte las cartas, rarezas y sobres de la versión web (repositorio criaturas-tcg)
// a módulos de Luau en src/shared/Datos/. La versión web es la fuente única de cartas.
// Uso: node herramientas/convertir_datos.mjs [ruta del repositorio web]
import fs from 'node:fs';
import path from 'node:path';
import vm from 'node:vm';
import { pathToFileURL, fileURLToPath } from 'node:url';

const raiz = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const web = path.resolve(process.argv[2] || path.join(raiz, '..', 'criaturas-tcg'));
const salida = path.join(raiz, 'src', 'shared', 'Datos');

// datos.js define window.SET
globalThis.window = {};
vm.runInThisContext(fs.readFileSync(path.join(web, 'datos.js'), 'utf8'));
// Los módulos de src/data son ESM con extensión .js: se copian a .mjs temporales para importarlos
const tmp = fs.mkdtempSync(path.join(raiz, '.tmp_datos_'));
for (const f of ['cards.js', 'temporada.js']) {
  fs.writeFileSync(path.join(tmp, f.replace('.js', '.mjs')), fs.readFileSync(path.join(web, 'src', 'data', f), 'utf8').replaceAll("'./temporada.js'", "'./temporada.mjs'"));
}
const cards = await import(pathToFileURL(path.join(tmp, 'cards.mjs')).href);
const temporada = await import(pathToFileURL(path.join(tmp, 'temporada.mjs')).href);
fs.rmSync(tmp, { recursive: true, force: true });

// --- serializador a Luau ---
const ident = /^[A-Za-z_][A-Za-z0-9_]*$/;
function lua(v, sangria = '') {
  const s2 = sangria + '\t';
  if (v === null || v === undefined) return 'nil';
  if (typeof v === 'boolean' || typeof v === 'number') return String(v);
  if (typeof v === 'string') return JSON.stringify(v);
  if (Array.isArray(v)) return v.length ? '{\n' + v.map((x) => s2 + lua(x, s2) + ',').join('\n') + '\n' + sangria + '}' : '{}';
  const ks = Object.keys(v).filter((k) => v[k] !== undefined && v[k] !== null);
  if (!ks.length) return '{}';
  return '{\n' + ks.map((k) => s2 + (ident.test(k) ? k : `[${/^\d+$/.test(k) ? k : JSON.stringify(k)}]`) + ' = ' + lua(v[k], s2) + ',').join('\n') + '\n' + sangria + '}';
}
const encabezado = '--!strict\n-- Generado por herramientas/convertir_datos.mjs desde la versión web. No editar a mano.\n';
function escribe(nombre, valor) {
  fs.writeFileSync(path.join(salida, nombre + '.luau'), encabezado + 'return ' + lua(valor) + '\n');
}
fs.mkdirSync(salida, { recursive: true });

// Cartas: Set Origen + temporada, indexadas por número
const campos = ['n', 'numero', 'nombre', 'tipo', 'rareza', 'en_sobres', 'familia', 'etapa', 'elemento', 'brillable', 'img', 'desc'];
const cartas = {};
for (const c of [...window.SET.cartas, ...temporada.CARTAS_NAVIDAD]) {
  const o = {};
  for (const k of campos) if (c[k] !== undefined && c[k] !== null) o[k] = c[k];
  cartas[c.n] = o;
}
escribe('Cartas', cartas);

// Rarezas, orden y colores de elemento
escribe('Rarezas', {
  info: Object.fromEntries(Object.entries(cards.RARITY).map(([k, r]) => [k, { nombre: r.label, valor: r.value, brillo: r.glow }])),
  orden: cards.RARITY_ORDER,
  colorElemento: cards.EL_COLOR,
});

// Sobres y reglas de apertura
escribe('Sobres', {
  sobres: Object.fromEntries(Object.entries(cards.PACKS).map(([k, p]) => [k, {
    nombre: p.name, corto: p.short, costo: p.cost, mercado: p.market, color: p.color, desbloqueo: p.unlock, temporada: p.temporada, probabilidades: p.odds,
  }])),
  cartasPorSobre: 5,
  probBrillante: cards.BRILL_CHANCE,
  probNavidad: temporada.ODDS_NAVIDAD,
  temporadas: temporada.TEMPORADAS.map((t) => ({ id: t.id, nombre: t.nombre, sobre: t.sobre, desde: t.desde, hasta: t.hasta, color: t.color })),
  familias: window.SET.familias.map((f) => f.id ?? f),
});

console.log(`Listo: ${Object.keys(cartas).length} cartas, ${Object.keys(cards.PACKS).length} sobres → ${path.relative(raiz, salida)}`);

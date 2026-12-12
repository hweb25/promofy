// Draws a logo for every demo place listed in places.json (written by
// gen_seed.py) and saves it as supabase/demo-logos/<slug>.png.
//
//   node scripts/demo-data/logos.js            all places
//   node scripts/demo-data/logos.js --sheet=DIR   also saves a contact sheet in DIR
//
// The places are fictional, so are the logos. Each one is plain HTML/CSS
// rendered by Playwright's Chromium. The app shows logos in circles and
// rounded squares as small as 40 px, so everything that matters stays in the
// middle and the initials are large.
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const ROOT = path.resolve(__dirname, '..', '..');
const OUT = path.join(ROOT, 'supabase', 'demo-logos');
const places = JSON.parse(fs.readFileSync(path.join(__dirname, 'places.json'), 'utf8'));

// Words that say what kind of place it is. They become the small label; the
// rest of the name gives the initials.
const KINDS = [
  'Smoothie Bar', 'Juice Bar', 'Food Truck', 'Burger Truck', 'Arrocería', 'Marisquería', 'Café', 'Cafè', 'Forn', 'Fleca',
  'Tapes', 'Bodega', 'Pizzeria', 'Pizzería', 'Brunch', 'Gelateria', 'Gelats', 'Burger', 'Sushi', 'Asador', 'Cervecería',
  'Pastelería', 'Smoothies', 'Taberna', 'Horchatería', 'Boulangerie', 'Taquería', 'Panadería', 'Mezcalería', 'Churrería',
  'Cantina', 'Fonda', 'Nieves', 'Vinos', 'Costillas', 'Galletas', 'Bocatería', 'Poke', 'Cócteles', 'Tasca', 'Chiringuito',
  'Ramen', 'Pasta Fresca', 'Pasta', 'Heladería', 'Hamburguesería', 'Tortas', 'Mariscos', 'Tacos', 'Bistró', 'Coctelería',
  'Terraza', 'Crepas', 'Malteadas', 'Comedor', 'Pulquería', 'Repostería',
  // Kinds of shop and service (valencia_gold.py)
  'Vermutería', 'Ultramarinos', 'Supermercado', 'Farmacia', 'Masajes', 'Salón', 'Quiropráctica', 'Clínica Dental',
  'Gimnàs', 'Moda', 'Sastrería', 'Perfumería', 'Bazar', 'Bicirutes', 'Hotel', 'Floristería', 'Spa', 'Bar',
];
const SMALL = new Set(['de', 'del', 'la', 'el', 'les', 'du', 'sobre', 'y', 'i', '&', 'co.', "l'onyar", 'd']);

function split(name) {
  let kind = '';
  let rest = name;
  for (const k of KINDS) {
    if (name.startsWith(k + ' ')) { kind = k; rest = name.slice(k.length + 1); break; }
    if (name.endsWith(' ' + k)) { kind = k; rest = name.slice(0, -k.length - 1); break; }
  }
  if (!kind) rest = name;
  return { kind, rest };
}

function initials(name) {
  const { rest } = split(name);
  const words = rest.replace(/[&.]/g, ' ').split(/\s+/).filter(Boolean)
    .filter((w) => !SMALL.has(w.toLowerCase()));
  if (words.length === 0) return name[0];
  if (words.length === 1) return words[0][0].toUpperCase();
  return (words[0][0] + words[1][0]).toUpperCase();
}

const ARTICLES = new Set(['la', 'el', 'les', 'los', 'las', 'du']);
// "Plaza de la Virgen" -> ["Plaza", "de la Virgen"], "La Espiga de Portales" -> ["La Espiga", "de Portales"]
function twoParts(rest, max = 12) {
  if (rest.length <= max) return [rest, ''];
  const words = rest.split(/\s+/);
  let i = 0;
  while (i < words.length - 1 && ARTICLES.has(words[i].toLowerCase())) i++;
  return [words.slice(0, i + 1).join(' '), words.slice(i + 1).join(' ')];
}

function hash(s) {
  let h = 2166136261;
  for (const c of s) { h ^= c.codePointAt(0); h = Math.imul(h, 16777619); }
  return h >>> 0;
}

// [background, ink, accent]
const PALETTES = {
  cafe: [['#3B2A20', '#F4E9DA', '#C8955A'], ['#F4E9DA', '#3B2A20', '#B5683A'], ['#1F3B33', '#F1E8D8', '#D9A55B'],
         ['#E9DCC9', '#2A1E17', '#8A5A3B'], ['#6B3F2A', '#FBF3E6', '#E7B77A'], ['#F7F1E8', '#21313B', '#C9733F']],
  bakery: [['#F3E3C3', '#5A3416', '#C0782F'], ['#8C4B21', '#FFF4E2', '#F2C177'], ['#FFF7EA', '#7A3E1D', '#D89A4E'],
           ['#2E3A2C', '#F6E7C8', '#D8A85C'], ['#E8C99A', '#3D2412', '#FFFFFF'], ['#C65D3B', '#FFF3E6', '#F7C99A']],
  bar: [['#3A0F1E', '#F5E6D8', '#D4A24C'], ['#0F2E3A', '#EFE7D6', '#E0A34A'], ['#14213D', '#F1ECE2', '#E76F51'],
        ['#1B1B1E', '#F2E8D5', '#C9A15A'], ['#5C1A2B', '#FFEFE2', '#F2B880'], ['#0F3D3E', '#F4EBDC', '#E8B04B']],
  restaurant: [['#B5452C', '#FFF4EA', '#F6C68E'], ['#2F3E2B', '#F3EBDD', '#D9A441'], ['#F4EADB', '#7A2E1E', '#2F5E4E'],
               ['#1E2A44', '#F7EFE3', '#E07A4F'], ['#E2D3B8', '#2A2420', '#A23E2A'], ['#7A2E1E', '#FBEFE0', '#E9B872']],
  food_truck: [['#F2B705', '#1A1A1A', '#D7263D'], ['#D7263D', '#FFF6E5', '#FFD23F'], ['#1A1A1A', '#FFD23F', '#F25C54'],
               ['#2BA84A', '#FFFBEA', '#1A1A1A'], ['#FF7A1A', '#FFFFFF', '#1A1A1A'], ['#FFF6E5', '#1A1A1A', '#E63946']],
};

// Colours for the kinds of shop and service, by family.
const FAMILIES = {
  sweet: [['#F9D5E5', '#5B2333', '#E86A92'], ['#FFF1E6', '#6B2D5C', '#F08A5D'], ['#B8E0D2', '#24423A', '#E86A92'],
          ['#5B2333', '#FFE8F0', '#F7B2C4'], ['#FFF8E7', '#3A2A5E', '#E86A92'], ['#E86A92', '#FFF4F8', '#FFD6E0']],
  shop: [['#1F6F43', '#F3F7EE', '#F2B33D'], ['#F3F7EE', '#1F4E3D', '#E4572E'], ['#E4572E', '#FFF7F0', '#FFD166'],
         ['#264653', '#F1FAEE', '#E9C46A'], ['#FFD166', '#1D3557', '#E63946'], ['#2A9D8F', '#FFFFFF', '#264653']],
  health: [['#0B6E4F', '#EFFAF5', '#7BD389'], ['#EFF6FF', '#0B3D91', '#2DA8D8'], ['#0B3D91', '#F0F7FF', '#7CC6FE'],
           ['#E8F7F2', '#0B6E4F', '#14A38B'], ['#14A38B', '#FFFFFF', '#0B3D3A'], ['#F5FAFF', '#123C69', '#3FA7D6']],
  care: [['#E9E3DA', '#3E3A36', '#B08968'], ['#3E3A36', '#F3EDE4', '#C8A27C'], ['#F4E1E6', '#5A2E3C', '#C97C8E'],
         ['#2D3A3A', '#EDE6DB', '#B9A18A'], ['#F7F2EC', '#4A3B52', '#A88BAF'], ['#6D4C5C', '#FAF1F4', '#E7C3CF']],
  fashion: [['#111111', '#F5F5F5', '#C9A15A'], ['#F5F1EA', '#111111', '#8C6A4F'], ['#1E2A3A', '#F2EEE8', '#B58B5A'],
            ['#EFE7DD', '#2B2B2B', '#A0522D'], ['#5A1E2E', '#FAF2EC', '#D9B48F'], ['#F8F8F8', '#1F2937', '#9CA3AF']],
  leisure: [['#0F172A', '#F8FAFC', '#22D3EE'], ['#F97316', '#FFFFFF', '#1F2937'], ['#14532D', '#F0FDF4', '#FACC15'],
            ['#1E3A8A', '#EFF6FF', '#F59E0B'], ['#FEF3C7', '#1F2937', '#DC2626'], ['#7C3AED', '#FFFFFF', '#FDE68A']],
};
for (const [family, cats] of Object.entries({
  sweet: ['pastry', 'ice_cream'],
  shop: ['supermarket', 'grocery', 'retail'],
  health: ['pharmacy', 'dentist', 'chiropractor'],
  care: ['spa', 'massage', 'beauty', 'perfumery'],
  fashion: ['womens_fashion', 'mens_fashion'],
  leisure: ['gym', 'attraction', 'hotel', 'other'],
})) for (const c of cats) PALETTES[c] = FAMILIES[family];

const FONT_CSS = 'https://fonts.googleapis.com/css2?family=DM+Serif+Display:ital@0;1&family=Fraunces:opsz,wght@9..144,600;9..144,800&family=Bebas+Neue&family=Archivo+Black&family=Space+Grotesk:wght@500;700&family=Playfair+Display:ital,wght@0,700;1,700&family=Plus+Jakarta+Sans:wght@600;800&display=block';

const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');

// Text set on a circle, used by the stamp design.
function arcText(text, r, size, color, font, top = true) {
  const id = 'a' + hash(text + r + top);
  const d = top
    ? `M ${256 - r},256 A ${r},${r} 0 0 1 ${256 + r},256`
    : `M ${256 - r},256 A ${r},${r} 0 0 0 ${256 + r},256`;
  return `<path id="${id}" d="${d}" fill="none"/>
    <text font-family="${font}" font-size="${size}" fill="${color}" letter-spacing="${size * 0.18}" font-weight="700">
      <textPath href="#${id}" startOffset="50%" text-anchor="middle">${esc(text.toUpperCase())}</textPath></text>`;
}

const DESIGNS = {
  // Serif monogram inside a thin ring, small label underneath.
  ring({ name, kind, ini, pal }) {
    const [bg, ink, acc] = pal;
    const label = kind || split(name).rest;
    return `<div class="c" style="background:${bg}">
      <div style="position:absolute;inset:92px;border:3px solid ${acc};border-radius:50%"></div>
      <div style="position:absolute;inset:104px;border:1.5px solid ${acc};border-radius:50%;opacity:.55"></div>
      <div style="font-family:'DM Serif Display';font-size:${ini.length > 1 ? 150 : 180}px;color:${ink};line-height:1;letter-spacing:-.02em;margin-top:-18px">${esc(ini)}</div>
      <div style="position:absolute;bottom:136px;font:700 19px 'Space Grotesk';letter-spacing:.28em;color:${acc};text-transform:uppercase">${esc(label)}</div>
    </div>`;
  },
  // Round stamp: the name around the edge, the initial in the middle.
  stamp({ name, kind, ini, pal, city }) {
    const [bg, ink, acc] = pal;
    const { rest } = split(name);
    const top = rest.length > 22 ? rest.slice(0, 22) : rest;
    const bottom = (kind || '') + (kind ? ' · ' : '') + (city === 'Ciudad de México' ? 'CDMX' : city);
    return `<div class="c" style="background:${bg}">
      <svg width="512" height="512" style="position:absolute;inset:0">
        <circle cx="256" cy="256" r="168" fill="none" stroke="${ink}" stroke-width="4"/>
        <circle cx="256" cy="256" r="112" fill="${acc}"/>
        ${arcText(top, 140, 26, ink, 'Space Grotesk', true)}
        ${arcText(bottom, 152, 19, ink, 'Space Grotesk', false)}
        <circle cx="${256 - 140}" cy="256" r="5" fill="${ink}"/><circle cx="${256 + 140}" cy="256" r="5" fill="${ink}"/>
      </svg>
      <div style="position:relative;font-family:'Fraunces';font-weight:800;font-size:${ini.length > 1 ? 104 : 128}px;color:${bg};line-height:1;letter-spacing:-.03em">${esc(ini)}</div>
    </div>`;
  },
  // Big condensed wordmark, two lines.
  stacked({ name, kind, pal }) {
    const [bg, ink, acc] = pal;
    const { rest } = split(name);
    const lines = [];
    for (const w of rest.split(/\s+/)) {
      const last = lines[lines.length - 1];
      if (last && (last + ' ' + w).length <= 8) lines[lines.length - 1] = last + ' ' + w;
      else lines.push(w);
    }
    while (lines.length > 3) lines.splice(-2, 2, lines[lines.length - 2] + ' ' + lines[lines.length - 1]);
    const longest = Math.max(...lines.map((x) => x.length));
    const fs = Math.min(150, Math.round(350 / (Math.max(longest, 1) * 0.42)));
    return `<div class="c" style="background:${bg}">
      ${kind ? `<div style="font:700 20px 'Space Grotesk';letter-spacing:.3em;color:${acc};text-transform:uppercase;margin-bottom:10px">${esc(kind)}</div>` : ''}
      <div style="font-family:'Bebas Neue';font-size:${fs}px;line-height:.86;color:${ink};text-align:center;text-transform:uppercase;letter-spacing:.01em">${lines.map(esc).join('<br>')}</div>
      <div style="width:64px;height:7px;border-radius:4px;background:${acc};margin-top:18px"></div>
    </div>`;
  },
  // Modern lowercase wordmark with a coloured full stop.
  dot({ name, kind, pal }) {
    const [bg, ink, acc] = pal;
    const { rest } = split(name);
    // Two words go on two lines; longer names keep their two main words, or the longest one.
    let lines = rest.split(/\s+/);
    if (lines.length > 2) lines = lines.filter((x) => !SMALL.has(x.toLowerCase()));
    if (lines.length > 2) lines = [lines.reduce((a, b) => (b.length > a.length ? b : a))];
    lines = lines.map((x) => x.toLowerCase());
    const longest = Math.max(...lines.map((x) => x.length));
    const fs = Math.min(132, Math.round(360 / ((longest + 0.6) * 0.58)));
    const text = lines.map(esc).join('<br>');
    return `<div class="c" style="background:${bg}">
      <div style="font-family:'Plus Jakarta Sans';font-weight:800;font-size:${fs}px;color:${ink};letter-spacing:-.05em;line-height:.98;text-align:left">${text}<span style="color:${acc}">.</span></div>
      ${kind ? `<div style="font:600 24px 'Plus Jakarta Sans';color:${ink};opacity:.62;margin-top:12px;letter-spacing:.02em">${esc(kind.toLowerCase())}</div>` : ''}
    </div>`;
  },
  // Italic serif name between two rules.
  rules({ name, kind, pal }) {
    const [bg, ink, acc] = pal;
    const { rest } = split(name);
    const [main, sub] = twoParts(rest);
    const fs = Math.min(116, Math.round(350 / (Math.max(main.length, 1) * 0.56)));
    return `<div class="c" style="background:${bg}">
      ${kind ? `<div style="font:700 18px 'Space Grotesk';letter-spacing:.32em;color:${acc};text-transform:uppercase">${esc(kind)}</div>` : ''}
      <div style="width:190px;height:2px;background:${acc};margin:16px 0 10px"></div>
      <div style="font-family:'Playfair Display';font-style:italic;font-weight:700;font-size:${fs}px;color:${ink};line-height:1.02;text-align:center;white-space:nowrap">${esc(main)}</div>
      ${sub ? `<div style="font:600 21px 'Space Grotesk';letter-spacing:.2em;color:${ink};opacity:.75;text-transform:uppercase;margin-top:8px">${esc(sub)}</div>` : ''}
      <div style="width:190px;height:2px;background:${acc};margin-top:14px"></div>
    </div>`;
  },
};

// Each kind of place leans on the designs that suit it.
const BY_CATEGORY = {
  cafe: ['ring', 'dot', 'stamp', 'rules'],
  bakery: ['rules', 'stamp', 'ring'],
  bar: ['rules', 'ring', 'stacked', 'stamp'],
  restaurant: ['stacked', 'ring', 'rules', 'dot', 'stamp'],
  food_truck: ['stacked', 'stamp', 'dot'],
};

function page(p) {
  const h = hash(p.name);
  const designs = BY_CATEGORY[p.category] || Object.keys(DESIGNS);
  const design = designs[h % designs.length];
  const pals = PALETTES[p.category] || PALETTES.restaurant;
  const pal = pals[(h >>> 8) % pals.length];
  const { kind } = split(p.name);
  const body = DESIGNS[design]({ name: p.name, kind, ini: initials(p.name), pal, city: p.city });
  return { design, html: `<!doctype html><html><head><meta charset="utf-8">
    <link rel="stylesheet" href="${FONT_CSS}">
    <style>html,body{margin:0;width:512px;height:512px;overflow:hidden}
      .c{position:relative;width:512px;height:512px;display:flex;flex-direction:column;align-items:center;justify-content:center;overflow:hidden}
    </style></head><body>${body}</body></html>` };
}

(async () => {
  fs.mkdirSync(OUT, { recursive: true });
  const only = process.argv.slice(2).filter((a) => !a.startsWith('--'));
  const list = only.length ? places.filter((p) => only.includes(p.slug)) : places;
  const browser = await chromium.launch();
  const ctx = await browser.newContext({ viewport: { width: 512, height: 512 }, deviceScaleFactor: 1 });
  const tab = await ctx.newPage();
  const used = {};
  for (const p of list) {
    const { design, html } = page(p);
    used[design] = (used[design] || 0) + 1;
    await tab.setContent(html, { waitUntil: 'networkidle' });
    await tab.evaluate(() => document.fonts.ready);
    const big = await tab.screenshot({ type: 'png' });
    // Down to 256 px: sharp on phones, small on the wire.
    const small = await tab.evaluate(async (b64) => {
      const img = new Image();
      img.src = 'data:image/png;base64,' + b64;
      await img.decode();
      const c = document.createElement('canvas');
      c.width = c.height = 256;
      const g = c.getContext('2d');
      g.imageSmoothingQuality = 'high';
      g.drawImage(img, 0, 0, 256, 256);
      return c.toDataURL('image/png').split(',')[1];
    }, big.toString('base64'));
    fs.writeFileSync(path.join(OUT, p.slug + '.png'), Buffer.from(small, 'base64'));
  }
  console.log(`${list.length} logos in ${path.relative(ROOT, OUT)}`, used);

  const sheetArg = process.argv.find((a) => a.startsWith('--sheet='));
  if (sheetArg) {
    const dir = sheetArg.slice('--sheet='.length);
    const cells = list.map((p) => `<figure><img src="file://${path.join(OUT, p.slug + '.png')}"><figcaption>${esc(p.name)}</figcaption></figure>`).join('');
    const sheet = `<!doctype html><html><body style="margin:0;padding:24px;background:#f3f4f6;font:12px sans-serif">
      <style>figure{margin:0;display:inline-flex;flex-direction:column;align-items:center;width:150px;margin:0 8px 14px}
      img{width:120px;height:120px;border-radius:30px;border:1px solid #ddd}
      figcaption{margin-top:6px;text-align:center;height:30px}</style>${cells}</body></html>`;
    fs.writeFileSync(path.join(dir, 'logo-sheet.html'), sheet);
    const s = await ctx.newPage();
    await s.setViewportSize({ width: 1700, height: 900 });
    await s.goto('file://' + path.join(dir, 'logo-sheet.html'));
    await s.screenshot({ path: path.join(dir, 'logo-sheet.png'), fullPage: true });
    console.log('sheet:', path.join(dir, 'logo-sheet.png'));
  }
  await browser.close();
})();

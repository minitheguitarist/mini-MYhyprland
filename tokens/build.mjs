#!/usr/bin/env node
// Morning Bliss belirteç üreticisi (bağımlılıksız, Node 22).
//
//   node tokens/build.mjs
//
// tokens/base.json + tokens/palettes/*.json dosyalarını okur, doğrular,
// "vivid" yamalarını "soft" setlerin üstüne birleştirir ve
// prototype/tokens.generated.js dosyasını yazar (window.MB_TOKENS = {...}).
// Prototip file:// ile açıldığı için JSON fetch edilemez; bu dosya o yüzden var.
// İleride aynı birleştirilmiş veri QML, Hyprland, Kitty, Zed ve KDE üreticilerine de girdi olacak.

import { mkdir, readFile, readdir, writeFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, '..');
const outFile = join(root, 'prototype', 'tokens.generated.js');

const MODES = ['dark', 'light'];
const SATURATIONS = ['soft', 'vivid'];
const HEX = /^#([0-9A-F]{6}|[0-9A-F]{8})$/;

const errors = [];
const warnings = [];

const readJson = async (path) => JSON.parse(await readFile(path, 'utf8'));

// ---- renk yardımcıları (kontrast raporu için) ----
function rgb(hex) {
  const n = parseInt(hex.slice(1, 7), 16);
  return [(n >> 16) & 255, (n >> 8) & 255, n & 255];
}
function luminance(hex) {
  const [r, g, b] = rgb(hex).map((v) => {
    const c = v / 255;
    return c <= 0.03928 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
  });
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}
function contrast(a, b) {
  const [l1, l2] = [luminance(a), luminance(b)].sort((x, y) => y - x);
  return (l1 + 0.05) / (l2 + 0.05);
}

function checkColors(label, set) {
  for (const [key, value] of Object.entries(set)) {
    if (typeof value !== 'string' || !HEX.test(value)) {
      errors.push(`${label}: "${key}" büyük harfli #RRGGBB ya da #RRGGBBAA olmalı (şu an: ${value})`);
    }
  }
}

// ---- base ----
const base = await readJson(join(here, 'base.json'));
for (const [key, value] of Object.entries(base)) {
  if (!/^[a-z]+(\.[a-zA-Z0-9]+)+$/.test(key)) errors.push(`base.json: anahtar adı düz ve noktalı olmalı: "${key}"`);
  if (typeof value === 'object') errors.push(`base.json: "${key}" iç içe nesne olamaz`);
}

// ---- paletler ----
const files = (await readdir(join(here, 'palettes'))).filter((f) => f.endsWith('.json')).sort();
const palettes = {};
let referenceKeys = null;
let referenceWallpaperKeys = null;

for (const file of files) {
  const p = await readJson(join(here, 'palettes', file));
  const label = `palettes/${file}`;
  if (p.id + '.json' !== file) errors.push(`${label}: "id" dosya adıyla aynı olmalı`);
  for (const field of ['id', 'name', 'description', 'scene', 'autoHours', 'wallpaper', 'modes']) {
    if (!(field in p)) errors.push(`${label}: "${field}" eksik`);
  }

  // duvar kâğıdı: soft tam set, vivid yalnız değişen anahtarlar
  const wpSoft = p.wallpaper.soft;
  checkColors(`${label} wallpaper.soft`, wpSoft);
  checkColors(`${label} wallpaper.vivid`, p.wallpaper.vivid);
  const wpKeys = Object.keys(wpSoft).sort().join(',');
  if (referenceWallpaperKeys && wpKeys !== referenceWallpaperKeys) errors.push(`${label}: duvar kâğıdı anahtarları diğer paletlerle aynı değil`);
  referenceWallpaperKeys ||= wpKeys;
  for (const k of Object.keys(p.wallpaper.vivid)) if (!(k in wpSoft)) errors.push(`${label}: wallpaper.vivid "${k}" soft sette yok`);

  const wallpaper = {
    soft: { ...wpSoft },
    vivid: { ...wpSoft, ...p.wallpaper.vivid },
  };

  const sets = {};
  for (const mode of MODES) {
    const m = p.modes[mode];
    if (!m) { errors.push(`${label}: "${mode}" modu eksik`); continue; }
    checkColors(`${label} ${mode}.soft`, m.soft);
    checkColors(`${label} ${mode}.vivid`, m.vivid || {});
    const keys = Object.keys(m.soft).sort().join(',');
    if (referenceKeys && keys !== referenceKeys) {
      const a = new Set(referenceKeys.split(','));
      const b = new Set(Object.keys(m.soft));
      const missing = [...a].filter((k) => !b.has(k));
      const extra = [...b].filter((k) => !a.has(k));
      errors.push(`${label} ${mode}.soft: anahtarlar farklı. eksik: [${missing}] fazla: [${extra}]`);
    }
    referenceKeys ||= keys;
    for (const k of Object.keys(m.vivid || {})) if (!(k in m.soft)) errors.push(`${label} ${mode}.vivid: "${k}" soft sette yok`);

    sets[mode] = {};
    for (const sat of SATURATIONS) {
      sets[mode][sat] = sat === 'soft' ? { ...m.soft } : { ...m.soft, ...(m.vivid || {}) };
    }
  }

  palettes[p.id] = {
    id: p.id,
    name: p.name,
    description: p.description,
    scene: p.scene,
    autoHours: p.autoHours,
    wallpaper,
    sets,
  };
}

// ---- kontrast raporu ----
const report = [];
for (const p of Object.values(palettes)) {
  for (const mode of MODES) {
    for (const sat of SATURATIONS) {
      const s = p.sets[mode]?.[sat];
      if (!s) continue;
      for (const surface of ['surface.shell', 'surface.base', 'surface.raised']) {
        for (const text of ['text.primary', 'text.secondary', 'text.tertiary', 'accent.ink']) {
          const c = contrast(s[text], s[surface]);
          const min = 4.5;
          if (c < min) warnings.push(`${p.id} ${mode}/${sat}: ${text} / ${surface} = ${c.toFixed(2)} (< ${min})`);
        }
      }
      const onAccent = contrast(s['text.onAccent'], s['accent.primary']);
      if (onAccent < 4.5) warnings.push(`${p.id} ${mode}/${sat}: text.onAccent / accent.primary = ${onAccent.toFixed(2)}`);
      report.push(
        `${p.id.padEnd(7)} ${mode.padEnd(5)} ${sat.padEnd(5)}  ` +
        `primary/shell ${contrast(s['text.primary'], s['surface.shell']).toFixed(1).padStart(5)}  ` +
        `secondary/base ${contrast(s['text.secondary'], s['surface.base']).toFixed(1).padStart(5)}  ` +
        `tertiary/base ${contrast(s['text.tertiary'], s['surface.base']).toFixed(1).padStart(5)}`
      );
    }
  }
}

if (errors.length) {
  console.error('Belirteç hataları:\n  ' + errors.join('\n  '));
  process.exit(1);
}

const order = Object.values(palettes)
  .sort((a, b) => a.autoHours.from - b.autoHours.from)
  .map((p) => p.id);

const data = { base, order, palettes };
const banner = `// OTOMATİK ÜRETİLDİ — elle düzenleme. Kaynak: tokens/*.json, üretici: node tokens/build.mjs\n`;
await writeFile(outFile, banner + 'window.MB_TOKENS = ' + JSON.stringify(data, null, 2) + ';\n');

console.log(`Yazıldı: ${outFile}`);

// ---- masaüstü çıktıları: Hyprland (Lua) ve kabuk (JSON) ----
// Etkin seçim (palet, mod, doygunluk) makineye özgüdür; üretilen dosyalar depoya girmez (.gitignore).
//   node tokens/build.mjs --palette sedef --mode dark --saturation vivid
// Argüman verilmezse son seçim (generated/active.json) korunur.
const activeFile = join(root, 'generated', 'active.json');
let active = { palette: order[0], mode: 'dark', saturation: 'soft' };
try { active = { ...active, ...(await readJson(activeFile)) }; } catch { /* ilk çalıştırma */ }
const argv = process.argv.slice(2);
for (let i = 0; i < argv.length; i += 2) {
  const key = argv[i].replace(/^--/, '');
  if (!['palette', 'mode', 'saturation'].includes(key) || argv[i + 1] === undefined) {
    console.error(`Bilinmeyen argüman: ${argv[i]}`);
    process.exit(1);
  }
  active[key] = argv[i + 1];
}
if (!palettes[active.palette]) { console.error(`Palet yok: ${active.palette} (var olanlar: ${order.join(', ')})`); process.exit(1); }
if (!MODES.includes(active.mode)) { console.error(`Mod yok: ${active.mode}`); process.exit(1); }
if (!SATURATIONS.includes(active.saturation)) { console.error(`Doygunluk yok: ${active.saturation}`); process.exit(1); }

const chosen = palettes[active.palette];
const resolved = {
  active,
  name: chosen.name,
  scene: chosen.scene,
  base,
  color: chosen.sets[active.mode][active.saturation],
  wallpaper: chosen.wallpaper[active.saturation],
  palettes: order.map((id) => {
    const wp = palettes[id].wallpaper[active.saturation];
    return {
      id,
      name: palettes[id].name,
      scene: palettes[id].scene,
      hours: `${String(palettes[id].autoHours.from).padStart(2, '0')}–${String(palettes[id].autoHours.to).padStart(2, '0')}`,
      from: palettes[id].autoHours.from,
      to: palettes[id].autoHours.to,
      swatch: ['wallpaper.sky.0', 'wallpaper.sky.1', 'wallpaper.sky.2', 'wallpaper.sky.3'].map((k) => wp[k]),
    };
  }),
};

const luaValue = (v) => (typeof v === 'number' ? String(v) : typeof v === 'boolean' ? String(v) : JSON.stringify(String(v)));
const luaTable = (obj, indent = '  ') =>
  '{\n' + Object.entries(obj).map(([k, v]) => `${indent}[${JSON.stringify(k)}] = ${typeof v === 'object' ? luaTable(v, indent + '  ') : luaValue(v)},`).join('\n') + `\n${indent.slice(2)}}`;
const luaBanner = '-- OTOMATİK ÜRETİLDİ — elle düzenleme. Kaynak: tokens/*.json, üretici: node tokens/build.mjs\n';
const lua = luaBanner + 'return ' + luaTable({ active: resolved.active, name: resolved.name, base: resolved.base, color: resolved.color, wallpaper: resolved.wallpaper }) + '\n';

// hyprlock: renkler değişken olarak; düzen hypr/hyprlock.conf içinde.
const lockColor = (key) => `rgba(${resolved.color[key].slice(1).toLowerCase().padEnd(8, 'f')})`;
const lock = [
  '# OTOMATİK ÜRETİLDİ — elle düzenleme. Kaynak: tokens/*.json, üretici: node tokens/build.mjs',
  `$mb_shell = ${lockColor('surface.shell')}`,
  `$mb_raised = ${lockColor('surface.shellRaised')}`,
  `$mb_text = ${lockColor('text.primary')}`,
  `$mb_text2 = ${lockColor('text.secondary')}`,
  `$mb_accent = ${lockColor('accent.primary')}`,
  `$mb_accent2 = ${lockColor('accent.secondary')}`,
  `$mb_accent3 = ${lockColor('accent.tertiary')}`,
  `$mb_danger = ${lockColor('state.danger')}`,
  `$mb_ok = ${lockColor('state.success')}`,
  `$mb_font = ${String(base['font.family.sans']).split(',')[0].replace(/"/g, '').trim()}`,
  `$mb_font_display = ${String(base['font.family.display']).split(',')[0].replace(/"/g, '').trim()}`,
  '',
].join('\n');

// Qt ve KDE uygulamaları (Dolphin): renkler ve yazı tipleri aynı belirteçlerden.
// tools/kur.sh bu iki dosyayı ~/.config altına bağlar; uygulama yeniden açılınca yeni paleti alır.
const C = resolved.color;
const sansName = String(base['font.family.sans']).split(',')[0].replace(/"/g, '').trim();
const monoName = String(base['font.family.mono']).split(',')[0].replace(/"/g, '').trim();
const argb = (key) => '#ff' + C[key].slice(1, 7).toLowerCase();
const qtRoles = (text) => [
  text, 'surface.raised', 'surface.overlay', 'surface.raised', 'surface.sunken', 'surface.base', // WindowText Button Light Midlight Dark Mid
  text, 'text.primary', text, 'surface.raised', 'surface.base', 'surface.shell',                 // Text BrightText ButtonText Base Window Shadow
  'accent.primary', 'text.onAccent', 'accent.tertiary', 'accent.secondary',                      // Highlight HighlightedText Link LinkVisited
  'surface.base', text, 'surface.overlay', 'text.primary', 'text.tertiary',                      // AlternateBase NoRole ToolTipBase ToolTipText PlaceholderText
].map(argb).join(', ');
const qt6ct = [
  '# OTOMATİK ÜRETİLDİ — elle düzenleme. Kaynak: tokens/*.json, üretici: node tokens/build.mjs',
  '[ColorScheme]',
  `active_colors=${qtRoles('text.primary')}`,
  `disabled_colors=${qtRoles('text.tertiary')}`,
  `inactive_colors=${qtRoles('text.primary')}`,
  '',
].join('\n');

const rgbTriple = (key) => { const h = C[key]; return [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16)).join(','); };
const kdeGroup = (name, bg, alt) => [
  `[Colors:${name}]`,
  `BackgroundNormal=${rgbTriple(bg)}`,
  `BackgroundAlternate=${rgbTriple(alt)}`,
  `ForegroundNormal=${rgbTriple(name === 'Selection' ? 'text.onAccent' : 'text.primary')}`,
  `ForegroundInactive=${rgbTriple(name === 'Selection' ? 'text.onAccent' : 'text.tertiary')}`,
  `ForegroundActive=${rgbTriple('accent.ink')}`,
  `ForegroundLink=${rgbTriple('accent.tertiary')}`,
  `ForegroundVisited=${rgbTriple('accent.secondary')}`,
  `ForegroundNegative=${rgbTriple('state.danger')}`,
  `ForegroundNeutral=${rgbTriple('state.warning')}`,
  `ForegroundPositive=${rgbTriple('state.success')}`,
  `DecorationFocus=${rgbTriple('accent.primary')}`,
  `DecorationHover=${rgbTriple('accent.secondary')}`,
  '',
].join('\n');
const qFont = (family, pt, weight = 400) => `${family},${pt},-1,5,${weight},0,0,0,0,0,0,0,0,0,0,1`;
const kdeglobals = [
  '# OTOMATİK ÜRETİLDİ — elle düzenleme. Kaynak: tokens/*.json, üretici: node tokens/build.mjs',
  '[General]',
  'ColorScheme=MorningBliss',
  `font=${qFont(sansName, 11)}`,
  `menuFont=${qFont(sansName, 11)}`,
  `toolBarFont=${qFont(sansName, 10)}`,
  `smallestReadableFont=${qFont(sansName, 9)}`,
  `fixed=${qFont(monoName, 11)}`,
  'TerminalApplication=kitty',
  '',
  '[WM]',
  `activeFont=${qFont(sansName, 11, 600)}`,
  '',
  '[KDE]',
  'SingleClick=false',
  '',
  '[Icons]',
  `Theme=${active.mode === 'dark' ? 'breeze-dark' : 'breeze'}`,
  '',
  kdeGroup('View', 'surface.raised', 'surface.base'),
  kdeGroup('Window', 'surface.base', 'surface.raised'),
  kdeGroup('Button', 'surface.overlay', 'surface.raised'),
  kdeGroup('Header', 'surface.base', 'surface.raised'),
  kdeGroup('Complementary', 'surface.sunken', 'surface.base'),
  kdeGroup('Tooltip', 'surface.overlay', 'surface.raised'),
  kdeGroup('Selection', 'accent.primary', 'accent.secondary'),
].join('\n');

// Bütün paletlerin duvar kâğıdı renkleri: tools/duvar-uret.sh bunlardan PNG üretir (skwd-wall kitaplığı için).
const wallpapers = order.flatMap((id) => SATURATIONS.map((sat) => ({
  file: `${palettes[id].name} - ${sat === 'soft' ? 'yumusak' : 'canli'}`,
  scene: palettes[id].scene,
  colors: palettes[id].wallpaper[sat],
})));

const targets = [
  [join(root, 'hypr', 'generated', 'hyprlock-colors.conf'), lock],
  [join(root, 'generated', 'qt6ct-colors.conf'), qt6ct],
  [join(root, 'generated', 'kdeglobals'), kdeglobals],
  [join(root, 'generated', 'wallpapers.json'), JSON.stringify(wallpapers, null, 2) + '\n'],
  [join(root, 'generated', 'active.json'), JSON.stringify(active, null, 2) + '\n'],
  [join(root, 'hypr', 'generated', 'tokens.lua'), lua],
  [join(root, 'shell', 'generated', 'tokens.json'), JSON.stringify(resolved, null, 2) + '\n'],
];
for (const [file, content] of targets) {
  await mkdir(dirname(file), { recursive: true });
  await writeFile(file, content);
  console.log(`Yazıldı: ${file}`);
}
console.log(`Etkin: ${chosen.name} · ${active.mode} · ${active.saturation}`);
console.log(`Paletler: ${order.join(', ')}  ·  ${Object.keys(base).length} temel belirteç  ·  ${referenceKeys.split(',').length} renk anahtarı/set`);
console.log('\nKontrast (WCAG oranı):');
console.log('  ' + report.join('\n  '));
if (warnings.length) console.log('\nUyarılar:\n  ' + warnings.join('\n  '));
else console.log('\nUyarı yok: bütün metin kademeleri 4.5:1 üstünde.');

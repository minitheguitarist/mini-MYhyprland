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
  dark: chosen.sets.dark[active.saturation],   // kilit ekranı modu ne olursa olsun koyudur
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
// qt6ct ve qt5ct aynı biçimi okur: durum başına 21 renk. Dosyada yorum satırı bırakılmaz.
const qt6ct = [
  '[ColorScheme]',
  `active_colors=${qtRoles('text.primary')}`,
  `disabled_colors=${qtRoles('text.tertiary')}`,
  `inactive_colors=${qtRoles('text.primary')}`,
  '',
].join('\n');
const qt5ct = qt6ct;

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
  // KDE uygulamaları (KColorSchemeManager) şemayı buradan seçer; yoksa sistemin koyu/açık tahminine göre
  // Breeze'e düşer ve zemin açık, yazı açık kalır.
  '[UiSettings]',
  'ColorScheme=MorningBliss',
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

// ---- Kitty ve Zed temaları ----
// Kitty etkin seti kullanır (kitty SIGUSR1 ile yeniden okur). Zed dosyasında etkin paletin koyu ve açık
// hali birlikte durur; Zed hangisini kullanacağını sistemin koyu/açık tercihinden seçer.
const hex6 = (set, key) => set[key].slice(0, 7);

// Uçbirimin "normal" renkleri (1–6) orta ton olmalı: istem temaları bu renkleri şerit zemini yapıp üstüne
// beyaz yazar, aynı renkler koyu zeminde yazı rengi olarak da kullanılır. Paletin pastel tonu ikisine de
// yetmez; aynı renk özü korunup parlaklık hedefe çekilir. Pasteller "parlak" renklerde (9–14) kalır.
// Hedef bağıl parlaklık 0,2: beyazla ve koyu zeminle yaklaşık 4:1. Sarı geleneksel olarak daha açıktır.
const relLum = ([r, g, b]) => {
  const f = (v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; };
  return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b);
};
const hslToRgb = (h, sat, l) => {
  const k = (n) => (n + h / 30) % 12, a2 = sat * Math.min(l, 1 - l);
  return [0, 8, 4].map((n) => Math.round(255 * (l - a2 * Math.max(-1, Math.min(k(n) - 3, 9 - k(n), 1)))));
};
const deepen = (hex, target) => {
  const [r, g, b] = [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16) / 255);
  const max = Math.max(r, g, b), min = Math.min(r, g, b), d = max - min;
  let h = 0;
  if (d) h = max === r ? ((g - b) / d) % 6 : max === g ? (b - r) / d + 2 : (r - g) / d + 4;
  h = (h * 60 + 360) % 360;
  const sat = Math.min(0.62, Math.max(0.45, d ? d / (1 - Math.abs(max + min - 1)) : 0));
  let lo = 0, hi = 1;
  for (let i = 0; i < 24; i++) { const mid = (lo + hi) / 2; if (relLum(hslToRgb(h, sat, mid)) < target) lo = mid; else hi = mid; }
  return '#' + hslToRgb(h, sat, (lo + hi) / 2).map((v) => v.toString(16).padStart(2, '0')).join('').toUpperCase();
};
const ANSI_TARGET = { red: 0.2, green: 0.2, yellow: 0.5, blue: 0.2, magenta: 0.12, cyan: 0.2 };
const ansiNormal = (set, n) => (ANSI_TARGET[n] ? deepen(hex6(set, 'ansi.' + n), ANSI_TARGET[n]) : hex6(set, 'ansi.' + n));

const withAlpha = (set, key, aa) => set[key].slice(0, 7) + aa;
const kitty = [
  '# OTOMATİK ÜRETİLDİ — elle düzenleme. Kaynak: tokens/*.json, üretici: node tokens/build.mjs',
  `foreground ${hex6(C, 'text.primary')}`,
  `background ${hex6(C, 'surface.base')}`,
  `selection_foreground ${hex6(C, 'text.onAccent')}`,
  `selection_background ${hex6(C, 'accent.primary')}`,
  `cursor ${hex6(C, 'accent.primary')}`,
  `cursor_text_color ${hex6(C, 'text.onAccent')}`,
  `url_color ${hex6(C, 'accent.tertiary')}`,
  `active_border_color ${hex6(C, 'accent.primary')}`,
  `inactive_border_color ${hex6(C, 'surface.overlay')}`,
  `bell_border_color ${hex6(C, 'state.warning')}`,
  `active_tab_foreground ${hex6(C, 'text.onAccent')}`,
  `active_tab_background ${hex6(C, 'accent.primary')}`,
  `inactive_tab_foreground ${hex6(C, 'text.secondary')}`,
  `inactive_tab_background ${hex6(C, 'surface.raised')}`,
  `tab_bar_background ${hex6(C, 'surface.sunken')}`,
  `mark1_foreground ${hex6(C, 'text.onAccent')}`,
  `mark1_background ${hex6(C, 'accent.secondary')}`,
  ...['black', 'red', 'green', 'yellow', 'blue', 'magenta', 'cyan', 'white'].flatMap((n, i) => [
    `color${i} ${ansiNormal(C, n)}`,
    `color${i + 8} ${hex6(C, 'ansi.bright' + n[0].toUpperCase() + n.slice(1))}`,
  ]),
  '',
].join('\n');

const zedStyle = (S) => {
  const c = (k) => hex6(S, k), a = (k, aa) => withAlpha(S, k, aa);
  const status = (name, k) => ({ [name]: c(k), [`${name}.background`]: a(k, '26'), [`${name}.border`]: a(k, '66') });
  const ansi = {};
  for (const n of ['black', 'red', 'green', 'yellow', 'blue', 'magenta', 'cyan', 'white']) {
    ansi[`terminal.ansi.${n}`] = ansiNormal(S, n);
    ansi[`terminal.ansi.bright_${n}`] = c('ansi.bright' + n[0].toUpperCase() + n.slice(1));
    ansi[`terminal.ansi.dim_${n}`] = a('ansi.' + n, 'b3');
  }
  const syn = (k, extra = {}) => ({ color: c(k), font_style: null, font_weight: null, ...extra });
  return {
    'background': c('surface.sunken'),
    'surface.background': c('surface.base'),
    'elevated_surface.background': c('surface.raised'),
    'panel.background': c('surface.base'),
    'panel.focused_border': a('accent.primary', '99'),
    'pane.focused_border': a('accent.primary', '66'),
    'title_bar.background': c('surface.sunken'),
    'title_bar.inactive_background': c('surface.sunken'),
    'status_bar.background': c('surface.sunken'),
    'toolbar.background': c('surface.base'),
    'tab_bar.background': c('surface.sunken'),
    'tab.inactive_background': c('surface.sunken'),
    'tab.active_background': c('surface.base'),
    'editor.background': c('surface.base'),
    'editor.gutter.background': c('surface.base'),
    'editor.subheader.background': c('surface.raised'),
    'editor.foreground': c('text.primary'),
    'editor.line_number': c('text.tertiary'),
    'editor.active_line_number': c('text.primary'),
    'editor.active_line.background': a('surface.overlay', '80'),
    'editor.highlighted_line.background': a('surface.overlay', '99'),
    'editor.invisible': a('text.tertiary', '80'),
    'editor.wrap_guide': a('text.tertiary', '26'),
    'editor.active_wrap_guide': a('text.tertiary', '4d'),
    'editor.document_highlight.read_background': a('accent.tertiary', '26'),
    'editor.document_highlight.write_background': a('accent.secondary', '33'),
    'search.match_background': a('accent.warm', '59'),
    'text': c('text.primary'),
    'text.muted': c('text.secondary'),
    'text.placeholder': c('text.tertiary'),
    'text.disabled': c('text.tertiary'),
    'text.accent': c('accent.ink'),
    'icon': c('text.primary'),
    'icon.muted': c('text.secondary'),
    'icon.disabled': c('text.tertiary'),
    'icon.placeholder': c('text.tertiary'),
    'icon.accent': c('accent.primary'),
    'border': a('text.tertiary', '33'),
    'border.variant': a('text.tertiary', '1f'),
    'border.focused': c('focus.ring'),
    'border.selected': a('accent.primary', '99'),
    'border.transparent': '#00000000',
    'border.disabled': a('text.tertiary', '1a'),
    'element.background': c('surface.raised'),
    'element.hover': c('surface.overlay'),
    'element.active': a('accent.primary', '40'),
    'element.selected': a('accent.primary', '33'),
    'element.disabled': c('surface.raised'),
    'ghost_element.background': '#00000000',
    'ghost_element.hover': a('surface.overlay', 'cc'),
    'ghost_element.active': a('accent.primary', '33'),
    'ghost_element.selected': a('accent.primary', '26'),
    'ghost_element.disabled': '#00000000',
    'drop_target.background': a('accent.primary', '33'),
    'link_text.hover': c('accent.tertiary'),
    'scrollbar.thumb.background': a('text.tertiary', '4d'),
    'scrollbar.thumb.hover_background': a('text.tertiary', '80'),
    'scrollbar.thumb.border': '#00000000',
    'scrollbar.track.background': '#00000000',
    'scrollbar.track.border': '#00000000',
    'terminal.background': c('surface.base'),
    'terminal.foreground': c('text.primary'),
    'terminal.bright_foreground': c('text.primary'),
    'terminal.dim_foreground': c('text.secondary'),
    ...ansi,
    ...status('error', 'state.danger'), ...status('deleted', 'state.danger'), ...status('conflict', 'state.warning'),
    ...status('warning', 'state.warning'), ...status('modified', 'state.warning'),
    ...status('success', 'state.success'), ...status('created', 'state.success'),
    ...status('info', 'state.info'), ...status('hint', 'accent.secondary'), ...status('renamed', 'accent.tertiary'),
    ...status('predictive', 'text.tertiary'), ...status('hidden', 'text.tertiary'), ...status('ignored', 'text.tertiary'),
    ...status('unreachable', 'text.tertiary'),
    'players': ['accent.primary', 'accent.tertiary', 'accent.secondary', 'accent.warm'].map((k) => ({ cursor: c(k), background: c(k), selection: a(k, '40') })),
    'syntax': {
      'comment': syn('text.tertiary', { font_style: 'italic' }),
      'comment.doc': syn('text.secondary', { font_style: 'italic' }),
      'keyword': syn('accent.primary'),
      'function': syn('accent.tertiary'),
      'function.method': syn('accent.tertiary'),
      'type': syn('accent.secondary'),
      'constructor': syn('accent.secondary'),
      'string': syn('ansi.green'),
      'string.escape': syn('ansi.cyan'),
      'string.regex': syn('ansi.cyan'),
      'string.special': syn('accent.warm'),
      'number': syn('accent.warm'),
      'boolean': syn('accent.warm'),
      'constant': syn('accent.warm'),
      'variable': syn('text.primary'),
      'variable.special': syn('accent.ink'),
      'property': syn('ansi.cyan'),
      'attribute': syn('accent.warm'),
      'tag': syn('accent.primary'),
      'operator': syn('text.secondary'),
      'punctuation': syn('text.secondary'),
      'punctuation.bracket': syn('text.secondary'),
      'punctuation.delimiter': syn('text.secondary'),
      'punctuation.special': syn('accent.secondary'),
      'label': syn('accent.secondary'),
      'namespace': syn('text.secondary'),
      'embedded': syn('text.primary'),
      'link_text': syn('accent.tertiary'),
      'link_uri': syn('ansi.cyan'),
      'title': syn('accent.primary', { font_weight: 600 }),
      'emphasis': syn('accent.ink', { font_style: 'italic' }),
      'emphasis.strong': syn('accent.ink', { font_weight: 700 }),
      'primary': syn('text.primary'),
      'preproc': syn('accent.secondary'),
      'enum': syn('accent.secondary'),
      'variant': syn('accent.tertiary'),
    },
  };
};
const zed = JSON.stringify({
  $schema: 'https://zed.dev/schema/themes/v0.2.0.json',
  name: 'Morning Bliss',
  author: 'mini-MYhyprland',
  themes: [
    { name: 'Morning Bliss Dark', appearance: 'dark', style: zedStyle(chosen.sets.dark[active.saturation]) },
    { name: 'Morning Bliss Light', appearance: 'light', style: zedStyle(chosen.sets.light[active.saturation]) },
  ],
}, null, 2) + '\n';

// KDE uygulamaları (Dolphin) açılırken kdeglobals'taki ColorScheme adını renk şemaları arasında arar;
// bulamazsa açık renkli varsayılan palete döner ve yazılar okunmaz olur. Aynı renkler bu yüzden adıyla
// bir şema dosyası olarak da üretilir (~/.local/share/color-schemes/MorningBliss.colors).
const kdeColors = [
  '[General]',
  'ColorScheme=MorningBliss',
  'Name=MorningBliss',
  '',
  '[KDE]',
  'contrast=4',
  '',
  ...['View', 'Window', 'Button', 'Header', 'Complementary', 'Tooltip', 'Selection'].map((g) => kdeglobals.split('\n\n').find((b) => b.startsWith(`[Colors:${g}]`)) + '\n'),
  '[WM]',
  `activeBackground=${rgbTriple('surface.base')}`,
  `activeForeground=${rgbTriple('text.primary')}`,
  `inactiveBackground=${rgbTriple('surface.sunken')}`,
  `inactiveForeground=${rgbTriple('text.tertiary')}`,
  '',
].join('\n');

const targets = [
  [join(root, 'hypr', 'generated', 'hyprlock-colors.conf'), lock],
  [join(root, 'generated', 'qt6ct-colors.conf'), qt6ct],
  [join(root, 'generated', 'qt5ct-colors.conf'), qt5ct],
  [join(root, 'generated', 'kdeglobals'), kdeglobals],
  [join(root, 'generated', 'MorningBliss.colors'), kdeColors],
  [join(root, 'generated', 'kitty-theme.conf'), kitty],
  [join(root, 'generated', 'zed-theme.json'), zed],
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

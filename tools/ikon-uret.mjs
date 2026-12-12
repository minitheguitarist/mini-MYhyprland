#!/usr/bin/env node
// Prototipteki ikon setini (prototype/scripts/icons.js) kabuğun okuyacağı shell/IconData.js dosyasına çevirir.
import { readFile, writeFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
const root = join(dirname(fileURLToPath(import.meta.url)), '..');
let src = await readFile(join(root, 'prototype/scripts/icons.js'), 'utf8');
src = src.replace('window.MB.icon = icon;', 'window.MB.icon = icon; window.MB.iconData = I;');
const window = { MB: {} };
new Function('window', src)(window);
const out = '// OTOMATİK ÜRETİLDİ — kaynak: prototype/scripts/icons.js, üretici: node tools/ikon-uret.mjs\n.pragma library\nvar data = ' +
  JSON.stringify(window.MB.iconData, null, 1) + ';\n';
await writeFile(join(root, 'shell/IconData.js'), out);
console.log(`Yazıldı: shell/IconData.js (${Object.keys(window.MB.iconData).length} ikon)`);

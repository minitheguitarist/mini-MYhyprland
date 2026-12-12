// Kaynak: prototype/scripts/wallpaper.js (sahne tanımları ve çizim işlevleri oradan taşındı; tane dokusu hariç).
// Prototipteki prosedürel sahnelerin (saten bantlar, cam kıvrımlar) QML Canvas için taşınmış hâli.
.pragma library
var PERIOD = 70;
var SCENES = {
  satin: {
    glows: [[0.18, 0.12, 0.55], [0.86, 0.82, 0.5]],
    bands: [
      { p: [[-0.2, 0.18], [0.3, -0.08], [0.62, 0.46], [1.2, 0.02]], w: 0.24, c: ['ribbon.2', 'ribbon.0'], amp: 0.035, ph: 3.1 },
      { p: [[-0.15, 0.6], [0.28, 0.22], [0.66, 0.82], [1.2, 0.2]], w: 0.3, c: ['ribbon.1', 'ribbon.2'], amp: 0.04, ph: 1.7 },
      { p: [[-0.2, 1.02], [0.22, 0.6], [0.58, 1.12], [1.2, 0.5]], w: 0.38, c: ['ribbon.0', 'ribbon.1'], amp: 0.03, ph: 0 },
    ],
    glass: [{ p: [[-0.1, 0.8], [0.34, 0.32], [0.62, 0.95], [1.1, 0.34]], w: 0.016, amp: 0.025, ph: 0.6, iris: 0.3 }],
  },
  ribbon: {
    glows: [[0.75, 0.1, 0.65], [0.1, 0.9, 0.45]],
    bands: [
      { p: [[-0.2, 1.05], [0.3, 0.78], [0.7, 1.05], [1.2, 0.72]], w: 0.3, c: ['ribbon.0', 'ribbon.1'], amp: 0.025, ph: 0.4 },
      { p: [[-0.2, 0.12], [0.35, 0.3], [0.7, -0.05], [1.2, 0.08]], w: 0.18, c: ['ribbon.2', 'ribbon.1'], amp: 0.03, ph: 2.2 },
    ],
    glass: [
      { p: [[-0.1, 0.72], [0.3, 0.3], [0.7, 0.72], [1.1, 0.28]], w: 0.055, amp: 0.03, ph: 1.1, iris: 0.55 },
      { p: [[-0.1, 0.8], [0.32, 0.42], [0.72, 0.8], [1.1, 0.4]], w: 0.008, amp: 0.03, ph: 1.4, iris: 0.2 },
    ],
  },
  scurve: {
    glows: [[0.1, 0.2, 0.6], [0.9, 0.75, 0.55]],
    bands: [
      { p: [[0.05, -0.25], [1.05, 0.25], [-0.05, 0.75], [0.95, 1.25]], w: 0.42, c: ['ribbon.0', 'ribbon.2'], amp: 0.03, ph: 0.2, vertical: true },
      { p: [[0.3, -0.25], [1.3, 0.3], [0.2, 0.7], [1.2, 1.25]], w: 0.16, c: ['ribbon.1', 'ribbon.0'], amp: 0.035, ph: 2.4, vertical: true },
    ],
    glass: [{ p: [[0.18, -0.15], [1.12, 0.3], [0.05, 0.72], [0.98, 1.15]], w: 0.014, amp: 0.025, ph: 1.3, iris: 0.3, vertical: true }],
  },
  liquid: {
    glows: [[0.25, 0.25, 0.6], [0.8, 0.7, 0.6]],
    bands: [
      { p: [[-0.2, 0.35], [0.25, 0.0], [0.6, 0.6], [1.2, 0.15]], w: 0.28, c: ['ribbon.1', 'ribbon.0'], amp: 0.045, ph: 0.9 },
      { p: [[-0.2, 1.0], [0.35, 0.55], [0.7, 1.15], [1.2, 0.62]], w: 0.36, c: ['ribbon.0', 'ribbon.2'], amp: 0.04, ph: 2.6 },
    ],
    glass: [
      { p: [[-0.1, 0.62], [0.28, 0.2], [0.68, 0.98], [1.1, 0.42]], w: 0.075, amp: 0.035, ph: 0.3, iris: 0.7 },
      { p: [[-0.1, 0.7], [0.3, 0.32], [0.7, 1.05], [1.1, 0.5]], w: 0.01, amp: 0.035, ph: 0.5, iris: 0.25 },
    ],
  },
};


var rgbCache = {};
function rgb(hex) {
  if (!rgbCache[hex]) { var n = parseInt(hex.slice(1, 7), 16); rgbCache[hex] = [(n >> 16) & 255, (n >> 8) & 255, n & 255]; }
  return rgbCache[hex];
}
function mixA(a, b, t) { return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t]; }
function css(c, a) { return "rgba(" + (c[0] | 0) + ", " + (c[1] | 0) + ", " + (c[2] | 0) + ", " + (a === undefined ? 1 : a) + ")"; }

function bez(p, u) {
  const v = 1 - u;
  const a = v * v * v, b = 3 * v * v * u, c = 3 * v * u * u, d = u * u * u;
  return [a * p[0][0] + b * p[1][0] + c * p[2][0] + d * p[3][0], a * p[0][1] + b * p[1][1] + c * p[2][1] + d * p[3][1]];
}
function animated(spec, t, W, H) {
  const period = PERIOD;
  const w = (2 * Math.PI * t) / period;
  return spec.p.map(([x, y], i) => [
    (x + spec.amp * 0.6 * Math.sin(w + spec.ph + i * 1.3)) * W,
    (y + spec.amp * Math.cos(w * 0.8 + spec.ph + i * 0.9)) * H,
  ]);
}
/** Merkez çizgisini örnekler: konum + birim normal. */
function sample(p, n) {
  const out = [];
  for (let i = 0; i <= n; i++) {
    const u = i / n;
    const a = bez(p, Math.max(0, u - 0.002));
    const b = bez(p, Math.min(1, u + 0.002));
    const dx = b[0] - a[0], dy = b[1] - a[1];
    const len = Math.hypot(dx, dy) || 1;
    const c = bez(p, u);
    out.push({ x: c[0], y: c[1], nx: -dy / len, ny: dx / len, u });
  }
  return out;
}

function satinBand(ctx, spec, C, t, W, H) {
  const p = animated(spec, t, W, H);
  const pts = sample(p, 56);
  const width = spec.w * H;
  const K = 48;
  const colA = rgb(C['wallpaper.' + spec.c[0]]);
  const colB = rgb(C['wallpaper.' + spec.c[1]]);
  const shade = rgb(C['wallpaper.shade']);
  const hi = rgb(C['wallpaper.highlight']);
  const start = pts[0], end = pts[pts.length - 1];
  ctx.lineCap = 'round';
  ctx.lineJoin = 'round';
  ctx.lineWidth = (width / K) * 1.9;
  for (let k = 0; k < K; k++) {
    const v = (k + 0.5) / K;
    // saten profili: kenarlarda ve bir iç kıvrımda gölge, iki sırtta parlaklık
    const sh = 0.5 * Math.pow(1 - Math.sin(Math.PI * v), 1.6) + 0.3 * Math.exp(-(((v - 0.64) / 0.09) ** 2));
    const hl = 0.7 * Math.exp(-(((v - 0.3) / 0.1) ** 2)) + 0.3 * Math.exp(-(((v - 0.84) / 0.07) ** 2));
    const a = mixA(mixA(colA, shade, sh), hi, hl);
    const b = mixA(mixA(colB, shade, sh), hi, hl);
    const g = ctx.createLinearGradient(start.x, start.y, end.x, end.y);
    g.addColorStop(0, css(a));
    g.addColorStop(0.55, css(mixA(a, b, 0.55)));
    g.addColorStop(1, css(b));
    ctx.strokeStyle = g;
    // yumuşak kenar
    const edge = Math.min(1, v / 0.14, (1 - v) / 0.14);
    ctx.globalAlpha = edge * edge * (3 - 2 * edge);
    ctx.beginPath();
    for (let i = 0; i < pts.length; i++) {
      const q = pts[i];
      const taper = 0.82 + 0.18 * Math.sin(Math.PI * q.u + spec.ph);
      const off = (v - 0.5) * width * taper;
      const x = q.x + q.nx * off, y = q.y + q.ny * off;
      i ? ctx.lineTo(x, y) : ctx.moveTo(x, y);
    }
    ctx.stroke();
  }
  ctx.globalAlpha = 1;
}

function glassCurve(ctx, spec, C, t, W, H, dpr) {
  const p = animated(spec, t, W, H);
  const pts = sample(p, 80);
  const width = Math.max(spec.w * H, 2 * dpr);
  const edgeAt = (s) => pts.map((q) => {
    const taper = 0.75 + 0.25 * Math.sin(Math.PI * q.u + spec.ph);
    return [q.x + q.nx * s * width * 0.5 * taper, q.y + q.ny * s * width * 0.5 * taper];
  });
  const top = edgeAt(-1), bottom = edgeAt(1);
  const line = (arr) => { ctx.beginPath(); arr.forEach(([x, y], i) => (i ? ctx.lineTo(x, y) : ctx.moveTo(x, y))); };
  const start = pts[0], end = pts[pts.length - 1];

  // altına düşen yumuşak gölge: derinlik
  ctx.save();
  ctx.globalAlpha = 0.1;
  ctx.strokeStyle = css(rgb(C['wallpaper.shade']));
  ctx.lineWidth = width * 1.8 + 6 * dpr;
  ctx.translate(0, width * 0.9 + 4 * dpr);
  line(pts.map((q) => [q.x, q.y]));
  ctx.stroke();
  ctx.restore();

  // gövde: berrak beyaz + yanardöner geçiş
  ctx.beginPath();
  top.forEach(([x, y], i) => (i ? ctx.lineTo(x, y) : ctx.moveTo(x, y)));
  for (let i = bottom.length - 1; i >= 0; i--) ctx.lineTo(bottom[i][0], bottom[i][1]);
  ctx.closePath();
  const g = ctx.createLinearGradient(start.x, start.y, end.x, end.y);
  const iris = [C['wallpaper.iris.0'], C['wallpaper.iris.1'], C['wallpaper.iris.2'], C['wallpaper.iris.0'], C['wallpaper.iris.1']];
  iris.forEach((c, i) => g.addColorStop(i / (iris.length - 1), css(rgb(c), spec.iris)));
  ctx.fillStyle = css(rgb(C['wallpaper.glass.tint']), 0.16);
  ctx.fill();
  ctx.fillStyle = g;
  ctx.fill();

  // hacim: enine ışık profili (üstte parlak sırt, altta hafif gölge, kenara yakın ikinci yansıma)
  const hiC = css(rgb(C['wallpaper.highlight']));
  const shC = css(rgb(C['wallpaper.shade']));
  const K = width > 8 * dpr ? 18 : 3;
  ctx.lineWidth = (width / K) * 1.6;
  for (let k = 0; k < K; k++) {
    const v = (k + 0.5) / K;
    const s = v * 2 - 1;
    const hl = 0.55 * Math.exp(-(((v - 0.2) / 0.09) ** 2)) + 0.22 * Math.exp(-(((v - 0.86) / 0.06) ** 2));
    const sh = 0.16 * Math.exp(-(((v - 0.62) / 0.14) ** 2));
    if (sh > 0.01) { ctx.globalAlpha = sh; ctx.strokeStyle = shC; line(edgeAt(s)); ctx.stroke(); }
    if (hl > 0.01) { ctx.globalAlpha = hl; ctx.strokeStyle = hiC; line(edgeAt(s)); ctx.stroke(); }
  }

  // kenar ışığı: üstte berrak, altta silik
  ctx.globalAlpha = 0.92;
  ctx.strokeStyle = css(rgb(C['wallpaper.glass.edge']));
  ctx.lineWidth = 1.2 * dpr;
  line(top);
  ctx.stroke();
  ctx.globalAlpha = 0.45;
  ctx.lineWidth = 0.8 * dpr;
  line(bottom);
  ctx.stroke();
  ctx.globalAlpha = 1;
}

function paintBackground(ctx, W, H, C, scene) {
  const bg = ctx.createLinearGradient(0, 0, W, H);
  bg.addColorStop(0, C['wallpaper.sky.0']);
  bg.addColorStop(0.38, C['wallpaper.sky.1']);
  bg.addColorStop(0.7, C['wallpaper.sky.2']);
  bg.addColorStop(1, C['wallpaper.sky.3']);
  ctx.fillStyle = bg;
  ctx.fillRect(0, 0, W, H);
  const hi = rgb(C['wallpaper.highlight']);
  for (const [x, y, r] of scene.glows) {
    const rg = ctx.createRadialGradient(x * W, y * H, 0, x * W, y * H, r * Math.max(W, H));
    rg.addColorStop(0, css(hi, 0.55));
    rg.addColorStop(1, css(hi, 0));
    ctx.fillStyle = rg;
    ctx.fillRect(0, 0, W, H);
  }
}

/** Bir sahneyi tuvale çizer. C: duvar kâğıdı renkleri (tokens.json → wallpaper). */
function paint(ctx, W, H, sceneName, C, t, dpr) {
  var scene = SCENES[sceneName] || SCENES.satin;
  ctx.globalAlpha = 1;
  paintBackground(ctx, W, H, C, scene);
  for (var i = 0; i < scene.bands.length; i++) satinBand(ctx, scene.bands[i], C, t || 0, W, H);
  for (var j = 0; j < scene.glass.length; j++) glassCurve(ctx, scene.glass[j], C, t || 0, W, H, dpr || 1);
  ctx.globalAlpha = 1;
}

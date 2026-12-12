/* Prosedürel duvar kâğıtları (Canvas 2D).
 * Her palet bir sahne türü seçer (satin / ribbon / scurve / liquid). Sahne:
 *   1) çok duraklı yumuşak gradyan zemin + iki geniş ışık,
 *   2) saten şeritler: şeridin enine dizilmiş ince çizgilerle çizilir, her çizginin tonu
 *      saten kıvrımı profilinden gelir (gölge → ana renk → parlak sırt),
 *   3) ince cam kıvrım: yanardöner dolgu, üst kenarında berrak ışık çizgisi,
 *   4) bantlaşmayı kırmak için çok hafif gren.
 * Hareketli mod: sahne katmanlara bir kez çizilir, katmanlar çok yavaş kayar (aşağıda "katmanlar").
 * Renklerin tamamı paletin wallpaper.* belirteçlerinden okunur. devicePixelRatio'ya duyarlıdır. */
(function () {
  'use strict';
  const MB = window.MB;

  // Kontrol noktaları ekran oranında (0..1); w: ekran yüksekliğine oran.
  const SCENES = {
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

  /* ---------------------------------------------------------------- renk */
  const rgbCache = {};
  const rgb = (hex) => (rgbCache[hex] ||= MB.color.rgb(hex));
  const mixA = (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t];
  const css = (c, a = 1) => `rgba(${c[0] | 0}, ${c[1] | 0}, ${c[2] | 0}, ${a})`;

  /* ---------------------------------------------------------------- geometri */
  function bez(p, u) {
    const v = 1 - u;
    const a = v * v * v, b = 3 * v * v * u, c = 3 * v * u * u, d = u * u * u;
    return [a * p[0][0] + b * p[1][0] + c * p[2][0] + d * p[3][0], a * p[0][1] + b * p[1][1] + c * p[2][1] + d * p[3][1]];
  }
  function animated(spec, t, W, H) {
    const period = MB.base('motion.wallpaper.periodSeconds');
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

  /* ---------------------------------------------------------------- çizim */
  let grain = null;
  function grainPattern(ctx) {
    if (!grain) {
      grain = document.createElement('canvas');
      grain.width = grain.height = 160;
      const g = grain.getContext('2d');
      const img = g.createImageData(160, 160);
      for (let i = 0; i < img.data.length; i += 4) {
        const v = Math.random() < 0.5 ? 0 : 255;
        img.data[i] = img.data[i + 1] = img.data[i + 2] = v;
        img.data[i + 3] = Math.random() * 10;
      }
      g.putImageData(img, 0, 0);
    }
    return ctx.createPattern(grain, 'repeat');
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
  function paintGrain(ctx, W, H) {
    ctx.globalAlpha = 1;
    ctx.fillStyle = grainPattern(ctx);
    ctx.fillRect(0, 0, W, H);
  }
  const sceneOf = (paletteId) => SCENES[MB.T.palettes[paletteId].scene] || SCENES.satin;

  /** Bir sahneyi tek tuvale çizer (sabit mod, önizlemeler). */
  function paint(ctx, W, H, paletteId, sat, t = 0, dpr = 1) {
    const C = MB.wallpaperColors(paletteId, sat);
    const scene = sceneOf(paletteId);
    paintBackground(ctx, W, H, C, scene);
    for (const band of scene.bands) satinBand(ctx, band, C, t, W, H);
    for (const g of scene.glass) glassCurve(ctx, g, C, t, W, H, dpr);
    paintGrain(ctx, W, H);
  }

  /* ---------------------------------------------------------------- sabit mod: iki tuval (palet değişiminde çapraz geçiş) */
  const canvases = [MB.$('#wp-a'), MB.$('#wp-b')];
  const layerWrap = MB.$('#wp-layers');
  let front = 0;
  let current = null; // "palet|doygunluk"

  function draw(c) {
    const dpr = window.devicePixelRatio || 1;
    const w = Math.round(c.clientWidth * dpr);
    const h = Math.round(c.clientHeight * dpr);
    if (c.width !== w || c.height !== h) { c.width = w; c.height = h; }
    paint(c.getContext('2d'), w, h, MB.effectivePalette(), MB.state.saturation, 0, dpr);
  }

  /* ---------------------------------------------------------------- hareketli mod: katmanlar
   * Sahne bir kez katmanlara çizilir (zemin, her saten şerit, cam + gren). Hareket, katmanların
   * çok yavaş transform kaymasıyla yapılır: her karede yeniden çizim yok, yalnız birleştirici (compositor) işi.
   * Şeritler yumuşak olduğu için düşük çözünürlükte, cam kenarı keskin kalsın diye tam çözünürlükte tutulur. */
  let layers = [];
  function buildLayers() {
    const paletteId = MB.effectivePalette();
    const C = MB.wallpaperColors(paletteId, MB.state.saturation);
    const scene = sceneOf(paletteId);
    const dpr = window.devicePixelRatio || 1;
    const W = layerWrap.clientWidth, H = layerWrap.clientHeight;
    const make = (scale) => {
      const c = document.createElement('canvas');
      c.className = 'wp-layer';
      c.width = Math.round(W * dpr * scale);
      c.height = Math.round(H * dpr * scale);
      return c;
    };
    const next = [];
    const bg = make(0.5);
    paintBackground(bg.getContext('2d'), bg.width, bg.height, C, scene);
    next.push(bg);
    for (const band of scene.bands) {
      const c = make(0.6);
      satinBand(c.getContext('2d'), band, C, 0, c.width, c.height);
      next.push(c);
    }
    const top = make(1);
    const tctx = top.getContext('2d');
    for (const g of scene.glass) glassCurve(tctx, g, C, 0, top.width, top.height, dpr);
    paintGrain(tctx, top.width, top.height);
    next.push(top);
    layerWrap.replaceChildren(...next);
    layers = next;
    applyLayerTransforms();
  }
  function clearLayers() {
    layerWrap.replaceChildren();
    layers = [];
  }

  let sceneTime = 0;
  let raf = 0;
  let lastFrame = 0;
  function applyLayerTransforms() {
    const period = MB.base('motion.wallpaper.periodSeconds');
    const w = (2 * Math.PI * sceneTime) / period;
    layers.forEach((c, i) => {
      if (i === 0) return; // zemin sabit
      const ph = i * 1.7;
      const tx = 2.4 * Math.sin(w + ph);
      const ty = 3.2 * Math.cos(w * 0.8 + ph);
      const rot = 0.8 * Math.sin(w * 0.6 + ph);
      const sc = 1.05 + 0.02 * Math.sin(w * 0.7 + ph);
      c.style.transform = `translate(${tx.toFixed(3)}%, ${ty.toFixed(3)}%) rotate(${rot.toFixed(3)}deg) scale(${sc.toFixed(4)})`;
    });
  }
  function loop(now) {
    raf = 0;
    if (!MB.fx().wallpaperMotion) return;
    const fps = MB.base('motion.wallpaper.fps');
    const dt = lastFrame ? (now - lastFrame) / 1000 : 0;
    if (!lastFrame || dt >= 1 / fps - 0.002) {
      sceneTime += Math.min(dt, 0.25);
      lastFrame = now;
      applyLayerTransforms();
    }
    raf = requestAnimationFrame(loop);
  }

  /** Mod ve hareket durumunu uygular: hareketli modda katmanlar görünür; pilde/oyunda/gizli sekmede donar. */
  function update() {
    const animatedMode = MB.state.wallpaperMode === 'animated';
    layerWrap.hidden = !animatedMode;
    if (animatedMode && !layers.length) buildLayers();
    if (!animatedMode && layers.length) clearLayers();
    if (MB.fx().wallpaperMotion) {
      if (!raf) {
        lastFrame = 0;
        raf = requestAnimationFrame(loop);
      }
    } else if (raf) {
      cancelAnimationFrame(raf);
      raf = 0;
    }
  }

  function render({ crossfade } = {}) {
    const key = MB.effectivePalette() + '|' + MB.state.saturation;
    const changed = key !== current;
    current = key;
    const fade = changed && crossfade && MB.fx().animations && !MB.reducedMotion;
    if (fade) {
      const back = canvases[1 - front];
      draw(back);
      back.style.zIndex = 1;
      canvases[front].style.zIndex = 0;
      back.style.opacity = 1;
      const old = canvases[front];
      back.animate([{ opacity: 0 }, { opacity: 1 }], { duration: MB.base('motion.duration.fade') * 3.5, easing: MB.base('motion.easing.fade') }).onfinish = () => (old.style.opacity = 0);
      front = 1 - front;
    } else if (changed || !canvases[front].width) {
      draw(canvases[front]);
      canvases[front].style.opacity = 1;
      canvases[front].style.zIndex = 1;
      canvases[1 - front].style.opacity = 0;
    }
    if (changed && layers.length) {
      // hareketli katmanları yeni paletle yeniden kur; alttaki sabit tuval geçişi gösterir
      const rebuild = () => { buildLayers(); layerWrap.animate([{ opacity: 0 }, { opacity: 1 }], { duration: fade ? MB.base('motion.duration.fade') * 2 : 0 }); };
      if (fade) layerWrap.animate([{ opacity: 1 }, { opacity: 0 }], { duration: MB.base('motion.duration.fade'), fill: 'forwards' }).onfinish = (e) => { rebuild(); e.target.cancel(); };
      else rebuild();
    }
    update();
    MB.emit('wallpaper');
  }

  /* ---------------------------------------------------------------- küçük önizlemeler (genel bakış, ayarlar) */
  const thumbCache = new Map();
  function thumb(paletteId, sat, w, h) {
    const key = `${paletteId}|${sat}|${w}|${h}`;
    if (!thumbCache.has(key)) {
      const c = document.createElement('canvas');
      c.width = w;
      c.height = h;
      paint(c.getContext('2d'), w, h, paletteId, sat, 0, w / 900);
      thumbCache.set(key, c.toDataURL('image/png'));
    }
    return thumbCache.get(key);
  }

  let resizeTimer = 0;
  window.addEventListener('resize', () => {
    clearTimeout(resizeTimer);
    resizeTimer = setTimeout(() => {
      draw(canvases[front]);
      if (layers.length) buildLayers();
    }, 150);
  });
  document.addEventListener('visibilitychange', () => MB.applyFx());

  MB.wallpaper = { render, update, thumb, paint, get running() { return !!raf; } };
})();

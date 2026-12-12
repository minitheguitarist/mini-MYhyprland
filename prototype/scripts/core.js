/* Morning Bliss prototipi — çekirdek.
 * Durum, olaylar, belirteçlerin CSS değişkenlerine yazılması, yay (spring) hareketi,
 * katman (overlay) yığını ve profil/efekt hesapları burada. Diğer bütün betikler window.MB'yi kullanır. */
(function () {
  'use strict';

  const T = window.MB_TOKENS;
  const MB = (window.MB = {});
  MB.T = T;

  /* ------------------------------------------------------------------ yardımcılar */
  MB.$ = (sel, root = document) => root.querySelector(sel);
  MB.$$ = (sel, root = document) => Array.from(root.querySelectorAll(sel));
  MB.html = (str) => {
    const t = document.createElement('template');
    t.innerHTML = str.trim();
    return t.content.firstElementChild;
  };
  MB.esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
  MB.clamp = (v, a, b) => Math.min(b, Math.max(a, v));
  MB.lerp = (a, b, t) => a + (b - a) * t;
  MB.pad = (n) => String(n).padStart(2, '0');

  /* ------------------------------------------------------------------ olaylar */
  const handlers = {};
  MB.on = (evt, fn) => (handlers[evt] ||= []).push(fn);
  MB.emit = (evt, data) => (handlers[evt] || []).forEach((fn) => fn(data));

  /* ------------------------------------------------------------------ durum
   * Profil sistemi 02-mimari.md §5'teki üç ekseni izler: ekran, güç, mod (normal/oyun). */
  MB.state = {
    palette: 'seher',
    mode: 'dark',                 // dark | light
    saturation: 'soft',           // soft | vivid
    followMouse: true,            // odak imleci izler (Hyprland follow_mouse = 1)
    wallpaperMode: 'manual',      // animated | manual | auto
    autoHour: new Date().getHours() + new Date().getMinutes() / 60,
    autoHourLive: true,
    barPosition: 'top',           // top | left
    display: 'prizde',            // mobil | masa | cift | prizde (varsayılan: bütün efektler görünsün diye prizde-dahili)
    power: 'priz',                // pil | priz
    gpu: 'dGPU',                  // yalnız gösterge
    gameMode: false,
    gameAuto: true,
    perfOverlay: false,
    mobile60hz: true,
    mobileStillWallpaper: true,
    mobileReduceGlass: true,
    wifi: true,
    bluetooth: true,
    nightLight: false,
    dnd: false,
    volume: 62,
    brightness: 100,
    muted: false,
    powerProfile: 'dengeli',      // tasarruf | dengeli | performans
    kbLayout: 'TR',
    modelRunning: true,
    overviewLayout: 'A',
    widgetLayout: 'A',
    playing: true,
  };

  MB.set = (patch) => {
    const changed = {};
    for (const k of Object.keys(patch)) {
      if (MB.state[k] !== patch[k]) {
        MB.state[k] = patch[k];
        changed[k] = true;
      }
    }
    if (Object.keys(changed).length) MB.emit('state', changed);
    return changed;
  };

  /* ------------------------------------------------------------------ belirteçler
   * base.json + laboratuvar geçersiz kılmaları → CSS değişkenleri.
   * Anahtar "radius.window" → "--radius-window". Birim, anahtar ön ekine göre eklenir. */
  MB.overrides = {}; // laboratuvarın canlı değiştirdiği temel belirteçler

  const PX = /^(font\.size|radius|space|gap|bar|size|blur|shadow\.[a-z]+\.(y|blur|spread))\b/;
  const MS = /^motion\.duration\./;
  MB.cssVar = (key) => '--' + key.replace(/\./g, '-').replace(/([a-z0-9])([A-Z])/g, '$1-$2').toLowerCase();
  MB.tokenValue = (key, value) => {
    if (typeof value === 'number' && PX.test(key)) return value + 'px';
    if (typeof value === 'number' && MS.test(key)) return value + 'ms';
    return String(value);
  };
  MB.base = (key) => (key in MB.overrides ? MB.overrides[key] : T.base[key]);

  MB.effectivePalette = () => {
    if (MB.state.wallpaperMode !== 'auto') return MB.state.palette;
    const h = MB.state.autoHour;
    for (const id of T.order) {
      const { from, to } = T.palettes[id].autoHours;
      const inside = from < to ? h >= from && h < to : h >= from || h < to;
      if (inside) return id;
    }
    return T.order[0];
  };
  MB.colors = () => {
    const p = T.palettes[MB.effectivePalette()];
    return p.sets[MB.state.mode][MB.state.saturation];
  };
  MB.wallpaperColors = (paletteId = MB.effectivePalette(), sat = MB.state.saturation) => T.palettes[paletteId].wallpaper[sat];

  const rootStyle = document.documentElement.style;
  MB.applyTokens = () => {
    for (const key of Object.keys(T.base)) {
      if (key.startsWith('meta.')) continue;
      rootStyle.setProperty(MB.cssVar(key), MB.tokenValue(key, MB.base(key)));
    }
    const colors = MB.colors();
    for (const [key, value] of Object.entries(colors)) rootStyle.setProperty(MB.cssVar(key), value);
    for (const [key, value] of Object.entries(MB.wallpaperColors())) rootStyle.setProperty(MB.cssVar(key), value);
    MB.motion.refresh();
    MB.emit('tokens');
  };

  /* ------------------------------------------------------------------ profil ve efektler
   * Profil anahtarlarının sahnedeki gerçek etkisi buradan hesaplanır. */
  MB.isMobileProfile = () => MB.state.display === 'mobil';
  MB.fx = () => {
    const s = MB.state;
    const mobile = MB.isMobileProfile();
    const reducedMotion = MB.reducedMotion;
    return {
      animations: !s.gameMode,
      reducedMotion,
      glass: s.gameMode ? 'off' : mobile && s.mobileReduceGlass ? 'reduced' : 'full',
      shadows: !s.gameMode && !(mobile && s.mobileReduceGlass),
      gaps: !s.gameMode,
      fps: mobile && s.mobile60hz ? MB.base('motion.refresh.mobileHz') : null,
      refreshLabel: s.gameMode ? 'en yüksek' : mobile && s.mobile60hz ? '60 Hz' : s.display === 'masa' || s.display === 'cift' ? '200 Hz' : '120 Hz',
      wallpaperMotion:
        s.wallpaperMode === 'animated' && !s.gameMode && !document.hidden && !(s.power === 'pil' && s.mobileStillWallpaper),
      notificationsMuted: s.gameMode || s.dnd,
    };
  };

  const rootEl = document.documentElement;
  MB.applyFx = () => {
    const fx = MB.fx();
    rootEl.dataset.mode = MB.state.mode;
    rootEl.dataset.glass = fx.glass;
    rootEl.dataset.shadows = fx.shadows ? 'on' : 'off';
    rootEl.dataset.game = MB.state.gameMode ? 'on' : 'off';
    rootEl.dataset.bar = MB.state.barPosition;
    rootEl.dataset.saturation = MB.state.saturation;
    rootStyle.setProperty('--gap-inner-live', fx.gaps ? 'var(--gap-inner)' : '0px');
    rootStyle.setProperty('--gap-outer-live', fx.gaps ? 'var(--gap-outer)' : '0px');
    MB.motion.refresh();
    MB.emit('fx', fx);
  };

  /* ------------------------------------------------------------------ hareket: gerçek yay
   * Kapalı biçimli sönümlü yay çözümünden CSS linear() eğrisi üretilir.
   * fps verilirse (mobil 60 Hz anahtarı) eğri o hızda basamaklanır: 120 Hz ekranda bile 60 Hz hareket görünür. */
  function springCurve(stiffness, zeta, mass, fps) {
    const w0 = Math.sqrt(stiffness / mass);
    const pos = (t) => {
      if (zeta < 1) {
        const wd = w0 * Math.sqrt(1 - zeta * zeta);
        return 1 - Math.exp(-zeta * w0 * t) * (Math.cos(wd * t) + ((zeta * w0) / wd) * Math.sin(wd * t));
      }
      if (zeta === 1) return 1 - Math.exp(-w0 * t) * (1 + w0 * t);
      const r = Math.sqrt(zeta * zeta - 1);
      const s1 = -w0 * (zeta - r);
      const s2 = -w0 * (zeta + r);
      return 1 - (s2 * Math.exp(s1 * t) - s1 * Math.exp(s2 * t)) / (s2 - s1);
    };
    let settle = 0;
    for (let t = 0; t < 4; t += 1 / 600) if (Math.abs(1 - pos(t)) > 0.002) settle = t;
    const dur = Math.max(settle, 0.12);
    const pts = [];
    const f = (v) => +v.toFixed(4);
    const pct = (v) => +(v * 100).toFixed(2) + '%';
    if (fps) {
      const step = 1 / fps;
      for (let t = 0; t < dur; t += step) {
        const v = f(pos(t));
        pts.push(`${v} ${pct(t / dur)}`, `${v} ${pct(Math.min(t + step, dur) / dur)}`);
      }
      pts.push('1 100%');
    } else {
      const n = Math.min(120, Math.ceil(dur * 90));
      for (let i = 0; i <= n; i++) pts.push(`${i === n ? 1 : f(pos((i / n) * dur))} ${pct(i / n)}`);
    }
    let peak = 0;
    for (let t = 0; t < dur; t += 1 / 600) peak = Math.max(peak, pos(t));
    return { easing: `linear(${pts.join(', ')})`, duration: Math.round(dur * 1000), overshoot: peak - 1 };
  }
  MB.springCurve = springCurve;

  MB.motion = {
    bouncy: null,
    small: null,
    refresh() {
      const fx = MB.fx();
      const zeta = MB.base('motion.spring.bouncy.dampingRatio');
      const mass = MB.base('motion.spring.bouncy.mass');
      if (MB.reducedMotion) {
        // Hareket azaltma: taşma yok, kısa kritik sönüm.
        this.bouncy = springCurve(MB.base('motion.spring.small.stiffness'), 1, mass, fx.fps);
        this.small = this.bouncy;
      } else {
        this.bouncy = springCurve(MB.base('motion.spring.bouncy.stiffness'), zeta, mass, fx.fps);
        this.small = springCurve(MB.base('motion.spring.small.stiffness'), zeta, mass, fx.fps);
      }
      const off = !fx.animations;
      rootStyle.setProperty('--spring-easing', this.bouncy.easing);
      rootStyle.setProperty('--spring-duration', off ? '0ms' : this.bouncy.duration + 'ms');
      rootStyle.setProperty('--spring-small-easing', this.small.easing);
      rootStyle.setProperty('--spring-small-duration', off ? '0ms' : this.small.duration + 'ms');
      rootStyle.setProperty('--fade-duration', off ? '0ms' : 'var(--motion-duration-fade)');
      rootStyle.setProperty('--quick-duration', off ? '0ms' : 'var(--motion-duration-quick)');
    },
    /** WAAPI ile yay animasyonu. opts.small: küçük öğe (daha sert yay, aynı karakter). */
    animate(el, keyframes, opts = {}) {
      const fx = MB.fx();
      const curve = opts.small ? this.small : this.bouncy;
      let duration = opts.duration ?? curve.duration;
      let easing = opts.easing ?? curve.easing;
      if (opts.fade) {
        duration = MB.base('motion.duration.fade');
        easing = MB.base('motion.easing.fade');
      }
      if (!fx.animations) duration = 0;
      if (MB.reducedMotion && !opts.fade) {
        // yalnız saydamlık geçişi kalsın
        keyframes = keyframes.map((k) => ('opacity' in k ? { opacity: k.opacity } : {}));
      }
      return el.animate(keyframes, { duration, easing, delay: opts.delay || 0, fill: opts.fill || 'none' });
    },
  };

  const rm = window.matchMedia('(prefers-reduced-motion: reduce)');
  MB.reducedMotion = rm.matches;
  rm.addEventListener('change', (e) => {
    MB.reducedMotion = e.matches;
    MB.motion.refresh();
  });

  /* ------------------------------------------------------------------ katman yığını
   * Açık her geçici katman (panel, arama, genel bakış...) buraya kaydolur; Esc en üsttekini kapatır. */
  const layers = [];
  MB.layers = {
    push(name, close) {
      MB.layers.remove(name);
      layers.push({ name, close });
      MB.emit('layers', MB.layers.names());
    },
    remove(name) {
      const i = layers.findIndex((l) => l.name === name);
      if (i >= 0) layers.splice(i, 1);
      MB.emit('layers', MB.layers.names());
    },
    closeTop() {
      const top = layers[layers.length - 1];
      if (top) top.close();
      return !!top;
    },
    closeAll(except) {
      [...layers].reverse().forEach((l) => l.name !== except && l.close());
    },
    has: (name) => layers.some((l) => l.name === name),
    names: () => layers.map((l) => l.name),
  };

  /* ------------------------------------------------------------------ renk yardımcıları (laboratuvar ve duvar kâğıdı) */
  MB.color = {
    rgb(hex) {
      const n = parseInt(hex.slice(1, 7), 16);
      const a = hex.length > 7 ? parseInt(hex.slice(7, 9), 16) / 255 : 1;
      return [(n >> 16) & 255, (n >> 8) & 255, n & 255, a];
    },
    mix(a, b, t) {
      const x = MB.color.rgb(a);
      const y = MB.color.rgb(b);
      return `rgb(${Math.round(MB.lerp(x[0], y[0], t))}, ${Math.round(MB.lerp(x[1], y[1], t))}, ${Math.round(MB.lerp(x[2], y[2], t))})`;
    },
    alpha(hex, a) {
      const [r, g, b] = MB.color.rgb(hex);
      return `rgba(${r}, ${g}, ${b}, ${a})`;
    },
    luminance(hex) {
      const [r, g, b] = MB.color.rgb(hex).slice(0, 3).map((v) => {
        const c = v / 255;
        return c <= 0.03928 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
      });
      return 0.2126 * r + 0.7152 * g + 0.0722 * b;
    },
    contrast(a, b) {
      const [l1, l2] = [MB.color.luminance(a), MB.color.luminance(b)].sort((x, y) => y - x);
      return (l1 + 0.05) / (l2 + 0.05);
    },
  };

  /* ------------------------------------------------------------------ küçük ortak bileşenler */
  MB.toggleHtml = (id, on, label) =>
    `<button class="switch" role="switch" aria-checked="${on}" data-toggle="${id}" aria-label="${MB.esc(label)}"><span class="switch-knob"></span></button>`;

  MB.fmtTime = (d = new Date()) => `${MB.pad(d.getHours())}:${MB.pad(d.getMinutes())}`;
  MB.DAYS = ['Pazar', 'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi'];
  MB.MONTHS = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
  MB.fmtDate = (d = new Date()) => `${d.getDate()} ${MB.MONTHS[d.getMonth()]} ${MB.DAYS[d.getDay()]}`;

  /* ------------------------------------------------------------------ medya (sahte çalar; bar, panel, kilit ve widget ortak kullanır) */
  MB.media = {
    tracks: [
      { title: 'Sabah Işığı', artist: 'Lavanta Orkestrası', length: 214 },
      { title: 'Saten', artist: 'Kıyı', length: 187 },
      { title: 'İnce Cam', artist: 'Mavi Saat', length: 242 },
    ],
    index: 0,
    position: 48,
    get track() {
      return this.tracks[this.index];
    },
    get progress() {
      return this.position / this.track.length;
    },
    next() {
      this.index = (this.index + 1) % this.tracks.length;
      this.position = 0;
      MB.emit('media');
    },
    prev() {
      if (this.position > 5) this.position = 0;
      else this.index = (this.index + this.tracks.length - 1) % this.tracks.length;
      MB.emit('media');
    },
    toggle() {
      MB.set({ playing: !MB.state.playing });
      MB.emit('media');
    },
    fmt: (s) => `${Math.floor(s / 60)}:${MB.pad(Math.floor(s % 60))}`,
  };
  setInterval(() => {
    if (!MB.state.playing) return;
    MB.media.position += 1;
    if (MB.media.position >= MB.media.track.length) MB.media.next();
    MB.emit('media-tick');
  }, 1000);
})();

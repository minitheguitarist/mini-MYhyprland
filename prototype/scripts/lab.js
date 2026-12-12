/* Tasarım laboratuvarı — masaüstü tasarımının PARÇASI DEĞİL.
 * Karar bekleyen değerleri canlı değiştirmek ve seçilenleri JSON olarak kopyalamak için inceleme aracı.
 * Görsel olarak bilerek ayrışır: nötr gri, teknik yazı, çizim-aracı sarısı (lab.* belirteçleri). */
(function () {
  'use strict';
  const MB = window.MB;
  const lab = MB.$('#lab');
  const tab = MB.$('#lab-tab');

  // Cam yoğunluğu tek kaydırıcı: 0 → neredeyse opak, az bulanık; 1 → çok saydam, çok bulanık.
  const glassFor = (t) => ({ blur: Math.round(4 + 48 * t), opacity: +(0.9 - 0.65 * t).toFixed(2) });
  const labState = {
    dose: MB.T.base['motion.bounce.dose'],
    glass: +((0.9 - MB.T.base['glass.opacity']) / 0.65).toFixed(2),
  };

  const zetaFor = (dose) => MB.lerp(MB.T.base['motion.bounce.dampingRatioAtMin'], MB.T.base['motion.bounce.dampingRatioAtMax'], dose);

  const segL = (key, opts, val) => `<div class="lab-seg" data-lseg="${key}">${opts.map(([v, l]) => `<button aria-pressed="${val === v}" data-v="${v}">${l}</button>`).join('')}</div>`;
  const field = (label, ctl, note = '') => `<div class="lab-field"><span class="lab-label">${label}</span>${ctl}${note ? `<span class="lab-note">${note}</span>` : ''}</div>`;
  const range = (key, min, max, step, val, label) => `<input type="range" class="lab-range" data-lrange="${key}" min="${min}" max="${max}" step="${step}" value="${val}" aria-label="${label}"><output class="lab-out" data-lout="${key}"></output>`;

  function swatchRow(sat) {
    const id = MB.effectivePalette();
    const set = MB.T.palettes[id].sets[MB.state.mode][sat];
    const wp = MB.T.palettes[id].wallpaper[sat];
    const keys = ['accent.primary', 'accent.secondary', 'accent.tertiary', 'accent.warm'];
    const wk = ['wallpaper.sky.0', 'wallpaper.sky.2', 'wallpaper.ribbon.0', 'wallpaper.ribbon.1', 'wallpaper.ribbon.2'];
    return `<div class="lab-swatches${MB.state.saturation === sat ? ' is-current' : ''}"><span class="lab-sw-label">${sat}</span>${keys.map((k) => `<i title="${k} ${set[k]}" style="background:${set[k]}"></i>`).join('')}<b></b>${wk.map((k) => `<i title="${k} ${wp[k]}" style="background:${wp[k]}"></i>`).join('')}</div>`;
  }

  function contrastRows() {
    const c = MB.colors();
    const rows = [['text.primary', 'surface.shell'], ['text.secondary', 'surface.base'], ['text.tertiary', 'surface.base'], ['accent.ink', 'surface.base'], ['text.onAccent', 'accent.primary']];
    return rows.map(([a, b]) => {
      const r = MB.color.contrast(c[a], c[b]);
      return `<div class="lab-contrast"><span>${a} / ${b}</span><b class="${r >= 4.5 ? 'is-ok' : 'is-bad'}">${r.toFixed(1)}:1</b></div>`;
    }).join('');
  }

  function render() {
    const s = MB.state;
    const pal = MB.T.order.map((id) => {
      const wp = MB.T.palettes[id].wallpaper[s.saturation];
      return `<button class="lab-pal" data-lpal="${id}" aria-pressed="${MB.effectivePalette() === id}" title="${MB.T.palettes[id].description}"><span style="background:linear-gradient(135deg, ${wp['wallpaper.sky.0']}, ${wp['wallpaper.sky.1']}, ${wp['wallpaper.sky.2']}, ${wp['wallpaper.sky.3']})"></span>${MB.T.palettes[id].name}</button>`;
    }).join('');
    lab.innerHTML = `
      <header class="lab-head">
        <div><b>Tasarım laboratuvarı</b><span>masaüstünün parçası değil · F9</span></div>
        <button class="lab-x" data-lact="hide" aria-label="Laboratuvarı gizle">×</button>
      </header>
      <div class="lab-scroll">
        <section><h4>Palet ve mod</h4>
          <div class="lab-pals">${pal}</div>
          ${field('Mod', segL('mode', [['dark', 'koyu'], ['light', 'açık']], s.mode))}
          ${field('Doygunluk', segL('saturation', [['soft', 'yumuşak'], ['vivid', 'canlı']], s.saturation), 'Basılı tut: <button class="lab-hold" data-lact="hold">diğerini göster</button>')}
          ${swatchRow('soft')}${swatchRow('vivid')}
        </section>
        <section><h4>Hareket</h4>
          ${field('Sekme dozu', range('dose', 0, 1, 0.01, labState.dose, 'Sekme dozu'), '<span class="lab-scale"><span>hafif</span><span>belirgin</span></span>')}
          <div class="lab-spring"><span class="lab-spring-dot"></span></div>
          <div class="lab-btns"><button data-lact="preview">Önizle: pencereler</button><button data-lact="dot">Önizle: nokta</button></div>
        </section>
        <section><h4>Geometri ve cam</h4>
          ${field('Köşe (pencere, bar)', range('radius', 6, 22, 1, MB.base('radius.window'), 'Köşe'))}
          ${field('İç boşluk', range('gapIn', 0, 20, 1, MB.base('gap.inner'), 'İç boşluk'))}
          ${field('Dış boşluk', range('gapOut', 0, 24, 1, MB.base('gap.outer'), 'Dış boşluk'))}
          ${field('Cam yoğunluğu', range('glass', 0, 1, 0.01, labState.glass, 'Cam yoğunluğu'), 'yalnız odak dışı pencereler')}
        </section>
        <section><h4>Yerleşim</h4>
          ${field('Genel bakış', segL('overviewLayout', [['A', 'A · ızgara'], ['B', 'B · şerit']], s.overviewLayout) + '<button class="lab-mini" data-lact="overview">aç</button>')}
          ${field('Widget\'lar', segL('widgetLayout', [['A', 'A · sol alt'], ['B', 'B · sağ sütun']], s.widgetLayout) + '<button class="lab-mini" data-lact="empty">boş alana git</button>')}
          ${field('Bar', segL('barPosition', [['top', 'üst'], ['left', 'sol']], s.barPosition))}
          ${field('Duvar kâğıdı', segL('wallpaperMode', [['animated', 'hareketli'], ['manual', 'elle'], ['auto', 'güne göre']], s.wallpaperMode))}
          ${s.wallpaperMode === 'auto' ? field('Saat', range('hour', 0, 23.75, 0.25, s.autoHour, 'Saat')) : ''}
        </section>
        <section><h4>Profil ve durum</h4>
          ${field('Ekran', segL('display', [['mobil', 'mobil'], ['masa', 'masa'], ['cift', 'çift'], ['prizde', 'prizde']], s.display))}
          ${field('Güç', segL('power', [['pil', 'pil'], ['priz', 'priz']], s.power))}
          ${field('GPU (benzetim)', segL('gpu', [['iGPU', 'iGPU'], ['dGPU', 'dGPU']], s.gpu), 'masaüstü yalnız gösterir')}
          ${field('Oyun modu', segL('gameMode', [['off', 'kapalı'], ['on', 'açık']], s.gameMode ? 'on' : 'off'))}
          ${field('MY-DOT modeli', segL('modelRunning', [['off', 'durdu'], ['on', 'çalışıyor']], s.modelRunning ? 'on' : 'off'))}
          ${field('Perf. göstergesi', segL('perfOverlay', [['off', 'kapalı'], ['on', 'açık']], s.perfOverlay ? 'on' : 'off'))}
        </section>
        <section><h4>Tetikleyiciler</h4>
          <div class="lab-btns">
            <button data-lact="notify">Bildirim gönder</button>
            <button data-lact="lock">Kilitle</button>
            <button data-lact="osd">Ses OSD</button>
            <button data-lact="kb">Klavye düzeni</button>
            <button data-lact="spotlight">Spotlight</button>
            <button data-lact="ai">AI paneli</button>
            <button data-lact="settings">Ayarlar</button>
            <button data-lact="help">Kısayollar</button>
          </div>
        </section>
        <section><h4>Kontrast (etkin set)</h4>${contrastRows()}</section>
        <section class="lab-export">
          <button class="lab-primary" data-lact="copy">Kararları kopyala (JSON)</button>
          <textarea class="lab-json" hidden readonly aria-label="Karar JSON"></textarea>
        </section>
      </div>`;
    updateOutputs();
  }

  function updateOutputs() {
    const curve = MB.motion.bouncy;
    const out = (k, t) => {
      const el = MB.$(`[data-lout="${k}"]`, lab);
      if (el) el.textContent = t;
    };
    out('dose', `ζ ${MB.base('motion.spring.bouncy.dampingRatio').toFixed(2)} · taşma %${Math.round(curve.overshoot * 100)} · ${curve.duration} ms`);
    out('radius', MB.base('radius.window') + ' px');
    out('gapIn', MB.base('gap.inner') + ' px');
    out('gapOut', MB.base('gap.outer') + ' px');
    const g = glassFor(labState.glass);
    out('glass', `bulanıklık ${g.blur} px · saydamlık ${Math.round((1 - g.opacity) * 100)}%`);
    const h = MB.state.autoHour;
    out('hour', `${MB.pad(Math.floor(h))}:${MB.pad(Math.round((h % 1) * 60) % 60)} → ${MB.T.palettes[MB.effectivePalette()].name}`);
  }

  function setOverride(patch) {
    Object.assign(MB.overrides, patch);
    MB.applyTokens();
    MB.wm.relayoutAll({ animate: false });
    updateOutputs();
  }

  function decisions() {
    const curve = MB.motion.bouncy;
    const g = glassFor(labState.glass);
    return {
      kaynak: 'Morning Bliss prototipi · tasarım laboratuvarı',
      tarih: new Date().toISOString(),
      palet: MB.effectivePalette(),
      mod: MB.state.mode,
      doygunluk: MB.state.saturation,
      odakImleciIzler: MB.state.followMouse,
      sekme: {
        doz: labState.dose,
        'motion.spring.bouncy.dampingRatio': +MB.base('motion.spring.bouncy.dampingRatio').toFixed(3),
        'motion.spring.bouncy.stiffness': MB.base('motion.spring.bouncy.stiffness'),
        tasmaYuzde: Math.round(curve.overshoot * 100),
        sureMs: curve.duration,
      },
      geometri: { 'radius.window': MB.base('radius.window'), 'gap.inner': MB.base('gap.inner'), 'gap.outer': MB.base('gap.outer') },
      cam: { yogunluk: labState.glass, 'blur.glass': g.blur, 'glass.opacity': g.opacity },
      genelBakisDuzeni: MB.state.overviewLayout,
      widgetYerlesimi: MB.state.widgetLayout,
      barKonumu: MB.state.barPosition,
      duvarKagidiModu: MB.state.wallpaperMode,
      belirtecDegisiklikleri: { ...MB.overrides },
    };
  }

  /* ------------------------------------------------------------------ olaylar */
  lab.addEventListener('click', (e) => {
    const t = e.target;
    const p = t.closest('[data-lpal]');
    if (p) return MB.set({ palette: p.dataset.lpal, wallpaperMode: MB.state.wallpaperMode === 'auto' ? 'manual' : MB.state.wallpaperMode });
    const sb = t.closest('[data-lseg] button');
    if (sb) {
      const key = sb.closest('[data-lseg]').dataset.lseg;
      const v = sb.dataset.v;
      if (key === 'display') MB.setDisplay(v);
      else if (key === 'power') MB.setPower(v);
      else if (key === 'gameMode') (v === 'on') !== MB.state.gameMode && MB.game.toggle();
      else if (key === 'modelRunning') MB.set({ modelRunning: v === 'on' });
      else if (key === 'perfOverlay') MB.perf.toggle(v === 'on');
      else MB.set({ [key]: v });
      return;
    }
    const a = t.closest('[data-lact]');
    if (!a) return;
    const act = a.dataset.lact;
    if (act === 'hide') MB.lab.toggle(false);
    if (act === 'preview') previewWindows();
    if (act === 'dot') previewDot();
    if (act === 'overview') MB.overview.open();
    if (act === 'empty') {
      for (let n = 1; n <= 9; n++) if (!MB.wm.windowsOn(MB.wm.activeMonitor, n).length) return MB.wm.switchTo(n);
    }
    if (act === 'notify') demoNotification();
    if (act === 'lock') MB.lock.lock();
    if (act === 'osd') MB.setVolume(MB.state.volume >= 95 ? 40 : MB.state.volume + 10);
    if (act === 'kb') MB.toggleKbLayout();
    if (act === 'spotlight') MB.spotlight.open();
    if (act === 'ai') MB.ai.toggle();
    if (act === 'settings') MB.settings.open();
    if (act === 'help') MB.help.open();
    if (act === 'copy') copyDecisions();
  });

  // Basılı tutunca diğer doygunluğu göster (hızlı A/B karşılaştırma)
  lab.addEventListener('pointerdown', (e) => {
    if (!e.target.closest('[data-lact="hold"]')) return;
    const original = MB.state.saturation;
    MB.set({ saturation: original === 'soft' ? 'vivid' : 'soft' });
    const up = () => {
      MB.set({ saturation: original });
      window.removeEventListener('pointerup', up);
    };
    window.addEventListener('pointerup', up);
  });

  lab.addEventListener('input', (e) => {
    const r = e.target.closest('[data-lrange]');
    if (!r) return;
    const v = +r.value;
    switch (r.dataset.lrange) {
      case 'dose':
        labState.dose = v;
        setOverride({ 'motion.bounce.dose': v, 'motion.spring.bouncy.dampingRatio': +zetaFor(v).toFixed(3) });
        break;
      case 'radius':
        setOverride({ 'radius.window': v, 'radius.bar': v });
        break;
      case 'gapIn':
        setOverride({ 'gap.inner': v });
        break;
      case 'gapOut':
        setOverride({ 'gap.outer': v });
        break;
      case 'glass': {
        labState.glass = v;
        const g = glassFor(v);
        setOverride({ 'blur.glass': g.blur, 'glass.opacity': g.opacity });
        break;
      }
      case 'hour':
        MB.set({ autoHour: v, autoHourLive: false });
        updateOutputs();
        break;
    }
  });
  lab.addEventListener('change', (e) => {
    const r = e.target.closest('[data-lrange]');
    if (r && r.dataset.lrange === 'dose') previewDot();
  });

  function previewDot() {
    const dot = MB.$('.lab-spring-dot', lab);
    const track = MB.$('.lab-spring', lab);
    if (!dot) return;
    const d = track.clientWidth - dot.offsetWidth - 2 * dot.offsetLeft;
    MB.motion.animate(dot, [{ transform: 'translateX(0)' }, { transform: `translateX(${d}px)` }], { fill: 'forwards' });
  }
  function previewWindows() {
    MB.wm.all().filter((w) => w.ws === MB.wm.currentWs().key).forEach((w, i) => {
      const r = w.lastRect;
      const s = 0.86;
      MB.motion.animate(w.el, [{ transform: `translate(${(r.w * (1 - s)) / 2}px, ${(r.h * (1 - s)) / 2}px) scale(${s})`, opacity: 0 }, { transform: 'none', opacity: 1 }], { delay: i * 50, fill: 'backwards' });
    });
  }

  const DEMOS = [
    { app: 'Takvim', icon: 'calendar', title: 'Analiz dersi 15 dakika sonra', body: 'B-204 · Prof. ile ofis saati ardından.' },
    { app: 'Zen Browser', icon: 'globe', title: 'İndirme tamamlandı', body: 'ders-notlari.pdf · 2,4 MB', actions: [{ label: 'Aç', run: () => MB.wm.open('dolphin') }, { label: 'Klasörü göster', run: () => MB.wm.open('dolphin') }] },
    { app: 'Pil', icon: 'bolt', title: 'Pil %20', body: 'Mobil profil tasarruf moduna geçebilir.' },
    { app: 'MY-DOT', icon: 'spark', title: 'Yanıt hazır', body: 'Özet tamamlandı. Görmek için AI panelini açın.', actions: [{ label: 'Göster', run: () => MB.ai.open() }] },
  ];
  let demoI = 0;
  const demoNotification = () => MB.notify({ ...DEMOS[demoI++ % DEMOS.length] });

  function copyDecisions() {
    const json = JSON.stringify(decisions(), null, 2);
    const ta = MB.$('.lab-json', lab);
    ta.value = json;
    const ok = () => MB.osd({ icon: 'check', label: 'Kararlar panoya kopyalandı' });
    const fallback = () => {
      ta.hidden = false;
      ta.focus();
      ta.select();
      let copied = false;
      try { copied = document.execCommand('copy'); } catch { copied = false; }
      MB.osd({ icon: copied ? 'check' : 'help', label: copied ? 'Kararlar panoya kopyalandı' : 'Pano erişimi yok: metni elle kopyalayın' });
    };
    if (navigator.clipboard && window.isSecureContext) navigator.clipboard.writeText(json).then(ok, fallback);
    else fallback();
  }

  /* ------------------------------------------------------------------ aç/kapat */
  MB.lab = {
    toggle(on = lab.hidden) {
      lab.hidden = !on;
      tab.hidden = on;
      if (on) {
        render();
        MB.motion.animate(lab, [{ transform: 'translateX(24px)', opacity: 0 }, { transform: 'none', opacity: 1 }], { small: true });
      }
    },
    decisions,
  };
  tab.addEventListener('click', () => MB.lab.toggle(true));

  let pending = 0;
  MB.on('state', () => {
    if (lab.hidden) return;
    // kaydırıcı sürüklenirken yeniden çizme
    if (document.activeElement && lab.contains(document.activeElement) && document.activeElement.matches('[data-lrange]')) return updateOutputs();
    cancelAnimationFrame(pending);
    pending = requestAnimationFrame(render);
  });
  MB.on('tokens', () => !lab.hidden && updateOutputs());
})();

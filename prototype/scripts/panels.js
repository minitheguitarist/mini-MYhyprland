/* Kabuk yüzeyleri: kontrol paneli, bildirimler, OSD, güç menüsü, kilit ekranı,
 * monitör profili menüsü, kısayol yardımı, performans göstergesi ve profil yardımcıları. */
(function () {
  'use strict';
  const MB = window.MB;
  const { icon, esc } = MB;

  /* ================================================================== profiller */
  MB.PROFILES = {
    mobil: { label: 'Mobil', desc: 'Pilde · yalnız dahili ekran', icon: 'laptop' },
    masa: { label: 'Masa', desc: 'Kapak kapalı · yalnız HDMI', icon: 'monitor' },
    cift: { label: 'Çift ekran', desc: 'Dahili + harici', icon: 'dual' },
    prizde: { label: 'Prizde, dahili', desc: 'Prizde · yalnız dahili ekran', icon: 'plug' },
  };
  MB.profileLabel = () => MB.PROFILES[MB.state.display].label;
  MB.monitorLabel = (mon) => {
    const ext = 'Harici · HDMI-A-1 · 1920×1080';
    const int = 'Dahili · eDP-2 · 2880×1800';
    if (mon === 'B') return ext;
    return MB.state.display === 'masa' ? ext : int;
  };
  MB.setDisplay = (display) => {
    const power = display === 'mobil' ? 'pil' : 'priz';
    const powerProfile = display === 'mobil' ? 'tasarruf' : display === 'masa' ? 'performans' : 'dengeli';
    MB.set({ display, power, powerProfile });
    MB.wm.syncMonitors();
    MB.wm.relayoutAll();
    MB.osd({ icon: MB.PROFILES[display].icon, label: `${MB.PROFILES[display].label} profili` });
    if ((display === 'masa' || display === 'cift') && MB.state.gpu === 'iGPU') {
      MB.notify({
        app: 'Ekran', icon: 'monitor', title: 'Harici ekran iGPU modunda gelmeyebilir',
        body: 'HDMI çıkışı NVIDIA kartına bağlı. Masa profili için dGPU moduna geçin (masaüstü GPU modunu değiştirmez).',
      });
    }
  };
  MB.setPower = (power) => {
    let display = MB.state.display;
    if (display === 'mobil' && power === 'priz') display = 'prizde';
    if (display === 'prizde' && power === 'pil') display = 'mobil';
    MB.set({ power, display });
    MB.osd({ icon: power === 'pil' ? 'bolt' : 'plug', label: power === 'pil' ? 'Pilde' : 'Prizde' });
  };
  MB.setVolume = (v) => {
    v = MB.clamp(Math.round(v), 0, 100);
    MB.set({ volume: v, muted: false });
    MB.osd({ icon: v === 0 ? 'volumeMute' : 'volume', label: 'Ses', value: v / 100 });
  };
  MB.setBrightness = (v) => {
    v = MB.clamp(Math.round(v), 5, 100);
    MB.set({ brightness: v });
    MB.osd({ icon: 'sun', label: 'Parlaklık', value: v / 100 });
  };
  MB.toggleKbLayout = () => {
    MB.set({ kbLayout: MB.state.kbLayout === 'TR' ? 'US' : 'TR' });
    MB.osd({ kb: true });
  };

  /* ================================================================== ekran filtreleri (parlaklık, gece ışığı) */
  const dim = MB.$('#filter-dim');
  const night = MB.$('#filter-night');
  function renderFilters() {
    const floor = MB.base('opacity.brightnessFloor');
    dim.style.opacity = ((1 - MB.state.brightness / 100) * (1 - floor)).toFixed(3);
    night.style.opacity = MB.state.nightLight ? MB.base('opacity.nightLight') : 0;
  }

  /* ================================================================== OSD */
  const osdEl = MB.$('#osd');
  let osdTimer = 0;
  MB.osd = (o) => {
    let inner;
    if (o.kb) {
      inner = `${icon('keyboard')}<div class="osd-kb">${['TR', 'US'].map((k) => `<span class="osd-kb-key${MB.state.kbLayout === k ? ' is-active' : ''}">${k}</span>`).join('')}</div><span class="osd-label">${MB.state.kbLayout === 'TR' ? 'Türkçe Q' : 'İngilizce (ABD)'}</span>`;
    } else {
      inner = `${icon(o.icon || 'help')}<span class="osd-label">${esc(o.label || '')}</span>` +
        (o.value != null ? `<span class="osd-track"><span class="osd-fill" style="--p:${o.value}"></span></span><span class="osd-value">${Math.round(o.value * 100)}</span>` : '');
    }
    osdEl.innerHTML = inner;
    if (osdEl.hidden) {
      osdEl.hidden = false;
      MB.motion.animate(osdEl, [{ transform: 'translateY(40%) scale(0.92)', opacity: 0 }, { transform: 'none', opacity: 1 }], { small: true });
    }
    clearTimeout(osdTimer);
    osdTimer = setTimeout(() => {
      MB.motion.animate(osdEl, [{ opacity: 1 }, { opacity: 0, transform: 'translateY(20%) scale(0.96)' }], { fade: true }).onfinish = () => (osdEl.hidden = true);
    }, MB.base('motion.duration.osd'));
  };

  /* ================================================================== bildirimler */
  const toasts = MB.$('#toasts');
  const history = [];
  const gameQueue = [];
  let seq = 0;

  function toastHtml(n, inPanel) {
    const actions = (n.actions || []).map((a, i) => `<button class="toast-action${i === 0 ? ' is-primary' : ''}" data-i="${i}">${esc(a.label)}</button>`).join('');
    const time = MB.fmtTime(n.time);
    return `
      <article class="toast${inPanel ? ' is-history' : ''}" data-id="${n.id}" role="${inPanel ? 'listitem' : 'status'}">
        <span class="toast-icon">${icon(n.icon || 'bell')}</span>
        <div class="toast-body">
          <header><b>${esc(n.app)}</b><span>${time}</span></header>
          <div class="toast-title">${esc(n.title)}</div>
          ${n.body ? `<p>${esc(n.body)}</p>` : ''}
          ${actions ? `<div class="toast-actions">${actions}</div>` : ''}
        </div>
        <button class="toast-close" aria-label="Kapat">${icon('close', { cls: 'ico-sm' })}</button>
      </article>`;
  }

  // FLIP: yığındaki diğer kartlar yeni yerlerine yayla kayar
  function flipToasts(mutate) {
    const before = new Map(MB.$$('.toast', toasts).map((el) => [el, el.getBoundingClientRect().top]));
    mutate();
    MB.$$('.toast', toasts).forEach((el) => {
      const b = before.get(el);
      if (b == null) return;
      const d = b - el.getBoundingClientRect().top;
      if (d) MB.motion.animate(el, [{ transform: `translateY(${d}px)` }, { transform: 'none' }], { small: true });
    });
  }

  function dismissToast(el) {
    if (!el || el.dataset.leaving) return;
    el.dataset.leaving = '1';
    MB.motion.animate(el, [{ transform: 'none', opacity: 1 }, { transform: 'translateX(60%)', opacity: 0 }], { fade: true, fill: 'forwards' }).onfinish = () => flipToasts(() => el.remove());
  }

  function showToast(n) {
    const el = MB.html(toastHtml(n));
    bindToast(el, n, false);
    flipToasts(() => {
      toasts.prepend(el);
      MB.$$('.toast', toasts).slice(3).forEach((old) => old.remove());
    });
    MB.motion.animate(el, [{ transform: 'translateX(115%)', opacity: 0.4 }, { transform: 'none', opacity: 1 }]);
    let timer = 0;
    const arm = () => (timer = setTimeout(() => dismissToast(el), MB.base('motion.duration.notification')));
    if (!n.sticky) {
      arm();
      el.addEventListener('pointerenter', () => clearTimeout(timer));
      el.addEventListener('pointerleave', arm);
    }
  }

  function bindToast(el, n, inPanel) {
    el.addEventListener('click', (e) => {
      const close = e.target.closest('.toast-close');
      const act = e.target.closest('.toast-action');
      if (act) {
        n.actions[+act.dataset.i].run();
        n.done = true;
      }
      if (close || act) {
        if (inPanel) {
          history.splice(history.indexOf(n), 1);
          renderHistory();
        } else dismissToast(el);
        MB.emit('notifications');
      }
    });
  }

  MB.notify = (n) => {
    const item = { id: ++seq, time: new Date(), read: false, ...n };
    history.unshift(item);
    if (history.length > 30) history.pop();
    const fx = MB.fx();
    if (fx.notificationsMuted && !n.force) {
      if (MB.state.gameMode) gameQueue.push(item);
    } else showToast(item);
    renderHistory();
    MB.emit('notifications');
    return item;
  };
  MB.notify.unread = () => history.filter((n) => !n.read).length;
  MB.notify.takeGameQueue = () => gameQueue.splice(0);
  MB.notify.clearToasts = () => MB.$$('.toast', toasts).forEach(dismissToast);

  /* ================================================================== kontrol paneli */
  const panel = MB.$('#panel');
  panel.innerHTML = `
    <header class="cp-head">
      <span class="cp-avatar" aria-hidden="true">m</span>
      <div class="cp-who"><b>mini</b><span class="cp-theme"></span></div>
      <div class="cp-head-actions">
        <button class="icon-btn" data-act="settings" title="Ayarlar (Super+I)" aria-label="Ayarlar">${icon('settings')}</button>
        <button class="icon-btn" data-act="lock" title="Kilitle (Super+L)" aria-label="Kilitle">${icon('lock')}</button>
        <button class="icon-btn" data-act="power" title="Güç menüsü (Super+Shift+E)" aria-label="Güç menüsü">${icon('power')}</button>
      </div>
    </header>
    <div class="cp-tiles"></div>
    <div class="cp-sliders">
      <label class="slider"><span class="slider-icon">${icon('volume')}</span><input type="range" min="0" max="100" data-slider="volume" aria-label="Ses"></label>
      <label class="slider"><span class="slider-icon">${icon('sun')}</span><input type="range" min="5" max="100" data-slider="brightness" aria-label="Parlaklık"></label>
    </div>
    <div class="cp-section">
      <div class="cp-label">Güç profili</div>
      <div class="segmented" role="radiogroup" aria-label="Güç profili" data-seg="powerProfile">
        <button role="radio" data-v="tasarruf">${icon('leaf', { cls: 'ico-sm' })}Tasarruf</button>
        <button role="radio" data-v="dengeli">${icon('balance', { cls: 'ico-sm' })}Dengeli</button>
        <button role="radio" data-v="performans">${icon('rocket', { cls: 'ico-sm' })}Performans</button>
      </div>
    </div>
    <div class="cp-profile"></div>
    <div class="cp-media"></div>
    <section class="cp-notifs">
      <header><span class="cp-label">Bildirimler</span><button class="text-btn" data-act="clear">Temizle</button></header>
      <div class="cp-notif-list" role="list"></div>
    </section>`;

  const TILES = [
    { key: 'wifi', icon: 'wifi', label: 'Wi-Fi', sub: (on) => (on ? 'Yurt-5G' : 'Kapalı') },
    { key: 'bluetooth', icon: 'bluetooth', label: 'Bluetooth', sub: (on) => (on ? 'Kulaklık bağlı' : 'Kapalı') },
    { key: 'nightLight', icon: 'moon', label: 'Gece ışığı', sub: (on) => (on ? 'Açık · 4500 K' : 'Kapalı') },
    { key: 'dnd', icon: 'bellOff', label: 'Rahatsız etme', sub: (on) => (on ? 'Bildirimler sessiz' : 'Kapalı') },
    { key: 'light', icon: 'contrast', label: 'Açık mod', sub: () => (MB.state.mode === 'light' ? 'Açık' : 'Koyu (birincil)') },
    { key: 'gameMode', icon: 'gamepad', label: 'Oyun modu', sub: (on) => (on ? 'Efektler kapalı' : 'Kapalı') },
  ];
  function tileOn(t) {
    return t.key === 'light' ? MB.state.mode === 'light' : !!MB.state[t.key];
  }
  function renderPanel() {
    const s = MB.state;
    MB.$('.cp-theme', panel).textContent = `Morning Bliss · ${MB.T.palettes[MB.effectivePalette()].name}`;
    MB.$('.cp-tiles', panel).innerHTML = TILES.map((t) => {
      const on = tileOn(t);
      return `<button class="tile${on ? ' is-on' : ''}" data-tile="${t.key}" aria-pressed="${on}"><span class="tile-icon">${icon(t.icon)}</span><span class="tile-text"><b>${t.label}</b><span>${t.sub(on)}</span></span></button>`;
    }).join('');
    MB.$$('[data-slider]', panel).forEach((inp) => {
      inp.value = s[inp.dataset.slider];
      inp.style.setProperty('--v', (inp.value - inp.min) / (inp.max - inp.min));
    });
    MB.$$('[data-seg] button', panel).forEach((b) => b.setAttribute('aria-checked', String(s.powerProfile === b.dataset.v)));
    const p = MB.PROFILES[s.display];
    MB.$('.cp-profile', panel).innerHTML = `
      <button class="cp-chip" data-act="profiles" title="Monitör profili menüsü (Super+Alt+D)">${icon(p.icon, { cls: 'ico-sm' })}<span><b>${p.label}</b><span>${p.desc}</span></span>${icon('chevronRight', { cls: 'ico-sm' })}</button>
      <div class="cp-chip is-static" title="Masaüstü GPU modunu yalnız gösterir, değiştirmez">${icon('gpu', { cls: 'ico-sm' })}<span><b>${s.gpu}</b><span>GPU modu · gösterge</span></span></div>
      <div class="cp-chip is-static">${icon(s.power === 'pil' ? 'bolt' : 'plug', { cls: 'ico-sm' })}<span><b>${MB.battery}% · ${s.power === 'pil' ? 'Pilde' : 'Prizde'}</b><span>${MB.fx().refreshLabel}</span></span></div>`;
    renderPanelMedia();
  }
  function renderPanelMedia() {
    const t = MB.media.track;
    MB.$('.cp-media', panel).innerHTML = MB.mediaCardHtml();
    MB.$('.cp-media', panel).dataset.track = t.title;
  }
  MB.mediaCardHtml = (compact) => {
    const t = MB.media.track;
    return `
      <div class="media-card${compact ? ' is-compact' : ''}">
        <span class="media-art" aria-hidden="true"></span>
        <div class="media-meta"><b>${esc(t.title)}</b><span>${esc(t.artist)}</span>
          <span class="media-line"><span class="media-line-fill" style="--p:${MB.media.progress.toFixed(4)}"></span></span>
          <span class="media-times"><span>${MB.media.fmt(MB.media.position)}</span><span>${MB.media.fmt(t.length)}</span></span>
        </div>
        <div class="media-ctl">
          <button class="icon-btn" data-media="prev" aria-label="Önceki">${icon('prev', { cls: 'ico-sm' })}</button>
          <button class="icon-btn is-primary" data-media="toggle" aria-label="${MB.state.playing ? 'Duraklat' : 'Çal'}">${icon(MB.state.playing ? 'pause' : 'play', { cls: 'ico-sm' })}</button>
          <button class="icon-btn" data-media="next" aria-label="Sonraki">${icon('next', { cls: 'ico-sm' })}</button>
        </div>
      </div>`;
  };
  // medya düğmeleri her yerde aynı
  document.addEventListener('click', (e) => {
    const b = e.target.closest('[data-media]');
    if (!b) return;
    MB.media[b.dataset.media]();
  });
  MB.on('media-tick', () => {
    MB.$$('.media-line-fill').forEach((el) => el.style.setProperty('--p', MB.media.progress.toFixed(4)));
    MB.$$('.media-times span:first-child').forEach((el) => (el.textContent = MB.media.fmt(MB.media.position)));
  });
  MB.on('media', () => {
    renderPanelMedia();
    MB.emit('media-card');
  });

  function renderHistory() {
    const list = MB.$('.cp-notif-list', panel);
    list.innerHTML = history.length ? history.map((n) => toastHtml(n, true)).join('') : '<p class="cp-empty">Yeni bildirim yok.</p>';
    MB.$$('.toast', list).forEach((el) => bindToast(el, history.find((n) => n.id === +el.dataset.id), true));
  }

  panel.addEventListener('click', (e) => {
    const tile = e.target.closest('[data-tile]');
    if (tile) {
      const k = tile.dataset.tile;
      if (k === 'light') MB.set({ mode: MB.state.mode === 'light' ? 'dark' : 'light' });
      else if (k === 'gameMode') MB.game.toggle();
      else MB.set({ [k]: !MB.state[k] });
      return;
    }
    const seg = e.target.closest('[data-seg] button');
    if (seg) return MB.set({ powerProfile: seg.dataset.v });
    const act = e.target.closest('[data-act]');
    if (!act) return;
    const a = act.dataset.act;
    if (a === 'settings') { MB.panel.close(); MB.settings.open(); }
    if (a === 'lock') { MB.panel.close(); MB.lock.lock(); }
    if (a === 'power') { MB.panel.close(); MB.power.open(); }
    if (a === 'profiles') { MB.panel.close(); MB.profileMenu.open(); }
    if (a === 'clear') {
      history.length = 0;
      renderHistory();
      MB.emit('notifications');
    }
  });
  panel.addEventListener('input', (e) => {
    const inp = e.target.closest('[data-slider]');
    if (!inp) return;
    inp.style.setProperty('--v', (inp.value - inp.min) / (inp.max - inp.min));
    if (inp.dataset.slider === 'volume') MB.setVolume(+inp.value);
    else MB.setBrightness(+inp.value);
  });

  function openSurface(el, name, from, onClose) {
    if (!el.hidden) return;
    el.hidden = false;
    MB.layers.push(name, onClose);
    MB.motion.animate(el, [{ transform: from, opacity: 0 }, { transform: 'none', opacity: 1 }]);
  }
  function closeSurface(el, name, to) {
    if (el.hidden) return;
    MB.layers.remove(name);
    MB.motion.animate(el, [{ transform: 'none', opacity: 1 }, { transform: to, opacity: 0 }], { fade: true }).onfinish = () => (el.hidden = true);
  }

  MB.panel = {
    open() {
      renderPanel();
      renderHistory();
      history.forEach((n) => (n.read = true));
      MB.emit('notifications');
      const from = MB.state.barPosition === 'top' ? 'translateY(-24px) scale(0.96)' : 'translateX(-24px) scale(0.96)';
      openSurface(panel, 'panel', from, MB.panel.close);
      MB.$('.tile', panel).focus({ preventScroll: true });
    },
    close: () => closeSurface(panel, 'panel', 'translateY(-12px) scale(0.98)'),
    toggle: () => (panel.hidden ? MB.panel.open() : MB.panel.close()),
    get isOpen() { return !panel.hidden; },
  };
  MB.on('state', () => !panel.hidden && renderPanel());
  MB.on('notifications', () => !panel.hidden && history.forEach((n) => (n.read = true)));

  /* ================================================================== monitör profili menüsü (Super+Alt+D) */
  const pmenu = MB.$('#profile-menu');
  MB.profileMenu = {
    open() {
      pmenu.innerHTML = `<div class="pm-title">Ekran profili</div>` + Object.entries(MB.PROFILES).map(([k, p]) =>
        `<button class="pm-item${MB.state.display === k ? ' is-active' : ''}" data-profile="${k}">${icon(p.icon)}<span><b>${p.label}</b><span>${p.desc}</span></span>${MB.state.display === k ? icon('check', { cls: 'ico-sm' }) : ''}</button>`).join('');
      openSurface(pmenu, 'profile-menu', 'scale(0.94)', MB.profileMenu.close);
      (MB.$('.pm-item.is-active', pmenu) || MB.$('.pm-item', pmenu)).focus();
    },
    close: () => closeSurface(pmenu, 'profile-menu', 'scale(0.97)'),
  };
  pmenu.addEventListener('click', (e) => {
    const b = e.target.closest('[data-profile]');
    if (!b) return;
    MB.profileMenu.close();
    MB.setDisplay(b.dataset.profile);
  });
  pmenu.addEventListener('keydown', (e) => arrowNav(e, '.pm-item', pmenu, 'vertical'));

  /* ================================================================== güç menüsü */
  const power = MB.$('#power');
  const POWER = [
    ['lock', 'lock', 'Kilitle'],
    ['sleep', 'sleep', 'Uyku'],
    ['logout', 'logout', 'Oturumu kapat'],
    ['restart', 'restart', 'Yeniden başlat'],
    ['off', 'power', 'Kapat'],
  ];
  power.innerHTML = `<div class="power-row" role="menu" aria-label="Güç menüsü">${POWER.map(([k, ic, l]) => `<button class="power-btn" role="menuitem" data-power="${k}">${icon(ic)}<span>${l}</span></button>`).join('')}</div><p class="power-hint">Prototip: kilit ve uyku dışındaki seçenekler yalnız benzetilir.</p>`;
  MB.power = {
    open() {
      if (!power.hidden) return;
      power.hidden = false;
      MB.layers.push('power', MB.power.close);
      MB.motion.animate(power, [{ opacity: 0 }, { opacity: 1 }], { fade: true });
      MB.$$('.power-btn', power).forEach((b, i) => MB.motion.animate(b, [{ transform: 'translateY(30px) scale(0.8)', opacity: 0 }, { transform: 'none', opacity: 1 }], { delay: i * 35, fill: 'backwards' }));
      MB.$('.power-btn', power).focus();
    },
    close() {
      if (power.hidden) return;
      MB.layers.remove('power');
      MB.motion.animate(power, [{ opacity: 1 }, { opacity: 0 }], { fade: true }).onfinish = () => (power.hidden = true);
    },
  };
  power.addEventListener('click', (e) => {
    const b = e.target.closest('[data-power]');
    if (!b) {
      if (e.target === power) MB.power.close();
      return;
    }
    const k = b.dataset.power;
    MB.power.close();
    if (k === 'lock') MB.lock.lock();
    else if (k === 'sleep') MB.lock.sleep();
    else MB.osd({ icon: k === 'off' ? 'power' : k, label: `${b.textContent.trim()} — prototipte benzetildi` });
  });
  power.addEventListener('keydown', (e) => arrowNav(e, '.power-btn', power, 'horizontal'));

  /* ================================================================== kilit ekranı */
  const lock = MB.$('#lock');
  lock.innerHTML = `
    <div class="lock-top"><span class="lock-date"></span></div>
    <div class="lock-clock" aria-live="off"></div>
    <form class="lock-form" autocomplete="off">
      <span class="lock-avatar" aria-hidden="true">m</span>
      <label class="lock-field">${icon('lock', { cls: 'ico-sm' })}<input type="password" placeholder="mini için parola" aria-label="Parola (prototip: herhangi bir giriş açar)"></label>
      <span class="lock-hint">Prototip: Enter ile açılır.</span>
    </form>
    <div class="lock-bottom"><div class="lock-media"></div><span class="lock-batt"></span></div>
    <div class="lock-sleep" hidden></div>`;
  let lockTimer = 0;
  function renderLock() {
    const d = new Date();
    MB.$('.lock-clock', lock).innerHTML = `<span>${MB.pad(d.getHours())}</span><span class="lock-colon">:</span><span>${MB.pad(d.getMinutes())}</span>`;
    MB.$('.lock-date', lock).textContent = MB.fmtDate(d);
    MB.$('.lock-batt', lock).innerHTML = `${icon(MB.state.power === 'pil' ? 'bolt' : 'plug', { cls: 'ico-sm' })} ${MB.battery}%`;
  }
  MB.lock = {
    lock() {
      if (MB.layers.has('lock')) return;
      MB.layers.closeAll();
      renderLock();
      MB.$('.lock-media', lock).innerHTML = MB.mediaCardHtml(true);
      lock.hidden = false;
      document.documentElement.dataset.locked = 'on';
      MB.layers.push('lock', () => {}); // Esc kilidi açmaz
      MB.motion.animate(lock, [{ opacity: 0 }, { opacity: 1 }], { fade: true });
      MB.motion.animate(MB.$('.lock-clock', lock), [{ transform: 'translateY(-30px) scale(0.94)', opacity: 0 }, { transform: 'none', opacity: 1 }]);
      MB.motion.animate(MB.$('.lock-form', lock), [{ transform: 'translateY(30px)', opacity: 0 }, { transform: 'none', opacity: 1 }], { delay: 60, fill: 'backwards' });
      lockTimer = setInterval(renderLock, 1000);
      setTimeout(() => MB.$('input', lock).focus(), 50);
    },
    unlock() {
      const form = MB.$('.lock-form', lock);
      clearInterval(lockTimer);
      MB.layers.remove('lock');
      delete document.documentElement.dataset.locked;
      MB.motion.animate(form, [{ transform: 'none' }, { transform: 'scale(1.06)', opacity: 0 }], { fade: true });
      MB.motion.animate(lock, [{ opacity: 1 }, { opacity: 0 }], { fade: true }).onfinish = () => {
        lock.hidden = true;
        MB.$('input', lock).value = '';
      };
      MB.emit('layers', MB.layers.names());
    },
    sleep() {
      MB.lock.lock();
      const s = MB.$('.lock-sleep', lock);
      s.hidden = false;
      MB.motion.animate(s, [{ opacity: 0 }, { opacity: 1 }], { fade: true });
      const wake = () => {
        MB.motion.animate(s, [{ opacity: 1 }, { opacity: 0 }], { fade: true }).onfinish = () => (s.hidden = true);
        window.removeEventListener('keydown', wake, true);
        s.removeEventListener('pointerdown', wake);
        MB.$('input', lock).focus();
      };
      setTimeout(() => {
        window.addEventListener('keydown', wake, true);
        s.addEventListener('pointerdown', wake);
      }, 300);
    },
    get isLocked() { return MB.layers.has('lock'); },
  };
  MB.$('.lock-form', lock).addEventListener('submit', (e) => {
    e.preventDefault();
    MB.lock.unlock();
  });

  /* ================================================================== kısayol yardımı */
  const help = MB.$('#help');
  MB.help = {
    open() {
      if (!help.hidden) return MB.help.close();
      const groups = {};
      for (const s of MB.keys.list) (groups[s.group] ||= []).push(s);
      help.innerHTML = `
        <div class="help-card" role="dialog" aria-label="Kısayollar">
          <header><h2>Kısayollar</h2><p>Tarayıcıda Super güvenilir değil: <kbd>Alt</kbd> da Super yerine geçer. Super+Alt eylemleri için <kbd>Ctrl</kbd>+<kbd>Alt</kbd>. GNOME altında Alt+Space ve Alt+Tab masaüstüne gider; o eylemler için pencere çubuğunu kullanın.</p></header>
          <div class="help-cols">${Object.entries(groups).map(([g, list]) => `<section><h3>${g}</h3>${list.map((s) => `<div class="help-row"><span>${s.label}</span><span class="help-keys">${s.keys.split(' / ').map((k) => k.split('+').map((p) => `<kbd>${p}</kbd>`).join('')).join('<i>ya da</i>')}</span>${s.proposed ? '<em title="01-kesif.md tablosunda tuşu yoktu; öneri">öneri</em>' : ''}</div>`).join('')}</section>`).join('')}</div>
        </div>`;
      help.hidden = false;
      MB.layers.push('help', MB.help.close);
      MB.motion.animate(MB.$('.help-card', help), [{ transform: 'translateY(16px) scale(0.97)', opacity: 0 }, { transform: 'none', opacity: 1 }]);
    },
    close() {
      if (help.hidden) return;
      MB.layers.remove('help');
      MB.motion.animate(help, [{ opacity: 1 }, { opacity: 0 }], { fade: true }).onfinish = () => {
        help.hidden = true;
        help.style.opacity = '';
      };
    },
  };
  help.addEventListener('click', (e) => e.target === help && MB.help.close());

  /* ================================================================== performans göstergesi */
  const perf = MB.$('#perf');
  perf.innerHTML = `<header><b>Performans</b><span class="perf-hz"></span></header><div class="perf-graph">${'<i></i>'.repeat(40)}</div><dl class="perf-stats"></dl>`;
  let perfTimer = 0;
  function perfTick() {
    const fx = MB.fx();
    const cap = MB.state.gameMode ? (MB.state.display === 'masa' || MB.state.display === 'cift' ? 200 : 120) : fx.fps || 120;
    const fps = Math.round(cap - Math.random() * cap * 0.06);
    const ft = 1000 / fps;
    const bars = MB.$$('.perf-graph i', perf);
    bars.forEach((b, i) => bars[i + 1] && (b.style.transform = bars[i + 1].style.transform));
    bars[bars.length - 1].style.transform = `scaleY(${MB.clamp(ft / 20, 0.08, 1).toFixed(3)})`;
    const gpuTemp = MB.state.gameMode ? 68 + Math.round(Math.random() * 6) : 46 + Math.round(Math.random() * 3);
    MB.$('.perf-hz', perf).textContent = fx.refreshLabel;
    MB.$('.perf-stats', perf).innerHTML = `
      <dt>FPS</dt><dd>${fps}</dd>
      <dt>Kare süresi</dt><dd>${ft.toFixed(1)} ms</dd>
      <dt>GPU</dt><dd>${MB.state.gpu === 'dGPU' ? 'RTX 4060' : 'Radeon 780M'} · ${gpuTemp}°C</dd>
      <dt>CPU</dt><dd>${MB.state.gameMode ? 74 : 52}°C</dd>
      <dt>VRAM</dt><dd>${MB.state.gameMode ? '5,8' : MB.state.modelRunning ? '6,1' : '1,2'} / 8 GB</dd>`;
  }
  MB.perf = {
    toggle(on = perf.hidden) {
      MB.set({ perfOverlay: on });
      perf.hidden = !on;
      clearInterval(perfTimer);
      if (on) {
        perfTick();
        perfTimer = setInterval(perfTick, 250);
        MB.motion.animate(perf, [{ transform: 'translateX(-20px)', opacity: 0 }, { transform: 'none', opacity: 1 }], { small: true });
      }
    },
  };

  /* ================================================================== ortak: ok tuşlarıyla gezinme */
  function arrowNav(e, sel, root, axis) {
    const keys = axis === 'vertical' ? ['ArrowUp', 'ArrowDown'] : ['ArrowLeft', 'ArrowRight'];
    if (!keys.includes(e.key)) return;
    e.preventDefault();
    const items = MB.$$(sel, root);
    const i = items.indexOf(document.activeElement);
    const next = items[(i + (e.key === keys[1] ? 1 : -1) + items.length) % items.length];
    next.focus();
  }
  MB.arrowNav = arrowNav;

  MB.on('state', (c) => {
    if (c.brightness || c.nightLight) renderFilters();
    if (c.gameMode || c.dnd) MB.emit('notifications');
  });
  MB.panels = { init: () => { renderFilters(); renderHistory(); } };
})();

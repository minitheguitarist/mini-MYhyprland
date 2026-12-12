/* Ayar ekranı (kabuğun parçası): görünüm, duvar kâğıdı, profiller (mobil anahtarları), oyun modu, kısayollar.
 * Her anahtar sahnede gerçekten etkilidir (bkz. MB.fx() — core.js). */
(function () {
  'use strict';
  const MB = window.MB;
  const { icon, esc } = MB;
  const root = MB.$('#settings');
  let section = 'gorunum';

  const SECTIONS = [
    ['gorunum', 'contrast', 'Görünüm'],
    ['duvar', 'image', 'Duvar kâğıdı'],
    ['profil', 'laptop', 'Profiller'],
    ['oyun', 'gamepad', 'Oyun modu'],
    ['kisayol', 'keyboard', 'Kısayollar'],
  ];

  const seg = (key, opts, label) =>
    `<div class="segmented" role="radiogroup" aria-label="${esc(label)}" data-seg="${key}">${opts.map(([v, l, ic]) => `<button role="radio" aria-checked="${MB.state[key] === v}" data-v="${v}">${ic ? icon(ic, { cls: 'ico-sm' }) : ''}${l}</button>`).join('')}</div>`;
  const row = (title, desc, control) => `<div class="set-row"><div class="set-text"><b>${title}</b>${desc ? `<span>${desc}</span>` : ''}</div><div class="set-ctl">${control}</div></div>`;
  const fmtHour = (h) => `${MB.pad(Math.floor(h))}:${MB.pad(Math.round((h % 1) * 60) % 60)}`;

  function body() {
    const s = MB.state;
    const fx = MB.fx();
    if (section === 'gorunum') {
      return `<h2>Görünüm</h2>
        ${row('Mod', 'Koyu mod birincil: kabuk yüzeyleri OLED için tam siyah.', seg('mode', [['dark', 'Koyu', 'moon'], ['light', 'Açık', 'sun']], 'Mod'))}
        ${row('Doygunluk', 'Yumuşak: sakin pastel. Canlı: şeker pastel. Yalnız vurgular ve duvar kâğıdı değişir; yüzeyler ve metin aynı kalır.', seg('saturation', [['soft', 'Yumuşak'], ['vivid', 'Canlı']], 'Doygunluk'))}
        ${row('Odak imleci izler', 'İmleç hangi pencerenin üzerindeyse o etkin olur; tıklamak gerekmez.', MB.toggleHtml('followMouse', s.followMouse, 'Odak imleci izler'))}
        ${row('Bar konumu', 'Üstte yatay ya da solda dikey. Kısayol: Super+Shift+B', seg('barPosition', [['top', 'Üst', 'barTop'], ['left', 'Sol', 'barLeft']], 'Bar konumu'))}
        ${row('Gece ışığı', 'Ekranı sıcak tona kaydırır.', MB.toggleHtml('nightLight', s.nightLight, 'Gece ışığı'))}`;
    }
    if (section === 'duvar') {
      const cur = MB.effectivePalette();
      const cards = MB.T.order.map((id) => {
        const p = MB.T.palettes[id];
        return `<button class="wp-card${id === cur ? ' is-active' : ''}" data-palette="${id}" aria-pressed="${id === cur}">
          <span class="wp-thumb" style="background-image:url(${MB.wallpaper.thumb(id, s.saturation, 320, 200)})"></span>
          <span class="wp-name"><b>${esc(p.name)}</b><span>${MB.pad(p.autoHours.from)}:00–${MB.pad(p.autoHours.to)}:00</span></span>
        </button>`;
      }).join('');
      return `<h2>Duvar kâğıdı</h2>
        ${row('Mod', 'Hareketli: sahne çok yavaş akar (pilde ve oyunda durur). Güne göre: saat dilimine göre palet seçer.', seg('wallpaperMode', [['animated', 'Hareketli'], ['manual', 'Elle'], ['auto', 'Güne göre']], 'Duvar kâğıdı modu'))}
        <div class="wp-grid">${cards}</div>
        <div class="set-auto${s.wallpaperMode === 'auto' ? '' : ' is-disabled'}">
          ${row('Saat (deneme)', `Şu an seçili: <b class="auto-hour">${fmtHour(s.autoHour)}</b> → ${esc(MB.T.palettes[cur].name)}`,
            `<input type="range" class="range" min="0" max="23.75" step="0.25" value="${s.autoHour}" data-range="autoHour" aria-label="Saat" ${s.wallpaperMode === 'auto' ? '' : 'disabled'}><button class="text-btn" data-act="now" ${s.wallpaperMode === 'auto' ? '' : 'disabled'}>Şimdi</button>`)}
        </div>
        <p class="set-note">${fx.wallpaperMotion ? 'Hareketli duvar kâğıdı oynuyor.' : s.wallpaperMode === 'animated' ? 'Hareketli mod seçili ama şu an duruyor: ' + (s.gameMode ? 'oyun modu.' : 'pilde ve mobil profil anahtarı açık.') : ''}</p>`;
    }
    if (section === 'profil') {
      const profiles = Object.entries(MB.PROFILES).map(([k, p]) => `<button class="prof-card${s.display === k ? ' is-active' : ''}" data-profile="${k}" aria-pressed="${s.display === k}">${icon(p.icon)}<b>${p.label}</b><span>${p.desc}</span></button>`).join('');
      const mobile = MB.isMobileProfile();
      return `<h2>Profiller</h2>
        <div class="prof-grid">${profiles}</div>
        ${row('Güç kaynağı', 'Yalnız dahili ekranda pil ↔ priz, Mobil ↔ Prizde profilini değiştirir.', seg('power', [['pil', 'Pilde', 'bolt'], ['priz', 'Prizde', 'plug']], 'Güç kaynağı'))}
        ${row('GPU modu', 'Masaüstü yalnız algılar ve gösterir; iGPU/dGPU geçişi masaüstünün dışında yapılır.', `<span class="badge">${icon('gpu', { cls: 'ico-sm' })}${s.gpu}</span>`)}
        <h3>Mobil profil <span class="set-pill${mobile ? ' is-on' : ''}">${mobile ? 'etkin' : 'şu an etkin değil'}</span></h3>
        <p class="set-note">Her satır ayrı bir anahtar; yalnız Mobil profil etkinken uygulanır. Animasyonlar kalır.</p>
        ${row('Ekran 60 Hz\'e iner', 'Prototipte: yay animasyonları 60 Hz basamaklı oynar; performans göstergesi 60 FPS gösterir.', MB.toggleHtml('mobile60hz', s.mobile60hz, '60 Hz'))}
        ${row('Hareketli duvar kâğıdı durur', 'Pilde hareketli mod duraklar.', MB.toggleHtml('mobileStillWallpaper', s.mobileStillWallpaper, 'Hareketli duvar kâğıdı durur'))}
        ${row('Cam ve gölge azalır', 'Odak dışı pencerelerde bulanıklık hafifler, gölgeler kalkar.', MB.toggleHtml('mobileReduceGlass', s.mobileReduceGlass, 'Cam ve gölge azalır'))}`;
    }
    if (section === 'oyun') {
      return `<h2>Oyun modu</h2>
        <p class="set-note">Açıkken efektler, animasyonlar ve boşluklar kapanır; bar kaybolur; bildirimler susar ve çıkışta özetlenir; hareketli duvar kâğıdı durur.</p>
        ${row('Oyun açılınca kendiliğinden', 'Spotlight → “Oyun (demo)” ile deneyin.', MB.toggleHtml('gameAuto', s.gameAuto, 'Otomatik oyun modu'))}
        ${row('Performans göstergesi', 'FPS, kare süresi, sıcaklık. Kısayol: Super+Shift+G', MB.toggleHtml('perfOverlay', s.perfOverlay, 'Performans göstergesi'))}
        ${row('Oyun modu', 'Kısayol: Super+G', `<button class="btn" data-act="game">${s.gameMode ? 'Kapat' : 'Şimdi aç'}</button>`)}`;
    }
    return `<h2>Kısayollar</h2>
      <p class="set-note">Tarayıcı Super tuşunu güvenilir iletmez; Alt da Super yerine geçer.</p>
      ${row('Kısayol listesi', 'Her yerden: ? ya da Super+/', '<button class="btn" data-act="help">Göster</button>')}`;
  }

  function render() {
    root.innerHTML = `
      <div class="set-sheet" role="dialog" aria-label="Ayarlar">
        <nav class="set-nav" aria-label="Ayar bölümleri">
          <div class="set-nav-title">Ayarlar</div>
          ${SECTIONS.map(([k, ic, l]) => `<button class="set-nav-item${k === section ? ' is-active' : ''}" data-section="${k}" aria-current="${k === section}">${icon(ic, { cls: 'ico-sm' })}${l}</button>`).join('')}
        </nav>
        <section class="set-body">${body()}</section>
        <button class="icon-btn set-close" data-act="close" aria-label="Kapat">${icon('close', { cls: 'ico-sm' })}</button>
      </div>`;
  }

  root.addEventListener('click', (e) => {
    const t = e.target;
    if (t === root) return MB.settings.close();
    const nav = t.closest('[data-section]');
    if (nav) {
      section = nav.dataset.section;
      render();
      MB.$(`[data-section="${section}"]`, root).focus();
      MB.motion.animate(MB.$('.set-body', root), [{ transform: 'translateY(10px)', opacity: 0 }, { transform: 'none', opacity: 1 }], { small: true });
      return;
    }
    const sb = t.closest('[data-seg] button');
    if (sb) {
      const key = sb.closest('[data-seg]').dataset.seg;
      if (key === 'power') MB.setPower(sb.dataset.v);
      else MB.set({ [key]: sb.dataset.v });
      return;
    }
    const tg = t.closest('[data-toggle]');
    if (tg) {
      const k = tg.dataset.toggle;
      if (k === 'perfOverlay') MB.perf.toggle(!MB.state.perfOverlay);
      else MB.set({ [k]: !MB.state[k] });
      return;
    }
    const pal = t.closest('[data-palette]');
    if (pal) return MB.set({ palette: pal.dataset.palette, wallpaperMode: MB.state.wallpaperMode === 'auto' ? 'manual' : MB.state.wallpaperMode });
    const prof = t.closest('[data-profile]');
    if (prof) return MB.setDisplay(prof.dataset.profile);
    const act = t.closest('[data-act]');
    if (!act) return;
    if (act.dataset.act === 'close') MB.settings.close();
    if (act.dataset.act === 'game') MB.game.toggle();
    if (act.dataset.act === 'help') MB.help.open();
    if (act.dataset.act === 'now') {
      const d = new Date();
      MB.set({ autoHour: d.getHours() + d.getMinutes() / 60, autoHourLive: true });
    }
  });
  root.addEventListener('input', (e) => {
    const r = e.target.closest('[data-range="autoHour"]');
    if (r) {
      MB.set({ autoHour: +r.value, autoHourLive: false });
      const lbl = MB.$('.auto-hour', root);
      if (lbl) lbl.textContent = fmtHour(+r.value);
    }
  });

  MB.settings = {
    open(sec) {
      if (sec) section = sec;
      if (!root.hidden) return render();
      MB.layers.closeAll('lock');
      render();
      root.hidden = false;
      MB.layers.push('settings', MB.settings.close);
      MB.motion.animate(root, [{ opacity: 0 }, { opacity: 1 }], { fade: true });
      MB.motion.animate(MB.$('.set-sheet', root), [{ transform: 'translateY(24px) scale(0.96)', opacity: 0 }, { transform: 'none', opacity: 1 }]);
      MB.$('.set-nav-item.is-active', root).focus();
    },
    close() {
      if (root.hidden) return;
      MB.layers.remove('settings');
      MB.motion.animate(root, [{ opacity: 1 }, { opacity: 0 }], { fade: true }).onfinish = () => (root.hidden = true);
    },
    toggle: () => (root.hidden ? MB.settings.open() : MB.settings.close()),
  };
  // açıkken durum değişince yeniden çiz (kaydırıcı sürüklenirken değil)
  MB.on('state', (c) => {
    if (root.hidden) return;
    if (Object.keys(c).length === 1 && c.autoHour && document.activeElement && document.activeElement.matches('[data-range]')) return;
    const focusSel = document.activeElement && root.contains(document.activeElement) ? focusKey(document.activeElement) : null;
    render();
    if (focusSel) {
      const el = MB.$(focusSel, root);
      el && el.focus();
    }
  });
  function focusKey(el) {
    for (const a of ['data-section', 'data-toggle', 'data-palette', 'data-profile', 'data-act', 'data-range']) if (el.hasAttribute(a)) return `[${a}="${el.getAttribute(a)}"]`;
    if (el.dataset.v) return `[data-seg="${el.closest('[data-seg]').dataset.seg}"] [data-v="${el.dataset.v}"]`;
    return null;
  }
})();

/* Bar: tam genişlik/yükseklik, ince, kenardan kopuk, opak siyah; cam yok.
 * Üstte yatay, solda dikey. Tam ekran pencerede ve oyun modunda kaybolur. */
(function () {
  'use strict';
  const MB = window.MB;
  const { icon } = MB;
  const bar = MB.$('#bar');

  bar.innerHTML = `
    <div class="bar-group bar-start">
      <button class="bar-btn bar-mark" data-action="overview" title="Genel bakış (Super+D)" aria-label="Genel bakış">${icon('overview')}</button>
      <div class="ws-ind" aria-label="Çalışma alanları"></div>
    </div>
    <div class="bar-group bar-center">
      <button class="bar-btn bar-clock" data-action="panel" aria-label="Saat — kontrol panelini aç">
        <span class="clock-h"></span><span class="clock-sep">:</span><span class="clock-m"></span><span class="clock-date"></span>
      </button>
    </div>
    <div class="bar-group bar-end">
      <button class="bar-btn bar-media" data-action="panel" aria-label="Çalan müzik">
        <span class="eq" aria-hidden="true"><i></i><i></i><i></i></span>
        <span class="media-text"></span>
        <span class="media-progress" aria-hidden="true"><span class="media-progress-fill"></span></span>
      </button>
      <button class="bar-btn bar-kb" data-action="kb" title="Klavye düzeni (Super+Shift+Space)" aria-label="Klavye düzeni"></button>
      <button class="bar-btn bar-status" data-action="panel" title="Kontrol paneli (Super+N)" aria-label="Kontrol paneli">
        <span class="st-net"></span><span class="st-vol"></span>
        <span class="batt" aria-hidden="true"><span class="batt-fill"></span></span><span class="st-batt-text"></span>
      </button>
      <button class="bar-btn bar-bell" data-action="panel" aria-label="Bildirimler"><span class="st-bell"></span><span class="bell-count"></span></button>
    </div>`;

  const wsInd = MB.$('.ws-ind', bar);
  const $ = (s) => MB.$(s, bar);

  /* ------------------------------------------------------------------ çalışma alanı göstergesi */
  function renderWorkspaces() {
    const mons = MB.wm.monitorsPresent();
    wsInd.innerHTML = mons
      .map((mon) => {
        let count = 5;
        for (let n = 1; n <= 9; n++) if (MB.wm.windowsOn(mon, n).length || MB.wm.activeIndex(mon) === n) count = Math.max(count, n);
        const btns = Array.from({ length: count }, (_, i) => {
          const n = i + 1;
          const occ = MB.wm.windowsOn(mon, n).length > 0;
          const isActive = MB.wm.activeIndex(mon) === n;
          return `<button class="ws-dot${occ ? ' is-occupied' : ''}${isActive ? ' is-active' : ''}" data-mon="${mon}" data-n="${n}" aria-label="Alan ${n}${occ ? ', pencere var' : ''}"${isActive ? ' aria-current="true"' : ''}>${n}</button>`;
        }).join('');
        const label = mons.length > 1 ? `<span class="ws-mon" title="${MB.monitorLabel(mon)}">${icon(mon === 'A' ? 'laptop' : 'monitor', { cls: 'ico-sm' })}</span>` : '';
        return `<div class="ws-group${mon === MB.wm.activeMonitor ? ' is-current' : ''}" data-mon="${mon}">${label}<span class="ws-pill" aria-hidden="true"></span>${btns}</div>`;
      })
      .join('');
    requestAnimationFrame(placePills);
  }
  // Etkin alan hapı: yalnız transform ile, küçük yayla kayar.
  const lastPill = {};
  function placePills() {
    MB.$$('.ws-group', wsInd).forEach((g) => {
      const mon = g.dataset.mon;
      const dot = MB.$('.ws-dot.is-active', g);
      const pill = MB.$('.ws-pill', g);
      if (!dot) return;
      const vertical = bar.dataset.pos === 'left';
      const off = vertical ? dot.offsetTop : dot.offsetLeft;
      pill.style.transform = vertical ? `translateY(${off}px)` : `translateX(${off}px)`;
      if (lastPill[mon] !== undefined && lastPill[mon] !== off) {
        const from = vertical ? `translateY(${lastPill[mon]}px)` : `translateX(${lastPill[mon]}px)`;
        MB.motion.animate(pill, [{ transform: from }, { transform: pill.style.transform }], { small: true });
      }
      lastPill[mon] = off;
    });
  }
  wsInd.addEventListener('click', (e) => {
    const b = e.target.closest('.ws-dot');
    if (b) MB.wm.switchTo(+b.dataset.n, b.dataset.mon);
  });
  wsInd.addEventListener('wheel', (e) => {
    e.preventDefault();
    MB.wm.switchRel(e.deltaY > 0 ? 1 : -1);
  }, { passive: false });

  /* ------------------------------------------------------------------ saat, medya, durum */
  function tickClock() {
    const d = new Date();
    $('.clock-h').textContent = MB.pad(d.getHours());
    $('.clock-m').textContent = MB.pad(d.getMinutes());
    $('.clock-date').textContent = `${d.getDate()} ${MB.MONTHS[d.getMonth()].slice(0, 3)} ${MB.DAYS[d.getDay()].slice(0, 3)}`;
  }
  function renderMedia() {
    const t = MB.media.track;
    $('.media-text').innerHTML = `<b>${MB.esc(t.title)}</b><span> · ${MB.esc(t.artist)}</span>`;
    $('.bar-media').classList.toggle('is-paused', !MB.state.playing);
    $('.media-progress-fill').style.setProperty('--p', MB.media.progress.toFixed(4));
    $('.bar-media').title = `${t.title} — ${t.artist}`;
  }

  MB.battery = 78;
  setInterval(() => {
    MB.battery = MB.clamp(MB.battery + (MB.state.power === 'pil' ? -1 : 1), 5, 100);
    renderStatus();
  }, 90000);

  function renderStatus() {
    const s = MB.state;
    $('.st-net').innerHTML = icon(s.wifi ? 'wifi' : 'wifiOff', { cls: 'ico-sm' });
    $('.st-vol').innerHTML = icon(s.muted || s.volume === 0 ? 'volumeMute' : 'volume', { cls: 'ico-sm' });
    $('.batt-fill').style.setProperty('--p', (MB.battery / 100).toFixed(2));
    $('.batt').classList.toggle('is-charging', s.power === 'priz');
    $('.batt').classList.toggle('is-low', MB.battery < 20);
    $('.st-batt-text').textContent = MB.battery + '%';
    $('.bar-kb').textContent = s.kbLayout;
    const muted = MB.fx().notificationsMuted;
    $('.st-bell').innerHTML = icon(muted ? 'bellOff' : 'bell', { cls: 'ico-sm' });
    const unread = MB.notify ? MB.notify.unread() : 0;
    $('.bell-count').textContent = unread ? unread : '';
    $('.bar-bell').classList.toggle('has-unread', unread > 0);
  }

  bar.addEventListener('click', (e) => {
    const b = e.target.closest('[data-action]');
    if (!b) return;
    const a = b.dataset.action;
    if (a === 'overview') MB.overview.toggle();
    if (a === 'panel') MB.panel.toggle();
    if (a === 'kb') MB.toggleKbLayout();
  });
  $('.bar-status').addEventListener('wheel', (e) => {
    e.preventDefault();
    MB.setVolume(MB.state.volume + (e.deltaY < 0 ? 5 : -5));
  }, { passive: false });

  /* ------------------------------------------------------------------ görünürlük ve konum */
  function updateVisibility() {
    const hidden = MB.state.gameMode || MB.wm.hasFullscreen() || MB.layers.has('lock');
    bar.classList.toggle('is-hidden', hidden);
    bar.setAttribute('aria-hidden', String(hidden));
    bar.inert = hidden;
  }

  let moving = false;
  function movePosition(pos) {
    if (bar.dataset.pos === pos || moving) return;
    if (!MB.fx().animations) {
      bar.dataset.pos = pos;
      MB.wm.relayoutAll();
      renderWorkspaces();
      return;
    }
    moving = true;
    const out = bar.dataset.pos === 'top' ? 'translateY(-120%)' : 'translateX(-120%)';
    MB.motion.animate(bar, [{ transform: 'none', opacity: 1 }, { transform: out, opacity: 0 }], { fade: true, fill: 'forwards' }).onfinish = (ev) => {
      bar.dataset.pos = pos;
      bar.setAttribute('aria-label', pos === 'top' ? 'Üst bar' : 'Sol bar');
      MB.wm.relayoutAll();
      renderWorkspaces();
      const from = pos === 'top' ? 'translateY(-120%)' : 'translateX(-120%)';
      ev.target.cancel();
      MB.motion.animate(bar, [{ transform: from, opacity: 0 }, { transform: 'none', opacity: 1 }]).onfinish = () => (moving = false);
    };
  }

  MB.on('workspace', renderWorkspaces);
  MB.on('windows', renderWorkspaces);
  MB.on('focus', updateVisibility);
  MB.on('fullscreen', updateVisibility);
  MB.on('layers', updateVisibility);
  MB.on('media', renderMedia);
  MB.on('media-tick', renderMedia);
  MB.on('notifications', renderStatus);
  MB.on('state', (c) => {
    if (c.barPosition) movePosition(MB.state.barPosition);
    if (c.gameMode) updateVisibility();
    if (c.display) renderWorkspaces();
    renderStatus();
    if (c.playing) renderMedia();
  });

  MB.bar = {
    init() {
      bar.dataset.pos = MB.state.barPosition;
      renderWorkspaces();
      tickClock();
      renderMedia();
      renderStatus();
      updateVisibility();
      setInterval(tickClock, 1000);
    },
    renderStatus,
  };
})();

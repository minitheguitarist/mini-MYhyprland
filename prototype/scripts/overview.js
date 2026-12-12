/* Genel bakış: tüm ekranı kaplar. Çalışma alanları + içindeki pencereler, widget'lar, hızlı uygulama ızgarası.
 * Pencereye tıkla → odakla; pencereyi başka alana sürükle → taşı; pencere seçiliyken 1–9 → taşı.
 * İki düzen: A "Izgara" (3×3 alan, solda widget, sağda uygulamalar), B "Şerit" (üstte alan şeridi, altta büyük önizleme + karolar). */
(function () {
  'use strict';
  const MB = window.MB;
  const { icon, esc } = MB;
  const root = MB.$('#overview');
  let viewMon = 'A';

  /* ------------------------------------------------------------------ alan küçük resmi */
  function wsThumb(mon, n, cls = '') {
    const wins = MB.wm.windowsOn(mon, n);
    const isActive = MB.wm.activeMonitor === mon && MB.wm.activeIndex(mon) === n;
    return `<div class="ov-ws ${cls}${isActive ? ' is-active' : ''}${wins.length ? '' : ' is-empty'}" data-mon="${mon}" data-n="${n}">
      <button class="ov-ws-hit" data-mon="${mon}" data-n="${n}" aria-label="Alan ${n}${wins.length ? `, ${wins.length} pencere` : ', boş'}"></button>
      <div class="ov-ws-scene" data-mon="${mon}" data-n="${n}"></div>
      <span class="ov-ws-num">${n}</span>
    </div>`;
  }

  function fillScenes() {
    const stage = MB.$('#workspaces');
    const SW = stage.clientWidth;
    const SH = stage.clientHeight;
    const bg = `url(${MB.wallpaper.thumb(MB.effectivePalette(), MB.state.saturation, 480, Math.round((480 * SH) / SW))})`;
    MB.$$('.ov-ws', root).forEach((ws) => {
      ws.style.backgroundImage = bg;
      const scene = MB.$('.ov-ws-scene', ws);
      const s = ws.clientWidth / SW;
      Object.assign(scene.style, { width: SW + 'px', height: SH + 'px', transform: `scale(${s})` });
      scene.innerHTML = '';
      for (const win of MB.wm.windowsOn(scene.dataset.mon, +scene.dataset.n)) {
        if (!win.lastRect) continue;
        const r = win.lastRect;
        const clone = win.el.cloneNode(true);
        clone.classList.add('ov-win');
        clone.classList.remove('is-chip-open');
        MB.$$('.win-chip, .win-hot, .win-resize', clone).forEach((x) => x.remove());
        Object.assign(clone.style, { left: r.x + 'px', top: r.y + 'px', width: r.w + 'px', height: r.h + 'px', transform: '', zIndex: '' });
        clone.inert = true;
        clone.removeAttribute('data-id');
        const hit = MB.html(`<div class="ov-win-hit" role="button" tabindex="0" draggable="true" data-win="${win.id}" aria-label="${esc(win.title)} — tıkla: odakla, sürükle ya da 1–9: taşı"><span class="ov-win-label">${MB.appIcon(win.app, 'is-xs')}${esc(win.title)}</span></div>`);
        Object.assign(hit.style, { left: r.x + 'px', top: r.y + 'px', width: r.w + 'px', height: r.h + 'px' });
        hit.style.setProperty('--inv', (1 / s).toFixed(3));
        scene.append(clone, hit);
      }
    });
  }

  /* ------------------------------------------------------------------ düzenler */
  const appsHtml = () => Object.keys(MB.APPS).map((id) => `<button class="ov-app" data-app="${id}">${MB.appIcon(id)}<span>${esc(MB.APPS[id].name)}</span></button>`).join('');
  const monSwitch = () => MB.wm.monitorsPresent().length > 1
    ? `<div class="segmented ov-mon" role="radiogroup" aria-label="Ekran">${['A', 'B'].map((m) => `<button role="radio" aria-checked="${viewMon === m}" data-view-mon="${m}">${icon(m === 'A' ? 'laptop' : 'monitor', { cls: 'ico-sm' })}${m === 'A' ? 'Dahili' : 'Harici'}</button>`).join('')}</div>`
    : '';
  const top = () => `
    <header class="ov-top">
      <div class="ov-title"><b>Genel bakış</b><span>${MB.fmtDate()}</span></div>
      <button class="ov-search" data-act="search">${icon('search', { cls: 'ico-sm' })}<span>Ara</span><kbd>Super</kbd></button>
      <div class="ov-top-end">${monSwitch()}<span class="ov-layout-tag">Düzen ${MB.state.overviewLayout}</span></div>
    </header>`;

  function layoutA() {
    const grid = Array.from({ length: 9 }, (_, i) => wsThumb(viewMon, i + 1)).join('');
    return `${top()}
      <div class="ov-a">
        <aside class="ov-side ov-widgets">${MB.W.clock()}${MB.W.calendar()}${MB.W.weather()}${MB.W.system()}</aside>
        <section class="ov-spaces" aria-label="Çalışma alanları">${grid}</section>
        <aside class="ov-side ov-apps-col"><div class="ov-label">Uygulamalar</div><div class="ov-apps">${appsHtml()}</div>${MB.W.media()}</aside>
      </div>`;
  }

  function layoutB() {
    const strip = Array.from({ length: 9 }, (_, i) => wsThumb(viewMon, i + 1, 'is-strip')).join('');
    const cur = MB.wm.activeMonitor === viewMon ? MB.wm.activeIndex(viewMon) : 1;
    const tiles = Object.keys(MB.APPS).map((id) => `<button class="ov-tile ov-app" data-app="${id}">${MB.appIcon(id)}<span>${esc(MB.APPS[id].name)}</span></button>`).join('');
    return `${top()}
      <section class="ov-strip" aria-label="Çalışma alanları">${strip}</section>
      <div class="ov-b">
        <section class="ov-focus">${wsThumb(viewMon, cur, 'is-large')}</section>
        <section class="ov-mosaic">
          <div class="ov-tile is-wide is-tall">${MB.W.clock()}</div>
          <div class="ov-tile is-wide is-tall">${MB.W.weather()}</div>
          <div class="ov-tile is-wide">${MB.W.media()}</div>
          ${tiles}
          <div class="ov-tile is-wide is-tall">${MB.W.system()}</div>
        </section>
      </div>`;
  }

  function render() {
    root.dataset.layout = MB.state.overviewLayout;
    MB.$('.ov-inner', root).innerHTML = MB.state.overviewLayout === 'A' ? layoutA() : layoutB();
    requestAnimationFrame(fillScenes);
  }

  /* ------------------------------------------------------------------ etkileşim */
  root.innerHTML = '<div class="ov-inner" role="dialog" aria-label="Genel bakış"></div>';
  root.addEventListener('click', (e) => {
    const t = e.target;
    const winHit = t.closest('.ov-win-hit');
    if (winHit) {
      MB.overview.close();
      MB.wm.focus(winHit.dataset.win);
      return;
    }
    const wsHit = t.closest('.ov-ws-hit');
    if (wsHit) {
      MB.overview.close();
      MB.wm.switchTo(+wsHit.dataset.n, wsHit.dataset.mon);
      return;
    }
    const app = t.closest('[data-app]');
    if (app) {
      MB.overview.close();
      MB.wm.open(app.dataset.app);
      return;
    }
    const vm = t.closest('[data-view-mon]');
    if (vm) {
      viewMon = vm.dataset.viewMon;
      render();
      return;
    }
    if (t.closest('[data-act="search"]')) {
      MB.overview.close();
      MB.spotlight.open();
    }
  });
  root.addEventListener('keydown', (e) => {
    const hit = e.target.closest && e.target.closest('.ov-win-hit');
    if (!hit) return;
    if (e.key === 'Enter' || e.key === ' ') {
      e.preventDefault();
      hit.click();
    }
    const m = /^Digit([1-9])$/.exec(e.code);
    if (m && !e.altKey && !e.metaKey) {
      e.preventDefault();
      e.stopPropagation();
      MB.wm.moveTo(hit.dataset.win, +m[1], { mon: viewMon });
      render();
    }
  });
  // sürükle-bırak: pencereyi alanlar arasında taşı
  root.addEventListener('dragstart', (e) => {
    const hit = e.target.closest('.ov-win-hit');
    if (!hit) return;
    e.dataTransfer.setData('text/plain', hit.dataset.win);
    e.dataTransfer.effectAllowed = 'move';
    root.classList.add('is-dragging');
  });
  root.addEventListener('dragend', () => {
    root.classList.remove('is-dragging');
    MB.$$('.ov-ws.is-drop', root).forEach((x) => x.classList.remove('is-drop'));
  });
  root.addEventListener('dragover', (e) => {
    const ws = e.target.closest('.ov-ws');
    if (!ws) return;
    e.preventDefault();
    MB.$$('.ov-ws.is-drop', root).forEach((x) => x !== ws && x.classList.remove('is-drop'));
    ws.classList.add('is-drop');
  });
  root.addEventListener('drop', (e) => {
    const ws = e.target.closest('.ov-ws');
    if (!ws) return;
    e.preventDefault();
    const id = e.dataTransfer.getData('text/plain');
    MB.wm.moveTo(id, +ws.dataset.n, { mon: ws.dataset.mon });
    render();
  });

  MB.overview = {
    open() {
      if (!root.hidden) return;
      MB.layers.closeAll('lock');
      viewMon = MB.wm.activeMonitor;
      root.hidden = false;
      render();
      MB.layers.push('overview', MB.overview.close);
      MB.motion.animate(root, [{ opacity: 0 }, { opacity: 1 }], { fade: true });
      MB.motion.animate(MB.$('.ov-inner', root), [{ transform: 'scale(1.04)' }, { transform: 'none' }]);
      MB.$$('.ov-ws, .ov-side > *, .ov-tile', root).forEach((el, i) =>
        MB.motion.animate(el, [{ transform: 'translateY(18px) scale(0.94)', opacity: 0 }, { transform: 'none', opacity: 1 }], { delay: Math.min(i, 14) * 22, fill: 'backwards' }));
      requestAnimationFrame(() => {
        const a = MB.$('.ov-ws.is-active .ov-ws-hit', root) || MB.$('.ov-ws-hit', root);
        a && a.focus({ preventScroll: true });
      });
    },
    close() {
      if (root.hidden) return;
      MB.layers.remove('overview');
      MB.motion.animate(MB.$('.ov-inner', root), [{ transform: 'none' }, { transform: 'scale(1.03)' }], { fade: true });
      MB.motion.animate(root, [{ opacity: 1 }, { opacity: 0 }], { fade: true }).onfinish = () => (root.hidden = true);
    },
    toggle: () => (root.hidden ? MB.overview.open() : MB.overview.close()),
    render,
  };
  MB.on('state', (c) => !root.hidden && (c.overviewLayout || c.palette || c.saturation || c.mode) && render());
  window.addEventListener('resize', () => !root.hidden && requestAnimationFrame(fillScenes));
})();

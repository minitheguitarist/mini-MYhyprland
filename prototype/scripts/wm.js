/* Pencere yönetimi simülasyonu.
 * - Dwindle: her yeni pencere odaktaki pencerenin düğümünü ikiye böler; yön, düğümün en-boy oranından seçilir.
 * - Çalışma alanları ekran başına (A: ana ekran, B: çift ekran profilindeki ikinci ekran), 1–9.
 * - Konum değişimleri FLIP ile yalnız transform kullanılarak, yay eğrisiyle canlandırılır. */
(function () {
  'use strict';
  const MB = window.MB;
  const { icon } = MB;
  const stage = MB.$('#workspaces');

  let nextId = 1;
  let zTop = 1;
  const windows = new Map();
  const workspaces = new Map();
  const active = { A: 1, B: 1 };
  let activeMonitor = 'A';
  let focusedId = null;
  const pointer = { x: 0, y: 0 };

  /* ------------------------------------------------------------------ çalışma alanları */
  const key = (mon, n) => `${mon}:${n}`;
  function getWs(mon, n) {
    const k = key(mon, n);
    if (!workspaces.has(k)) {
      const el = MB.html(`<div class="ws" data-ws="${k}" hidden></div>`);
      stage.appendChild(el);
      workspaces.set(k, { key: k, mon, n, tree: null, el, history: [], anim: null });
    }
    return workspaces.get(k);
  }
  const currentWs = () => getWs(activeMonitor, active[activeMonitor]);
  const wsWindows = (ws) => [...windows.values()].filter((w) => w.ws === ws.key && !w.closing);
  const monitorsPresent = () => (MB.state.display === 'cift' ? ['A', 'B'] : ['A']);

  /* ------------------------------------------------------------------ dwindle ağacı */
  const leaf = (id) => ({ win: id });
  function findLeaf(node, id) {
    if (!node) return null;
    if (node.win === id) return node;
    if (node.win) return null;
    return findLeaf(node.a, id) || findLeaf(node.b, id);
  }
  function findParent(node, target, parent = null) {
    if (!node) return null;
    if (node === target) return parent;
    if (node.win) return null;
    return findParent(node.a, target, node) || findParent(node.b, target, node);
  }
  function lastLeaf(node) {
    while (node && !node.win) node = node.b;
    return node;
  }
  function insert(ws, id) {
    if (!ws.tree) {
      ws.tree = leaf(id);
      return;
    }
    const focus = ws.history[ws.history.length - 1];
    const target = (focus && findLeaf(ws.tree, focus)) || lastLeaf(ws.tree);
    const r = target.rect || area();
    const old = target.win;
    delete target.win;
    Object.assign(target, { dir: r.w >= r.h ? 'h' : 'v', ratio: 0.5, a: leaf(old), b: leaf(id) });
  }
  function removeFromTree(ws, id) {
    const l = findLeaf(ws.tree, id);
    if (!l) return;
    const parent = findParent(ws.tree, l);
    if (!parent) {
      ws.tree = null;
      return;
    }
    const sibling = parent.a === l ? parent.b : parent.a;
    for (const k of Object.keys(parent)) delete parent[k];
    Object.assign(parent, sibling);
  }
  function layoutTree(node, r, gap, out) {
    if (!node) return;
    node.rect = r;
    if (node.win) {
      out.set(node.win, r);
      return;
    }
    if (node.dir === 'h') {
      const w1 = (r.w - gap) * node.ratio;
      layoutTree(node.a, { x: r.x, y: r.y, w: w1, h: r.h }, gap, out);
      layoutTree(node.b, { x: r.x + w1 + gap, y: r.y, w: r.w - w1 - gap, h: r.h }, gap, out);
    } else {
      const h1 = (r.h - gap) * node.ratio;
      layoutTree(node.a, { x: r.x, y: r.y, w: r.w, h: h1 }, gap, out);
      layoutTree(node.b, { x: r.x, y: r.y + h1 + gap, w: r.w, h: r.h - h1 - gap }, gap, out);
    }
  }

  /** Pencerelerin yerleşebileceği alan: ekran − bar − dış boşluk. */
  function area() {
    const W = stage.clientWidth;
    const H = stage.clientHeight;
    const fx = MB.fx();
    const g = fx.gaps ? MB.base('gap.outer') : 0;
    let x = g, y = g, w = W - 2 * g, h = H - 2 * g;
    if (!MB.state.gameMode) {
      const r = MB.base('bar.thickness') + MB.base('bar.offset');
      if (MB.state.barPosition === 'top') { y += r; h -= r; }
      else { x += r; w -= r; }
    }
    return { x, y, w, h };
  }
  function defaultFloat() {
    const a = area();
    const w = Math.round(a.w * 0.52);
    const h = Math.round(a.h * 0.6);
    const n = [...windows.values()].filter((v) => v.floating).length;
    return { x: a.x + (a.w - w) / 2 + n * 24, y: a.y + (a.h - h) / 2 + n * 24, w, h };
  }

  /* ------------------------------------------------------------------ yerleşim */
  function relayout(ws, opts = {}) {
    const a = area();
    const gap = MB.fx().gaps ? MB.base('gap.inner') : 0;
    const rects = new Map();
    layoutTree(ws.tree, a, gap, rects);
    const visible = ws === currentWs() && !ws.el.hidden && opts.animate !== false && !MB.booting;
    const W = stage.clientWidth;
    const H = stage.clientHeight;
    for (const win of wsWindows(ws)) {
      let r;
      if (win.fullscreen) r = { x: 0, y: 0, w: W, h: H };
      else if (win.floating) r = win.frect || (win.frect = defaultFloat());
      else r = rects.get(win.id);
      if (!r) continue;
      const el = win.el;
      const prev = win.lastRect;
      Object.assign(el.style, { left: r.x + 'px', top: r.y + 'px', width: r.w + 'px', height: r.h + 'px' });
      el.classList.toggle('is-fullscreen', win.fullscreen);
      el.classList.toggle('is-floating', win.floating && !win.fullscreen);
      win.lastRect = { ...r };
      if (!visible) continue;
      if (win.id === opts.entering) {
        const s = 0.86;
        MB.motion.animate(el, [
          { transform: `translate(${(r.w * (1 - s)) / 2}px, ${(r.h * (1 - s)) / 2}px) scale(${s})`, opacity: 0 },
          { transform: 'none', opacity: 1 },
        ]);
      } else if (prev && (prev.x !== r.x || prev.y !== r.y || prev.w !== r.w || prev.h !== r.h)) {
        MB.motion.animate(el, [
          { transform: `translate(${prev.x - r.x}px, ${prev.y - r.y}px) scale(${prev.w / r.w}, ${prev.h / r.h})` },
          { transform: 'none' },
        ]);
      }
    }
    MB.emit('layout', ws);
  }
  const relayoutAll = (opts) => workspaces.forEach((ws) => relayout(ws, opts));

  /* ------------------------------------------------------------------ pencere */
  function chipHtml(app) {
    const nums = Array.from({ length: 9 }, (_, i) => `<button data-move="${i + 1}" aria-label="Alan ${i + 1}">${i + 1}</button>`).join('');
    return `
      <div class="win-hot" aria-hidden="true"></div>
      <div class="win-chip" role="toolbar" aria-label="${MB.esc(app.name)} penceresi">
        <span class="win-chip-title" title="Yüzen pencereyi sürükle">${icon(app.icon, { cls: 'ico-sm' })}${MB.esc(app.name)}</span>
        <button data-act="float" title="Yüzen / döşeme (Super+Space)" aria-label="Yüzen / döşeme">${icon('float', { cls: 'ico-sm' })}</button>
        <button data-act="split" title="Bölme yönü (Super+Shift+I)" aria-label="Bölme yönünü değiştir">${icon('split', { cls: 'ico-sm' })}</button>
        <button data-act="fullscreen" title="Tam ekran (Super+F)" aria-label="Tam ekran">${icon('fullscreen', { cls: 'ico-sm' })}</button>
        <button data-act="move" title="Alana taşı (Super+Shift+1–9)" aria-label="Başka alana taşı" aria-expanded="false">${icon('arrowRight', { cls: 'ico-sm' })}</button>
        <button data-act="close" class="is-danger" title="Kapat (Super+Q)" aria-label="Kapat">${icon('close', { cls: 'ico-sm' })}</button>
        <div class="win-chip-ws" hidden>${nums}</div>
      </div>
      <div class="win-resize" aria-hidden="true"></div>`;
  }

  function open(appId, opts = {}) {
    if (appId === 'settings') return MB.settings.open();
    const app = MB.APPS[appId];
    const ws = opts.ws || currentWs();
    const id = 'w' + nextId++;
    const win = { id, app: appId, title: app.name, ws: ws.key, floating: !!opts.floating, fullscreen: appId === 'game', frect: null, lastRect: null, el: null };
    const el = MB.html(`<div class="win" data-id="${id}" data-app="${appId}" role="group" aria-label="${MB.esc(app.name)}"><div class="win-body"></div>${chipHtml(app)}</div>`);
    win.el = el;
    windows.set(id, win);
    MB.$('.win-body', el).appendChild(MB.appBuilders[appId](win, opts));
    ws.el.appendChild(el);
    if (win.fullscreen) el.style.zIndex = ++zTop;
    if (!win.floating) insert(ws, id);
    bindWindow(win);
    if (ws === currentWs()) focus(id);
    else ws.history.push(id);
    relayout(ws, { entering: id });
    MB.emit('windows');
    if (appId === 'game') MB.game.autoEnter(win);
    return win;
  }

  function close(id = focusedId) {
    const win = windows.get(id);
    if (!win || win.closing) return;
    win.closing = true;
    const ws = workspaces.get(win.ws);
    removeFromTree(ws, id);
    ws.history = ws.history.filter((h) => h !== id);
    const el = win.el;
    el.style.pointerEvents = 'none';
    const finish = () => {
      el.remove();
      windows.delete(id);
      MB.emit('windows');
      MB.emit('window-closed', win);
    };
    if (ws === currentWs() && MB.fx().animations) {
      const r = win.lastRect || { w: 0, h: 0 };
      const s = 0.9;
      MB.motion.animate(el, [
        { transform: 'none', opacity: 1 },
        { transform: `translate(${(r.w * (1 - s)) / 2}px, ${(r.h * (1 - s)) / 2}px) scale(${s})`, opacity: 0 },
      ], { fade: true, fill: 'forwards' }).onfinish = finish;
    } else finish();
    relayout(ws);
    if (focusedId === id) {
      focusedId = null;
      const next = ws.history[ws.history.length - 1] || wsWindows(ws)[0]?.id;
      focus(next || null);
    }
  }

  function focus(id) {
    const win = id && windows.get(id);
    if (!win) {
      focusedId = null;
      windows.forEach((w) => w.el.classList.remove('is-focused'));
      MB.emit('focus', null);
      return;
    }
    const ws = workspaces.get(win.ws);
    if (ws !== currentWs()) switchTo(ws.n, ws.mon, { focus: false });
    focusedId = id;
    ws.history = ws.history.filter((h) => h !== id).concat(id);
    windows.forEach((w) => w.el.classList.toggle('is-focused', w.id === id));
    if (win.floating) win.el.style.zIndex = ++zTop;
    if (win.onFocus) win.onFocus();
    MB.emit('focus', win);
  }

  function bindWindow(win) {
    const el = win.el;
    el.addEventListener('pointerdown', (e) => {
      if (focusedId !== win.id) focus(win.id);
      const fromTitle = e.target.closest('.win-chip-title');
      const superHeld = e.altKey || e.metaKey;
      if (win.floating && !win.fullscreen && (fromTitle || superHeld) && e.button === 0) {
        e.preventDefault();
        MB.keys && MB.keys.cancelSuperTap();
        dragFloating(win, e);
      }
    });
    // Odak imleci izler: imleç pencerenin üzerinde hareket edince odak ona geçer (tıklama gerekmez).
    // pointermove kullanılır; böylece yerleşim animasyonu duran imlecin altından geçerken odak çalınmaz.
    el.addEventListener('pointermove', (e) => {
      if (!MB.state.followMouse || focusedId === win.id) return;
      if (e.pointerType !== 'mouse' || e.buttons) return; // sürükleme ve dokunma sırasında değil
      focus(win.id);
    });
    el.addEventListener('contextmenu', (e) => {
      e.preventDefault();
      el.classList.add('is-chip-open');
      MB.$('.win-chip button', el).focus();
      const off = (ev) => {
        if (!el.contains(ev.target)) {
          el.classList.remove('is-chip-open');
          document.removeEventListener('pointerdown', off, true);
        }
      };
      document.addEventListener('pointerdown', off, true);
    });
    const chip = MB.$('.win-chip', el);
    chip.addEventListener('click', (e) => {
      const b = e.target.closest('button');
      if (!b) return;
      const act = b.dataset.act;
      if (act === 'close') close(win.id);
      if (act === 'float') toggleFloating(win.id);
      if (act === 'fullscreen') toggleFullscreen(win.id);
      if (act === 'split') toggleSplit(win.id);
      if (act === 'move') {
        const list = MB.$('.win-chip-ws', chip);
        list.hidden = !list.hidden;
        b.setAttribute('aria-expanded', String(!list.hidden));
      }
      if (b.dataset.move) {
        moveTo(win.id, +b.dataset.move, { follow: false });
        MB.$('.win-chip-ws', chip).hidden = true;
      }
    });
    MB.$('.win-resize', el).addEventListener('pointerdown', (e) => {
      if (!win.floating) return;
      e.preventDefault();
      e.stopPropagation();
      const start = { x: e.clientX, y: e.clientY, w: win.frect.w, h: win.frect.h };
      const move = (ev) => {
        win.frect.w = Math.max(320, start.w + ev.clientX - start.x);
        win.frect.h = Math.max(220, start.h + ev.clientY - start.y);
        Object.assign(el.style, { width: win.frect.w + 'px', height: win.frect.h + 'px' });
        win.lastRect = { ...win.frect };
      };
      const up = () => {
        window.removeEventListener('pointermove', move);
        window.removeEventListener('pointerup', up);
      };
      window.addEventListener('pointermove', move);
      window.addEventListener('pointerup', up);
    });
  }

  function dragFloating(win, e) {
    const start = { x: e.clientX, y: e.clientY, fx: win.frect.x, fy: win.frect.y };
    win.el.classList.add('is-dragging');
    const move = (ev) => {
      win.frect.x = start.fx + ev.clientX - start.x;
      win.frect.y = start.fy + ev.clientY - start.y;
      Object.assign(win.el.style, { left: win.frect.x + 'px', top: win.frect.y + 'px' });
      win.lastRect = { ...win.frect };
    };
    const up = () => {
      win.el.classList.remove('is-dragging');
      window.removeEventListener('pointermove', move);
      window.removeEventListener('pointerup', up);
    };
    window.addEventListener('pointermove', move);
    window.addEventListener('pointerup', up);
  }

  /* ------------------------------------------------------------------ eylemler */
  function toggleFloating(id = focusedId) {
    const win = windows.get(id);
    if (!win) return;
    const ws = workspaces.get(win.ws);
    win.floating = !win.floating;
    if (win.floating) {
      removeFromTree(ws, id);
      win.frect = defaultFloat();
      win.el.style.zIndex = ++zTop;
    } else {
      win.el.style.zIndex = '';
      insert(ws, id);
    }
    relayout(ws);
  }
  function toggleFullscreen(id = focusedId) {
    const win = windows.get(id);
    if (!win) return;
    win.fullscreen = !win.fullscreen;
    if (win.fullscreen) win.el.style.zIndex = ++zTop;
    else if (!win.floating) win.el.style.zIndex = '';
    relayout(workspaces.get(win.ws));
    MB.emit('fullscreen');
  }
  function toggleSplit(id = focusedId) {
    const win = windows.get(id);
    if (!win) return;
    const ws = workspaces.get(win.ws);
    const l = findLeaf(ws.tree, id);
    const parent = l && findParent(ws.tree, l);
    if (!parent) return MB.osd({ icon: 'split', label: 'Bölünecek komşu pencere yok' });
    parent.dir = parent.dir === 'h' ? 'v' : 'h';
    relayout(ws);
    MB.osd({ icon: parent.dir === 'h' ? 'split' : 'splitV', label: parent.dir === 'h' ? 'Yan yana bölme' : 'Üst üste bölme' });
  }
  function fullscreenUnderPointer() {
    const hit = document.elementFromPoint(pointer.x, pointer.y);
    const el = hit && hit.closest('.win');
    const id = el ? el.dataset.id : focusedId;
    if (!id) return;
    focus(id);
    toggleFullscreen(id);
  }

  function switchTo(n, mon = activeMonitor, opts = {}) {
    if (!monitorsPresent().includes(mon)) mon = 'A';
    if (mon !== activeMonitor) switchMonitor(mon);
    const from = active[mon];
    const newWs = getWs(mon, n);
    if (from === n) {
      newWs.el.hidden = false;
      return;
    }
    const oldWs = getWs(mon, from);
    active[mon] = n;
    const dir = n > from ? 1 : -1;
    newWs.el.hidden = false;
    relayout(newWs, { animate: false });
    oldWs.anim && oldWs.anim.cancel();
    newWs.anim && newWs.anim.cancel();
    if (MB.fx().animations && !MB.booting) {
      const W = stage.clientWidth + MB.base('gap.outer') * 4;
      oldWs.anim = MB.motion.animate(oldWs.el, [{ transform: 'translateX(0)' }, { transform: `translateX(${-dir * W}px)` }]);
      oldWs.anim.onfinish = () => {
        oldWs.anim = null;
        if (getWs(mon, active[mon]) !== oldWs) oldWs.el.hidden = true;
      };
      newWs.anim = MB.motion.animate(newWs.el, [{ transform: `translateX(${dir * W}px)` }, { transform: 'translateX(0)' }]);
      newWs.anim.onfinish = () => (newWs.anim = null);
    } else oldWs.el.hidden = true;
    if (opts.focus !== false) {
      const next = newWs.history[newWs.history.length - 1] || wsWindows(newWs)[0]?.id;
      focus(next || null);
    }
    MB.emit('workspace', { mon, n });
  }
  const switchRel = (d) => switchTo(MB.clamp(active[activeMonitor] + d, 1, 9));

  function switchMonitor(mon) {
    if (mon === activeMonitor) return;
    getWs(activeMonitor, active[activeMonitor]).el.hidden = true;
    activeMonitor = mon;
    const ws = currentWs();
    ws.el.hidden = false;
    relayout(ws, { animate: false });
    MB.motion.animate(stage, [{ opacity: 0.4, transform: 'scale(0.985)' }, { opacity: 1, transform: 'none' }]);
    MB.osd({ icon: mon === 'A' ? 'laptop' : 'monitor', label: MB.monitorLabel(mon) });
    stage.dataset.monitor = mon;
    MB.emit('workspace', { mon, n: active[mon] });
  }

  function moveTo(id = focusedId, n, opts = {}) {
    const win = windows.get(id);
    if (!win) return;
    const mon = opts.mon || workspaces.get(win.ws).mon;
    const from = workspaces.get(win.ws);
    const to = getWs(mon, n);
    if (from === to) return;
    removeFromTree(from, id);
    from.history = from.history.filter((h) => h !== id);
    win.ws = to.key;
    win.lastRect = null;
    to.el.appendChild(win.el);
    if (!win.floating) insert(to, id);
    to.history.push(id);
    relayout(from);
    relayout(to, { animate: false });
    if (opts.follow) {
      switchTo(n, mon, { focus: false });
      focus(id);
    } else if (focusedId === id) {
      const next = from.history[from.history.length - 1] || wsWindows(from)[0]?.id;
      focus(next || null);
    }
    MB.emit('windows');
  }

  function focusDir(dir) {
    const ws = currentWs();
    const cur = windows.get(focusedId);
    const list = wsWindows(ws).filter((w) => w !== cur && w.lastRect);
    if (!cur || !cur.lastRect) return list[0] && focus(list[0].id);
    const c = (r) => [r.x + r.w / 2, r.y + r.h / 2];
    const [cx, cy] = c(cur.lastRect);
    let best = null;
    let bestScore = Infinity;
    for (const w of list) {
      const [x, y] = c(w.lastRect);
      const dx = x - cx, dy = y - cy;
      const along = { left: -dx, right: dx, up: -dy, down: dy }[dir];
      if (along <= 1) continue;
      const across = dir === 'left' || dir === 'right' ? Math.abs(dy) : Math.abs(dx);
      const score = along + across * 2;
      if (score < bestScore) { bestScore = score; best = w; }
    }
    if (best) focus(best.id);
  }
  function cycle(dir = 1) {
    // ekrandaki konuma göre sırala: soldan sağa, yukarıdan aşağı
    const list = wsWindows(currentWs()).filter((w) => w.lastRect).sort((a, b) => a.lastRect.x - b.lastRect.x || a.lastRect.y - b.lastRect.y);
    if (!list.length) return;
    const i = list.findIndex((w) => w.id === focusedId);
    focus(list[(i + dir + list.length) % list.length].id);
  }

  /** Profil değişince: ikinci ekran yoksa onun pencereleri ana ekrandaki aynı numaralı alana geçer. */
  function syncMonitors() {
    if (monitorsPresent().includes('B')) return MB.emit('workspace', { mon: activeMonitor, n: active[activeMonitor] });
    for (const win of [...windows.values()]) {
      const ws = workspaces.get(win.ws);
      if (ws.mon === 'B') moveTo(win.id, ws.n, { mon: 'A' });
    }
    if (activeMonitor === 'B') switchMonitor('A');
    MB.emit('workspace', { mon: activeMonitor, n: active[activeMonitor] });
  }

  stage.addEventListener('pointermove', (e) => {
    pointer.x = e.clientX;
    pointer.y = e.clientY;
  });
  window.addEventListener('resize', () => relayoutAll({ animate: false }));

  // Üç parmak yatay kaydırmanın tarayıcıdaki yaklaşığı: dokunmatik yüzeyde yatay kaydırma (deltaX) alan değiştirir.
  let swipe = 0;
  let swipeLock = 0;
  stage.addEventListener('wheel', (e) => {
    if (Math.abs(e.deltaX) <= Math.abs(e.deltaY) || e.target.closest('.zed-code, .term, .dol-grid, .zen-page, .md-log')) return;
    e.preventDefault();
    if (performance.now() < swipeLock) return;
    swipe += e.deltaX;
    if (Math.abs(swipe) > 120) {
      switchRel(swipe > 0 ? 1 : -1);
      swipe = 0;
      swipeLock = performance.now() + 450;
    }
  }, { passive: false });

  MB.wm = {
    open, close, focus, focusDir, cycle, switchTo, switchRel, switchMonitor, moveTo,
    toggleFloating, toggleFullscreen, toggleSplit, fullscreenUnderPointer, relayoutAll, syncMonitors,
    area, monitorsPresent,
    get focused() { return windows.get(focusedId) || null; },
    get activeMonitor() { return activeMonitor; },
    activeIndex: (mon = activeMonitor) => active[mon],
    currentWs,
    windowsOn: (mon, n) => (workspaces.has(key(mon, n)) ? wsWindows(workspaces.get(key(mon, n))) : []),
    hasFullscreen: () => wsWindows(currentWs()).some((w) => w.fullscreen),
    isEmpty: () => wsWindows(currentWs()).length === 0,
    all: () => [...windows.values()].filter((w) => !w.closing),
    init() {
      const ws = getWs('A', 1);
      ws.el.hidden = false;
      stage.dataset.monitor = 'A';
    },
  };
})();

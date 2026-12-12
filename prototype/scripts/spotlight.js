/* Spotlight araması: ortada kapsül. Uygulama, komut, dosya, hesap makinesi, web.
 * Klavye: ↑/↓ gez, Tab sonraki grup, Enter çalıştır, Esc kapat. */
(function () {
  'use strict';
  const MB = window.MB;
  const { icon, esc } = MB;
  const root = MB.$('#spotlight');

  root.innerHTML = `
    <div class="sp-box" role="dialog" aria-label="Arama">
      <label class="sp-field">${icon('search')}<input class="sp-input" placeholder="Uygulama, dosya, hesap ya da web araması" role="combobox" aria-expanded="true" aria-controls="sp-list" aria-autocomplete="list" spellcheck="false" autocomplete="off"><kbd>Esc</kbd></label>
      <div class="sp-card">
        <div class="sp-results" id="sp-list" role="listbox" aria-label="Sonuçlar"></div>
        <footer class="sp-foot"><span><kbd>↑</kbd><kbd>↓</kbd> gez</span><span><kbd>Tab</kbd> grup</span><span><kbd>Enter</kbd> aç</span></footer>
      </div>
    </div>`;
  const input = MB.$('.sp-input', root);
  const list = MB.$('.sp-results', root);
  let items = [];
  let sel = 0;

  /* ------------------------------------------------------------------ hesap makinesi: küçük, güvenli ayrıştırıcı (eval yok) */
  function calc(src) {
    const s = src.replace(/×|x/g, '*').replace(/÷/g, '/').replace(/,/g, '.').replace(/\s+/g, '');
    if (!/^[\d.+\-*/%^()a-z]+$/.test(s) || !/\d/.test(s) || !/[+\-*/%^(]|sqrt|pi/.test(s)) return null;
    let i = 0;
    const peek = () => s[i];
    const expr = () => {
      let v = term();
      while (peek() === '+' || peek() === '-') v = s[i++] === '+' ? v + term() : v - term();
      return v;
    };
    const term = () => {
      let v = power();
      while ('*/%'.includes(peek()) && peek()) {
        const op = s[i++];
        const r = power();
        v = op === '*' ? v * r : op === '/' ? v / r : v % r;
      }
      return v;
    };
    const power = () => {
      const b = unary();
      if (peek() === '^') { i++; return Math.pow(b, power()); }
      return b;
    };
    const unary = () => (peek() === '-' ? (i++, -unary()) : peek() === '+' ? (i++, unary()) : atom());
    const atom = () => {
      if (peek() === '(') {
        i++;
        const v = expr();
        if (s[i++] !== ')') throw 0;
        return v;
      }
      if (s.startsWith('sqrt', i)) { i += 4; return Math.sqrt(atom()); }
      if (s.startsWith('pi', i)) { i += 2; return Math.PI; }
      const m = /^\d*\.?\d+/.exec(s.slice(i));
      if (!m) throw 0;
      i += m[0].length;
      return parseFloat(m[0]);
    };
    try {
      const v = expr();
      if (i !== s.length || !isFinite(v)) return null;
      return v;
    } catch {
      return null;
    }
  }

  /* ------------------------------------------------------------------ kaynaklar */
  const FILES = [
    ['ders-notlari.pdf', '~/Belgeler', 'dolphin'],
    ['butce.ods', '~/Belgeler', 'dolphin'],
    ['hyprland.lua', '~/mini-MYhyprland/hypr', 'zed'],
    ['base.json', '~/mini-MYhyprland/tokens', 'zed'],
    ['ekran-goruntusu.png', '~/Resimler', 'dolphin'],
    ['sunum-taslak.odp', '~/Belgeler', 'dolphin'],
  ];
  const COMMANDS = () => [
    { label: 'Kilitle', icon: 'lock', hint: 'Super+L', run: () => MB.lock.lock() },
    { label: MB.state.mode === 'dark' ? 'Açık moda geç' : 'Koyu moda geç', icon: 'contrast', run: () => MB.set({ mode: MB.state.mode === 'dark' ? 'light' : 'dark' }) },
    { label: MB.state.gameMode ? 'Oyun modundan çık' : 'Oyun modunu aç', icon: 'gamepad', hint: 'Super+G', run: () => MB.game.toggle() },
    { label: 'Genel bakış', icon: 'overview', hint: 'Super+D', run: () => MB.overview.open() },
    { label: 'Ekran profili', icon: 'dual', hint: 'Super+Alt+D', run: () => MB.profileMenu.open() },
    { label: 'Barı taşı (üst/sol)', icon: MB.state.barPosition === 'top' ? 'barLeft' : 'barTop', hint: 'Super+Shift+B', run: () => MB.set({ barPosition: MB.state.barPosition === 'top' ? 'left' : 'top' }) },
    ...MB.T.order.map((id) => ({ label: `Duvar kâğıdı: ${MB.T.palettes[id].name}`, icon: 'image', run: () => MB.set({ palette: id, wallpaperMode: MB.state.wallpaperMode === 'auto' ? 'manual' : MB.state.wallpaperMode }) })),
  ];

  const norm = (s) => s.toLocaleLowerCase('tr').normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/ı/g, 'i');
  function score(q, text) {
    const t = norm(text);
    if (t.startsWith(q)) return 3;
    if (t.includes(' ' + q)) return 2;
    if (t.includes(q)) return 1.5;
    let j = 0;
    for (const ch of t) if (ch === q[j]) j++;
    return j === q.length ? 0.5 : 0;
  }

  function build(qRaw) {
    const q = norm(qRaw.trim());
    const out = [];
    const v = qRaw.trim() ? calc(qRaw) : null;
    if (v != null) {
      const txt = (Math.round(v * 1e10) / 1e10).toLocaleString('tr-TR', { maximumFractionDigits: 10 });
      out.push({ group: 'Hesap makinesi', label: `= ${txt}`, sub: qRaw.trim(), icon: 'calc', run: () => copy(txt), big: true });
    }
    const apps = Object.entries(MB.APPS)
      .map(([id, a]) => ({ id, a, s: q ? Math.max(score(q, a.name), score(q, a.keywords) * 0.8, score(q, a.kind) * 0.7) : 1 }))
      .filter((x) => x.s > 0)
      .sort((x, y) => y.s - x.s);
    apps.slice(0, q ? 5 : 4).forEach(({ id, a }) => out.push({ group: q ? 'Uygulamalar' : 'Önerilen', label: a.name, sub: a.kind, app: id, run: () => MB.wm.open(id) }));
    if (q) {
      COMMANDS().filter((c) => score(q, c.label) > 0).slice(0, 4).forEach((c) => out.push({ group: 'Komutlar', ...c, sub: c.hint }));
      FILES.filter(([n]) => score(q, n) > 0).slice(0, 4).forEach(([n, dir, app]) => out.push({ group: 'Dosyalar', label: n, sub: dir, icon: 'file', run: () => MB.wm.open(app) }));
      out.push({ group: 'Web', label: `Web'de ara: “${qRaw.trim()}”`, sub: 'Zen Browser', icon: 'globe', run: () => MB.wm.open('zen', { query: qRaw.trim() }) });
    } else {
      COMMANDS().slice(0, 3).forEach((c) => out.push({ group: 'Komutlar', ...c, sub: c.hint }));
    }
    return out;
  }

  function copy(txt) {
    const done = () => MB.osd({ icon: 'check', label: `Kopyalandı: ${txt}` });
    (navigator.clipboard ? navigator.clipboard.writeText(txt) : Promise.reject()).then(done, done);
  }

  function render() {
    items = build(input.value);
    sel = MB.clamp(sel, 0, items.length - 1);
    let last = '';
    list.innerHTML = items.map((it, i) => {
      const head = it.group !== last ? `<div class="sp-group" role="presentation">${esc(it.group)}</div>` : '';
      last = it.group;
      const ic = it.app ? MB.appIcon(it.app, 'is-sm') : `<span class="sp-ic">${icon(it.icon)}</span>`;
      return `${head}<div class="sp-item${i === sel ? ' is-selected' : ''}${it.big ? ' is-big' : ''}" role="option" id="sp-${i}" data-i="${i}" aria-selected="${i === sel}">${ic}<span class="sp-label">${esc(it.label)}</span><span class="sp-sub">${esc(it.sub || '')}</span>${i === sel ? '<span class="sp-enter">↵</span>' : ''}</div>`;
    }).join('');
    input.setAttribute('aria-activedescendant', items.length ? 'sp-' + sel : '');
    const selEl = MB.$('.is-selected', list);
    selEl && selEl.scrollIntoView({ block: 'nearest' });
  }

  function run(i) {
    const it = items[i];
    if (!it) return;
    MB.spotlight.close();
    it.run();
  }

  input.addEventListener('input', () => {
    sel = 0;
    render();
  });
  input.addEventListener('keydown', (e) => {
    if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
      e.preventDefault();
      sel = (sel + (e.key === 'ArrowDown' ? 1 : -1) + items.length) % items.length;
      render();
    } else if (e.key === 'Tab') {
      e.preventDefault();
      const g = items[sel] && items[sel].group;
      const dir = e.shiftKey ? -1 : 1;
      let j = sel;
      do j = (j + dir + items.length) % items.length; while (items[j].group === g && j !== sel);
      while (dir < 0 && j > 0 && items[j - 1].group === items[j].group) j--;
      sel = j;
      render();
    } else if (e.key === 'Enter') {
      e.preventDefault();
      run(sel);
    }
  });
  list.addEventListener('click', (e) => {
    const it = e.target.closest('.sp-item');
    if (it) run(+it.dataset.i);
  });
  list.addEventListener('pointermove', (e) => {
    const it = e.target.closest('.sp-item');
    if (it && +it.dataset.i !== sel) {
      sel = +it.dataset.i;
      MB.$$('.sp-item', list).forEach((el) => {
        const on = +el.dataset.i === sel;
        el.classList.toggle('is-selected', on);
        el.setAttribute('aria-selected', String(on));
      });
    }
  });
  root.addEventListener('pointerdown', (e) => e.target === root && MB.spotlight.close());

  MB.spotlight = {
    open(initial = '') {
      if (!root.hidden) return input.focus();
      MB.layers.closeAll('lock');
      input.value = initial;
      sel = 0;
      render();
      root.hidden = false;
      MB.layers.push('spotlight', MB.spotlight.close);
      MB.motion.animate(root, [{ opacity: 0 }, { opacity: 1 }], { fade: true });
      MB.motion.animate(MB.$('.sp-field', root), [{ transform: 'translateY(-10px) scale(0.94)', opacity: 0 }, { transform: 'none', opacity: 1 }]);
      MB.motion.animate(MB.$('.sp-card', root), [{ transform: 'translateY(-14px) scale(0.97)', opacity: 0 }, { transform: 'none', opacity: 1 }], { delay: 30, fill: 'backwards' });
      input.focus();
    },
    close() {
      if (root.hidden) return;
      MB.layers.remove('spotlight');
      MB.motion.animate(root, [{ opacity: 1 }, { opacity: 0 }], { fade: true }).onfinish = () => (root.hidden = true);
      const f = MB.wm.focused;
      if (f && f.onFocus) f.onFocus();
    },
    toggle: () => (root.hidden ? MB.spotlight.open() : MB.spotlight.close()),
    calc,
  };
})();

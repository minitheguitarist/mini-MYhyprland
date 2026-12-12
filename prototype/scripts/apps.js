/* Sahte uygulamalar: Kitty, Zed, Zen, Dolphin, MY-DOT, oyun demosu.
 * İçerikler inandırıcı ama basit; terminal ve editör yalnız palet renklerini kullanır. */
(function () {
  'use strict';
  const MB = window.MB;
  const { icon, esc } = MB;

  const APPS = {
    kitty: { name: 'Kitty', kind: 'Terminal', icon: 'terminal', tone: 'var(--accent-tertiary)', keywords: 'terminal konsol kabuk shell' },
    zed: { name: 'Zed', kind: 'Editör', icon: 'code', tone: 'var(--accent-secondary)', keywords: 'editör kod code' },
    zen: { name: 'Zen Browser', kind: 'Tarayıcı', icon: 'globe', tone: 'var(--accent-primary)', keywords: 'tarayıcı web internet browser' },
    dolphin: { name: 'Dolphin', kind: 'Dosya yöneticisi', icon: 'folder', tone: 'var(--accent-warm)', keywords: 'dosya klasör files' },
    mydot: { name: 'MY-DOT', kind: 'Yerel AI', icon: 'spark', tone: 'var(--accent-primary)', keywords: 'ai yapay zeka sohbet model llama' },
    settings: { name: 'Ayarlar', kind: 'Sistem', icon: 'settings', tone: 'var(--accent-secondary)', keywords: 'ayar tercih settings profil duvar' },
    game: { name: 'Oyun (demo)', kind: 'Oyun modu denemesi', icon: 'gamepad', tone: 'var(--accent-tertiary)', keywords: 'oyun game steam cs2' },
  };
  MB.APPS = APPS;
  MB.appIcon = (id, cls = '') => {
    const a = APPS[id];
    return `<span class="app-icon ${cls}" style="--tile:${a.tone}">${icon(a.icon)}</span>`;
  };

  /* ------------------------------------------------------------------ Kitty */
  function kitty(win) {
    const el = MB.html(`
      <div class="app app-kitty">
        <div class="term">
          <div class="term-out"></div>
          <label class="term-line"><span class="term-prompt"></span><input class="term-field" spellcheck="false" autocomplete="off" aria-label="Terminal girdisi"></label>
        </div>
      </div>`);
    const out = MB.$('.term-out', el);
    const field = MB.$('.term-field', el);
    const promptHtml = () => `<span class="ansi-magenta">mini</span><span class="ansi-dim">@</span><span class="ansi-blue">g14</span> <span class="ansi-cyan">~/mini-MYhyprland</span> <span class="ansi-green">❯</span> `;
    MB.$('.term-prompt', el).innerHTML = promptHtml();

    const print = (html) => out.insertAdjacentHTML('beforeend', `<div class="term-row">${html}</div>`);
    const fastfetch = () => {
      const p = MB.T.palettes[MB.effectivePalette()];
      const blocks = ['black', 'red', 'green', 'yellow', 'blue', 'magenta', 'cyan', 'white']
        .map((c) => `<span class="term-swatch" style="background:var(--ansi-${c})"></span>`).join('');
      const bright = ['bright-black', 'bright-red', 'bright-green', 'bright-yellow', 'bright-blue', 'bright-magenta', 'bright-cyan', 'bright-white']
        .map((c) => `<span class="term-swatch" style="background:var(--ansi-${c})"></span>`).join('');
      print(`<div class="ff">
        <pre class="ff-logo"><span class="ansi-red">  ╭───╮</span>
<span class="ansi-yellow"> ╭╯ ◠ ╰╮</span>
<span class="ansi-magenta"> │ ╲ ╱ │</span>
<span class="ansi-blue"> ╰╮   ╭╯</span>
<span class="ansi-cyan">  ╰───╯</span></pre>
        <div class="ff-info">
          <div><span class="ansi-magenta">mini</span>@<span class="ansi-blue">g14</span></div>
          <div class="ansi-dim">─────────────</div>
          <div><span class="ansi-blue">OS</span>  Fedora Linux 45</div>
          <div><span class="ansi-blue">Çekirdek</span>  7.3.7-300.fc45</div>
          <div><span class="ansi-blue">WM</span>  Hyprland 0.57.2 (Lua)</div>
          <div><span class="ansi-blue">Kabuk</span>  Quickshell · Morning Bliss</div>
          <div><span class="ansi-blue">Tema</span>  ${esc(p.name)} · ${MB.state.mode === 'dark' ? 'koyu' : 'açık'} · ${MB.state.saturation}</div>
          <div><span class="ansi-blue">GPU</span>  ${MB.state.gpu === 'dGPU' ? 'RTX 4060 Mobile (dGPU modu)' : 'Radeon 780M (iGPU modu)'}</div>
          <div><span class="ansi-blue">Profil</span>  ${esc(MB.profileLabel ? MB.profileLabel() : MB.state.display)}</div>
          <div class="ff-swatches">${blocks}</div>
          <div class="ff-swatches">${bright}</div>
        </div>
      </div>`);
    };
    const run = (cmd) => {
      const [name, ...args] = cmd.trim().split(/\s+/);
      print(promptHtml() + esc(cmd));
      switch (name) {
        case '': break;
        case 'help':
          print('<span class="ansi-dim">komutlar:</span> help · ls · fastfetch · date · echo · palet · oyun · clear · exit');
          break;
        case 'ls':
          print('<span class="ansi-blue">docs/</span>  <span class="ansi-blue">prototype/</span>  <span class="ansi-blue">tokens/</span>  LICENSE  README.md');
          break;
        case 'fastfetch': case 'neofetch': fastfetch(); break;
        case 'date': print(esc(new Date().toLocaleString('tr-TR'))); break;
        case 'echo': print(esc(args.join(' '))); break;
        case 'palet':
          print(MB.T.order.map((id) => `<span class="${id === MB.effectivePalette() ? 'ansi-green' : 'ansi-dim'}">${esc(MB.T.palettes[id].name)}</span>`).join('  '));
          break;
        case 'oyun': MB.wm.open('game'); break;
        case 'clear': out.innerHTML = ''; break;
        case 'exit': MB.wm.close(win.id); break;
        default: print(`<span class="ansi-red">zsh: komut bulunamadı:</span> ${esc(name)}`);
      }
      out.parentElement.scrollTop = out.parentElement.scrollHeight;
    };
    field.addEventListener('keydown', (e) => {
      if (e.key === 'Enter' && !e.altKey && !e.metaKey) {
        run(field.value);
        field.value = '';
      }
    });
    win.onFocus = () => field.focus({ preventScroll: true });
    fastfetch();
    print('<span class="ansi-dim">ipucu: "help" yazın.</span>');
    return el;
  }

  /* ------------------------------------------------------------------ Zed */
  const LUA = `-- Morning Bliss · Hyprland (Lua) — taslak
local tokens = require("morning-bliss.tokens")

hl.config({
  general = {
    gaps_in = tokens.gap.inner,      -- 8
    gaps_out = tokens.gap.outer,     -- 10
    layout = "dwindle",
  },
  decoration = {
    rounding = tokens.radius.window, -- 13
    blur = { enabled = true, size = 6, passes = 2 },
  },
})

local function bind(keys, action)
  hl.bind("SUPER + " .. keys, action)
end

bind("RETURN", hl.exec("kitty"))
bind("Q", hl.window.close)
bind("D", shell.overview.toggle)

for i = 1, 9 do
  bind(tostring(i), function() hl.workspace(i) end)
end`;

  function highlightLua(src) {
    const KW = /^(local|function|end|return|if|then|else|for|in|do|true|false|nil|and|or|not)$/;
    return src.split('\n').map((line) => {
      let html = '';
      const re = /(--.*$)|("[^"]*")|(\b\d+(?:\.\d+)?\b)|([A-Za-z_][\w]*)(\s*\()?|([^\w"-]+|-)/g;
      let m;
      while ((m = re.exec(line))) {
        if (m[1]) html += `<span class="syn-comment">${esc(m[1])}</span>`;
        else if (m[2]) html += `<span class="syn-string">${esc(m[2])}</span>`;
        else if (m[3]) html += `<span class="syn-number">${m[3]}</span>`;
        else if (m[4]) {
          if (KW.test(m[4])) html += `<span class="syn-keyword">${m[4]}</span>`;
          else if (m[5]) html += `<span class="syn-function">${m[4]}</span>${esc(m[5])}`;
          else html += `<span class="syn-ident">${m[4]}</span>`;
          if (KW.test(m[4]) && m[5]) html += esc(m[5]);
        } else if (m[6]) html += `<span class="syn-punct">${esc(m[6])}</span>`;
      }
      return html || ' ';
    });
  }

  function zed() {
    const lines = highlightLua(LUA);
    const code = lines.map((l, i) => `<div class="code-row${i === 11 ? ' is-current' : ''}"><span class="code-ln">${i + 1}</span><span class="code-tx">${l}</span></div>`).join('');
    const tree = [
      ['d', 'docs', 0], ['d', 'hypr', 0], ['f', 'hyprland.lua', 1, true], ['f', 'binds.lua', 1], ['f', 'rules.lua', 1],
      ['d', 'prototype', 0], ['d', 'shell', 0], ['d', 'tokens', 0], ['f', 'base.json', 1], ['d', 'palettes', 1], ['f', 'build.mjs', 1], ['f', 'README.md', 0],
    ].map(([t, n, depth, active]) => `<div class="tree-row${active ? ' is-active' : ''}" style="--depth:${depth}">${icon(t === 'd' ? 'folder' : 'file', { cls: 'ico-sm' })}<span>${n}</span></div>`).join('');
    return MB.html(`
      <div class="app app-zed">
        <header class="app-titlebar"><span class="zed-project">mini-MYhyprland</span><span class="zed-branch">${icon('split', { cls: 'ico-sm' })} main</span></header>
        <div class="zed-main">
          <aside class="zed-tree">${tree}</aside>
          <section class="zed-editor">
            <div class="zed-tabs"><span class="zed-tab is-active">hyprland.lua</span><span class="zed-tab">base.json</span></div>
            <div class="zed-code">${code}</div>
          </section>
        </div>
        <footer class="app-status"><span>Lua</span><span>UTF-8</span><span>Sat 12, Süt 1</span></footer>
      </div>`);
  }

  /* ------------------------------------------------------------------ Zen Browser */
  function zen(win, opts = {}) {
    const query = opts.query;
    const tabs = (query ? [`“${esc(query)}” araması`] : []).concat(['Başlangıç', 'Quickshell belgeleri', 'Hyprland wiki']);
    const page = query
      ? `<div class="zen-results">
           <div class="zen-results-q">${icon('search', { cls: 'ico-sm' })} ${esc(query)}</div>
           ${[1, 2, 3].map((i) => `<article class="zen-result"><span class="zen-url">örnek.org › sonuç-${i}</span><h3>${esc(query)} hakkında ${['genel bakış', 'sık sorulanlar', 'notlar'][i - 1]}</h3><p>Prototip: gerçek web araması yapılmaz. Bu sayfa, aramanın tarayıcıda nasıl açılacağını gösterir.</p></article>`).join('')}
         </div>`
      : `<div class="zen-start">
           <div class="zen-greet">İyi günler, mini</div>
           <div class="zen-search">${icon('search', { cls: 'ico-sm' })}<span>Ara ya da adres yaz</span></div>
           <div class="zen-tiles">${['Belgeler', 'Posta', 'Takvim', 'Notlar', 'Müzik', 'Haritalar'].map((n, i) => `<div class="zen-tile"><span class="zen-tile-dot" style="--tile:var(--accent-${['primary', 'secondary', 'tertiary', 'warm'][i % 4]})"></span>${n}</div>`).join('')}</div>
         </div>`;
    return MB.html(`
      <div class="app app-zen">
        <aside class="zen-side">
          <div class="zen-tabs">${tabs.map((t, i) => `<div class="zen-tabrow${i === 0 ? ' is-active' : ''}">${icon('globe', { cls: 'ico-sm' })}<span>${t}</span></div>`).join('')}</div>
        </aside>
        <section class="zen-view">
          <div class="zen-urlbar"><span class="zen-url-pill">${icon('lock', { cls: 'ico-sm' })}${query ? 'arama.örnek/?q=' + esc(encodeURIComponent(query)) : 'zen://başlangıç'}</span></div>
          <div class="zen-page">${page}</div>
        </section>
      </div>`);
  }

  /* ------------------------------------------------------------------ Dolphin */
  function dolphin() {
    const places = ['Ev', 'Masaüstü', 'Belgeler', 'İndirilenler', 'Resimler', 'Müzik'];
    const items = [
      ['d', 'Belgeler'], ['d', 'İndirilenler'], ['d', 'Projeler'], ['d', 'Resimler'], ['d', 'Müzik'], ['d', 'Oyunlar'],
      ['f', 'ders-notlari.pdf'], ['f', 'butce.ods'], ['f', 'ekran-goruntusu.png'], ['f', 'sunum-taslak.odp'],
    ];
    return MB.html(`
      <div class="app app-dolphin">
        <header class="app-titlebar"><span class="dol-crumbs"><b>mini</b> ${icon('chevronRight', { cls: 'ico-sm' })} Ev</span><span class="dol-search">${icon('search', { cls: 'ico-sm' })}</span></header>
        <div class="dol-main">
          <aside class="dol-places">${places.map((p, i) => `<div class="dol-place${i === 0 ? ' is-active' : ''}">${icon(i === 0 ? 'folder' : i === 4 ? 'image' : i === 5 ? 'music' : 'folder', { cls: 'ico-sm' })}${p}</div>`).join('')}</aside>
          <section class="dol-grid">${items.map(([t, n]) => `<div class="dol-item">${icon(t === 'd' ? 'folder' : 'file', { cls: 'ico-xl', tone: t === 'd' ? 'var(--accent-warm)' : 'var(--accent-tertiary)' })}<span>${n}</span></div>`).join('')}</section>
        </div>
        <footer class="app-status"><span>6 klasör, 4 dosya</span><span>214,7 GiB boş</span></footer>
      </div>`);
  }

  /* ------------------------------------------------------------------ Oyun demosu */
  function game() {
    return MB.html(`
      <div class="app app-game">
        <div class="game-sky"></div>
        <div class="game-orb"></div>
        <div class="game-cross"></div>
        <div class="game-hud"><b>Oyun (demo)</b><span>Oyun modu kendiliğinden açıldı · kapatmak için Super+Q</span></div>
      </div>`);
  }

  MB.appBuilders = {
    kitty,
    zed,
    zen,
    dolphin,
    game,
    mydot: (win) => MB.ai.build({ variant: 'window', win }),
  };
})();

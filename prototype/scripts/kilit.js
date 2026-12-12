/* Kilit ekranı prototipi — davranış.
 * Şarkılar, sanatçılar ve kapaklar uydurmadır; kapaklar burada çizilir. Hava verisi örnektir.
 * Gerçek masaüstünde müzik bilgisi MPRIS'ten gelir: önce Cider, o çalmıyorsa KDE Connect (telefon). */
(function () {
  'use strict';

  const T = window.MB_TOKENS;
  const icon = window.MB.icon;
  const $ = (s) => document.querySelector(s);
  const lock = $('#lock');
  const pad = (n) => String(n).padStart(2, '0');
  const clock = (sec) => pad(Math.floor(sec / 60)) + ':' + pad(Math.floor(sec % 60));

  const state = {
    palette: T.order[0], sat: 'soft',
    media: 'cider',          // none | cider | phone
    track: 0, playing: true, pos: 74,
    pw: '', phase: 'shown',  // entering | shown | typing | checking | wrong | success | unlocked
    notifs: 'show',          // show | hidden (içerik gizli) | none
    autoOff: false, idle: 0, idleStart: 0, off: false,
  };
  const PASSWORD = 'mini';
  const OFF_AFTER = 5;       // saniye

  // ---------------- belirteçler ----------------
  const cssVar = (key) => '--' + key.replace(/\./g, '-').replace(/([a-z0-9])([A-Z])/g, '$1-$2').toLowerCase();
  function applyTokens() {
    const p = T.palettes[state.palette], root = document.documentElement.style;
    const set = p.sets.dark[state.sat];           // kilit ekranı her modda koyu
    for (const k in set) root.setProperty(cssVar(k), set[k]);
    for (const k in p.wallpaper[state.sat]) root.setProperty(cssVar(k), p.wallpaper[state.sat][k]);
    root.setProperty('--font-sans', T.base['font.family.sans']);
    root.setProperty('--font-display', T.base['font.family.display']);
    root.setProperty('--radius-panel', T.base['radius.panel'] + 'px');
  }

  // ---------------- örnek veri ----------------
  const TRACKS = [
    { title: 'Sabaha Karşı', artist: 'Lodos Kolektifi', len: 228, art: 'sun', c: ['#0E3B43', '#F2A65A', '#F7E1C3'] },
    { title: 'Mor Salkımlı Sokak', artist: 'Defne Aral', len: 201, art: 'rings', c: ['#2B1B4A', '#E85D9A', '#F6C7E0'] },
    { title: 'Camdan Kuşlar', artist: 'Yedi Tepe Orkestrası', len: 254, art: 'waves', c: ['#0F2542', '#5FB4E8', '#DDF1FF'] },
    { title: 'Tuz ve Rüzgâr', artist: 'Kum Saati', len: 187, art: 'blocks', c: ['#3A1410', '#E2543A', '#F5D9A6'] },
  ];
  const WEATHER = {
    place: 'İstanbul', temp: 9, desc: 'Parçalı bulutlu', hi: 12, lo: 6, icon: 'cloudSun',
    hours: [['16:00', 'cloudSun', 9], ['17:00', 'cloud', 8], ['18:00', 'rain', 7], ['19:00', 'rain', 7]],
    other: { place: 'Ankara', icon: 'snow', temp: 1, desc: 'Karlı' },
  };

  // Bildirimler: en yenisi üstte. Kişiler ve içerik uydurmadır.
  const NOTES = [
    { app: 'Telefon', icon: 'bell', tone: 'var(--accent-primary)', time: '16:48', title: 'Zeynep', body: 'Akşam maça geliyor musun? Saha 21:00 için ayrıldı.' },
    { app: 'Takvim', icon: 'calendar', tone: 'var(--accent-tertiary)', time: '16:30', title: 'Yarın 10:00 · Proje toplantısı', body: 'Hatırlatma: sunum dosyasını gönder.' },
    { app: 'Zen', icon: 'globe', tone: 'var(--accent-secondary)', time: '16:12', title: 'İndirme tamamlandı', body: 'ders-notlari-hafta-9.pdf' },
    { app: 'Sistem', icon: 'restart', tone: 'var(--accent-warm)', time: '15:57', title: 'Güncellemeler hazır', body: '12 paket güncellenebilir.' },
    { app: 'Telefon', icon: 'bell', tone: 'var(--accent-primary)', time: '15:40', title: 'Kargo', body: 'Paketiniz dağıtıma çıktı, bugün teslim edilecek.' },
    { app: 'Steam', icon: 'gamepad', tone: 'var(--accent-tertiary)', time: '15:21', title: 'Arkadaşın çevrimiçi', body: 'Emre oyuna girdi.' },
    { app: 'Pil', icon: 'bolt', tone: 'var(--state-success)', time: '14:50', title: 'Şarj tamamlandı', body: 'Pil %100.' },
  ];
  const EXTRA = [
    { app: 'Telefon', icon: 'bell', tone: 'var(--accent-primary)', title: 'Zeynep', body: 'Tamam, kapıda buluşuruz.' },
    { app: 'Takvim', icon: 'calendar', tone: 'var(--accent-tertiary)', title: '15 dakika sonra · Ara', body: 'Danışman görüşmesi.' },
    { app: 'Zen', icon: 'globe', tone: 'var(--accent-secondary)', title: 'Yeni e-posta', body: 'Staj başvurunuz hakkında' },
  ];
  let extra = 0, newest = null;
  function renderNotes() {
    lock.dataset.notifs = state.notifs === 'none' ? '0' : '1';
    const hide = state.notifs === 'hidden';
    $('#notifs-count').textContent = NOTES.length;
    $('#notifs-list').innerHTML = NOTES.length ? NOTES.map((n) => `<article class="note${n === newest ? ' is-new' : ''}">
        <span class="note-icon" style="--tone:${n.tone}">${icon(n.icon)}</span>
        <div><div class="note-app"><span>${n.app}</span><time>${n.time}</time></div>
        <div class="note-title">${hide ? 'Yeni bildirim' : n.title}</div>
        ${hide ? '' : `<div class="note-body">${n.body}</div>`}</div></article>`).join('') : '<div class="notifs-empty">Yeni bildirim yok</div>';
    newest = null;
  }
  function pushNote() {
    const d = new Date(), n = Object.assign({ time: pad(d.getHours()) + ':' + pad(d.getMinutes()) }, EXTRA[extra++ % EXTRA.length]);
    NOTES.unshift(n); newest = n;
    if (state.notifs === 'none') state.notifs = 'show';
    renderNotes(); $('#notifs-list').scrollTop = 0;
    activity();                                                       // yeni bildirim ekranı uyandırır
  }

  // ---------------- kapak çizimi ----------------
  function rng(seed) { return () => { seed |= 0; seed = seed + 0x6D2B79F5 | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }
  function drawCover(ctx, S, tr) {
    const [a, b, c] = tr.c, r = rng(tr.title.length * 977 + tr.len);
    const g = ctx.createLinearGradient(0, 0, S * 0.3, S);
    g.addColorStop(0, a); g.addColorStop(1, '#000');
    ctx.fillStyle = g; ctx.fillRect(0, 0, S, S);
    ctx.save();
    if (tr.art === 'sun') {
      const sun = ctx.createLinearGradient(0, S * 0.22, 0, S * 0.86);
      sun.addColorStop(0, c); sun.addColorStop(0.55, b); sun.addColorStop(1, a);
      ctx.fillStyle = sun; ctx.beginPath(); ctx.arc(S / 2, S * 0.56, S * 0.31, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = a;
      for (let i = 0; i < 7; i++) { const y = S * (0.58 + i * 0.046), h = S * (0.006 + i * 0.0048); ctx.fillRect(0, y, S, h); }
      ctx.fillStyle = 'rgba(0,0,0,0.55)'; ctx.fillRect(0, S * 0.9, S, S * 0.1);
    } else if (tr.art === 'rings') {
      for (let i = 9; i >= 0; i--) {
        ctx.beginPath(); ctx.arc(S * 0.34, S * 0.62, S * (0.08 + i * 0.085), 0, Math.PI * 2);
        ctx.fillStyle = i % 2 ? b : c; ctx.globalAlpha = 0.16 + (9 - i) * 0.07; ctx.fill();
      }
      ctx.globalAlpha = 1; ctx.fillStyle = c; ctx.beginPath(); ctx.arc(S * 0.74, S * 0.24, S * 0.07, 0, Math.PI * 2); ctx.fill();
    } else if (tr.art === 'waves') {
      for (let i = 0; i < 7; i++) {
        const y0 = S * (0.3 + i * 0.1), amp = S * (0.03 + r() * 0.04), ph = r() * 6;
        ctx.beginPath(); ctx.moveTo(0, S);
        for (let x = 0; x <= S; x += 8) ctx.lineTo(x, y0 + Math.sin(x / S * 5.5 + ph) * amp + Math.sin(x / S * 13 + ph * 2) * amp * 0.3);
        ctx.lineTo(S, S); ctx.closePath();
        ctx.fillStyle = i % 2 ? b : c; ctx.globalAlpha = 0.14 + i * 0.11; ctx.fill();
      }
      ctx.globalAlpha = 1;
    } else {
      ctx.translate(S / 2, S / 2); ctx.rotate(-0.22);
      ctx.fillStyle = b; ctx.fillRect(-S * 0.42, -S * 0.36, S * 0.5, S * 0.74);
      ctx.fillStyle = c; ctx.fillRect(-S * 0.02, -S * 0.18, S * 0.44, S * 0.44);
      ctx.fillStyle = a; ctx.beginPath(); ctx.arc(S * 0.08, S * 0.1, S * 0.17, 0, Math.PI * 2); ctx.fill();
      ctx.strokeStyle = c; ctx.lineWidth = S * 0.012; ctx.beginPath(); ctx.moveTo(-S * 0.5, S * 0.46); ctx.lineTo(S * 0.5, S * 0.46); ctx.stroke();
    }
    ctx.restore();
    // ince doku
    ctx.globalAlpha = 0.07;
    for (let i = 0; i < 2600; i++) { ctx.fillStyle = r() > 0.5 ? '#fff' : '#000'; ctx.fillRect(r() * S, r() * S, 1.4, 1.4); }
    ctx.globalAlpha = 1;
    const v = ctx.createRadialGradient(S / 2, S / 2, S * 0.35, S / 2, S / 2, S * 0.78);
    v.addColorStop(0, 'rgba(0,0,0,0)'); v.addColorStop(1, 'rgba(0,0,0,0.38)');
    ctx.fillStyle = v; ctx.fillRect(0, 0, S, S);
  }

  // ---------------- arka plan ----------------
  const bgA = $('#bg-a'), bgB = $('#bg-b');
  let bgFront = bgA, bgReady = false;
  function paintIdleBackground(ctx, S) {
    // Müzik yokken: paletin vurgu renklerinden yumuşak bir şafak ışığı (gerçekte bulanık duvar kâğıdı da olabilir).
    const c = T.palettes[state.palette].sets.dark[state.sat];
    ctx.fillStyle = '#0a080c'; ctx.fillRect(0, 0, S, S);
    const blobs = [[0.14, 0.24, 'accent.primary', 0.46], [0.86, 0.2, 'accent.tertiary', 0.44], [0.24, 0.9, 'accent.secondary', 0.5], [0.8, 0.84, 'accent.warm', 0.42], [0.52, 0.5, 'accent.secondary', 0.3]];
    for (const [x, y, k, r] of blobs) {
      const g = ctx.createRadialGradient(x * S, y * S, 0, x * S, y * S, S * r);
      g.addColorStop(0, c[k]); g.addColorStop(1, 'rgba(0,0,0,0)');
      ctx.globalAlpha = 0.9; ctx.fillStyle = g; ctx.fillRect(0, 0, S, S);
    }
    ctx.globalAlpha = 1;
  }
  function paintDesk() { const c = $('#desk-wp'); paintIdleBackground(c.getContext('2d'), c.width); }
  function setBackground() {
    const back = bgFront === bgA ? bgB : bgA, ctx = back.getContext('2d'), S = back.width;
    ctx.clearRect(0, 0, S, S);
    if (state.media === 'none') paintIdleBackground(ctx, S);
    else ctx.drawImage($('#cover'), 0, 0, S, S);
    if (!bgReady) {                      // ilk çizim geçişsiz: sayfa açılır açılmaz arka plan yerinde olsun
      bgReady = true; back.style.transition = bgFront.style.transition = 'none';
      requestAnimationFrame(() => requestAnimationFrame(() => { back.style.transition = bgFront.style.transition = ''; }));
    }
    back.classList.add('is-on'); bgFront.classList.remove('is-on'); bgFront = back;
  }

  // ---------------- dalgalı ilerleme çizgisi ----------------
  const wave = { el: $('#wave'), phase: 0, amp: 0, shown: 0 };
  function drawWave() {
    const el = wave.el, dpr = window.devicePixelRatio || 1, W = el.clientWidth, H = el.clientHeight;
    if (el.width !== Math.round(W * dpr)) { el.width = Math.round(W * dpr); el.height = Math.round(H * dpr); }
    const ctx = el.getContext('2d');
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0); ctx.clearRect(0, 0, W, H);
    const tr = TRACKS[state.track], target = state.pos / tr.len;
    wave.shown += (target - wave.shown) * 0.12;
    wave.amp += ((state.playing ? 5.2 : 0) - wave.amp) * 0.09;
    if (state.playing) wave.phase += 0.075;
    const thumb = 7, padX = thumb + 2, w = W - padX * 2, mid = H / 2, px = padX + w * Math.max(0, Math.min(1, wave.shown));
    const accent = getComputedStyle(document.documentElement).getPropertyValue('--accent-primary').trim() || '#F2B6CC';
    ctx.lineCap = 'round'; ctx.lineJoin = 'round';
    ctx.strokeStyle = 'rgba(255,255,255,0.30)'; ctx.lineWidth = 3;
    ctx.beginPath(); ctx.moveTo(Math.min(px + thumb + 3, W - padX), mid); ctx.lineTo(W - padX, mid); ctx.stroke();
    ctx.strokeStyle = accent; ctx.lineWidth = 3.6;
    ctx.beginPath();
    for (let x = padX; x <= px; x += 1) {
      const edge = Math.max(0, Math.min(1, (x - padX) / 10, (px - x) / 10));
      const y = mid + wave.amp * edge * Math.sin((x / 30) * Math.PI * 2 - wave.phase);
      if (x === padX) ctx.moveTo(x, y); else ctx.lineTo(x, y);
    }
    ctx.stroke();
    ctx.fillStyle = accent; ctx.beginPath(); ctx.arc(px, mid, thumb, 0, Math.PI * 2); ctx.fill();
  }

  // ---------------- çizim: sabit parçalar ----------------
  function renderTop() {
    $('#top-left').innerHTML = `<span class="top-item">${icon('lock')}Kilitli</span><span class="kbd">TR</span>`;
    $('#top-right').innerHTML = `<span class="top-item">${icon('wifi', { tone: 'var(--accent-tertiary)' })}</span><span class="top-item">${icon('plug', { tone: 'var(--accent-primary)' })}100%</span>`;
  }
  function renderClock() {
    const d = new Date();
    $('#clock').textContent = pad(d.getHours()) + ':' + pad(d.getMinutes());
    const day = d.toLocaleDateString('tr-TR', { weekday: 'long' }), rest = d.toLocaleDateString('tr-TR', { day: 'numeric', month: 'long' });
    $('#date').innerHTML = `<b>${day}</b>, ${rest}`;
  }
  function renderCalendar() {
    const d = new Date(), y = d.getFullYear(), m = d.getMonth();
    const lead = (new Date(y, m, 1).getDay() + 6) % 7, days = new Date(y, m + 1, 0).getDate(), prev = new Date(y, m, 0).getDate();
    const cells = [];
    for (let i = lead; i > 0; i--) cells.push(`<span class="is-off">${prev - i + 1}</span>`);
    for (let i = 1; i <= days; i++) cells.push(`<span class="${i === d.getDate() ? 'is-today' : ''}">${i}</span>`);
    for (let i = 1; cells.length % 7; i++) cells.push(`<span class="is-off">${i}</span>`);
    $('#cal').innerHTML = `<header>${icon('calendar', { tone: 'var(--accent-primary)' })}${d.toLocaleDateString('tr-TR', { month: 'long' })}<span>${y}</span></header>
      <div class="cal-grid"><i>Pt</i><i>Sa</i><i>Ça</i><i>Pe</i><i>Cu</i><i>Ct</i><i>Pz</i>${cells.join('')}</div>`;
  }
  function renderWeather() {
    const w = WEATHER;
    $('#wx').innerHTML = `<header>${icon(w.icon, { tone: 'var(--accent-warm)' })}Hava<span>${w.place}</span></header>
      <div class="wx-now"><span class="wx-temp">${w.temp}°</span><span class="wx-desc">${w.desc}<small>${w.hi}° / ${w.lo}°</small></span></div>
      <div class="wx-hours">${w.hours.map(([h, ic, t]) => `<div><small>${h}</small>${icon(ic, { tone: 'var(--accent-tertiary)' })}${t}°</div>`).join('')}</div>
      <div class="wx-other">${icon(w.other.icon, { tone: 'var(--accent-tertiary)' })}${w.other.place} · ${w.other.desc}<b>${w.other.temp}°</b></div>`;
  }

  // ---------------- müzik ----------------
  const PHONE = '<svg class="ico" viewBox="0 0 24 24" aria-hidden="true"><path class="ico-f" d="M8 3.5h8v17H8z"/><path class="ico-l" d="M9 3.5h6A1.5 1.5 0 0 1 16.5 5v14a1.5 1.5 0 0 1-1.5 1.5H9A1.5 1.5 0 0 1 7.5 19V5A1.5 1.5 0 0 1 9 3.5zM11 17.5h2"/></svg>';
  function renderMedia(swap) {
    lock.dataset.media = state.media;
    lock.dataset.playing = state.playing ? '1' : '0';
    if (state.media === 'none') { setBackground(); return; }
    const tr = TRACKS[state.track], cover = $('#cover');
    drawCover(cover.getContext('2d'), cover.width, tr);
    const glow = $('#cover-glow'); glow.getContext('2d').drawImage(cover, 0, 0, glow.width, glow.height);
    if (swap) { cover.classList.remove('is-swap'); void cover.offsetWidth; cover.classList.add('is-swap'); }
    $('#source').innerHTML = `<span class="eq"><i></i><i></i><i></i></span>` +
      (state.media === 'cider' ? `${icon('music', { tone: 'var(--accent-primary)' })}Cider` : `${PHONE}Telefon · KDE Connect`);
    $('#title').textContent = tr.title;
    $('#artist').textContent = tr.artist;
    $('#t-len').textContent = clock(tr.len);
    $('#t-pos').textContent = clock(state.pos);
    $('#b-prev').innerHTML = icon('prev'); $('#b-next').innerHTML = icon('next');
    $('#b-play').innerHTML = icon(state.playing ? 'pause' : 'play');
    setBackground();
  }
  function skip(step) {
    state.track = (state.track + step + TRACKS.length) % TRACKS.length; state.pos = 0; wave.shown = 0;
    renderMedia(true);
  }

  // ---------------- parola ----------------
  let caps = false, timer = null;
  function setPhase(p) { state.phase = p; lock.dataset.phase = p; renderAuth(); }
  function renderAuth() {
    const dots = $('#dots');
    while (dots.children.length > state.pw.length) dots.lastChild.remove();
    while (dots.children.length < state.pw.length) dots.appendChild(document.createElement('i'));
    dots.classList.toggle('is-dense', state.pw.length > 16);
    $('#b-go').innerHTML = icon(state.phase === 'checking' ? 'restart' : 'arrowRight');
    const parts = [];
    if (state.phase === 'wrong') parts.push('<span class="bad">Yanlış parola. Yeniden deneyin.</span>');
    else if (state.phase === 'checking') parts.push('Denetleniyor…');
    else if (state.phase === 'success' || state.phase === 'unlocked') parts.push('Hoş geldiniz');
    else if (state.phase === 'typing') parts.push('Enter ile aç · Esc ile temizle');
    else parts.push('Kilidi açmak için yazmaya başlayın');
    if (caps) parts.push('<span class="warn">Caps Lock açık</span>');
    $('#hint').innerHTML = parts.join('');
  }
  function submit() {
    if (!state.pw.length || state.phase === 'checking') return;
    const ok = state.pw === PASSWORD;
    setPhase('checking');
    clearTimeout(timer);
    timer = setTimeout(() => {
      state.pw = '';
      if (ok) {
        // Önce onay (alan işarete dönüşür, halka yayılır), ardından örtü açılır.
        state.autoOff = false; renderSleep();
        $('.avatar').innerHTML = icon('check'); setPhase('success');
        timer = setTimeout(() => { setPhase('unlocked'); $('#unlocked').hidden = false; }, 560);
      }
      else { setPhase('wrong'); timer = setTimeout(() => { if (state.phase === 'wrong') setPhase('shown'); }, 1800); }
    }, 650);
  }
  function relock(withOff) {
    $('#unlocked').hidden = true; state.pw = ''; state.off = false; lock.dataset.off = '0'; $('.avatar').textContent = 'm'; clearTimeout(timer);
    setPhase('entering');
    requestAnimationFrame(() => requestAnimationFrame(() => setPhase('shown')));
    state.autoOff = !!withOff; state.idle = 0; state.idleStart = performance.now(); renderSleep();
  }

  // ---------------- ekranı kapatma (5 sn) ----------------
  function renderSleep() {
    const el = $('#sleep');
    el.hidden = !state.autoOff || state.off || state.phase === 'unlocked';
    if (el.hidden) return;
    const left = Math.max(0, OFF_AFTER - state.idle);
    el.style.setProperty('--left', (left / OFF_AFTER).toFixed(3));
    $('#sleep-text').textContent = 'Ekran ' + Math.ceil(left) + ' sn sonra kapanır';
  }
  function activity() {
    state.idle = 0; state.idleStart = performance.now();
    if (state.off) { state.off = false; lock.dataset.off = '0'; renderSleep(); return true; }
    renderSleep(); return false;
  }

  // ---------------- olaylar ----------------
  document.addEventListener('keydown', (e) => {
    if (e.target.closest && e.target.closest('.proto')) return;      // prototip düğmeleri
    if (e.ctrlKey || e.metaKey || e.altKey) return;                   // tarayıcı kısayolları
    caps = e.getModifierState && e.getModifierState('CapsLock');
    if (activity()) { e.preventDefault(); return; }                   // ilk tuş yalnız ekranı uyandırır
    if (['unlocked', 'success', 'checking', 'entering'].includes(state.phase)) return;
    if (e.key === 'Enter') { e.preventDefault(); submit(); return; }
    if (e.key === 'Escape') { state.pw = ''; setPhase('shown'); return; }
    if (e.key === 'Backspace') { e.preventDefault(); state.pw = state.pw.slice(0, -1); setPhase(state.pw ? 'typing' : 'shown'); return; }
    if (e.key.length === 1 && state.pw.length < 64) { e.preventDefault(); state.pw += e.key; setPhase('typing'); return; }
    renderAuth();
  });
  ['pointerdown', 'pointermove'].forEach((t) => document.addEventListener(t, (e) => { if (!(e.target.closest && e.target.closest('.proto'))) activity(); }));

  $('#b-go').addEventListener('click', submit);
  $('#b-play').addEventListener('click', () => { state.playing = !state.playing; renderMedia(false); });
  $('#b-prev').addEventListener('click', () => skip(-1));
  $('#b-next').addEventListener('click', () => skip(1));
  $('#wave').addEventListener('click', (e) => {
    if (state.media !== 'cider') return;                              // telefon konum atlamayı desteklemeyebilir
    const r = e.currentTarget.getBoundingClientRect();
    state.pos = Math.max(0, Math.min(1, (e.clientX - r.left - 9) / (r.width - 18))) * TRACKS[state.track].len;
    $('#t-pos').textContent = clock(state.pos);
  });
  $('#b-relock').addEventListener('click', () => relock(false));
  $('#b-lock').addEventListener('click', () => relock(true));
  $('#proto-toggle').addEventListener('click', (e) => {
    const closed = $('#proto').classList.toggle('is-closed'); e.currentTarget.setAttribute('aria-expanded', String(!closed));
  });

  // Deneme ve ekran görüntüsü için: adres çubuğundan durum seçilebilir (?media=none&palette=sedef).
  const q = new URLSearchParams(location.search);
  if (['none', 'cider', 'phone'].includes(q.get('media'))) state.media = q.get('media');
  if (T.palettes[q.get('palette')]) state.palette = q.get('palette');
  if (['show', 'hidden', 'none'].includes(q.get('notifs'))) state.notifs = q.get('notifs');
  if (q.get('track')) state.track = Math.max(0, Math.min(TRACKS.length - 1, Number(q.get('track')) || 0));

  function seg(el, options, get, set) {
    const draw = () => { el.innerHTML = options.map(([v, l]) => `<button type="button" data-v="${v}" aria-pressed="${get() === v}">${l}</button>`).join(''); };
    el.addEventListener('click', (e) => { const b = e.target.closest('button'); if (!b) return; set(b.dataset.v); draw(); });
    draw();
  }
  seg($('#seg-media'), [['none', 'Yok'], ['cider', 'Cider'], ['phone', 'Telefon']], () => state.media, (v) => { state.media = v; renderMedia(true); });
  seg($('#seg-palette'), T.order.map((id) => [id, T.palettes[id].name]), () => state.palette, (v) => { state.palette = v; applyTokens(); renderMedia(false); paintDesk(); });
  seg($('#seg-notifs'), [['show', 'Göster'], ['hidden', 'İçerik gizli'], ['none', 'Yok']], () => state.notifs, (v) => { state.notifs = v; renderNotes(); });
  $('#b-notify').addEventListener('click', pushNote);
  seg($('#seg-sat'), [['soft', 'Yumuşak'], ['vivid', 'Canlı']], () => state.sat, (v) => { state.sat = v; applyTokens(); renderMedia(false); });

  // ---------------- döngüler ----------------
  let last = performance.now();
  function frame(now) {
    const dt = Math.min(2, (now - last) / 1000); last = now;   // sekme arka plandayken kareler seyrekleşir; süre gerçek saatten ölçülür
    if (state.media !== 'none') {
      if (state.playing) {
        state.pos += dt;
        if (state.pos >= TRACKS[state.track].len) skip(1);
        $('#t-pos').textContent = clock(state.pos);
      }
      if (!state.off) drawWave();
    }
    if (state.autoOff && !state.off && state.phase !== 'unlocked') {
      state.idle = (now - state.idleStart) / 1000;
      if (state.idle >= OFF_AFTER) { state.off = true; lock.dataset.off = '1'; }
      renderSleep();
    }
    requestAnimationFrame(frame);
  }

  // Küçük pencerede sahneyi dahili ekranın mantıksal boyutunda (1728×1080) kurup sığdır.
  function fit() {
    const vw = innerWidth, vh = innerHeight, W = 1728, H = 1080;
    if (vw >= 1280 && vh >= 720) { ['width', 'height', 'inset', 'left', 'top', 'transform', 'transformOrigin'].forEach((k) => lock.style[k] = ''); return; }
    const k = Math.min(vw / W, vh / H);
    Object.assign(lock.style, { inset: 'auto', width: W + 'px', height: H + 'px', left: (vw - W * k) / 2 + 'px', top: (vh - H * k) / 2 + 'px', transformOrigin: '0 0', transform: 'scale(' + k + ')' });
  }
  addEventListener('resize', fit); fit();
  if (innerHeight < 720) { $('#proto').classList.add('is-closed'); $('#proto-toggle').setAttribute('aria-expanded', 'false'); }

  applyTokens(); renderTop(); renderClock(); renderCalendar(); renderWeather(); renderNotes(); renderMedia(false); paintDesk(); renderAuth();
  setInterval(renderClock, 1000);
  requestAnimationFrame(frame);
  window.MB.lock = { state, relock, skip, setPhase, pushNote };   // konsoldan deneme için
})();

/* MY-DOT: kullanıcının kendi yerel AI uygulaması (Tauri, llama.cpp + CUDA) — burada sahte sohbet arayüzü.
 * Modeli başlat/durdur düğmesi MY-DOT'un KENDİ arayüzündedir; masaüstü buna karışmaz.
 * Aynı konuşma hem AI panelinde (kenardan gelen özel alan) hem de MY-DOT penceresinde görünür. */
(function () {
  'use strict';
  const MB = window.MB;
  const { icon, esc } = MB;

  const log = [
    { who: 'ai', text: 'Merhaba mini. Yerel model hazır; internet bağlantısı gerekmiyor.' },
    { who: 'me', text: 'Bugünkü ders notlarımı özetler misin?' },
    { who: 'ai', text: 'ders-notlari.pdf içinde üç başlık var: sınır değerler, türev kuralları ve zincir kuralı. İstersen her biri için kısa bir alıştırma hazırlayayım.' },
  ];
  let loading = false;
  let streaming = false;

  const REPLIES = [
    'Bu bir prototip yanıtı: gerçek model burada çalışmıyor, ama yanıtın akışı ve panelin davranışı böyle görünecek.',
    'Kısaca: Hyprland yapılandırması belirteçlerden üretilecek; köşe, boşluk ve renkler tek kaynaktan gelir.',
    'Oyun açılırken model çalışıyorsa masaüstü sana sorar; kapatma kararı sende.',
  ];
  let replyIdx = 0;

  function statusHtml() {
    if (loading) return `<span class="md-status is-loading"><i></i>Yükleniyor…</span>`;
    return MB.state.modelRunning
      ? `<span class="md-status is-on"><i></i>Çalışıyor</span>`
      : `<span class="md-status"><i></i>Durdu</span>`;
  }

  function render(el) {
    MB.$('.md-status-slot', el).innerHTML = statusHtml();
    const btn = MB.$('.md-toggle', el);
    btn.textContent = MB.state.modelRunning ? 'Modeli durdur' : 'Modeli başlat';
    btn.disabled = loading;
    MB.$('.md-vram', el).textContent = MB.state.modelRunning ? 'VRAM 4,9 GB' : 'VRAM boş';
    const logEl = MB.$('.md-log', el);
    logEl.innerHTML = log.map((m) => `<div class="md-msg is-${m.who}">${m.who === 'ai' ? `<span class="md-avatar">${icon('spark', { cls: 'ico-sm' })}</span>` : ''}<p>${esc(m.text)}</p></div>`).join('');
    logEl.scrollTop = logEl.scrollHeight;
  }
  const renderAll = () => MB.$$('.mydot').forEach(render);

  function startStop() {
    if (MB.state.modelRunning) {
      MB.set({ modelRunning: false });
      return;
    }
    if (MB.state.gpu === 'iGPU') {
      log.push({ who: 'sys', text: 'iGPU modunda CUDA yok; model başlatılamaz. dGPU moduna geçince yeniden deneyin.' });
      renderAll();
      return;
    }
    loading = true;
    renderAll();
    setTimeout(() => {
      loading = false;
      MB.set({ modelRunning: true });
    }, 1200);
  }

  function send(text) {
    if (!text.trim() || streaming) return;
    log.push({ who: 'me', text });
    if (!MB.state.modelRunning) {
      log.push({ who: 'sys', text: 'Model çalışmıyor. Başlatmak için üstteki “Modeli başlat” düğmesini kullanın.' });
      renderAll();
      return;
    }
    const full = REPLIES[replyIdx++ % REPLIES.length];
    const msg = { who: 'ai', text: '' };
    log.push(msg);
    streaming = true;
    let i = 0;
    const t = setInterval(() => {
      i += 2;
      msg.text = full.slice(0, i);
      renderAll();
      if (i >= full.length) {
        clearInterval(t);
        streaming = false;
      }
    }, 22);
    renderAll();
  }

  function build({ variant }) {
    const el = MB.html(`
      <div class="mydot is-${variant}">
        <header class="md-head">
          <span class="md-logo">${icon('spark')}</span>
          <div class="md-title"><b>MY-DOT</b><span>yerel model · llama.cpp + CUDA</span></div>
          <span class="md-status-slot"></span>
        </header>
        <div class="md-bar"><span class="md-vram"></span><button class="md-toggle" type="button"></button></div>
        <div class="md-log" role="log" aria-live="polite"></div>
        <form class="md-compose"><input placeholder="MY-DOT'a sor…" aria-label="Mesaj" autocomplete="off"><button class="icon-btn is-primary" aria-label="Gönder">${icon('send', { cls: 'ico-sm' })}</button></form>
      </div>`);
    MB.$('.md-toggle', el).addEventListener('click', startStop);
    MB.$('.md-compose', el).addEventListener('submit', (e) => {
      e.preventDefault();
      const inp = MB.$('input', el);
      send(inp.value);
      inp.value = '';
    });
    render(el);
    return el;
  }

  /* ------------------------------------------------------------------ AI paneli (Hyprland'de özel alan / scratchpad) */
  const panel = MB.$('#ai');
  panel.appendChild(build({ variant: 'panel' }));
  const from = () => 'translateX(calc(100% + var(--gap-outer)))';
  MB.ai = {
    build,
    open() {
      if (!panel.hidden) return;
      panel.hidden = false;
      MB.layers.push('ai', MB.ai.close);
      renderAll();
      MB.motion.animate(panel, [{ transform: from(), opacity: 0.6 }, { transform: 'none', opacity: 1 }]);
      setTimeout(() => MB.$('.md-compose input', panel).focus({ preventScroll: true }), 30);
    },
    close() {
      if (panel.hidden) return;
      MB.layers.remove('ai');
      MB.motion.animate(panel, [{ transform: 'none', opacity: 1 }, { transform: from(), opacity: 0 }], { fade: true }).onfinish = () => (panel.hidden = true);
      const f = MB.wm.focused;
      if (f && f.onFocus) f.onFocus();
    },
    toggle: () => (panel.hidden ? MB.ai.open() : MB.ai.close()),
  };
  MB.on('state', (c) => (c.modelRunning || c.gpu) && renderAll());
})();

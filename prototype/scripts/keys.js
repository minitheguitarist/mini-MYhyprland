/* Klavye kısayolları — 01-kesif.md §3.3 tablosu + tuşu belirlenmemiş eylemler için öneriler.
 * Super = Meta; tarayıcı Super'i güvenilir iletmediği için Alt da Super sayılır.
 * "Super+Alt" gerektiren eylemler için Alt kullanılıyorsa Ctrl+Alt kabul edilir.
 * Super tek basış (başka tuş/tıklama olmadan bırakma) → Spotlight. */
(function () {
  'use strict';
  const MB = window.MB;

  const list = [
    { group: 'Genel', keys: 'Super', label: 'Spotlight araması' },
    { group: 'Genel', keys: 'Super+D', label: 'Genel bakış' },
    { group: 'Genel', keys: 'Super+N', label: 'Kontrol paneli ve bildirimler', proposed: true },
    { group: 'Genel', keys: 'Super+A', label: 'AI paneli (MY-DOT)', proposed: true },
    { group: 'Genel', keys: 'Super+I', label: 'Ayarlar', proposed: true },
    { group: 'Genel', keys: 'Super+L', label: 'Kilitle' },
    { group: 'Genel', keys: 'Super+Shift+E', label: 'Güç menüsü', proposed: true },
    { group: 'Genel', keys: 'Super+Alt+D', label: 'Monitör profili menüsü' },
    { group: 'Genel', keys: '? / Super+/', label: 'Bu yardım', proposed: true },
    { group: 'Genel', keys: 'Esc', label: 'En üstteki katmanı kapat' },
    { group: 'Uygulamalar', keys: 'Super+Enter', label: 'Terminal (Kitty)' },
    { group: 'Uygulamalar', keys: 'Super+E', label: 'Dosya yöneticisi (Dolphin)' },
    { group: 'Pencereler', keys: 'Super+Q', label: 'Aktif pencereyi kapat' },
    { group: 'Pencereler', keys: 'Super+F', label: 'Tam ekran' },
    { group: 'Pencereler', keys: 'Super+Shift+F', label: 'İmlecin altındaki pencereyi odakla + tam ekran', proposed: true },
    { group: 'Pencereler', keys: 'Super+Space', label: 'Yüzen / döşeme geçişi' },
    { group: 'Pencereler', keys: 'Super+Shift+I', label: 'Bölme yönünü değiştir' },
    { group: 'Pencereler', keys: 'Super+J / Super+K', label: 'Odak: sonraki / önceki pencere', proposed: true },
    { group: 'Pencereler', keys: 'Super+Tab', label: 'Odak: sonraki pencere (GNOME altında yakalanır)', proposed: true },
    { group: 'Çalışma alanları', keys: 'Super+1–9', label: 'Çalışma alanına geç' },
    { group: 'Çalışma alanları', keys: 'Super+←/→', label: 'Önceki / sonraki alan' },
    { group: 'Çalışma alanları', keys: 'Super+Shift+1–9', label: 'Pencereyi taşı ve onunla git' },
    { group: 'Çalışma alanları', keys: 'Super+Alt+1–9', label: 'Pencereyi sessizce taşı (alternatif)' },
    { group: 'Sistem', keys: 'Super+↑/↓', label: 'Parlaklık' },
    { group: 'Sistem', keys: 'Super+Shift+↑/↓', label: 'Ses', proposed: true },
    { group: 'Sistem', keys: 'Super+Shift+Space', label: 'Klavye düzeni TR ↔ US', proposed: true },
    { group: 'Sistem', keys: 'Super+Shift+B', label: 'Barı üst ↔ sol taşı', proposed: true },
    { group: 'Sistem', keys: 'Super+G', label: 'Oyun modu', proposed: true },
    { group: 'Sistem', keys: 'Super+Shift+G', label: 'Performans göstergesi', proposed: true },
    { group: 'Prototip', keys: 'F9', label: 'Tasarım laboratuvarı' },
  ];

  let superDown = false;
  let superUsed = false;
  const isTyping = (t) => t && (t.matches('input, textarea, [contenteditable]') && !t.matches('[type=range], [type=checkbox]'));

  function handle(e) {
    const k = e.key;
    if (k === 'Meta' || k === 'Alt' || k === 'OS') {
      if (!e.repeat) {
        superDown = true;
        superUsed = false;
      }
      if (k === 'Alt') e.preventDefault(); // Firefox menü çubuğu açılmasın
      return;
    }
    if (superDown) superUsed = true;
    if (MB.lock.isLocked) return;

    if (k === 'F9') {
      e.preventDefault();
      return MB.lab.toggle();
    }
    const sup = e.metaKey || e.altKey;
    const supAlt = (e.metaKey && e.altKey) || (e.altKey && e.ctrlKey);
    if (!sup) {
      if (k === 'Escape') {
        if (MB.layers.closeTop()) e.preventDefault();
        return;
      }
      if (k === '?' && !isTyping(e.target)) {
        e.preventDefault();
        MB.help.open();
      }
      return;
    }

    const code = e.code;
    const shift = e.shiftKey;
    const digit = /^(?:Digit|Numpad)([1-9])$/.exec(code);
    const wm = MB.wm;
    let done = true;

    if (digit) {
      const n = +digit[1];
      if (supAlt) wm.moveTo(undefined, n, { follow: false });
      else if (shift) wm.moveTo(undefined, n, { follow: true });
      else wm.switchTo(n);
    } else if (supAlt && code === 'KeyD') MB.profileMenu.open();
    else if (code === 'KeyD') MB.overview.toggle();
    else if (code === 'Enter' || code === 'NumpadEnter') wm.open('kitty');
    else if (code === 'KeyQ') wm.close();
    else if (code === 'KeyE' && shift) MB.power.open();
    else if (code === 'KeyE') wm.open('dolphin');
    else if (code === 'KeyF' && shift) wm.fullscreenUnderPointer();
    else if (code === 'KeyF') wm.toggleFullscreen();
    else if (code === 'Space' && shift) MB.toggleKbLayout();
    else if (code === 'Space') wm.toggleFloating();
    else if (code === 'KeyI' && shift) wm.toggleSplit();
    else if (code === 'KeyI') MB.settings.toggle();
    else if (code === 'ArrowLeft') wm.switchRel(-1);
    else if (code === 'ArrowRight') wm.switchRel(1);
    else if (code === 'ArrowUp') shift ? MB.setVolume(MB.state.volume + 5) : MB.setBrightness(MB.state.brightness + 5);
    else if (code === 'ArrowDown') shift ? MB.setVolume(MB.state.volume - 5) : MB.setBrightness(MB.state.brightness - 5);
    else if (code === 'KeyL') MB.lock.lock();
    else if (code === 'KeyJ' || (code === 'Tab' && !shift)) wm.cycle(1);
    else if (code === 'KeyK' || (code === 'Tab' && shift)) wm.cycle(-1);
    else if (code === 'KeyN') MB.panel.toggle();
    else if (code === 'KeyA') MB.ai.toggle();
    else if (code === 'KeyB' && shift) MB.set({ barPosition: MB.state.barPosition === 'top' ? 'left' : 'top' });
    else if (code === 'KeyG' && shift) MB.perf.toggle(!MB.state.perfOverlay);
    else if (code === 'KeyG') MB.game.toggle();
    else if (code === 'Slash' || k === '/' || k === '?') MB.help.open();
    else done = false;

    if (done) {
      e.preventDefault();
      e.stopPropagation();
    }
  }

  window.addEventListener('keydown', handle, true);
  window.addEventListener('keyup', (e) => {
    if (e.key !== 'Meta' && e.key !== 'Alt' && e.key !== 'OS') return;
    e.preventDefault();
    const tap = superDown && !superUsed && !e.shiftKey && !e.ctrlKey;
    superDown = false;
    if (tap && !MB.lock.isLocked) MB.spotlight.toggle();
  }, true);
  window.addEventListener('blur', () => (superDown = false));
  window.addEventListener('pointerdown', () => superDown && (superUsed = true), true);

  MB.keys = { list, cancelSuperTap: () => (superUsed = true) };
})();

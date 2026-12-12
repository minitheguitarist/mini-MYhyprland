/* Oyun modu: efektler, animasyonlar ve boşluklar kapanır; bar kaybolur; bildirimler susar
 * (çıkışta özet); hareketli duvar kâğıdı durur. MY-DOT modeli çalışıyorsa "kapatılsın mı?" diye sorar. */
(function () {
  'use strict';
  const MB = window.MB;
  let autoWin = null;

  function enter(opts = {}) {
    if (MB.state.gameMode) return;
    MB.layers.closeAll('lock');
    MB.notify.clearToasts();
    MB.set({ gameMode: true });
    MB.osd({ icon: 'gamepad', label: opts.auto ? 'Oyun algılandı · oyun modu açık' : 'Oyun modu açık' });
    if (MB.state.modelRunning) {
      MB.notify({
        app: 'Oyun modu', icon: 'spark', force: true, sticky: true,
        title: 'MY-DOT modeli çalışıyor',
        body: 'Oyun ve yerel model 8 GB VRAM\'i paylaşamaz. Model kapatılsın mı?',
        actions: [
          { label: 'Modeli kapat', run: () => { MB.set({ modelRunning: false }); MB.osd({ icon: 'spark', label: 'MY-DOT modeli durduruldu' }); } },
          { label: 'Çalışsın', run: () => {} },
        ],
      });
    }
  }

  function exit() {
    if (!MB.state.gameMode) return;
    autoWin = null;
    MB.notify.clearToasts(); // yanıtlanmamış "model kapatılsın mı?" sorusu da kalkar (geçmişte durur)
    MB.set({ gameMode: false });
    const queued = MB.notify.takeGameQueue();
    MB.notify({
      app: 'Oyun modu', icon: 'gamepad',
      title: queued.length ? `Oyun sırasında ${queued.length} bildirim geldi` : 'Oyun modu kapandı',
      body: queued.length ? queued.map((n) => `${n.app}: ${n.title}`).join(' · ') : 'Sessizdeyken bildirim gelmedi.',
    });
  }

  MB.game = {
    enter,
    exit,
    toggle: () => (MB.state.gameMode ? exit() : enter()),
    autoEnter(win) {
      if (!MB.state.gameAuto || MB.state.gameMode) return;
      autoWin = win.id;
      enter({ auto: true });
    },
  };
  MB.on('window-closed', (win) => {
    if (autoWin && win.id === autoWin) exit();
  });
})();

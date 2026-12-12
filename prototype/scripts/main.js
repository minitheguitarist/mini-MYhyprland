/* Açılış: belirteçleri uygula, sahneyi kur, başlangıç pencerelerini aç, durum değişikliklerini bağla. */
(function () {
  'use strict';
  const MB = window.MB;

  MB.applyTokens();
  MB.applyFx();
  MB.wm.init();
  MB.bar.init();
  MB.panels.init();
  MB.wallpaper.render();

  // Başlangıç sahnesi: alan 1'de Zed + Kitty + Dolphin (dwindle), alan 2'de Zen, alan 3'te MY-DOT; 4 boş (widget'lar).
  MB.booting = true;
  MB.wm.open('zed');
  MB.wm.open('kitty');
  MB.wm.open('dolphin');
  MB.wm.focus(MB.wm.all()[0].id);
  MB.wm.switchTo(2);
  MB.wm.open('zen');
  MB.wm.switchTo(3);
  MB.wm.open('mydot');
  MB.wm.open('kitty');
  MB.wm.switchTo(1);
  MB.wm.focus(MB.wm.all()[0].id);
  MB.booting = false;
  MB.desktopWidgets.init();

  /* Durum → sahne */
  const TOKEN_KEYS = ['palette', 'mode', 'saturation', 'wallpaperMode', 'autoHour'];
  const FX_KEYS = ['gameMode', 'display', 'power', 'mobile60hz', 'mobileStillWallpaper', 'mobileReduceGlass', 'dnd', 'barPosition', 'mode', 'saturation', 'wallpaperMode'];
  let lastPalette = MB.effectivePalette();
  MB.on('state', (c) => {
    const keys = Object.keys(c);
    if (keys.some((k) => FX_KEYS.includes(k))) MB.applyFx();
    if (keys.some((k) => TOKEN_KEYS.includes(k))) {
      const pal = MB.effectivePalette();
      if (c.autoHour && !c.palette && pal === lastPalette) return;
      lastPalette = pal;
      MB.applyTokens();
      MB.wallpaper.render({ crossfade: true });
    }
    if (c.gameMode) MB.wm.relayoutAll();
    MB.wallpaper.update();
  });
  MB.on('fx', () => MB.wallpaper.update());

  // Güne göre mod: gerçek saati izle (kaydırıcı kullanılmadıkça)
  setInterval(() => {
    if (MB.state.wallpaperMode === 'auto' && MB.state.autoHourLive) {
      const d = new Date();
      MB.set({ autoHour: d.getHours() + d.getMinutes() / 60 });
    }
  }, 60000);

  setTimeout(() => {
    MB.notify({
      app: 'Morning Bliss', icon: 'spark',
      title: 'Prototipe hoş geldin',
      body: 'Alt tuşu Super yerine geçer. Tek basış: arama · Alt+D: genel bakış · ?: kısayollar · F9: laboratuvar.',
    });
  }, 900);
})();

/* Widget'lar: masaüstünde (alan boşken) ve genel bakışta aynı yapı taşları kullanılır.
 * Masaüstü yerleşimi iki seçenekli (laboratuvar: "Widget yerleşimi A/B"). */
(function () {
  'use strict';
  const MB = window.MB;
  const { icon } = MB;

  const W = {
    clock(big) {
      const d = new Date();
      return `<div class="wg wg-clock${big ? ' is-big' : ''}"><div class="wg-time">${MB.fmtTime(d)}</div><div class="wg-date">${MB.fmtDate(d)}</div></div>`;
    },
    calendar() {
      const d = new Date();
      const first = new Date(d.getFullYear(), d.getMonth(), 1);
      const days = new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate();
      const offset = (first.getDay() + 6) % 7; // pazartesi başlar
      const cells = [];
      for (let i = 0; i < offset; i++) cells.push('<span></span>');
      for (let i = 1; i <= days; i++) cells.push(`<span class="${i === d.getDate() ? 'is-today' : ''}">${i}</span>`);
      return `<div class="wg wg-card wg-cal">
        <header>${icon('calendar', { cls: 'ico-sm' })}<b>${MB.MONTHS[d.getMonth()]}</b><span>${d.getFullYear()}</span></header>
        <div class="cal-grid"><i>Pt</i><i>Sa</i><i>Ça</i><i>Pe</i><i>Cu</i><i>Ct</i><i>Pz</i>${cells.join('')}</div>
      </div>`;
    },
    weather() {
      const hours = [['15', 14], ['16', 13], ['17', 11], ['18', 9]];
      return `<div class="wg wg-card wg-weather">
        <header>${icon('cloudSun', { cls: 'ico-sm' })}<b>Hava</b><span>yer tutucu</span></header>
        <div class="wx-now"><span class="wx-temp">14°</span><span class="wx-desc">Parçalı bulutlu<br><span>En yüksek 16° · en düşük 7°</span></span></div>
        <div class="wx-hours">${hours.map(([h, t]) => `<span><i>${h}:00</i>${t}°</span>`).join('')}</div>
      </div>`;
    },
    system() {
      const rows = [
        ['CPU', 0.18, '18%'],
        ['Bellek', 0.46, '7,4 / 16 GB'],
        ['VRAM', MB.state.modelRunning ? 0.76 : 0.15, MB.state.modelRunning ? '6,1 / 8 GB' : '1,2 / 8 GB'],
        ['Pil', MB.battery / 100, MB.battery + '%'],
      ];
      return `<div class="wg wg-card wg-sys">
        <header>${icon('cpu', { cls: 'ico-sm' })}<b>Sistem</b><span>${MB.state.gpu} · ${MB.profileLabel()}</span></header>
        ${rows.map(([l, v, t]) => `<div class="sys-row"><span>${l}</span><span class="sys-bar"><span style="--p:${v}"></span></span><span class="sys-val">${t}</span></div>`).join('')}
      </div>`;
    },
    media() {
      return `<div class="wg wg-card wg-media">${MB.mediaCardHtml()}</div>`;
    },
  };
  MB.W = W;

  /* ------------------------------------------------------------------ masaüstü widget'ları */
  const layer = MB.$('#widgets');
  let visible = false;

  function render() {
    const A = MB.state.widgetLayout === 'A';
    layer.dataset.layout = MB.state.widgetLayout;
    layer.innerHTML = A
      ? `<div class="wd-hero">${W.clock(true)}</div><div class="wd-row">${W.calendar()}${W.weather()}${W.media()}</div>`
      : `<div class="wd-col">${W.clock()}${W.calendar()}${W.weather()}${W.system()}${W.media()}</div>`;
  }

  function update() {
    const show = MB.wm.isEmpty() && !MB.state.gameMode;
    if (show === visible) return;
    visible = show;
    if (show) {
      render();
      layer.hidden = false;
      MB.$$('.wg', layer).forEach((el, i) =>
        MB.motion.animate(el, [{ transform: 'translateY(24px) scale(0.96)', opacity: 0 }, { transform: 'none', opacity: 1 }], { delay: 80 + i * 45, fill: 'backwards' }));
    } else {
      MB.motion.animate(layer, [{ opacity: 1 }, { opacity: 0 }], { fade: true }).onfinish = () => {
        if (!visible) layer.hidden = true;
      };
    }
  }

  setInterval(() => {
    if (!visible) return;
    MB.$$('.wg-clock', layer).forEach((el) => (MB.$('.wg-time', el).textContent = MB.fmtTime()));
  }, 1000);

  MB.on('windows', update);
  MB.on('workspace', update);
  MB.on('state', (c) => {
    if (c.gameMode) update();
    if (visible && (c.widgetLayout || c.modelRunning || c.display || c.playing)) render();
  });
  MB.on('media-card', () => visible && MB.$$('.wg-media', layer).forEach((el) => (el.innerHTML = MB.mediaCardHtml())));

  MB.desktopWidgets = { init: update, render };
})();

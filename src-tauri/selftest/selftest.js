/* Самотест «ЫР ТАЙМАШ» в настоящем окне приложения (только CI-сборка с --features selftest).
   Игру не меняет и во внутренние переменные не лезет: работает как ведущий — клавишами, кнопками
   и полями настроек — и проверяет то, что видно на экране и слышно из плееров.
   Фаза 1: загрузка песен, команды, таймеры, счёт, раунды, фон, полный экран, настройки, итоги.
   Фаза 2: после закрытия и повторного запуска (и переустановки) — всё ли сохранилось и играет. */
(async () => {
  if (window.__SELFTEST_STARTED__) return;
  window.__SELFTEST_STARTED__ = true;
  const PHASE = String(window.__SELFTEST_PHASE__ || '1');
  const T = window.__TAURI__;
  const R = [], errors = [];
  addEventListener('error', e => errors.push(String(e.message)));
  addEventListener('unhandledrejection', e => errors.push('promise: ' + String(e.reason)));
  const ok = (name, pass, info) => R.push({ name, pass: !!pass, info: info === undefined ? '' : String(info) });
  const sleep = ms => new Promise(r => setTimeout(r, ms));
  const $ = id => document.getElementById(id);
  const on = id => $(id).classList.contains('on');
  const key = code => document.body.dispatchEvent(new KeyboardEvent('keydown', { code, key: code, bubbles: true, cancelable: true }));
  const until = async (fn, ms = 4000) => { const t = Date.now(); while (Date.now() - t < ms) { try { if (await fn()) return true; } catch (e) {} await sleep(100); } try { return !!(await fn()); } catch (e) { return false; } };
  const send = done => T.core.invoke('selftest_report', { report: JSON.stringify({ phase: PHASE, results: R, errors }), done });
  const win = T && T.window && T.window.getCurrentWindow();
  const isFs = () => win.isFullscreen();
  const tv = i => $('tv' + i).textContent;
  const TIME_RE = /^\d\d:\d\d:\d\d\d$/;
  const ms = t => { const [m, s, x] = t.split(':').map(Number); return (m * 60 + s) * 1000 + x; };
  const running = i => $('tm' + i).classList.contains('run') && $('ts' + i).textContent === 'звучит песня';
  // Какие плееры запускала игра: перехватываем только вызов play(), сам звук идёт как обычно.
  const played = [];
  const origPlay = HTMLMediaElement.prototype.play;
  HTMLMediaElement.prototype.play = function () { played.push(this); return origPlay.apply(this, arguments); };
  const lastSong = () => [...played].reverse().find(a => !a.loop);
  const bgPlayer = () => played.find(a => a.loop);
  const sounding = (a, min) => !!a && !a.paused && a.currentTime > min;
  const closeSettings = () => $('settings').querySelector('[data-act="close"]').click();

  function wav(sec, freq) {
    const sr = 22050, n = sr * sec, b = new ArrayBuffer(44 + n * 2), v = new DataView(b);
    const w = (o, s) => { for (let i = 0; i < s.length; i++) v.setUint8(o + i, s.charCodeAt(i)); };
    w(0, 'RIFF'); v.setUint32(4, 36 + n * 2, true); w(8, 'WAVE'); w(12, 'fmt ');
    v.setUint32(16, 16, true); v.setUint16(20, 1, true); v.setUint16(22, 1, true);
    v.setUint32(24, sr, true); v.setUint32(28, sr * 2, true); v.setUint16(32, 2, true); v.setUint16(34, 16, true);
    w(36, 'data'); v.setUint32(40, n * 2, true);
    for (let i = 0; i < n; i++) v.setInt16(44 + i * 2, Math.sin(2 * Math.PI * freq * i / sr) * 6000, true);
    return b;
  }
  const setFiles = (input, files) => { const dt = new DataTransfer(); files.forEach(f => dt.items.add(f)); input.files = dt.files; input.dispatchEvent(new Event('change', { bubbles: true })); };
  const idbCount = () => new Promise(r => { const q = indexedDB.open('yt_music', 1); q.onsuccess = () => { const c = q.result.transaction('lib').objectStore('lib').count(); c.onsuccess = () => { r(c.result); q.result.close(); }; c.onerror = () => r(-1); }; q.onerror = () => r(-1); });

  async function common() {
    ok('Окно приложения и API Tauri доступны', !!(T && T.core && win), location.href);
    ok('Экран', true, `окно ${innerWidth}x${innerHeight}, devicePixelRatio ${devicePixelRatio}, экран ${screen.width}x${screen.height}`);
    ok('Запуск в полноэкранном режиме', await until(isFs, 8000));
    await sleep(1500);
    const st = $('stage').getBoundingClientRect();
    const fits = st.width <= innerWidth + 1 && st.height <= innerHeight + 1 && (Math.abs(st.width - innerWidth) < 2 || Math.abs(st.height - innerHeight) < 2);
    ok('Масштабирование 16:9 под экран без обрезки', fits && Math.abs(st.width / st.height - 16 / 9) < 0.01, `сцена ${Math.round(st.width)}x${Math.round(st.height)} в окне ${innerWidth}x${innerHeight}`);
    await document.fonts.ready;
    const rub = await document.fonts.load('800 40px Rubik'), russo = await document.fonts.load('40px "Russo One"');
    ok('Шрифты Rubik и Russo One встроены в приложение', rub.length > 0 && russo.length > 0, `Rubik: ${rub.length}, Russo One: ${russo.length}`);
    const ext = performance.getEntriesByType('resource').map(e => e.name).filter(u => /^https?:/i.test(u) && !/^https?:\/\/(ipc|tauri)\.localhost/i.test(u));
    ok('Нет обращений в интернет', ext.length === 0, ext.join(' ') || 'все ресурсы из приложения (' + location.protocol + ')');
  }

  async function playTeams(tag) {
    if (!on('game')) key('Enter');
    ok(tag + 'Enter открывает игру', await until(() => on('game'), 2000));
    ok(tag + 'Таймеры в формате 00:00:000', tv(1) === '00:00:000' && tv(2) === '00:00:000', tv(1) + ' / ' + tv(2));
    key('Digit1');
    await sleep(1600);
    const a1 = lastSong();
    ok(tag + 'Клавиша 1: песня команды 1 играет', running(1) && sounding(a1, 0.8), a1 ? `играет ${a1.currentTime.toFixed(2)} с` : 'плеер не запущен');
    ok(tag + 'Таймер команды 1 идёт (минуты:секунды:миллисекунды)', await until(() => TIME_RE.test(tv(1)) && ms(tv(1)) > 1300, 2000), tv(1));
    const b = bgPlayer();
    ok(tag + 'Фоновая музыка молчит, пока играет команда', !b || b.paused);
    key('Digit2');
    await sleep(1200);
    const a2 = lastSong();
    ok(tag + 'Клавиша 2: песня команды 2 играет одновременно', a2 !== a1 && running(2) && sounding(a2, 0.6) && running(1) && sounding(a1, 2), a2 ? `${a2.currentTime.toFixed(2)} с` : '');
    ok(tag + 'Таймеры команд независимы', ms(tv(1)) - ms(tv(2)) > 1000, tv(1) + ' / ' + tv(2));
    key('KeyZ');
    await sleep(400);
    const f1 = tv(1);
    ok(tag + 'Z останавливает команду 1 и фиксирует время', !running(1) && a1.paused && ms(f1) > 2500 && ms(f1) < 4500 && $('ts1').textContent === 'время зафиксировано', f1);
    await sleep(500);
    ok(tag + 'Зафиксированное время не меняется', tv(1) === f1);
    ok(tag + 'Команда 2 продолжает', running(2) && !a2.paused);
    key('KeyM');
    await sleep(400);
    ok(tag + 'M останавливает команду 2', !running(2) && a2.paused && ms(tv(2)) > 1200, tv(2));
    const bg2 = await until(() => sounding(bgPlayer(), 0.05), 4000);
    ok(tag + 'Фоновая музыка возвращается после песен', bg2);
  }

  try {
    if (PHASE === '1') {
      await common();
      const songs = Array.from({ length: 10 }, (_, k) => new File([wav(8, 330 + k * 40)], `Тест песня ${k + 1}.wav`, { type: 'audio/wav' }));
      key('KeyS');
      ok('S открывает настройки', await until(() => $('settings').classList.contains('on'), 1500));
      setFiles($('multi'), songs);
      setFiles($('bgFile'), [new File([wav(6, 220)], 'Тест фон.wav', { type: 'audio/wav' })]);
      ok('«Загрузить сразу несколько»: 10 песен по раундам', await until(() => $('warn').textContent === 'Все 10 песен на месте', 3000), $('warn').textContent);
      ok('Фоновая музыка загружена', $('bgName').textContent === 'Тест фон', $('bgName').textContent);
      ok('Песни сохранены в базе приложения (IndexedDB)', await until(async () => (await idbCount()) === 11, 4000), `${await idbCount()} записей (10 песен + фон)`);
      $('in1').value = 'АЛА-ТОО'; $('in2').value = 'ЫСЫК-КӨЛ';
      $('vol').value = 55; $('vol').dispatchEvent(new Event('input', { bubbles: true }));
      closeSettings();
      ok('Названия команд и громкость применены', $('nm1').textContent === 'АЛА-ТОО' && $('nm2').textContent === 'ЫСЫК-КӨЛ' && $('volO').textContent === '55%', `${$('nm1').textContent} / ${$('nm2').textContent}, ${$('volO').textContent}`);
      localStorage.setItem('yt_caption', 'Самотест macOS'); // подпись: проверим во 2-й фазе, что она сохранилась и показана
      await playTeams('');
      const t1 = tv(1);
      key('Digit3');
      await sleep(700);
      ok('3: повтор команды 1 продолжает с зафиксированного времени', running(1) && ms(tv(1)) > ms(t1), `${t1} → ${tv(1)}`);
      key('Space');
      await sleep(400);
      ok('Пробел останавливает всё', !running(1) && !running(2) && played.filter(a => !a.loop).every(a => a.paused));
      for (const c of ['KeyQ', 'KeyQ', 'KeyQ', 'KeyA', 'KeyP', 'KeyP', 'KeyP', 'KeyL', 'KeyQ']) key(c);
      ok('Счёт клавишами Q/A и P/L', $('pts1').textContent === '3' && $('pts2').textContent === '2', $('pts1').textContent + ':' + $('pts2').textContent);
      const keep = tv(1);
      key('ArrowRight');
      ok('→ следующий раунд с нулевыми таймерами', $('rn').textContent === '2' && tv(1) === '00:00:000' && tv(2) === '00:00:000', 'раунд ' + $('rn').textContent);
      key('ArrowLeft');
      ok('← предыдущий раунд помнит своё время', $('rn').textContent === '1' && tv(1) === keep, tv(1));
      for (const [k, want] of [['KeyF', false], ['KeyF', true], ['F11', false], ['F11', true]]) {
        key(k);
        ok(`${k === 'KeyF' ? 'F' : 'F11'}: ${want ? 'вход в полный экран' : 'выход из полного экрана'}`, await until(async () => (await isFs()) === want, 8000));
        await sleep(1800);
        const st = $('stage').getBoundingClientRect();
        ok('  масштаб после переключения', Math.abs(st.width - innerWidth) < 2 || Math.abs(st.height - innerHeight) < 2, `${Math.round(st.width)}x${Math.round(st.height)} в ${innerWidth}x${innerHeight}`);
      }
      for (let i = 0; i < 4; i++) key('ArrowRight');
      ok('Раунд 5 из 5', $('rn').textContent === '5');
      key('ArrowRight');
      ok('Итоги: победитель с конфетти', on('res') && $('who').textContent === 'АЛА-ТОО', $('who').textContent);
      key('Escape');
      ok('Esc закрывает итоги', !on('res'));
      try { const p = await T.core.invoke('selftest_paths'); ok('Папки приложения (Tauri API)', true, p.join(' | ')); } catch (e) { ok('Папки приложения (Tauri API)', false, e); }
      await sleep(1500);
    } else {
      await common();
      ok('Названия команд сохранились', $('nm1').textContent === 'АЛА-ТОО' && $('nm2').textContent === 'ЫСЫК-КӨЛ', `${$('nm1').textContent} / ${$('nm2').textContent}`);
      ok('Счёт и раунд сохранились', $('pts1').textContent === '3' && $('pts2').textContent === '2' && $('rn').textContent === '5', `${$('pts1').textContent}:${$('pts2').textContent}, раунд ${$('rn').textContent}`);
      ok('Подпись под логотипом сохранилась и показана', $('capM').textContent === 'Самотест macOS' && !$('capM').classList.contains('off'), $('capM').textContent);
      ok('Таймеры обнулены при запуске (как в Windows-версии)', tv(1) === '00:00:000' && tv(2) === '00:00:000');
      key('KeyS');
      await until(() => $('settings').classList.contains('on'), 1500);
      ok('10 песен восстановлены из сохранённой базы', await until(() => $('warn').textContent === 'Все 10 песен на месте', 6000), $('warn').textContent);
      ok('Фоновая музыка восстановлена', $('bgName').textContent === 'Тест фон', $('bgName').textContent);
      ok('Громкость сохранилась', $('vol').value === '55' && $('volO').textContent === '55%', $('volO').textContent);
      closeSettings();
      key('Enter');
      await until(() => on('game'), 2000);
      for (let i = 0; i < 4; i++) key('ArrowLeft');
      ok('← возврат к раунду 1', $('rn').textContent === '1');
      await playTeams('После перезапуска: ');
    }
  } catch (e) {
    ok('Самотест без исключений', false, (e && e.stack) || e);
  }
  ok('Нет ошибок JavaScript', errors.length === 0, errors.join(' | '));
  await send(true);
})();

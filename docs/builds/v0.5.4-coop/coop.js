(() => {
  'use strict';
  const $ = id => document.getElementById(id);
  const canvas = $('canvas');
  const progress = document.querySelector('progress');
  const video = document.querySelector('video');
  const hosted = /^https?:$/.test(location.protocol);
  const invite = location.hash.slice(1);
  if (invite) history.replaceState(null, '', location.pathname + location.search);
  const notice = text => { $('notice').textContent = text; };
  let peer, channel, role, room, output, timer, scanning = false;
  let frame = '', lastPacket = 0, lastView = '', toast = '';
  const validNumbers = (list, size) => Array.isArray(list) && list.length === size &&
    list.every(n => Number.isFinite(n) && Math.abs(n) <= Number.MAX_SAFE_INTEGER);

  // A single ordered channel drops stale packets. Choices are repeated with
  // their offer number until the host acknowledges via its next snapshot.
  const api = window.KittyCoop = {
    mode: 'lobby', inputX: 0, inputY: 0, waiting: false, pauseRequested: false,
    choice: -1, offer: 0, peerChoice: -1, peerOffer: 0,
    ready() {
      $('loading').hidden = true;
      $('home').hidden = false;
      if (invite.startsWith('MK1O')) {
        join();
        $('code').value = invite;
        $('connect').hidden = false;
        $('title').textContent = 'Тебя зовут в игру';
        $('hint').textContent = 'Прими приглашение и отправь свой ответ другу.';
      }
    },
    receive() { const result = frame; frame = ''; return result; },
    move(x, y) { api.send(JSON.stringify([x, y, api.offer, api.choice])); },
    send(data) {
      if (channel?.readyState === 'open' && channel.bufferedAmount < 48000 && data.length <= 60000)
        channel.send(data);
    },
    status(state, score, hp, max, ally, allyMax, seconds, allySeconds, offer) {
      const key = [state, state === 3 ? score : 0, hp, max, ally, allyMax, seconds, allySeconds, offer].join();
      if (key === lastView) return;
      lastView = key;
      if (api.offer !== offer) {
        api.offer = offer;
        api.choice = -1;
        for (const button of document.querySelectorAll('[data-skill]')) button.disabled = false;
      }
      const guest = api.mode === 'guest';
      $('mine').textContent = seconds ? 'Возврат через ' + seconds + ' с' : 'Я ♥ ' + hp + '/' + max;
      $('other').textContent = !allyMax ? '' : 'Друг ' + (allySeconds ? '↻ ' + allySeconds + ' с' : '♥ ' + ally + '/' + allyMax);
      $('lives').hidden = state !== 0;
      $('pause').hidden = guest || state !== 0;
      $('overlay').hidden = state !== 2 && !(guest && state !== 0);
      $('upgrades').hidden = !offer;
      if (state === 2) {
        $('message').textContent = offer ? 'Новый уровень!' : 'Друг выбирает навык';
        $('detail').textContent = offer ? 'Выбери улучшение для своего кота' : 'Скоро продолжим';
      } else if (guest && state !== 0) {
        $('message').textContent = state === 3 ? 'Счёт команды · ' + score : 'Пауза';
        $('detail').textContent = state === 3 ? 'Друг может начать новый забег' : 'Друг открыл настройки';
      }
      toast = seconds ? 'Продержитесь ещё ' + seconds + ' с' : '';
      $('toast').textContent = api.waiting ? 'Ждём напарника…' : toast;
    }
  };
  function receive(event) {
    const data = event.data;
    if (typeof data !== 'string' || data.length > (role === 'host' ? 128 : 60000)) return;
    let packet;
    try { packet = JSON.parse(data); } catch { return; }
    if (role === 'host') {
      if (!validNumbers(packet, 4) || Math.abs(packet[0]) > 1 || Math.abs(packet[1]) > 1 ||
          !Number.isInteger(packet[2]) || !Number.isInteger(packet[3])) return;
      [api.inputX, api.inputY, api.peerOffer, api.peerChoice] = packet;
    } else {
      if (!Array.isArray(packet) || packet.length !== 2 || !validNumbers(packet[0], 19) ||
          !Array.isArray(packet[1]) || packet[1].length > 512 ||
          !packet[1].every(row => validNumbers(row, 9))) return;
      frame = data;
    }
    lastPacket = performance.now();
  }

  function start(mode) {
    clearTimeout(timer);
    stopScan();
    api.mode = mode;
    $('lobby').hidden = true;
    $('play').hidden = false;
    $('play').classList.toggle('guest', mode === 'guest');
    canvas.focus();
    lastPacket = performance.now();
    if (mode === 'solo') return;
    timer = setInterval(() => {
      const silence = performance.now() - lastPacket;
      if (silence > 300) api.inputX = api.inputY = 0;
      api.waiting = silence > 1600;
      $('toast').textContent = api.waiting ? 'Ждём напарника…' : toast;
      if (silence > 30000) end('Напарник не отвечает. Создайте новое приглашение.');
    }, 200);
  }
  function reset() {
    clearTimeout(timer);
    stopScan();
    const old = peer;
    channel = peer = null;
    old?.close();
    output = room = '';
    $('code').value = '';
    $('out').hidden = $('manualCopy').hidden = $('connect').hidden = true;
    $('incoming').hidden = false;
    $('qr').classList.remove('large');
    $('qr').replaceChildren();
    notice('');
  }
  function end(text) {
    reset();
    api.mode = 'closed';
    $('lobby').hidden = false;
    $('home').hidden = $('pair').hidden = $('play').hidden = $('loading').hidden = true;
    $('title').textContent = 'Связь прервалась';
    $('hint').textContent = text;
    $('again').hidden = false;
  }
  function openPeer(internet) {
    const pc = peer = new RTCPeerConnection({
      iceServers: internet ? [{urls:'stun:stun.l.google.com:19302'}] : []
    });
    const wire = channel = pc.createDataChannel('kitty-v1', {
      negotiated: true, id: 0, ordered: true, maxRetransmits: 0
    });
    wire.onmessage = receive;
    wire.onopen = () => { if (pc === peer) start(role); };
    wire.onclose = () => { if (pc === peer) end('Напарник вышел из игры.'); };
    pc.oniceconnectionstatechange = () => {
      if (pc === peer && pc.iceConnectionState === 'failed')
        end('Попробуйте одну сеть Wi-Fi или режим «Разные сети». Некоторые сети блокируют прямое соединение.');
    };
    return pc;
  }

  // Both sides wait for ICE before sharing, so there is no signalling service.
  async function describe(pc, sdp) {
    await pc.setLocalDescription(sdp);
    if (pc.iceGatheringState !== 'complete') await new Promise(resolve => {
      const timeout = setTimeout(resolve, 7000);
      pc.onicegatheringstatechange = () => {
        if (pc.iceGatheringState === 'complete') { clearTimeout(timeout); resolve(); }
      };
    });
    if (pc !== peer) return;
    if (!pc.localDescription.sdp.includes('a=candidate:')) throw Error('no candidate');
    const plain = new TextEncoder().encode(pc.localDescription.sdp);
    const compressed = 'CompressionStream' in window && 'DecompressionStream' in window;
    const bytes = compressed ? new Uint8Array(await new Response(
      new Blob([plain]).stream().pipeThrough(new CompressionStream('deflate'))
    ).arrayBuffer()) : plain;
    const payload = btoa(String.fromCharCode(...bytes)).replaceAll('+','-').replaceAll('/','_').replace(/=+$/, '');
    const type = role === 'host' ? 'O' : 'A';
    const code = 'MK1' + type + (compressed ? 'Z' : 'P') + '.' + room + '.' + payload;
    return role === 'host' && hosted ? location.href.split('#')[0] + '#' + code : code;
  }
  async function decode(text) {
    const match = text.trim().split('#').pop().replace(/\s/g,'').match(/^MK1([OA])([PZ])\.([01][a-f0-9]{16})\.([\w-]{20,16000})$/);
    if (!match || (role === 'host' ? match[1] !== 'A' || match[3] !== room : match[1] !== 'O'))
      throw Error('wrong code');
    const bytes = Uint8Array.from(atob(match[4].replaceAll('-','+').replaceAll('_','/')), c => c.charCodeAt(0));
    let stream = new Blob([bytes]).stream();
    if (match[2] === 'Z') stream = stream.pipeThrough(new DecompressionStream('deflate'));
    const reader = stream.getReader();
    let sdp = '';
    for (;;) {
      const {done,value} = await reader.read();
      if (done) break;
      if (sdp.length + value.length > 16384) { reader.cancel(); throw Error('too large'); }
      sdp += new TextDecoder().decode(value);
    }
    if (!sdp.startsWith('v=0') || !sdp.includes('m=application') || /m=(audio|video)/.test(sdp))
      throw Error('invalid');
    return {sdp, id:match[3]};
  }
  function showOutput(text) {
    output = text;
    $('out').hidden = false;
    $('share').hidden = !navigator.share && !(role === 'host' && hosted);
    $('share').textContent = navigator.share ? 'Отправить' : 'Копировать ссылку';
    $('copy').textContent = 'Копировать код';
    $('manualCopy').value = output.split('#').pop();
    $('manualCopy').hidden = false;
    $('manualCopy').onclick = () => $('manualCopy').select();
    try {
      const qr = qrcode(0, 'L');
      qr.addData(output);
      qr.make();
      $('qr').innerHTML = qr.createSvgTag({cellSize:4, margin:16, scalable:true});
      $('qr').hidden = false;
    } catch { $('qr').hidden = true; }
  }
  function pair(mode) {
    reset();
    role = mode;
    $('home').hidden = true;
    $('pair').hidden = false;
    $('scan').hidden = !navigator.mediaDevices?.getUserMedia;
    $('paste').hidden = !navigator.clipboard?.readText;
    $('incoming').hidden = mode === 'host';
    $('code').placeholder = mode === 'host' ? 'Введи код ответа друга' : 'Введи код или вставь ссылку';
  }
  function join() {
    pair('guest');
    $('title').textContent = 'Войти в игру';
    $('hint').textContent = 'Отсканируй QR друга или вставь приглашение из чата.';
  }
  let step = 0;
  async function create() {
    pair('host');
    const current = ++step;
    $('title').textContent = 'Создаём игру…';
    $('hint').textContent = 'Готовим приглашение для друга';
    try {
      const internet = $('stun').checked;
      room = Number(internet) + Array.from(crypto.getRandomValues(new Uint8Array(8)), n => n.toString(16).padStart(2,'0')).join('');
      const pc = openPeer(internet);
      const link = await describe(pc, await pc.createOffer());
      if (pc !== peer) return;
      showOutput(link);
      $('title').textContent = 'Пригласи друга';
      $('hint').textContent = 'Покажи QR или отправь приглашение. Затем сканируй или вставь ответ друга здесь.';
      $('incoming').hidden = false;
    } catch {
      if (current === step) notice('Не удалось создать приглашение. Проверь сеть и поддержку WebRTC.');
    }
  }
  async function connect() {
    if ($('incoming').hidden || !$('code').value.trim()) return;
    const current = ++step;
    $('incoming').hidden = true;
    notice('Устанавливаем связь…');
    try {
      const {sdp,id} = await decode($('code').value);
      if (current !== step) return;
      if (role === 'host') {
        const pc = peer;
        await pc.setRemoteDescription({type:'answer', sdp});
        if (pc !== peer || api.mode !== 'lobby') return;
        $('out').hidden = true;
        $('title').textContent = 'Соединяемся…';
        $('hint').textContent = 'Оставьте игру открытой на обоих телефонах.';
        notice('');
        timer = setTimeout(() => end('Нет прямого соединения. Попробуйте одну сеть Wi-Fi.'), 30000);
      } else {
        room = id;
        if (id[0] === '1' && !$('stun').checked) {
          $('hint').textContent = 'Друг выбрал разные сети. Для поиска прямого пути используется STUN от Google.';
          $('stun').checked = true;
          $('incoming').hidden = false;
          $('connect').hidden = false;
          notice('Нажми «Подключиться», чтобы продолжить.');
          return;
        }
        const pc = openPeer(id[0] === '1');
        await pc.setRemoteDescription({type:'offer', sdp});
        const answer = await describe(pc, await pc.createAnswer());
        if (pc !== peer) return;
        showOutput(answer);
        $('title').textContent = 'Ответь другу';
        $('hint').textContent = 'Покажи этот QR создателю игры или отправь ему код. После ответа вернись сюда.';
        notice('');
      }
    } catch {
      if (current !== step) return;
      if (role === 'guest') reset();
      $('incoming').hidden = false;
      notice(role === 'host' ? 'Нужен ответ именно на это приглашение.' : 'Не удалось прочитать приглашение. Проверь код и сеть.');
    }
  }

  function stopScan() {
    scanning = false;
    $('scanner').hidden = true;
    video.srcObject?.getTracks().forEach(t => t.stop());
    video.srcObject = null;
  }
  async function scan() {
    scanning = true;
    $('scanner').hidden = false;
    try {
      const media = await navigator.mediaDevices.getUserMedia({video:{facingMode:'environment', width:{ideal:1280}}, audio:false});
      if (!scanning) { media.getTracks().forEach(t => t.stop()); return; }
      video.srcObject = media;
      await video.play();
      const surface = document.createElement('canvas');
      const ctx = surface.getContext('2d',{willReadFrequently:true});
      const size = surface.width = surface.height = Math.min(800, video.videoWidth, video.videoHeight);
      const side = Math.min(video.videoWidth, video.videoHeight);
      while (scanning && media === video.srcObject) {
        ctx.drawImage(video,(video.videoWidth-side)/2,(video.videoHeight-side)/2,side,side,0,0,size,size);
        const code = jsQR(ctx.getImageData(0,0,size,size).data,size,size,{inversionAttempts:'dontInvert'});
        if (code) { stopScan(); $('code').value = code.data; return connect(); }
        await new Promise(resolve => setTimeout(resolve, 140));
      }
    } catch {
      stopScan();
      notice('Камера недоступна. Вставь код из чата.');
    }
  }
  $('copy').onclick = async () => {
    $('manualCopy').value = output.split('#').pop();
    try { await navigator.clipboard.writeText($('manualCopy').value); notice('Код скопирован'); }
    catch { $('manualCopy').hidden = false; $('manualCopy').select(); notice('Скопируй выделенный код'); }
  };
  $('share').onclick = async () => {
    if (!navigator.share) {
      try { await navigator.clipboard.writeText(output); notice('Ссылка скопирована'); }
      catch { $('manualCopy').value = output; $('manualCopy').select(); notice('Скопируй выделенную ссылку'); }
      return;
    }
    try { await navigator.share(role === 'host' && hosted ? {url:output} : {text:output}); }
    catch (e) { if (e.name !== 'AbortError') $('copy').click(); }
  };
  $('paste').onclick = async () => {
    try { $('code').value = await navigator.clipboard.readText(); connect(); }
    catch { $('code').focus(); notice('Удерживай поле и выбери «Вставить».'); }
  };
  $('code').oninput = () => { $('connect').hidden = !$('code').value.trim(); };
  $('code').onpaste = () => setTimeout(connect, 0);
  $('qr').onclick = () => $('qr').classList.toggle('large');
  $('create').onclick = create;
  $('join').onclick = join;
  $('connect').onclick = connect;
  $('scan').onclick = scan;
  $('stopScan').onclick = stopScan;
  $('solo').onclick = () => start('solo');
  $('pause').onclick = () => { api.pauseRequested = true; canvas.focus(); };
  $('again').onclick = () => location.reload();
  $('back').onclick = () => {
    ++step;
    reset();
    $('pair').hidden = true;
    $('home').hidden = false;
    $('title').textContent = 'Коты вдвоём';
    $('hint').textContent = 'Веди пальцем по нижней части экрана. Кот стреляет сам.';
  };
  for (const button of document.querySelectorAll('[data-skill]')) {
    button.onclick = () => {
      if (!api.offer || api.choice !== -1) return;
      api.choice = Number(button.dataset.skill);
      for (const item of document.querySelectorAll('[data-skill]')) item.disabled = true;
      canvas.focus();
    };
  }
  document.addEventListener('visibilitychange', () => { if (document.hidden && scanning) stopScan(); });
  window.addEventListener('pagehide', () => { stopScan(); peer?.close(); });
  canvas.oncontextmenu = event => event.preventDefault();
  new Engine({executable:'index',canvasResizePolicy:2,focusCanvas:false}).startGame({
    onProgress(done,total) { if (total > 0) progress.value = done / total; }
  }).catch(error => {
    $('loading').hidden = true;
    notice('Не удалось запустить игру. Открой в браузере с WebGL 2.');
    console.error(error);
  });
})();

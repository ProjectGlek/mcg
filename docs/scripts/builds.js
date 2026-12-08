(() => {
  const catalogURL = new URL('builds/manifest.json', document.baseURI);
  const dates = new Intl.DateTimeFormat('ru', {
    day: 'numeric', month: 'short', year: 'numeric', timeZone: 'UTC',
  });
  let closePlayer;

  function updateSidebar(vm) {
    const sidebar = document.querySelector('.sidebar');
    if (!sidebar) return;
    let footer = sidebar.querySelector('.sidebar-builds');
    if (!footer) {
      footer = document.createElement('nav');
      footer.className = 'sidebar-builds';
      footer.setAttribute('aria-label', 'Билды игры');
      footer.innerHTML = '<a><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M7.6 6.5h8.8c2.7 0 3.7 2.2 4.3 5.2l.7 3.5c.7 3.4-1.5 4.6-3.6 2.8l-3-2.5H9.2L6.2 18c-2.1 1.8-4.3.6-3.6-2.8l.7-3.5c.6-3 1.6-5.2 4.3-5.2z"/><path d="M7.8 9v4m-2-2h4m5.6-.7h.1m2 2h.1"/></svg>Билды</a>';
      sidebar.append(footer);
    }
    const link = footer.firstElementChild;
    link.href = vm.router.toURL('/pages/builds');
    if (/^\/pages\/builds(?:\.md)?\/?$/.test(vm.route.path)) link.setAttribute('aria-current', 'page');
    else link.removeAttribute('aria-current');
  }

  function playBuild({ version, folder }, trigger) {
    if (closePlayer) return;
    const dialog = document.createElement('dialog');
    dialog.className = 'build-player';
    dialog.setAttribute('aria-label', 'Magic Kitty Survivor ' + version);
    dialog.innerHTML = '<div class="build-stage"><iframe allow="fullscreen; autoplay; gamepad" allowfullscreen></iframe><button class="build-back" type="button">← К билдам</button></div>';
    const stage = dialog.firstElementChild;
    const frame = stage.querySelector('iframe');
    frame.title = 'Игра ' + version;
    document.body.append(dialog);
    dialog.showModal();
    let enteredFullscreen = false;
    function onFullscreenChange() {
      if ((document.fullscreenElement || document.webkitFullscreenElement) === stage) enteredFullscreen = true;
      else if (enteredFullscreen) close();
    }
    function close() {
      if (!dialog.isConnected) return;
      document.removeEventListener('fullscreenchange', onFullscreenChange);
      document.removeEventListener('webkitfullscreenchange', onFullscreenChange);
      dialog.close();
      dialog.remove();
      closePlayer = undefined;
      if (trigger.isConnected) trigger.focus({ preventScroll: true });
    }
    closePlayer = close;
    stage.querySelector('button').addEventListener('click', close);
    dialog.addEventListener('cancel', event => { event.preventDefault(); close(); });
    document.addEventListener('fullscreenchange', onFullscreenChange);
    document.addEventListener('webkitfullscreenchange', onFullscreenChange);
    // Ask while the Play click still has user activation. The modal fills the
    // viewport on browsers where native fullscreen is unavailable or declined.
    const request = stage.requestFullscreen || stage.webkitRequestFullscreen;
    try { request?.call(stage)?.catch(() => {}); } catch { /* The modal is already open. */ }
    frame.src = new URL(encodeURIComponent(folder) + '/index.html', catalogURL).href;
    frame.focus();
  }

  function makeRow(build, newest) {
    const row = document.createElement('label');
    row.className = 'build-row';
    row.classList.toggle('build-row-current', newest);
    const choice = document.createElement('span');
    choice.className = 'build-choice';
    const radio = document.createElement('input');
    radio.type = 'radio';
    radio.name = 'build';
    radio.value = build.folder;
    radio.setAttribute('aria-label', newest ? `${build.version}, актуальный билд` : build.version);
    radio.checked = newest;
    const version = document.createElement('strong');
    version.textContent = build.version;
    choice.append(radio, version);
    if (newest) {
      const badge = document.createElement('span');
      badge.className = 'build-current-badge';
      badge.textContent = 'Актуальный';
      choice.append(badge);
    }
    const info = document.createElement('span');
    info.className = 'build-info';
    info.textContent = build.info || '—';
    const date = document.createElement('time');
    date.dateTime = build.date;
    date.textContent = dates.format(new Date(build.date + 'T00:00:00Z'));
    row.append(choice, info, date);
    return row;
  }

  function showCatalog(root) {
    const status = root.querySelector('.build-status');
    const retry = root.querySelector('.build-retry');
    const form = root.querySelector('form');
    const button = form.querySelector('button');
    const byFolder = new Map();
    const selectedBuild = () => byFolder.get(form.elements.build.value);
    function select() {
      button.querySelector('[data-play-label]').textContent = 'Играть в ' + selectedBuild().version;
    }
    async function load() {
      retry.hidden = true;
      status.textContent = 'Загружаем список билдов…';
      try {
        const response = await fetch(catalogURL, { cache: 'no-cache' });
        if (!response.ok) throw new Error('HTTP ' + response.status);
        const builds = await response.json();
        if (!Array.isArray(builds)) throw new Error('Invalid build list');
        if (!root.isConnected) return;
        if (!builds.length) {
          status.textContent = 'Опубликованных билдов пока нет.';
          return;
        }
        builds.forEach(build => byFolder.set(build.folder, build));
        form.querySelector('fieldset').replaceChildren(...builds.map((build, index) => makeRow(build, index === 0)));
        select();
        status.hidden = true;
        form.hidden = false;
      } catch {
        status.textContent = 'Не удалось загрузить список билдов.';
        retry.hidden = false;
      }
    }
    form.addEventListener('change', select);
    form.addEventListener('submit', event => {
      event.preventDefault();
      playBuild(selectedBuild(), button);
    });
    retry.addEventListener('click', load);
    load();
  }

  function buildsPlugin(hook, vm) {
    hook.mounted(() => updateSidebar(vm));
    hook.beforeEach(content => { closePlayer?.(); return content; });
    hook.doneEach(() => {
      updateSidebar(vm);
      const root = document.querySelector('.markdown-section .build-catalog');
      if (root && !root.dataset.mounted) {
        root.dataset.mounted = 'true';
        showCatalog(root);
      }
    });
  }
  window.$docsify.plugins = [buildsPlugin, ...(window.$docsify.plugins || [])];
})();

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

  function makeRow(root, build, current = false) {
    const row = root.querySelector('.build-row-template').content.firstElementChild.cloneNode(true);
    const version = row.querySelector('strong');
    version.textContent = build.version;
    if (current) {
      row.classList.add('build-current');
      const badge = document.createElement('span');
      badge.className = 'build-badge';
      badge.textContent = 'Актуальный';
      version.after(badge);
    }
    const date = row.querySelector('time');
    date.dateTime = build.date;
    date.textContent = dates.format(new Date(build.date + 'T00:00:00Z'));
    row.querySelector('.build-info').textContent = build.info;
    const play = row.querySelector('.build-play');
    play.setAttribute('aria-label', 'Играть в ' + build.version);
    play.addEventListener('click', () => playBuild(build, play));
    return row;
  }

  function makePanel(root, tab, builds, currentStable) {
    const panel = document.createElement('div');
    panel.id = 'builds-' + tab.dataset.type;
    panel.setAttribute('role', 'tabpanel');
    panel.setAttribute('aria-labelledby', tab.id);
    tab.setAttribute('aria-controls', panel.id);
    const active = builds.filter(build => !build.archived);
    const archived = builds.filter(build => build.archived);
    tab.querySelector('.build-count').textContent = active.length;
    if (active.length) {
      active.forEach(build => panel.append(makeRow(root, build, build === currentStable)));
    } else {
      panel.tabIndex = 0;
      const empty = document.createElement('div');
      empty.className = 'build-empty';
      empty.textContent = archived.length ? 'Все билды в архиве.' : 'В этой вкладке пока нет билдов.';
      panel.append(empty);
    }
    if (archived.length) {
      const archive = root.querySelector('.build-archive-template').content.firstElementChild.cloneNode(true);
      archive.querySelector('.build-count').textContent = archived.length;
      archived.forEach(build => archive.append(makeRow(root, build)));
      panel.append(archive);
    }
    return panel;
  }

  function renderCatalog(root, builds) {
    const picker = root.querySelector('.build-picker');
    const tabs = [...picker.querySelectorAll('[role="tab"]')];
    const groups = {
      stable: builds.filter(build => (build.type || 'stable') === 'stable'),
      test: builds.filter(build => build.type === 'test' || build.type === 'experiment'),
      all: builds,
    };
    const currentStable = groups.stable.find(build => !build.archived);
    const panels = tabs.map(tab => makePanel(root, tab, groups[tab.dataset.type], currentStable));
    picker.append(...panels);

    function select(index) {
      tabs.forEach((tab, i) => {
        tab.setAttribute('aria-selected', i === index);
        tab.tabIndex = i === index ? 0 : -1;
        panels[i].hidden = i !== index;
      });
    }

    tabs.forEach((tab, index) => {
      tab.addEventListener('click', () => select(index));
      tab.addEventListener('keydown', event => {
        const next = {
          ArrowLeft: (index + tabs.length - 1) % tabs.length,
          ArrowRight: (index + 1) % tabs.length,
          Home: 0,
          End: tabs.length - 1,
        }[event.key];
        if (next === undefined) return;
        event.preventDefault();
        select(next);
        tabs[next].focus();
      });
    });
    select(0);
    picker.hidden = false;
  }

  function showCatalog(root) {
    const status = root.querySelector('.build-status');
    const retry = root.querySelector('.build-retry');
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
        renderCatalog(root, builds);
        status.hidden = true;
      } catch {
        status.textContent = 'Не удалось загрузить список билдов.';
        retry.hidden = false;
      }
    }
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

(() => {
  const showcase = document.querySelector('.showcase');
  const previewToggle = showcase.querySelector('.showcase-toggle');
  const wallpaperToggle = showcase.querySelector('.wallpaper-toggle');
  const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');
  const narrowShowcase = matchMedia('(max-width: 620px)');
  const panelTemplate = document.querySelector('#demo-panel-template');
  const rowTemplate = document.querySelector('#demo-row-template');
  const sampleServers = [
    { name: 'storefront', process: 'node', pid: 4182, port: 5173, tags: ['vite', 'frontend'], command: 'npm run dev' },
    { name: 'api-gateway', process: 'node', pid: 4251, port: 3000, tags: ['api', 'development'], command: 'node server.js' },
    { name: 'docs-preview', process: 'python3', pid: 4330, port: 8000, tags: ['preview'], command: 'python3 -m http.server 8000' },
    { name: 'postgres', process: '', pid: 511, port: 5432, tags: [], command: 'postgres' },
  ];
  const dateFormat = new Intl.DateTimeFormat([], {hour: '2-digit', minute: '2-digit'});
  const windows = ['light', 'dark'].map(theme => createWindow(theme));

  function availableWindows() {
    if (!narrowShowcase.matches) return windows;
    const activeId = `showcase-${document.documentElement.dataset.theme}`;
    return windows.filter(preview => preview.id === activeId);
  }

  function updateVisibility() {
    const available = availableWindows();
    previewToggle.setAttribute('aria-expanded', String(available.some(preview => !preview.hidden)));
    previewToggle.setAttribute('aria-controls', available.map(preview => preview.id).join(' '));
  }

  previewToggle.addEventListener('click', () => {
    const available = availableWindows();
    const reveal = available.some(preview => preview.hidden);
    for (const preview of available) preview.hidden = !reveal;
    updateVisibility();
  });
  narrowShowcase.addEventListener('change', updateVisibility);
  new MutationObserver(updateVisibility).observe(document.documentElement, {attributeFilter: ['data-theme']});
  updateVisibility();

  function createWindow(theme) {
    const screenshot = showcase.querySelector(`#showcase-${theme}`);
    const window = document.createElement('div');
    window.id = screenshot.id;
    window.className = `${screenshot.className} demo-window`;
    const panel = panelTemplate.content.firstElementChild.cloneNode(true);
    window.append(panel);
    const find = selector => panel.querySelector(selector);
    const search = find('input[type="search"]');
    const servers = find('.demo-servers');
    const settings = find('.demo-settings');
    const settingsButton = find('.demo-settings-toggle');
    const serversTab = find('.demo-tab');
    const scrollRegion = find('.demo-list');
    const rows = find('.demo-rows');
    const empty = find('.demo-empty');
    const count = find('.demo-count');
    const time = find('.demo-time');
    const announcement = find('.demo-announcement');
    const appearance = find('[name="appearance"]');
    const interval = find('[name="interval"]');
    const pids = find('[name="show-pids"]');
    const records = sampleServers.map(server => ({ ...server, originalName: server.name }));
    let expanded = null;
    let timer;

    function setTheme(theme) {
      panel.dataset.demoTheme = theme;
      panel.setAttribute('aria-label', `Runs ${theme} demo`);
    }

    function announce(message) { announcement.textContent = message; }
    function refresh() { time.textContent = dateFormat.format(new Date()); }

    function scheduleRefresh() {
      clearInterval(timer);
      if (Number(interval.value)) timer = setInterval(() => {
        if (!window.hidden) refresh();
      }, Number(interval.value) * 1000);
    }

    function setSettings(open) {
      settings.hidden = !open;
      servers.hidden = open;
      settingsButton.setAttribute('aria-pressed', String(open));
      if (open) serversTab.removeAttribute('aria-current');
      else serversTab.setAttribute('aria-current', 'page');
    }

    function updateList() {
      const term = search.value.trim().toLowerCase();
      let visible = 0;
      for (const server of records) {
        const searchable = [server.name, server.originalName, server.process, server.pid, server.port, ...server.tags];
        server.row.hidden = server.stopped || !searchable.join(' ').toLowerCase().includes(term);
        if (!server.row.hidden) visible++;
      }
      count.textContent = `${visible} ${visible === 1 ? 'server' : 'servers'}`;
      empty.textContent = term ? 'No matching servers.' : 'No demo servers running. Refresh to restore them.';
      empty.hidden = visible !== 0;
    }

    for (const server of records) {
      const row = rowTemplate.content.firstElementChild.cloneNode(true);
      server.row = row;
      const item = selector => row.querySelector(selector);
      const button = item('.demo-row-toggle');
      const addressButton = item('.demo-open');
      const detail = item('.demo-detail');
      const edit = item('.demo-edit-form');
      const confirm = item('.demo-confirm');
      const url = `http://localhost:${server.port}`;
      detail.id = `${window.id}-${server.port}-details`;
      button.setAttribute('aria-controls', detail.id);
      item('.demo-folder').textContent = `~/Projects/${server.originalName}`;
      item('.demo-command').textContent = server.command;
      item('.demo-address').textContent = url;
      item('.demo-port').textContent = `:${server.port}`;

      function updateIdentity() {
        item('.demo-name').textContent = server.name;
        const metadata = [server.process, pids.checked ? `PID ${server.pid}` : ''].filter(Boolean).join(' · ');
        item('.demo-metadata').textContent = metadata;
        item('.demo-metadata').hidden = !metadata;
        item('.demo-tags').replaceChildren(...server.tags.map(tag => {
          const element = document.createElement('span');
          element.textContent = tag;
          return element;
        }));
        item('.demo-tags').hidden = server.tags.length === 0;
        addressButton.setAttribute('aria-label', `Show address for ${server.name}`);
        addressButton.title = `Show ${url}`;
      }

      function toggleDetail(open) {
        if (open && expanded && expanded !== toggleDetail) expanded(false);
        detail.hidden = !open;
        button.setAttribute('aria-expanded', String(open));
        if (open) expanded = toggleDetail;
        else {
          edit.hidden = true;
          confirm.hidden = true;
          item('.demo-copy').textContent = 'Copy address';
          if (expanded === toggleDetail) expanded = null;
        }
      }

      button.onclick = () => toggleDetail(detail.hidden);
      addressButton.onclick = () => {
        toggleDetail(true);
        const copyButton = item('.demo-copy');
        copyButton.focus({preventScroll: true});
        const region = scrollRegion.getBoundingClientRect();
        const target = copyButton.getBoundingClientRect();
        if (target.bottom > region.bottom) scrollRegion.scrollTop += target.bottom - region.bottom + 5;
      };
      item('.demo-copy').onclick = async () => {
        try {
          await navigator.clipboard.writeText(url);
          item('.demo-copy').textContent = 'Copied';
          announce('Address copied.');
        } catch {
          const selection = getSelection();
          const range = document.createRange();
          range.selectNodeContents(item('.demo-address'));
          selection.removeAllRanges();
          selection.addRange(range);
          announce('Address selected. Use your keyboard to copy it.');
        }
      };
      item('.demo-edit').onclick = () => {
        confirm.hidden = true;
        edit.elements['server-name'].value = server.name;
        edit.elements['server-tags'].value = server.tags.join(', ');
        edit.hidden = false;
        edit.elements['server-name'].focus();
      };
      item('.demo-cancel-edit').onclick = () => {
        edit.hidden = true;
        item('.demo-edit').focus();
      };
      edit.onsubmit = event => {
        event.preventDefault();
        server.name = edit.elements['server-name'].value.trim() || server.originalName;
        server.tags = edit.elements['server-tags'].value.split(',').map(tag => tag.trim()).filter(Boolean);
        edit.hidden = true;
        updateIdentity();
        updateList();
        if (row.hidden) search.focus();
        else item('.demo-edit').focus();
        announce('Server details saved.');
      };
      item('.demo-stop').onclick = () => {
        edit.hidden = true;
        confirm.hidden = false;
        item('.demo-confirm-stop').focus();
      };
      item('.demo-cancel-stop').onclick = () => {
        confirm.hidden = true;
        item('.demo-stop').focus();
      };
      item('.demo-confirm-stop').onclick = () => {
        server.stopped = true;
        toggleDetail(false);
        updateList();
        search.focus();
        announce(`${server.name} stopped in this demo.`);
      };
      pids.addEventListener('change', updateIdentity);
      updateIdentity();
      rows.append(row);
    }

    search.addEventListener('input', updateList);
    appearance.value = theme;
    appearance.onchange = () => setTheme(appearance.value);
    interval.onchange = scheduleRefresh;
    settingsButton.onclick = () => {
      const open = settings.hidden;
      setSettings(open);
      if (open) appearance.focus();
      else settingsButton.focus();
    };
    serversTab.onclick = () => { setSettings(false); search.focus(); };
    find('.demo-refresh').onclick = () => {
      for (const server of records) server.stopped = false;
      updateList();
      refresh();
      announce('Demo servers refreshed.');
    };
    find('.demo-quit').onclick = () => {
      window.hidden = true;
      updateVisibility();
      previewToggle.focus({preventScroll: true});
    };
    panel.addEventListener('keydown', event => {
      if (event.key !== 'Escape') return;
      if (!settings.hidden) { setSettings(false); settingsButton.focus(); }
      else if (expanded) { expanded(false); search.focus(); }
    });
    setTheme(theme);
    setSettings(false);
    updateList();
    scheduleRefresh();
    screenshot.replaceWith(window);
    return window;
  }

  const canvas = showcase.querySelector('.showcase-waves');
  const context = canvas.getContext('2d');
  if (!context) return;
  canvas.hidden = false;
  showcase.dataset.waveRenderer = '';

  // Coordinates use proportions so each continuous curve reaches both sides on any screen.
  const waves = [
    { start: .45, colors: ['#9eae9f', '#9bae9e'], curves: [[.13,.22,.18,.26,.30,.39], [.48,.65,.55,.22,.68,.23], [.81,.21,.86,.52,1,.32]] },
    { start: .57, colors: ['#7c9b92', '#5d7e74'], curves: [[.15,.45,.18,.53,.32,.62], [.49,.77,.58,.36,.67,.39], [.79,.40,.88,.76,1,.50]] },
    { start: .70, colors: ['#67877a', '#5e8075'], curves: [[.15,.56,.19,.65,.35,.70], [.53,.79,.60,.52,.74,.59], [.83,.64,.92,.68,1,.62]] },
    { start: .79, colors: ['#486c63', '#264740'], curves: [[.15,.61,.28,.86,.40,.91], [.53,.95,.60,.70,.75,.75], [.86,.78,.91,.82,1,.77]] },
  ];
  let frame;
  let previousTime;
  let elapsed = 0;
  let lastPaint = 0;

  function drawWaves() {
    const {width, height} = canvas;
    const phase = (elapsed % 20000) / 20000 * Math.PI * 2;
    context.clearRect(0, 0, width, height);
    waves.forEach((wave, layer) => {
      const crest = (x, y) => (y + (.022 + layer * .007) * Math.sin(x * 7 - phase * (layer < 2 ? 1 : 2) + layer)) * height;
      const fill = context.createLinearGradient(0, wave.start * height, width, height * .94);
      fill.addColorStop(0, wave.colors[0]);
      fill.addColorStop(1, wave.colors[1]);
      context.beginPath();
      context.moveTo(0, crest(0, wave.start));
      for (const [x1, y1, x2, y2, x, y] of wave.curves) {
        context.bezierCurveTo(x1 * width, crest(x1, y1), x2 * width, crest(x2, y2), x * width, crest(x, y));
      }
      context.lineTo(width, height);
      context.lineTo(0, height);
      context.closePath();
      context.fillStyle = fill;
      context.fill();
    });
  }

  function resizeWaves() {
    const scale = Math.min(devicePixelRatio, 2);
    canvas.width = Math.round(canvas.clientWidth * scale);
    canvas.height = Math.round(canvas.clientHeight * scale);
    drawWaves();
  }

  function animate(timestamp) {
    elapsed += previousTime === undefined ? 0 : timestamp - previousTime;
    previousTime = timestamp;
    if (timestamp - lastPaint >= 30) {
      drawWaves();
      lastPaint = timestamp;
    }
    frame = requestAnimationFrame(animate);
  }

  function setWallpaperMoving(moving) {
    cancelAnimationFrame(frame);
    previousTime = undefined;
    showcase.dataset.wallpaperMotion = moving ? 'playing' : 'paused';
    const label = moving ? 'Pause background animation' : 'Play background animation';
    wallpaperToggle.setAttribute('aria-label', label);
    wallpaperToggle.title = label;
    if (moving) frame = requestAnimationFrame(animate);
  }

  new ResizeObserver(resizeWaves).observe(showcase);
  setWallpaperMoving(!reducedMotion.matches);
  wallpaperToggle.hidden = false;
  wallpaperToggle.onclick = () => setWallpaperMoving(showcase.dataset.wallpaperMotion === 'paused');
  reducedMotion.addEventListener('change', event => setWallpaperMoving(!event.matches));
})();

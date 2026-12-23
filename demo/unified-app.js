// Unified demo shell: one engine instance, one render loop, six lazy panels.
(function () {
  'use strict';

  window.__pfUnifiedStarted = true;

  const PFBoot = window.PFBoot;
  const panelKeys = ['labs', 'dsl', 'showcase', 'art', 'creatures', 'vfx'];
  const readyFlags = { labs: '__pf_ready', dsl: '__pf_dsl_ready', showcase: '__pf_showcase_ready', art: '__pf_art_ready', creatures: '__pf_creature_ready', vfx: '__pf_vfx_ready' };
  const labels = { labs: '引擎 Labs', dsl: '.pxs DSL 展厅', showcase: '原生 3D 样例', art: 'Indexed Art', creatures: 'Creature Foundry', vfx: 'VFX Foundry' };
  const allCanvases = Array.from(document.querySelectorAll('canvas'));
  const boot = PFBoot.createPageBoot({
    canvases: allCanvases,
    readyFlag: '__pf_app_ready',
    errorFlag: '__pf_demo_error',
    watchdogMs: 8000,
    httpHint: '请使用本地 HTTP 服务打开本页：在引擎仓库根目录执行 `python3 -m http.server 8898`，然后访问 http://127.0.0.1:8898/demo/index.html（不要用 file:// 或预览容器打开）。',
  });
  PFBoot.installErrorHandlers(boot, { readyFlag: '__pf_app_ready' });

  for (const key of panelKeys) window[readyFlags[key]] = false;

  function nativePanel(key, names, renderName) {
    const views = names.map((name) => ({
      name,
      canvas: document.getElementById(name),
      frame: document.getElementById(name + '-frame'),
      ctx: null,
    }));
    return {
      key,
      root: document.getElementById('panel-' + key),
      views,
      count: names.length,
      ready: false,
      loading: null,
      error: '',
      time: 0,
      lastFrame: null,
      init(pf) {
        for (const view of views) {
          const size = pf.size(view.name);
          view.canvas.width = size.width;
          view.canvas.height = size.height;
          view.ctx = view.canvas.getContext('2d', { alpha: false });
          if (!view.ctx) throw new Error('无法创建画布上下文：' + view.name);
          view.ctx.imageSmoothingEnabled = false;
        }
        window[readyFlags[key]] = true;
      },
      paint(pf, now) {
        pf[renderName](now);
        for (const view of views) view.ctx.putImageData(pf.imageData(view.name), 0, 0);
      },
      fit() {
        for (const view of views) PFBoot.fitCanvas(view.canvas);
      },
    };
  }

  const panels = {
    labs: nativePanel('labs', [
      'scene', 'lab', 'tokens', 'forge', 'rig', 'blend', 'pattern', 'snapshot', 'timeline',
      'math', 'field', 'warp', 'curve', 'sdf', 'pbr', 'transmittance', 'fourier', 'grammar',
      'grid', 'geometry', 'flame', 'hq',
    ], 'render'),
    showcase: nativePanel('showcase', [
      'studio', 'gallery', 'orrery', 'physics', 'atmosphere', 'solar', 'city', 'blackhole',
    ], 'renderShowcase'),
    dsl: {
      key: 'dsl',
      root: document.getElementById('panel-dsl'),
      count: 17,
      ready: false,
      loading: null,
      error: '',
      time: 0,
      lastFrame: null,
      init(pf) {
        return window.PFDslApp.init(pf, {
          onProgress(loaded, total) {
            if (activeKey === 'dsl') PFBoot.setStatus('loading', `正在加载 DSL 场景（${loaded} / ${total}）…`);
          },
          onFailure(def, message) {
            if (activeKey !== 'dsl') return;
            PFBoot.markFrameFailed(def.canvas, message);
            PFBoot.setStatus('error', message);
          },
          onComplete(result) {
            if (!result.ready) panels.dsl.error = window.PFDslApp.failureSummary();
          },
        });
      },
      paint(pf, now) {
        window.PFDslApp.paint(pf, now);
      },
      fit() {
        window.PFDslApp.fit();
      },
    },
    art: {
      key: 'art',
      root: document.getElementById('panel-art'),
      count: 9,
      ready: false,
      loading: null,
      error: '',
      time: 0,
      lastFrame: null,
      init(pf) {
        return window.PFArtApp.init(pf).then(function () {
          if (window.PFArtApp.failureCount > 0) {
            panels.art.error = window.PFArtApp.failureSummary();
          }
        });
      },
      paint(pf, now) {
        window.PFArtApp.paint(now);
      },
      fit() {
        window.PFArtApp.fit();
      },
    },
    creatures: {
      key: 'creatures',
      root: document.getElementById('panel-creatures'),
      count: 6,
      ready: false,
      loading: null,
      error: '',
      time: 0,
      lastFrame: null,
      init(pf) {
        return window.PFCreatureApp.init(pf).then(function () {
          if (window.PFCreatureApp.failureCount > 0) {
            panels.creatures.error = window.PFCreatureApp.failureSummary();
          }
        });
      },
      paint(pf, now) {
        window.PFCreatureApp.paint(now);
      },
      fit() {
        window.PFCreatureApp.fit();
      },
    },
    vfx: {
      key: 'vfx',
      root: document.getElementById('panel-vfx'),
      count: 2,
      ready: false,
      loading: null,
      error: '',
      time: 0,
      lastFrame: null,
      init(pf) {
        return window.PFVfxApp.init(pf).then(function () {
          if (window.PFVfxApp.failureCount > 0) {
            panels.vfx.error = window.PFVfxApp.failureSummary();
          }
        });
      },
      paint(pf, now) {
        window.PFVfxApp.paint(now);
      },
      fit() {
        window.PFVfxApp.fit();
      },
    },
  };

  let activeKey = 'labs';
  let activationToken = 0;
  let engine = null;
  let enginePromise = null;
  let engineAbort = null;
  let rafId = 0;
  let fatal = false;
  const watchdog = PFBoot.createWatchdog();

  function readHash() {
    const key = location.hash.replace(/^#/, '');
    return panelKeys.includes(key) ? key : 'labs';
  }

  function markPanelFailed(panel, message) {
    const canvases = panel.root ? panel.root.querySelectorAll('canvas') : [];
    for (const canvas of canvases) PFBoot.markFrameFailed(canvas, message);
  }

  function showPanelState(panel) {
    if (activeKey !== panel.key || fatal) return;
    if (panel.error) {
      PFBoot.setStatus('error', panel.error);
      return;
    }
    const count = panel.count;
    PFBoot.setStatus('ready', `${labels[panel.key]}：${count} / ${count} 个画布已就绪。`);
  }

  function failPanel(panel, err) {
    const reason = err && err.message ? err.message : String(err);
    panel.error = reason;
    panel.ready = false;
    window[readyFlags[panel.key]] = false;
    if (activeKey === panel.key) {
      watchdog.cancel();
      markPanelFailed(panel, reason);
      PFBoot.setStatus('error', labels[panel.key] + ' 加载失败：' + reason + '\n' + boot.HTTP_HINT);
    }
  }

  function fatalError(err) {
    if (fatal) return;
    fatal = true;
    watchdog.cancel();
    if (engineAbort) engineAbort.abort();
    stopLoop();
    const reason = err && err.message ? err.message : String(err);
    const text = '引擎或资源加载失败：' + reason + '\n' + boot.HTTP_HINT;
    window.__pf_demo_error = text;
    PFBoot.setStatus('error', text);
    for (const canvas of allCanvases) PFBoot.markFrameFailed(canvas, reason);
  }

  function ensureEngine() {
    if (engine) return Promise.resolve(engine);
    if (!enginePromise) {
      engineAbort = new AbortController();
      watchdog.arm(8000, function () {
        fatalError(new Error('页面加载超时（超过 8 秒）：引擎或 WASM 未完成加载。'));
      });
      enginePromise = PFBoot.loadEngine({ signal: engineAbort.signal }).then(function (pf) {
        engine = pf;
        watchdog.cancel();
        return pf;
      }, function (err) {
        if (!fatal) fatalError(err);
        throw err;
      });
    }
    return enginePromise;
  }

  function startPanelInit(panel, pf) {
    if (panel.ready) return Promise.resolve(true);
    if (panel.loading) return panel.loading;
    panel.error = '';
    watchdog.arm(8000, function () {
      failPanel(panel, new Error(labels[panel.key] + ' 加载超时（超过 8 秒）。'));
    });
    panel.loading = Promise.resolve()
      .then(function () { return panel.init(pf); })
      .then(function () {
        if (panel.key === 'dsl' && window.PFDslApp.failureCount > 0) {
          panel.error = window.PFDslApp.failureSummary();
        }
        if (panel.key === 'art' && window.PFArtApp.failureCount > 0) {
          panel.error = window.PFArtApp.failureSummary();
        }
        if (panel.key === 'creatures' && window.PFCreatureApp.failureCount > 0) {
          panel.error = window.PFCreatureApp.failureSummary();
        }
        panel.ready = true;
        panel.loading = null;
        if (activeKey === panel.key) watchdog.cancel();
        return true;
      }, function (err) {
        panel.loading = null;
        failPanel(panel, err);
        return false;
      });
    return panel.loading;
  }

  function paintActive() {
    if (fatal || document.hidden || !engine) return;
    const panel = panels[activeKey];
    if (!panel || !panel.ready) return;
    const now = performance.now();
    const delta = panel.lastFrame === null ? 0 : Math.min(100, now - panel.lastFrame);
    panel.lastFrame = now;
    panel.time += delta;
    try {
      panel.paint(engine, panel.time);
    } catch (err) {
      failPanel(panel, err);
    }
  }

  function frame() {
    rafId = requestAnimationFrame(frame);
    paintActive();
  }

  function startLoop() {
    if (!rafId) rafId = requestAnimationFrame(frame);
  }

  function stopLoop() {
    if (rafId) cancelAnimationFrame(rafId);
    rafId = 0;
  }

  function activate(key) {
    activeKey = panelKeys.includes(key) ? key : 'labs';
    activationToken += 1;
    const token = activationToken;
    for (const panelKey of panelKeys) {
      const panel = panels[panelKey];
      panel.root.hidden = panelKey !== activeKey;
      if (panelKey !== activeKey) panel.lastFrame = null;
      const link = document.getElementById('tab-' + panelKey);
      if (link) {
        link.classList.toggle('active', panelKey === activeKey);
        link.setAttribute('aria-selected', panelKey === activeKey ? 'true' : 'false');
      }
    }
    const panel = panels[activeKey];
    window.__pf_app_ready = false;
    panel.fit();
    if (fatal) return;
    if (panel.ready) {
      window.__pf_app_ready = true;
      showPanelState(panel);
      paintActive();
      startLoop();
      return;
    }
    PFBoot.setStatus('loading', '正在加载 ' + labels[activeKey] + '…');
    ensureEngine().then(function (pf) {
      if (token !== activationToken || fatal) return;
      return startPanelInit(panel, pf);
    }).then(function (ok) {
      if (token !== activationToken || fatal || !ok) return;
      window.__pf_app_ready = true;
      showPanelState(panel);
      panel.fit();
      paintActive();
      startLoop();
    }).catch(function (err) {
      if (!fatal) fatalError(err);
    });
  }

  window.addEventListener('hashchange', function () { activate(readHash()); });
  window.addEventListener('resize', function () {
    const panel = panels[activeKey];
    if (panel && !panel.root.hidden) panel.fit();
  });
  window.addEventListener('pagehide', function (event) {
    stopLoop();
    if (!event.persisted) {
      if (engineAbort) engineAbort.abort();
      if (window.PFDslApp) window.PFDslApp.destroy();
      if (window.PFArtApp) window.PFArtApp.destroy();
      if (window.PFCreatureApp) window.PFCreatureApp.destroy();
    }
  });
  window.addEventListener('pageshow', function (event) {
    if (event.persisted) {
      panels[activeKey].lastFrame = null;
      startLoop();
    }
  });

  window.__pfUnified = {
    activate,
    get active() { return activeKey; },
    get engineReady() { return Boolean(engine); },
  };

  activate(readHash());
})();

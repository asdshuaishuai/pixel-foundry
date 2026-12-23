// DSL gallery controller. The unified demo app owns the engine and render loop.
(function () {
  'use strict';

  window.__pfDslModuleStarted = true;

  const defs = [
    { name: '2d', file: './scenes/2d_garden.pxs', canvas: document.getElementById('scene-2d'), frame: document.getElementById('scene-2d-frame'), handle: 0 },
    { name: '2.5d', file: './scenes/2.5d_harbor.pxs', canvas: document.getElementById('scene-25d'), frame: document.getElementById('scene-25d-frame'), handle: 0 },
    { name: '3d', file: './scenes/3d_studio.pxs', canvas: document.getElementById('scene-3d'), frame: document.getElementById('scene-3d-frame'), handle: 0 },
    { name: 'bouncer', file: './scenes/3d_bouncer.pxs', canvas: document.getElementById('scene-bouncer'), frame: document.getElementById('scene-bouncer-frame'), handle: 0 },
    { name: 'rig', file: './scenes/3d_rig.pxs', canvas: document.getElementById('scene-rig'), frame: document.getElementById('scene-rig-frame'), handle: 0 },
    { name: 'reuse0', file: './scenes/reuse_duo.pxs', sceneIndex: 0, canvas: document.getElementById('scene-reuse0'), frame: document.getElementById('scene-reuse0-frame'), handle: 0 },
    { name: 'reuse1', file: './scenes/reuse_duo.pxs', sceneIndex: 1, canvas: document.getElementById('scene-reuse1'), frame: document.getElementById('scene-reuse1-frame'), handle: 0 },
    { name: 'orrery', file: './scenes/3d_orrery.pxs', canvas: document.getElementById('scene-orrery'), frame: document.getElementById('scene-orrery-frame'), handle: 0 },
    { name: 'gallery', file: './scenes/3d_gallery.pxs', canvas: document.getElementById('scene-gallery'), frame: document.getElementById('scene-gallery-frame'), handle: 0 },
    { name: 'library0', file: './scenes/3d_library.pxs', libraryFile: './scenes/assets/common.pxs', sceneIndex: 0, canvas: document.getElementById('scene-library0'), frame: document.getElementById('scene-library0-frame'), handle: 0 },
    { name: 'library1', file: './scenes/3d_library.pxs', libraryFile: './scenes/assets/common.pxs', sceneIndex: 1, canvas: document.getElementById('scene-library1'), frame: document.getElementById('scene-library1-frame'), handle: 0 },
    { name: 'nested', file: './scenes/3d_nested_library.pxs', libraryFiles: ['./scenes/assets/common.pxs', './scenes/assets/leaf.pxs'], canvas: document.getElementById('scene-nested'), frame: document.getElementById('scene-nested-frame'), handle: 0 },
    { name: 'matrix', file: './scenes/3d_material_matrix.pxs', canvas: document.getElementById('scene-matrix'), frame: document.getElementById('scene-matrix-frame'), handle: 0 },
    { name: 'solar', file: './scenes/3d_solar.pxs', canvas: document.getElementById('scene-solar'), frame: document.getElementById('scene-solar-frame'), handle: 0 },
    { name: 'atmosphere', file: './scenes/3d_atmosphere.pxs', canvas: document.getElementById('scene-atmosphere'), frame: document.getElementById('scene-atmosphere-frame'), handle: 0 },
    { name: 'city', file: './scenes/3d_city.pxs', canvas: document.getElementById('scene-city'), frame: document.getElementById('scene-city-frame'), handle: 0 },
    { name: 'rotunda', file: './scenes/3d_rotunda.pxs', canvas: document.getElementById('scene-rotunda'), frame: document.getElementById('scene-rotunda-frame'), handle: 0 },
  ];

  const failures = [];
  const dslSourceCache = new Map();
  const libraryCache = new Map();
  const libraryOrder = [];
  let hooks = {};
  let engine = null;
  let initPromise = null;
  let initialized = false;
  let destroyed = false;

  function failureSummary() {
    const failText = Array.from(new Set(failures.map((entry) => entry.message)))
      .map((message) => `• ${message}`)
      .join('\n');
    const okCount = defs.length - failures.length;
    return `加载完成，但 ${failures.length} / ${defs.length} 个场景失败：\n${failText}\n其余 ${okCount} 个场景已渲染。\n${window.PFBoot ? window.PFBoot.HTTP_HINT : ''}`;
  }

  function recordFailure(def, message) {
    def.ok = false;
    if (!failures.some((entry) => entry.def === def)) failures.push({ def, message });
    if (!window.__pf_dsl_error) window.__pf_dsl_error = message;
    else if (window.__pf_dsl_error.indexOf(message) === -1) window.__pf_dsl_error += `\n${message}`;
    if (hooks.onFailure) hooks.onFailure(def, message);
  }

  async function fetchDslTextUncached(base) {
    let lastError = null;
    for (let attempt = 0; attempt < 2; attempt++) {
      const target = base + (base.indexOf('?') >= 0 ? '&' : '?') + 'v=' + Date.now() + '-' + attempt;
      let res;
      try {
        res = await fetch(target, { cache: 'no-store' });
      } catch (err) {
        const reason = err && err.message ? err.message : String(err);
        lastError = new Error(`${base}: 网络请求失败（${reason}）`, { cause: err });
        if (attempt < 1) await new Promise((resolve) => setTimeout(resolve, 160));
        continue;
      }
      if (!res.ok) {
        const statusText = res.statusText ? ` ${res.statusText}` : '';
        lastError = new Error(`${base}: HTTP ${res.status}${statusText}`);
        if (attempt < 1) await new Promise((resolve) => setTimeout(resolve, 160));
        continue;
      }
      return await res.text();
    }
    throw lastError || new Error(`${base}: 加载失败`);
  }

  function fetchDslText(url) {
    const base = new URL(url, document.baseURI).href;
    let promise = dslSourceCache.get(base);
    if (!promise) {
      promise = fetchDslTextUncached(base);
      dslSourceCache.set(base, promise);
      promise.catch(() => {
        if (dslSourceCache.get(base) === promise) dslSourceCache.delete(base);
      });
    }
    return promise;
  }

  function fitDef(def) {
    if (def.canvas && window.PFBoot) window.PFBoot.fitCanvas(def.canvas);
  }

  async function loadScene(def, pf) {
    const source = await fetchDslText(def.file);
    const libraryHandles = [];
    const libraryFiles = def.libraryFiles ?? (def.libraryFile ? [def.libraryFile] : []);
    for (const libraryFile of libraryFiles) {
      let handle = libraryCache.get(libraryFile);
      if (!handle) {
        const librarySource = await fetchDslText(libraryFile);
        handle = pf.dsl.loadLibrary(librarySource, { libraries: libraryHandles });
        if (!handle) throw new Error(`${libraryFile}: ${pf.dsl.error()}`);
        libraryCache.set(libraryFile, handle);
        libraryOrder.push(handle);
      }
      libraryHandles.push(handle);
    }
    const handle = pf.dsl.load(source, {
      libraries: libraryHandles.length ? libraryHandles : undefined,
      sceneIndex: def.sceneIndex,
    });
    if (!handle) throw new Error(`${def.file}: ${pf.dsl.error()}`);
    const { width, height } = pf.dsl.size(handle);
    def.canvas.width = width;
    def.canvas.height = height;
    def.ctx = def.canvas.getContext('2d', { alpha: false });
    if (!def.ctx) {
      pf.dsl.destroy(handle);
      throw new Error(`${def.file}: 无法创建 2D 画布上下文`);
    }
    def.ctx.imageSmoothingEnabled = false;
    def.handle = handle;
    def.ok = true;
  }

  function paintDef(pf, def, now) {
    if (!def.ok || !(def.handle > 0) || !def.ctx) return;
    pf.dsl.render(def.handle, now);
    def.ctx.putImageData(pf.dsl.imageData(def.handle), 0, 0);
  }

  async function loadAll(pf) {
    let loaded = 0;
    for (const def of defs) {
      if (destroyed) return;
      try {
        await loadScene(def, pf);
        if (destroyed) return;
        loaded += 1;
        fitDef(def);
        paintDef(pf, def, 0);
        if (hooks.onProgress) hooks.onProgress(loaded, defs.length, failures.length);
      } catch (err) {
        if (destroyed) return;
        const reason = err && err.message ? err.message : String(err);
        recordFailure(def, reason);
        if (hooks.onProgress) hooks.onProgress(loaded, defs.length, failures.length);
      }
    }
    initialized = true;
    window.__pf_dsl_ready = failures.length === 0;
    if (hooks.onComplete) hooks.onComplete({ ready: failures.length === 0, failures: failures.length });
  }

  function cleanup() {
    if (engine) {
      for (const def of defs) {
        if (def.handle > 0) engine.dsl.destroy(def.handle);
        def.handle = 0;
        def.ok = false;
      }
      for (let i = libraryOrder.length - 1; i >= 0; i--) engine.dsl.destroyLibrary(libraryOrder[i]);
    }
    libraryOrder.length = 0;
    libraryCache.clear();
    dslSourceCache.clear();
    initPromise = null;
  }

  window.PFDslApp = {
    init(pf, options) {
      if (destroyed) return Promise.reject(new Error('DSL controller 已销毁'));
      if (!initPromise) {
        hooks = options || {};
        engine = pf;
        initPromise = loadAll(pf);
      }
      return initPromise;
    },
    paint(pf, now) {
      if (destroyed) return;
      for (const def of defs) {
        if (!def.ok || !(def.handle > 0) || !def.ctx) continue;
        try {
          paintDef(pf, def, now);
        } catch (err) {
          const reason = err && err.message ? err.message : String(err);
          recordFailure(def, `${def.file}: 渲染失败（${reason}）`);
        }
      }
    },
    fit() {
      for (const def of defs) fitDef(def);
    },
    failureSummary,
    destroy() {
      if (destroyed) return;
      destroyed = true;
      if (initPromise) initPromise.then(cleanup, cleanup);
      else cleanup();
    },
    get initialized() { return initialized; },
    get ready() { return initialized && failures.length === 0; },
    get failureCount() { return failures.length; },
  };
})();

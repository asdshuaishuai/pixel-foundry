// VFX Foundry panel. The unified app owns the engine and frame loop; this
// controller manages registry filtering, paging and the WASM-composited cards.
(function () {
  'use strict';

  window.__pfVfxModuleStarted = true;
  const state = { page: 0, selected: 0, playing: true, timeMs: 0, seed: 17, search: '', category: 'critters', clarity: 0 };
  const pageSize = () => (state.clarity === 1 ? 9 : 15);
  const effects = [];
  const filtered = [];
  const views = {};
  const controls = {};
  const failures = [];
  let engine = null;
  let initPromise = null;
  let initialized = false;
  let destroyed = false;
  let lastNow = null;
  let gallerySignature = '';
  let detailEffectId = -1;

  function recordFailure(name, message) {
    if (!failures.some((entry) => entry.name === name)) failures.push({ name, message });
    window.__pf_vfx_error = message;
    window.__pf_vfx_ready = false;
    const canvas = document.getElementById(name);
    if (window.PFBoot) window.PFBoot.markFrameFailed(canvas, message);
  }

  function rebuildFilter() {
    filtered.length = 0;
    const query = state.search.trim().toLowerCase();
    for (const effect of effects) {
      if (state.category !== 'all' && effect.category !== state.category) continue;
      if (query && !(effect.name.toLowerCase().includes(query) || effect.category.toLowerCase().includes(query))) continue;
      filtered.push(effect.id);
    }
    state.page = 0;
    const position = filtered.indexOf(state.selected);
    if (position >= 0) state.page = Math.floor(position / pageSize());
    else if (filtered.length > 0) state.selected = filtered[0];
    syncControls();
  }

  function pageStart() {
    return state.page * pageSize();
  }

  function selectedEffect() {
    return effects[state.selected] || effects[0];
  }

  function effectTime(effect) {
    if (effect.loop) return state.timeMs % effect.durationMs;
    const position = state.timeMs % (effect.durationMs + 450);
    return position < effect.durationMs ? position : effect.durationMs;
  }

  function syncControls() {
    if (controls.play) {
      controls.play.textContent = state.playing ? '暂停' : '播放';
      controls.play.setAttribute('aria-pressed', state.playing ? 'true' : 'false');
    }
    if (controls.prev) controls.prev.disabled = state.page <= 0;
    if (controls.next) controls.next.disabled = (state.page + 1) * pageSize() >= filtered.length;
    if (controls.status) {
      const start = filtered.length ? pageStart() + 1 : 0;
      const end = Math.min(filtered.length, pageStart() + pageSize());
      controls.status.textContent = start + '–' + end + ' / ' + filtered.length;
    }
    window.__pf_vfx_playing = state.playing;
    window.__pf_vfx_time_ms = state.timeMs;
    window.__pf_vfx_state = { ...state };
  }

  function galleryFieldKey(effect) {
    const cycle = effectTime(effect);
    const tick = Math.floor(cycle * effect.fps / 1000 + 1e-7);
    const ended = !effect.loop && cycle >= effect.durationMs ? 1 : 0;
    return `${tick}:${ended}`;
  }

  function renderGallery() {
    if (!engine || destroyed) return;
    const ids = filtered.slice(pageStart(), pageStart() + pageSize());
    const fields = ids.map((id) => galleryFieldKey(effects[id])).join(',');
    const signature = `${state.clarity}|${state.selected}|${state.seed}|${ids.join(',')}|${fields}`;
    if (signature === gallerySignature) return;
    engine.vfx.renderGallery({ ids, selected: state.selected, timeMs: state.timeMs, seed: state.seed });
    const view = views.vfxGallery;
    if (view) view.ctx.putImageData(engine.imageData('vfxGallery'), 0, 0);
    gallerySignature = signature;
  }

  function renderLab() {
    if (!engine || destroyed) return;
    const effect = selectedEffect();
    if (!effect) return;
    const timeMs = effectTime(effect);
    const cached = engine.raw && engine.raw.pf_vfx_render_lab_cached
      ? engine.raw.pf_vfx_render_lab_cached(effect.id, timeMs, state.seed)
      : 0;
    if (!cached) engine.vfx.renderLab({ effect: effect.id, timeMs, seed: state.seed });
    const view = views.vfxStage;
    if (view) view.ctx.putImageData(engine.imageData('vfxStage'), 0, 0);
    if (controls.detail && detailEffectId !== effect.id) {
      const events = [];
      for (let event = 0; event < engine.vfx.eventCount(effect.id); event++) {
        events.push(engine.vfx.eventName(effect.id, event) + '@' + engine.vfx.eventTimeMs(effect.id, event) + 'ms');
      }
      controls.detail.textContent = `${effect.name} · ${effect.category} · ${effect.durationMs}ms · ${effect.fps}fps · ${effect.loop ? 'loop' : 'one-shot'} · source ${effect.sourceWidth}×${effect.sourceHeight} · ${events.join(' / ')}`;
      detailEffectId = effect.id;
    }
  }

  function renderAll() {
    renderGallery();
    renderLab();
    syncControls();
  }

  function selectEffect(id) {
    const effect = effects[id | 0];
    if (!effect) return;
    state.selected = id | 0;
    const position = filtered.indexOf(state.selected);
    if (position >= 0) state.page = Math.floor(position / pageSize());
    state.timeMs = 0;
    renderAll();
  }

  function setPlaying(value) {
    state.playing = Boolean(value);
    lastNow = null;
    syncControls();
  }

  function restart() {
    state.timeMs = 0;
    renderAll();
  }

  function seek(value) {
    const next = Number(value);
    if (!Number.isFinite(next)) return;
    state.timeMs = Math.max(0, next);
    renderAll();
  }

  function setSeed(value) {
    state.seed = Math.max(0, Math.min(9999, Number(value) | 0));
    if (controls.seed) controls.seed.value = String(state.seed);
    renderAll();
  }

  function changePage(delta) {
    const pages = Math.max(1, Math.ceil(filtered.length / pageSize()));
    state.page = Math.max(0, Math.min(pages - 1, state.page + delta));
    renderAll();
  }

  function setClarity(mode) {
    state.clarity = Number(mode) === 1 ? 1 : 0;
    if (controls.clarity) controls.clarity.value = String(state.clarity);
    const tag = document.getElementById('vfx-gallery-tag');
    if (tag) tag.textContent = state.clarity === 1 ? 'vfxGallery · 960 × 840' : 'vfxGallery · 960 × 540';
    if (engine && !destroyed) {
      engine.vfx.setClarity(state.clarity);
      const canvas = views.vfxGallery?.canvas;
      if (canvas) {
        const size = engine.size('vfxGallery');
        canvas.width = size.width;
        canvas.height = size.height;
        const ctx = canvas.getContext('2d', { alpha: false });
        if (ctx) {
          ctx.imageSmoothingEnabled = false;
          views.vfxGallery.ctx = ctx;
        }
        if (window.PFBoot) window.PFBoot.fitCanvas(canvas);
      }
    }
    rebuildFilter();
    renderAll();
  }

  function bindControls() {
    controls.search = document.getElementById('vfx-search');
    controls.category = document.getElementById('vfx-category');
    controls.clarity = document.getElementById('vfx-clarity');
    controls.prev = document.getElementById('vfx-prev');
    controls.next = document.getElementById('vfx-next');
    controls.play = document.getElementById('vfx-play');
    controls.restart = document.getElementById('vfx-restart');
    controls.seed = document.getElementById('vfx-seed');
    controls.status = document.getElementById('vfx-status');
    controls.detail = document.getElementById('vfx-detail');
    if (!controls.search || !controls.category || !controls.clarity || !controls.prev || !controls.next || !controls.play || !controls.restart || !controls.seed) {
      throw new Error('缺少 VFX Foundry 控制件');
    }
    const categories = ['all'];
    for (const effect of effects) if (!categories.includes(effect.category)) categories.push(effect.category);
    controls.category.textContent = '';
    for (const category of categories) {
      const option = document.createElement('option');
      option.value = category;
      option.textContent = category === 'all' ? '全部' : category;
      controls.category.appendChild(option);
    }
    controls.category.value = state.category;
    controls.search.addEventListener('input', () => { state.search = controls.search.value; rebuildFilter(); renderAll(); });
    controls.category.addEventListener('change', () => { state.category = controls.category.value; rebuildFilter(); renderAll(); });
    controls.clarity.addEventListener('change', () => setClarity(controls.clarity.value));
    controls.prev.addEventListener('click', () => changePage(-1));
    controls.next.addEventListener('click', () => changePage(1));
    controls.play.addEventListener('click', () => setPlaying(!state.playing));
    controls.restart.addEventListener('click', restart);
    controls.seed.addEventListener('change', () => setSeed(controls.seed.value));
    const canvas = document.getElementById('vfxGallery');
    canvas.addEventListener('click', (event) => {
      const rect = canvas.getBoundingClientRect();
      const x = Math.floor((event.clientX - rect.left) * canvas.width / rect.width);
      const y = Math.floor((event.clientY - rect.top) * canvas.height / rect.height);
      const cell = state.clarity === 1
        ? Math.floor(y / 280) * 3 + Math.floor(x / 320)
        : Math.floor(y / 180) * 5 + Math.floor(x / 192);
      const id = pageStart() + cell;
      if (id >= 0 && id < filtered.length) selectEffect(filtered[id]);
    });
  }

  function loadAll(pf) {
    if (!pf.vfx || typeof pf.vfx.renderGallery !== 'function') throw new Error('当前 WASM 未提供 pf.vfx API');
    for (let id = 0; id < pf.vfx.count(); id++) {
      effects.push({
        id,
        name: pf.vfx.name(id),
        category: pf.vfx.category(id),
        kind: pf.vfx.kind(id),
        variant: pf.vfx.variant(id),
        durationMs: pf.vfx.durationMs(id),
        fps: pf.vfx.fps(id),
        loop: pf.vfx.loop(id),
        sourceWidth: pf.vfx.sourceWidth(id),
        sourceHeight: pf.vfx.sourceHeight(id),
      });
    }
    if (effects.length !== 244) throw new Error(`VFX registry: expected 244 effects, found ${effects.length}`);
    for (const name of ['vfxGallery', 'vfxStage']) {
      const canvas = document.getElementById(name);
      if (!canvas) throw new Error('缺少画布 #' + name);
      const size = pf.size(name);
      canvas.width = size.width;
      canvas.height = size.height;
      const ctx = canvas.getContext('2d', { alpha: false });
      if (!ctx) throw new Error('无法创建 2D 画布上下文：' + name);
      ctx.imageSmoothingEnabled = false;
      views[name] = { canvas, ctx };
      if (window.PFBoot) window.PFBoot.fitCanvas(canvas);
    }
    bindControls();
    rebuildFilter();
    initialized = true;
    gallerySignature = '';
    detailEffectId = -1;
    renderAll();
    window.__pf_vfx_ready = failures.length === 0;
  }

  function cleanup() {
    state.playing = false;
    for (const name of Object.keys(views)) views[name] = null;
    engine = null;
    initPromise = null;
  }

  window.PFVfxApp = {
    init(pf) {
      if (destroyed) return Promise.reject(new Error('VFX Foundry controller 已销毁'));
      if (!initPromise) {
        engine = pf;
        initPromise = Promise.resolve().then(() => loadAll(pf));
      }
      return initPromise;
    },
    paint(now) {
      if (destroyed || !initialized || document.hidden) return;
      if (lastNow === null) lastNow = now;
      const delta = Math.max(0, Math.min(100, now - lastNow));
      lastNow = now;
      if (!state.playing) return;
      state.timeMs += delta;
      renderAll();
    },
    fit() {
      for (const name of Object.keys(views)) {
        if (views[name] && window.PFBoot) window.PFBoot.fitCanvas(views[name].canvas);
      }
    },
    selectEffect,
    setPlaying,
    restart,
    seek,
    setSeed,
    nextPage() { changePage(1); },
    prevPage() { changePage(-1); },
    failureSummary() { return failures.map((entry) => entry.message).join('\n'); },
    destroy() {
      if (destroyed) return;
      destroyed = true;
      initialized = false;
      state.playing = false;
      window.__pf_vfx_ready = false;
      if (initPromise) initPromise.then(cleanup, cleanup);
      else cleanup();
    },
    get ready() { return initialized && failures.length === 0; },
    get failureCount() { return failures.length; },
    get state() { return { ...state }; },
  };
})();

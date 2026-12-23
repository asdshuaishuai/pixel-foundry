// Indexed-art panel. The unified app owns the engine and frame loop; this
// controller advances a deterministic 12fps timeline and repaints only dirty views.
(function () {
  'use strict';

  window.__pfArtModuleStarted = true;

  const HERO_WIDTH = 256;
  const HERO_HEIGHT = 224;
  const PREVIEW_WIDTH = 128;
  const PREVIEW_HEIGHT = 112;
  const ANIMATED_VARIANT = 14; // palette A + ramp8 + dither + animated
  const CLIP_MS = 20000;
  const FPS = 12;
  const defs = [
    { id: 'art-hero-16', profile: 0, variant: ANIMATED_VARIANT, hero: true },
    { id: 'art-hero-32', profile: 1, variant: ANIMATED_VARIANT, hero: true },
    { id: 'art-hero-64', profile: 2, variant: ANIMATED_VARIANT, hero: true },
    { id: 'art-preview-a4', profile: 1, variant: 0, hero: false },
    { id: 'art-preview-a4d', profile: 1, variant: 4, hero: false },
    { id: 'art-preview-a8d', profile: 1, variant: 6, hero: false },
    { id: 'art-preview-b4', profile: 1, variant: 1, hero: false },
    { id: 'art-preview-b8', profile: 1, variant: 3, hero: false },
    { id: 'art-preview-b8d', profile: 1, variant: 7, hero: false },
  ].map((def) => ({
    ...def,
    canvas: document.getElementById(def.id),
    colors: document.querySelector('[data-art-colors="' + def.id + '"]'),
    hash: document.querySelector('[data-art-hash="' + def.id + '"]'),
    ctx: null,
    image: null,
    dirty: false,
    ok: false,
  }));

  const failures = [];
  let engine = null;
  let initPromise = null;
  let initialized = false;
  let destroyed = false;
  let playing = true;
  let timeMs = 0;
  let lastNow = null;
  let lastTick = -1;
  let playButton = null;
  let restartButton = null;
  let seekInput = null;
  let timeLabel = null;
  let controlsBound = false;

  function failureSummary() {
    const messages = Array.from(new Set(failures.map((entry) => entry.message)));
    return 'Indexed Art 加载完成，但 ' + failures.length + ' / ' + defs.length +
      ' 个画布失败：\n' + messages.map((message) => '• ' + message).join('\n');
  }

  function recordFailure(def, message) {
    def.ok = false;
    def.dirty = false;
    if (!failures.some((entry) => entry.def === def)) failures.push({ def, message });
    if (!window.__pf_art_error) window.__pf_art_error = message;
    window.__pf_art_ready = false;
    if (window.PFBoot) window.PFBoot.markFrameFailed(def.canvas, message);
  }

  function fitDef(def) {
    if (def.canvas && window.PFBoot) window.PFBoot.fitCanvas(def.canvas);
  }

  function hashRgba(pixels) {
    let hash = 0x811c9dc5;
    for (let i = 0; i < pixels.length; i++) {
      hash ^= pixels[i];
      hash = Math.imul(hash, 0x01000193);
    }
    return (hash >>> 0).toString(16).padStart(8, '0');
  }

  function uniqueRgba(pixels) {
    const seen = new Set();
    for (let i = 0; i < pixels.length; i += 4) {
      seen.add((pixels[i] << 16) | (pixels[i + 1] << 8) | pixels[i + 2]);
    }
    return seen.size;
  }

  function captureDef(pf, def) {
    const source = pf.art.pixels();
    const width = def.hero ? HERO_WIDTH : PREVIEW_WIDTH;
    const height = def.hero ? HERO_HEIGHT : PREVIEW_HEIGHT;
    const image = new ImageData(width, height);
    const output = image.data;
    if (def.hero) {
      output.set(source);
    } else {
      for (let y = 0; y < height; y++) {
        for (let x = 0; x < width; x++) {
          const src = ((y * 2) * HERO_WIDTH + x * 2) * 4;
          const dst = (y * width + x) * 4;
          output[dst] = source[src];
          output[dst + 1] = source[src + 1];
          output[dst + 2] = source[src + 2];
          output[dst + 3] = source[src + 3];
        }
      }
    }
    def.image = image;
    def.dirty = true;
    def.ok = true;
    if (def.colors) def.colors.textContent = String(uniqueRgba(output));
    if (def.hash) def.hash.textContent = hashRgba(output).slice(0, 8);
  }

  function updateControls() {
    if (playButton) {
      playButton.textContent = playing ? '暂停' : '播放';
      playButton.setAttribute('aria-pressed', playing ? 'true' : 'false');
    }
    if (seekInput) seekInput.value = String(Math.round(timeMs));
    if (timeLabel) timeLabel.textContent = (timeMs / 1000).toFixed(2) + ' s';
    window.__pf_art_playing = playing;
    window.__pf_art_time_ms = timeMs;
  }

  function renderHeroesAtCurrentTick() {
    if (!engine || destroyed) return;
    const tick = Math.floor(timeMs * FPS / 1000);
    if (tick === lastTick) return;
    lastTick = tick;
    for (const def of defs) {
      if (!def.hero || !def.ok) continue;
      try {
        engine.art.render(def.profile, def.variant, timeMs);
        captureDef(engine, def);
      } catch (err) {
        recordFailure(def, err && err.message ? err.message : String(err));
      }
    }
    updateControls();
  }

  function bindControls() {
    if (controlsBound) return;
    controlsBound = true;
    if (playButton) playButton.addEventListener('click', function () { setPlaying(!playing); });
    if (restartButton) restartButton.addEventListener('click', restart);
    if (seekInput) seekInput.addEventListener('input', function () { seek(seekInput.value); });
  }

  function loadAll(pf) {
    if (!pf.art || typeof pf.art.render !== 'function') {
      throw new Error('当前 WASM 未提供 pf.art API');
    }
    playButton = document.getElementById('art-play');
    restartButton = document.getElementById('art-restart');
    seekInput = document.getElementById('art-seek');
    timeLabel = document.getElementById('art-time');
    bindControls();
    for (const def of defs) {
      if (destroyed) return;
      try {
        if (!def.canvas) throw new Error('缺少画布 #' + def.id);
        def.canvas.width = def.hero ? HERO_WIDTH : PREVIEW_WIDTH;
        def.canvas.height = def.hero ? HERO_HEIGHT : PREVIEW_HEIGHT;
        def.ctx = def.canvas.getContext('2d', { alpha: false });
        if (!def.ctx) throw new Error('无法创建 2D 画布上下文：' + def.id);
        def.ctx.imageSmoothingEnabled = false;
        pf.art.render(def.profile, def.variant, 0);
        captureDef(pf, def);
        fitDef(def);
      } catch (err) {
        recordFailure(def, err && err.message ? err.message : String(err));
      }
    }
    initialized = true;
    lastTick = -1;
    renderHeroesAtCurrentTick();
    if (playButton) playButton.disabled = false;
    if (restartButton) restartButton.disabled = false;
    if (seekInput) seekInput.disabled = false;
    window.__pf_art_ready = failures.length === 0;
  }

  function setPlaying(value) {
    playing = Boolean(value);
    lastNow = null;
    updateControls();
  }

  function restart() {
    timeMs = 0;
    lastTick = -1;
    lastNow = null;
    renderHeroesAtCurrentTick();
  }

  function seek(value) {
    const next = Number(value);
    if (!Number.isFinite(next)) return;
    timeMs = Math.max(0, Math.min(CLIP_MS, next));
    lastTick = -1;
    lastNow = null;
    renderHeroesAtCurrentTick();
  }

  function cleanup() {
    playing = false;
    for (const def of defs) {
      def.image = null;
      def.ctx = null;
      def.dirty = false;
      def.ok = false;
    }
    engine = null;
    initPromise = null;
  }

  window.PFArtApp = {
    init(pf) {
      if (destroyed) return Promise.reject(new Error('Indexed Art controller 已销毁'));
      if (!initPromise) {
        engine = pf;
        initPromise = Promise.resolve().then(function () { return loadAll(pf); });
      }
      return initPromise;
    },
    paint(now) {
      if (destroyed || !initialized || document.hidden) return;
      if (lastNow === null) lastNow = now;
      const delta = Math.max(0, Math.min(100, now - lastNow));
      lastNow = now;
      if (playing) {
        timeMs = (timeMs + delta) % CLIP_MS;
        renderHeroesAtCurrentTick();
      }
      for (const def of defs) {
        if (!def.dirty || !def.ok || !def.ctx || !def.image) continue;
        def.ctx.putImageData(def.image, 0, 0);
        def.dirty = false;
      }
    },
    fit() {
      for (const def of defs) fitDef(def);
    },
    setPlaying,
    restart,
    seek,
    failureSummary,
    destroy() {
      if (destroyed) return;
      destroyed = true;
      initialized = false;
      playing = false;
      window.__pf_art_ready = false;
      if (initPromise) initPromise.then(cleanup, cleanup);
      else cleanup();
    },
    get ready() { return initialized && failures.length === 0; },
    get failureCount() { return failures.length; },
    get playing() { return playing; },
    get timeMs() { return timeMs; },
  };
})();

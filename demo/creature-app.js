// Creature Foundry panel. The unified app owns the engine and frame loop; this
// controller keeps the lab state, re-renders at 12 fps ticks and repaints only
// the cards whose WASM framebuffer changed.
(function () {
  'use strict';

  window.__pfCreatureModuleStarted = true;

  const FPS = 12;
  const EFFECT_FPS = 30;
  const STYLE = { outline: 1, antiAlias: 2, cleanup: 4 };
  const cards = {
    creatureStage: { label: 'stage', live: true },
    creaturePipeline: { label: 'pipeline', live: true },
    creatureMotion: { label: 'motion', live: false },
    creaturePalette: { label: 'palette', live: false },
    creatureAction: { label: 'action', live: true },
    creatureEffect: { label: 'effect', live: true },
  };
  const state = {
    creature: 0,
    clip: 1,
    action: 0,
    effect: 0,
    bits: STYLE.outline | STYLE.cleanup,
    tones: 5,
    status: 0,
    statusIntensity: 1,
    yaw: 0,
    playing: true,
    timeMs: 0,
    actionPlaying: true,
    actionTimeMs: 0,
    effectPlaying: true,
    effectTimeMs: 0,
  };

  const failures = [];
  const dirty = new Set();
  const views = {};
  const controls = {};
  let engine = null;
  let initPromise = null;
  let initialized = false;
  let destroyed = false;
  let lastNow = null;
  let lastTick = -1;
  let lastActionTick = -1;
  let lastEffectTick = -1;
  let loopMs = 1000;
  let actionLoopMs = 1000;
  let effectLoopMs = 1000;
  let sheetSignature = '';

  function failureSummary() {
    const messages = Array.from(new Set(failures.map((entry) => entry.message)));
    return 'Creature Foundry 加载完成，但 ' + failures.length + ' / ' + Object.keys(cards).length +
      ' 个画布失败：\n' + messages.map((message) => '• ' + message).join('\n');
  }

  function recordFailure(name, message) {
    if (!failures.some((entry) => entry.name === name)) failures.push({ name, message });
    if (!window.__pf_creature_error) window.__pf_creature_error = message;
    window.__pf_creature_ready = false;
    const canvas = document.getElementById(name);
    if (window.PFBoot) window.PFBoot.markFrameFailed(canvas, message);
  }

  function currentTick() {
    return Math.floor(state.timeMs * FPS / 1000);
  }

  function currentActionTick() {
    return Math.floor(state.actionTimeMs * FPS / 1000);
  }

  function currentEffectTick() {
    return Math.floor(state.effectTimeMs * EFFECT_FPS / 1000);
  }

  function actionOptions() {
    return {
      creature: state.creature,
      action: state.action,
      style: state.bits,
      tones: state.tones,
      status: state.status,
      statusIntensity: state.statusIntensity,
      yaw: state.yaw,
      timeMs: state.actionTimeMs,
    };
  }

  function sheetKey() {
    return [state.creature, state.clip, state.bits, state.tones].join(':');
  }

  function effectOptions() {
    return { effect: state.effect, timeMs: state.effectTimeMs, seed: 17 };
  }

  function labOptions() {
    return {
      creature: state.creature,
      clip: state.clip,
      style: state.bits,
      tones: state.tones,
      yaw: state.yaw,
      timeMs: state.timeMs,
    };
  }

  function syncControls() {
    if (controls.play) {
      controls.play.textContent = state.playing ? '暂停' : '播放';
      controls.play.setAttribute('aria-pressed', state.playing ? 'true' : 'false');
    }
    if (controls.seek) {
      controls.seek.max = String(loopMs);
      controls.seek.value = String(Math.round(state.timeMs));
    }
    if (controls.time) controls.time.textContent = (state.timeMs / 1000).toFixed(2) + ' s';
    if (controls.actionPlay) {
      controls.actionPlay.textContent = state.actionPlaying ? '暂停特写' : '播放特写';
      controls.actionPlay.setAttribute('aria-pressed', state.actionPlaying ? 'true' : 'false');
    }
    if (controls.actionSeek) {
      controls.actionSeek.max = String(actionLoopMs);
      controls.actionSeek.value = String(Math.round(state.actionTimeMs));
    }
    if (controls.actionTime) controls.actionTime.textContent = (state.actionTimeMs / 1000).toFixed(2) + ' s';
    if (controls.effectPlay) {
      controls.effectPlay.textContent = state.effectPlaying ? '暂停特效' : '播放特效';
      controls.effectPlay.setAttribute('aria-pressed', state.effectPlaying ? 'true' : 'false');
    }
    if (controls.effectSeek) {
      controls.effectSeek.max = String(effectLoopMs);
      controls.effectSeek.value = String(Math.round(state.effectTimeMs));
    }
    if (controls.effectTime) controls.effectTime.textContent = (state.effectTimeMs / 1000).toFixed(2) + ' s';
    window.__pf_creature_playing = state.playing;
    window.__pf_creature_time_ms = state.timeMs;
    window.__pf_creature_action_playing = state.actionPlaying;
    window.__pf_creature_action_time_ms = state.actionTimeMs;
    window.__pf_creature_effect_playing = state.effectPlaying;
    window.__pf_creature_effect_time_ms = state.effectTimeMs;
    window.__pf_creature_state = { ...state };
  }

  function renderSheets() {
    if (!engine || destroyed) return;
    sheetSignature = sheetKey();
    engine.creature.renderSheets(labOptions());
    dirty.add('creatureMotion');
    dirty.add('creaturePalette');
  }

  function renderLab() {
    if (!engine || destroyed) return;
    lastTick = currentTick();
    const signature = sheetKey();
    if (signature !== sheetSignature) renderSheets();
    engine.creature.renderLab(labOptions());
    engine.creature.renderActionLab(actionOptions());
    engine.creature.renderEffectLab(effectOptions());
    dirty.add('creatureStage');
    dirty.add('creaturePipeline');
    dirty.add('creatureAction');
    dirty.add('creatureEffect');
    syncControls();
  }

  function renderAction() {
    if (!engine || destroyed) return;
    lastActionTick = currentActionTick();
    engine.creature.renderActionLab(actionOptions());
    dirty.add('creatureAction');
    syncControls();
  }

  function renderEffect() {
    if (!engine || destroyed) return;
    lastEffectTick = currentEffectTick();
    engine.creature.renderEffectLab(effectOptions());
    dirty.add('creatureEffect');
    syncControls();
  }

  function button(label, onClick, pressed) {
    const element = document.createElement('button');
    element.type = 'button';
    element.textContent = label;
    element.setAttribute('aria-pressed', pressed ? 'true' : 'false');
    element.addEventListener('click', onClick);
    return element;
  }

  function rebuildPickers() {
    const picker = document.getElementById('creature-picker');
    const clips = document.getElementById('creature-clips');
    const actions = document.getElementById('creature-actions');
    const effects = document.getElementById('creature-effects');
    if (!picker || !clips || !actions || !effects) throw new Error('缺少生物 / 动作 / 特效选择器');
    picker.textContent = '';
    clips.textContent = '';
    actions.textContent = '';
    effects.textContent = '';
    for (let id = 0; id < engine.creature.count(); id++) {
      picker.appendChild(button(engine.creature.name(id), () => selectCreature(id), id === state.creature));
    }
    for (let index = 0; index < engine.creature.clipCount(state.creature); index++) {
      clips.appendChild(button(engine.creature.clipName(state.creature, index), () => selectClip(index), index === state.clip));
    }
    let first = -1;
    for (let id = 0; id < engine.creature.actionCount(); id++) {
      if (engine.creature.actionCreature(id) !== state.creature) continue;
      if (first < 0) first = id;
      actions.appendChild(button(engine.creature.actionName(id), () => selectAction(id), id === state.action));
    }
    if (first >= 0 && engine.creature.actionCreature(state.action) !== state.creature) state.action = first;
    for (let id = 0; id < engine.creature.effectCount(); id++) {
      effects.appendChild(button(engine.creature.effectName(id), () => selectEffect(id), id === state.effect));
    }
  }

  function selectCreature(id) {
    const count = engine.creature.count();
    state.creature = Math.max(0, Math.min(count - 1, id | 0));
    state.clip = Math.min(state.clip, engine.creature.clipCount(state.creature) - 1);
    state.timeMs = 0;
    state.actionTimeMs = 0;
    afterSelection();
  }

  function selectClip(index) {
    state.clip = Math.max(0, Math.min(engine.creature.clipCount(state.creature) - 1, index | 0));
    state.timeMs = 0;
    afterSelection();
  }

  function selectAction(index) {
    if (engine.creature.actionCreature(index) !== state.creature) return;
    state.action = index | 0;
    state.actionTimeMs = 0;
    afterSelection();
  }

  function selectEffect(index) {
    state.effect = Math.max(0, Math.min(engine.creature.effectCount() - 1, index | 0));
    state.effectTimeMs = 0;
    effectLoopMs = Math.max(1, engine.creature.effectDurationMs(state.effect));
    lastEffectTick = -1;
    rebuildPickers();
    renderEffect();
  }

  function afterSelection() {
    loopMs = Math.max(1, engine.creature.clipMs(state.creature, state.clip));
    actionLoopMs = Math.max(1, engine.creature.actionMs(state.action));
    rebuildPickers();
    lastTick = -1;
    lastActionTick = -1;
    lastEffectTick = -1;
    renderLab();
  }

  function setStyle(flag, on) {
    state.bits = on ? (state.bits | flag) : (state.bits & ~flag);
    syncToggles();
    renderLab();
  }

  function setTones(tones) {
    state.tones = Math.max(2, Math.min(5, tones | 0));
    syncToggles();
    renderLab();
  }

  function setStatus(status) {
    state.status = Math.max(0, Math.min(4, status | 0));
    syncToggles();
    renderLab();
  }

  function setYaw(degrees) {
    state.yaw = Math.max(0, Math.min(360, Number(degrees) || 0));
    if (controls.yaw) controls.yaw.value = String(state.yaw);
    renderLab();
  }

  function syncToggles() {
    if (controls.outline) controls.outline.checked = (state.bits & STYLE.outline) !== 0;
    if (controls.antiAlias) controls.antiAlias.checked = (state.bits & STYLE.antiAlias) !== 0;
    if (controls.cleanup) controls.cleanup.checked = (state.bits & STYLE.cleanup) !== 0;
    for (const option of controls.toneButtons || []) {
      option.setAttribute('aria-pressed', Number(option.dataset.tones) === state.tones ? 'true' : 'false');
    }
    for (const option of controls.statusButtons || []) {
      option.setAttribute('aria-pressed', Number(option.dataset.status) === state.status ? 'true' : 'false');
    }
  }

  function bindControls() {
    controls.play = document.getElementById('creature-play');
    controls.seek = document.getElementById('creature-seek');
    controls.time = document.getElementById('creature-time');
    controls.yaw = document.getElementById('creature-yaw');
    controls.actionPlay = document.getElementById('creature-action-play');
    controls.actionSeek = document.getElementById('creature-action-seek');
    controls.actionTime = document.getElementById('creature-action-time');
    controls.effectPlay = document.getElementById('creature-effect-play');
    controls.effectSeek = document.getElementById('creature-effect-seek');
    controls.effectTime = document.getElementById('creature-effect-time');
    controls.outline = document.getElementById('creature-outline');
    controls.antiAlias = document.getElementById('creature-aa');
    controls.cleanup = document.getElementById('creature-cleanup');
    const tones = document.getElementById('creature-tones');
    controls.toneButtons = [];
    if (tones) {
      for (const value of [3, 4, 5]) {
        const option = button(value + ' 阶', () => setTones(value), value === state.tones);
        option.dataset.tones = String(value);
        tones.appendChild(option);
        controls.toneButtons.push(option);
      }
    }
    const statuses = document.getElementById('creature-statuses');
    controls.statusButtons = [];
    if (statuses) {
      for (const [value, label] of [[0, '无状态'], [1, '燃烧'], [2, '冰冻'], [3, '中毒'], [4, '电击']]) {
        const option = button(label, () => setStatus(value), value === state.status);
        option.dataset.status = String(value);
        statuses.appendChild(option);
        controls.statusButtons.push(option);
      }
    }
    controls.play.addEventListener('click', () => setPlaying(!state.playing));
    controls.seek.addEventListener('input', () => seek(controls.seek.value));
    controls.yaw.addEventListener('input', () => setYaw(controls.yaw.value));
    controls.actionPlay.addEventListener('click', () => setActionPlaying(!state.actionPlaying));
    controls.actionSeek.addEventListener('input', () => actionSeek(controls.actionSeek.value));
    controls.effectPlay.addEventListener('click', () => setEffectPlaying(!state.effectPlaying));
    controls.effectSeek.addEventListener('input', () => effectSeek(controls.effectSeek.value));
    controls.outline.addEventListener('change', () => setStyle(STYLE.outline, controls.outline.checked));
    controls.antiAlias.addEventListener('change', () => setStyle(STYLE.antiAlias, controls.antiAlias.checked));
    controls.cleanup.addEventListener('change', () => setStyle(STYLE.cleanup, controls.cleanup.checked));
  }

  function loadAll(pf) {
    if (!pf.creature || typeof pf.creature.renderLab !== 'function') {
      throw new Error('当前 WASM 未提供 pf.creature API');
    }
    bindControls();
    for (const name of Object.keys(cards)) {
      if (destroyed) return;
      try {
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
      } catch (err) {
        recordFailure(name, err && err.message ? err.message : String(err));
      }
    }
    loopMs = Math.max(1, pf.creature.clipMs(state.creature, state.clip));
    actionLoopMs = Math.max(1, pf.creature.actionMs(state.action));
    effectLoopMs = Math.max(1, pf.creature.effectDurationMs(state.effect));
    rebuildPickers();
    syncToggles();
    initialized = true;
    renderLab();
    for (const control of [controls.play, controls.seek, controls.yaw, controls.actionPlay, controls.actionSeek, controls.effectPlay, controls.effectSeek]) control.disabled = false;
    window.__pf_creature_ready = failures.length === 0;
  }

  function setPlaying(value) {
    state.playing = Boolean(value);
    lastNow = null;
    syncControls();
  }

  function setActionPlaying(value) {
    state.actionPlaying = Boolean(value);
    lastActionTick = -1;
    syncControls();
  }

  function setEffectPlaying(value) {
    state.effectPlaying = Boolean(value);
    lastEffectTick = -1;
    syncControls();
  }

  function restart() {
    state.timeMs = 0;
    lastNow = null;
    renderLab();
  }

  function actionRestart() {
    state.actionTimeMs = 0;
    lastActionTick = -1;
    renderLab();
  }

  function seek(value) {
    const next = Number(value);
    if (!Number.isFinite(next)) return;
    state.timeMs = Math.max(0, Math.min(loopMs, next));
    lastNow = null;
    renderLab();
  }

  function actionSeek(value) {
    const next = Number(value);
    if (!Number.isFinite(next)) return;
    state.actionTimeMs = Math.max(0, Math.min(actionLoopMs, next));
    lastActionTick = -1;
    renderLab();
  }

  function effectSeek(value) {
    const next = Number(value);
    if (!Number.isFinite(next)) return;
    state.effectTimeMs = Math.max(0, Math.min(effectLoopMs, next));
    lastEffectTick = -1;
    renderEffect();
  }

  function cleanup() {
    state.playing = false;
    state.actionPlaying = false;
    state.effectPlaying = false;
    for (const name of Object.keys(views)) views[name] = null;
    dirty.clear();
    engine = null;
    initPromise = null;
  }

  window.PFCreatureApp = {
    init(pf) {
      if (destroyed) return Promise.reject(new Error('Creature Foundry controller 已销毁'));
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
      if (state.playing) {
        state.timeMs = (state.timeMs + delta) % loopMs;
        if (currentTick() !== lastTick) renderLab();
      }
      if (state.actionPlaying) {
        state.actionTimeMs = (state.actionTimeMs + delta) % actionLoopMs;
        if (currentActionTick() !== lastActionTick) renderAction();
      }
      if (state.effectPlaying) {
        state.effectTimeMs = (state.effectTimeMs + delta) % effectLoopMs;
        if (currentEffectTick() !== lastEffectTick) renderEffect();
      }
      for (const name of dirty) {
        const view = views[name];
        dirty.delete(name);
        if (!view) continue;
        view.ctx.putImageData(engine.imageData(name), 0, 0);
      }
    },
    fit() {
      for (const name of Object.keys(views)) {
        if (views[name] && window.PFBoot) window.PFBoot.fitCanvas(views[name].canvas);
      }
    },
    setPlaying,
    restart,
    seek,
    setYaw,
    setTones,
    setStatus,
    setStyle,
    selectCreature,
    selectClip,
    selectAction,
    setActionPlaying,
    actionRestart,
    actionSeek,
    selectEffect,
    setEffectPlaying,
    effectSeek,
    failureSummary,
    destroy() {
      if (destroyed) return;
      destroyed = true;
      initialized = false;
      state.playing = false;
      state.actionPlaying = false;
      state.effectPlaying = false;
      window.__pf_creature_ready = false;
      if (initPromise) initPromise.then(cleanup, cleanup);
      else cleanup();
    },
    get ready() { return initialized && failures.length === 0; },
    get failureCount() { return failures.length; },
    get playing() { return state.playing; },
    get timeMs() { return state.timeMs; },
    get effectPlaying() { return state.effectPlaying; },
    get effectTimeMs() { return state.effectTimeMs; },
    get state() { return { ...state }; },
  };
})();

// Generic .pxs scene controller. The browser only manages UI state and blits
// frames; every scene, parameter and pixel is owned by the WASM DSL runtime.
(function () {
  'use strict';

  window.__pfPxsModuleStarted = true;

  const sourceCache = new Map();

  function element(tag, className, text) {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (text !== undefined) node.textContent = text;
    return node;
  }

  function clamp(value, min, max) {
    return Math.min(max, Math.max(min, value));
  }

  function normalizeParam(value, descriptor) {
    if (descriptor.type === 'number') {
      const number = Number(value);
      if (!Number.isFinite(number)) throw new Error(descriptor.name + ' must be a number');
      if (Number.isFinite(descriptor.min) && number < descriptor.min) return descriptor.min;
      if (Number.isFinite(descriptor.max) && number > descriptor.max) return descriptor.max;
      return number;
    }
    if (descriptor.type === 'boolean') {
      if (typeof value !== 'boolean') throw new Error(descriptor.name + ' must be a boolean');
      return value;
    }
    if (descriptor.type === 'enum') {
      if (!descriptor.values.includes(value)) throw new Error(descriptor.name + ' has invalid value ' + value);
      return value;
    }
    return String(value);
  }

  function createControl(descriptor, value, onChange) {
    const label = element('label', 'pxs-param');
    label.dataset.param = descriptor.name;
    label.appendChild(element('span', 'pxs-param-name', descriptor.name));
    let input;
    if (descriptor.type === 'number') {
      const bounded = Number.isFinite(descriptor.min) && Number.isFinite(descriptor.max);
      const wideRange = bounded && descriptor.max - descriptor.min > 500;
      input = element('input');
      input.type = !bounded || wideRange ? 'number' : 'range';
      if (Number.isFinite(descriptor.min)) input.min = String(descriptor.min);
      if (Number.isFinite(descriptor.max)) input.max = String(descriptor.max);
      input.step = String(descriptor.step || 1);
      input.value = String(value);
      input.addEventListener('input', function () {
        onChange(descriptor.name, Number(input.value));
      });
    } else if (descriptor.type === 'enum') {
      input = element('select');
      for (const option of descriptor.values) {
        const node = element('option', '', option);
        node.value = option;
        input.appendChild(node);
      }
      input.value = value;
      input.addEventListener('change', function () {
        onChange(descriptor.name, input.value);
      });
    } else if (descriptor.type === 'boolean') {
      input = element('input');
      input.type = 'checkbox';
      input.checked = Boolean(value);
      input.addEventListener('change', function () {
        onChange(descriptor.name, input.checked);
      });
    } else {
      input = element('input');
      input.type = 'text';
      input.value = String(value);
      input.addEventListener('change', function () {
        onChange(descriptor.name, input.value);
      });
    }
    input.setAttribute('aria-label', descriptor.name);
    label.appendChild(input);
    if (descriptor.type === 'number') label.appendChild(element('output', 'pxs-param-value', String(value)));
    return label;
  }

  async function fetchText(file) {
    const base = new URL(file, document.baseURI).href;
    if (sourceCache.has(base)) return sourceCache.get(base);
    const pending = (async function () {
      const url = new URL(base);
      url.searchParams.set('v', Date.now());
      const response = await fetch(url, { cache: 'no-store' });
      if (!response.ok) throw new Error(file + ': HTTP ' + response.status);
      return response.text();
    })();
    sourceCache.set(base, pending);
    pending.catch(function () {
      if (sourceCache.get(base) === pending) sourceCache.delete(base);
    });
    return pending;
  }

  function createLibraryCache(pf, fetch) {
    const cache = new Map();
    const pending = new Map();
    const order = [];
    let destroyed = false;

    function findDefinition(id, definitions) {
      const definition = definitions.find(function (item) { return (item.id || item.file) === id; });
      if (!definition) throw new Error('unknown pxs library ' + id);
      return definition;
    }

    async function loadOne(definition, definitions, stack) {
      const id = definition.id || definition.file;
      if (stack.includes(id)) throw new Error('cyclic pxs library dependency: ' + stack.concat(id).join(' -> '));
      const dependencyIds = definition.dependencies || definition.libraries || [];
      const key = id + '|' + dependencyIds.join(',');
      if (cache.has(key)) return cache.get(key);
      if (pending.has(key)) return pending.get(key);
      const task = (async function () {
        const dependencyHandles = [];
        for (const dependency of dependencyIds) {
          dependencyHandles.push(await loadOne(findDefinition(dependency, definitions), definitions, stack.concat(id)));
        }
        if (destroyed) return 0;
        const source = await fetch(definition.file);
        if (destroyed) return 0;
        const handle = pf.dsl.loadLibrary(source, {
          libraries: dependencyHandles.length ? dependencyHandles : undefined,
        });
        if (!handle) throw new Error(definition.file + ': ' + pf.dsl.error());
        if (destroyed) {
          pf.dsl.destroyLibrary(handle);
          return 0;
        }
        cache.set(key, handle);
        order.push(handle);
        return handle;
      })();
      pending.set(key, task);
      try {
        return await task;
      } finally {
        if (pending.get(key) === task) pending.delete(key);
      }
    }

    async function load(definitions) {
      const handles = [];
      for (const definition of definitions || []) {
        handles.push(await loadOne(definition, definitions, []));
      }
      return handles;
    }

    function destroy() {
      if (destroyed) return;
      destroyed = true;
      for (let index = order.length - 1; index >= 0; index--) pf.dsl.destroyLibrary(order[index]);
      order.length = 0;
      cache.clear();
      pending.clear();
    }

    return { load, destroy };
  }

  function hashRgba(pixels) {
    let hash = 0x811c9dc5;
    for (let index = 0; index < pixels.length; index++) {
      hash ^= pixels[index];
      hash = Math.imul(hash, 0x01000193);
    }
    return (hash >>> 0).toString(16).padStart(8, '0');
  }

  function createController(pf, options) {
    const scenes = [];
    const failures = [];
    const libraryCache = options.libraryCache || createLibraryCache(pf, fetchText);
    let destroyed = false;
    let lastNow = null;
    let frameHook = null;

    function chapterFor(chapters, timeMs) {
      for (let chapterIndex = 0; chapterIndex < chapters.length; chapterIndex++) {
        const chapter = chapters[chapterIndex];
        if (timeMs >= chapter.startMs && timeMs < chapter.startMs + chapter.durationMs) return chapter;
      }
      return chapters[chapters.length - 1];
    }

    function activateChapter(scene, chapter) {
      if (!chapter || scene.chapter === chapter) return;
      scene.chapter = chapter;
      scene.handle = chapter.handle;
      scene.description = chapter.description;
      scene.values = chapter.values;
      scene.paramsDirty = false;
      scene.dirty = true;
      const size = chapter.description.size;
      if (scene.canvas.width !== size.width || scene.canvas.height !== size.height) {
        scene.canvas.width = size.width;
        scene.canvas.height = size.height;
        scene.ctx.imageSmoothingEnabled = false;
        if (window.PFBoot) window.PFBoot.fitCanvas(scene.canvas);
      }
    }

    async function loadScene(definition, index) {
      const canvas = typeof definition.canvas === 'string'
        ? document.getElementById(definition.canvas)
        : definition.canvas;
      if (!canvas) throw new Error(definition.id + ': canvas not found');
      const ctx = canvas.getContext('2d', { alpha: false });
      if (!ctx) throw new Error(definition.id + ': 2d context unavailable');
      const source = await fetchText(definition.file);
      const libraries = await libraryCache.load(definition.libraries);
      if (destroyed) return null;
      const sequence = Array.isArray(definition.sequence) && definition.sequence.length ? definition.sequence : null;

      function describeHandle(handle, strictParams) {
        const description = pf.dsl.describe(handle);
        const values = {};
        for (const descriptor of description.params) values[descriptor.name] = descriptor.defaultValue;
        for (const [name, value] of Object.entries(definition.params || {})) {
          const descriptor = description.params.find(function (item) { return item.name === name; });
          if (!descriptor) {
            if (strictParams) throw new Error(definition.id + ': unknown parameter ' + name);
            continue;
          }
          values[name] = normalizeParam(value, descriptor);
        }
        pf.dsl.setParams(handle, values);
        return { handle, description, values };
      }

      const chapters = [];
      try {
        if (sequence) {
          let startMs = 0;
          for (let chapterIndex = 0; chapterIndex < sequence.length; chapterIndex++) {
            const entry = sequence[chapterIndex];
            const handle = pf.dsl.load(source, {
              libraries: libraries.length ? libraries : undefined,
              sceneIndex: entry.sceneIndex ?? 0,
            });
            if (!handle) throw new Error(definition.file + ': ' + pf.dsl.error());
            if (destroyed) {
              pf.dsl.destroy(handle);
              for (const chapter of chapters) pf.dsl.destroy(chapter.handle);
              return null;
            }
            chapters.push({
              ...describeHandle(handle, false),
              index: chapterIndex,
              sceneIndex: entry.sceneIndex ?? 0,
              startMs,
              durationMs: entry.durationMs,
            });
            startMs += entry.durationMs;
          }
        } else {
          const handle = pf.dsl.load(source, {
            libraries: libraries.length ? libraries : undefined,
            sceneIndex: definition.sceneIndex,
          });
          if (!handle) throw new Error(definition.file + ': ' + pf.dsl.error());
          if (destroyed) {
            pf.dsl.destroy(handle);
            return null;
          }
          chapters.push({
            ...describeHandle(handle, true),
            index: 0,
            sceneIndex: definition.sceneIndex ?? 0,
            startMs: 0,
            durationMs: Number.POSITIVE_INFINITY,
          });
        }
      } catch (error) {
        for (const chapter of chapters) pf.dsl.destroy(chapter.handle);
        throw error;
      }

      const fps = Math.max(1, definition.fps || 60);
      const timeMs = definition.timeMs || 0;
      const active = chapterFor(chapters, timeMs);
      canvas.width = active.description.size.width;
      canvas.height = active.description.size.height;
      ctx.imageSmoothingEnabled = false;
      const sequenceTotalMs = chapters[chapters.length - 1].startMs + chapters[chapters.length - 1].durationMs;
      const scene = {
        definition, chapters, chapter: active, handle: active.handle,
        canvas, ctx, description: active.description, values: active.values,
        timeMs,
        playing: definition.playing !== false,
        loopMs: definition.loopMs || (sequence ? sequenceTotalMs : 0),
        fps,
        lastTick: Math.floor(timeMs * fps / 1000),
        paramsDirty: false,
        dirty: true,
      };
      scenes.push(scene);
      if (options.onScene) options.onScene(scene, index);
      return scene;
    }

    async function init() {
      for (let index = 0; index < options.scenes.length; index++) {
        if (destroyed) break;
        try {
          const scene = await loadScene(options.scenes[index], index);
          if (!scene) break;
        } catch (error) {
          if (destroyed) break;
          failures.push({ definition: options.scenes[index], message: String(error && error.message ? error.message : error) });
          if (options.onFailure) options.onFailure(options.scenes[index], error);
        }
        if (options.onProgress) options.onProgress(index + 1, options.scenes.length);
      }
      return { ready: failures.length === 0, loaded: scenes.length, failed: failures.length };
    }

    function paint(now) {
      if (destroyed) return;
      const delta = lastNow === null ? 0 : Math.max(0, Math.min(100, now - lastNow));
      lastNow = now;
      for (let index = 0; index < scenes.length; index++) {
        const scene = scenes[index];
        if (scene.playing) {
          scene.timeMs += delta;
          if (scene.loopMs > 0) scene.timeMs %= scene.loopMs;
          if (scene.chapters.length > 1) activateChapter(scene, chapterFor(scene.chapters, scene.timeMs));
          if (scene.definition.quantize) {
            const tick = Math.floor(scene.timeMs * scene.fps / 1000);
            if (tick !== scene.lastTick) {
              scene.lastTick = tick;
              scene.dirty = true;
            }
          } else {
            scene.dirty = true;
          }
        }
        if (scene.dirty) {
          if (scene.paramsDirty) {
            pf.dsl.setParams(scene.handle, scene.values);
            scene.paramsDirty = false;
          }
          const renderTimeMs = scene.timeMs - scene.chapter.startMs;
          if (pf.dsl.render(scene.handle, renderTimeMs)) {
            const size = pf.dsl.size(scene.handle);
            if (scene.canvas.width !== size.width || scene.canvas.height !== size.height) {
              scene.canvas.width = size.width;
              scene.canvas.height = size.height;
              scene.ctx.imageSmoothingEnabled = false;
              scene.description.size = size;
              if (window.PFBoot) window.PFBoot.fitCanvas(scene.canvas);
            }
            scene.ctx.putImageData(pf.dsl.imageData(scene.handle), 0, 0);
            scene.dirty = false;
            if (options.onRender) options.onRender(scene, index);
          } else {
            throw new Error(pf.dsl.error() || (scene.definition.id + ': render failed'));
          }
        }
      }
      if (frameHook) frameHook(scenes);
    }

    function findScene(sceneOrId) {
      const scene = typeof sceneOrId === 'number'
        ? scenes[sceneOrId]
        : scenes.find(function (item) { return item.definition.id === sceneOrId; }) || sceneOrId;
      if (!scene || typeof scene !== 'object') throw new Error('unknown pxs scene');
      return scene;
    }

    function setParam(sceneOrId, name, value) {
      const scene = findScene(sceneOrId);
      const descriptor = scene.description.params.find(function (item) { return item.name === name; });
      if (!descriptor) throw new Error('unknown pxs parameter ' + name);
      scene.values[name] = normalizeParam(value, descriptor);
      scene.paramsDirty = true;
      scene.dirty = true;
      if (options.onParamChange) options.onParamChange(scene, name, scene.values[name]);
    }

    function setParamByName(name, value) {
      for (const scene of scenes) {
        const descriptor = scene.description.params.find(function (item) { return item.name === name; });
        if (!descriptor) continue;
        try {
          scene.values[name] = normalizeParam(value, descriptor);
          scene.paramsDirty = true;
          scene.dirty = true;
          if (options.onParamChange) options.onParamChange(scene, name, scene.values[name]);
        } catch (error) {
          // Shared controls may target scenes with a narrower enum/range.
        }
      }
    }

    function setPlaying(sceneOrId, value) {
      const scene = findScene(sceneOrId);
      scene.playing = Boolean(value);
      scene.dirty = true;
    }

    function restart(sceneOrId) {
      const scene = findScene(sceneOrId);
      scene.timeMs = 0;
      if (scene.chapters.length > 1) activateChapter(scene, chapterFor(scene.chapters, 0));
      scene.lastTick = -1;
      scene.dirty = true;
    }

    function seek(sceneOrId, timeMs) {
      const scene = findScene(sceneOrId);
      const next = Number(timeMs);
      if (!Number.isFinite(next)) return;
      scene.timeMs = scene.loopMs > 0 ? clamp(next, 0, scene.loopMs) : Math.max(0, next);
      if (scene.chapters.length > 1) activateChapter(scene, chapterFor(scene.chapters, scene.timeMs));
      scene.lastTick = Math.floor(scene.timeMs * scene.fps / 1000);
      scene.dirty = true;
    }

    function destroy() {
      if (destroyed) return;
      destroyed = true;
      frameHook = null;
      for (const scene of scenes) {
        for (const chapter of scene.chapters) pf.dsl.destroy(chapter.handle);
      }
      scenes.length = 0;
      if (!options.libraryCache) libraryCache.destroy();
    }

    function renderControls(scene, container, settings) {
      const broadcast = !settings || settings.broadcast !== false;
      container.replaceChildren();
      for (const descriptor of scene.description.params) {
        container.appendChild(createControl(descriptor, scene.values[descriptor.name], function (name, value) {
          if (broadcast) setParamByName(name, value);
          else setParam(scene, name, value);
          const output = container.querySelector('[data-param="' + name + '"] output');
          if (output) output.textContent = String(value);
        }));
      }
    }

    function renderCardControls(scene, container, settings) {
      settings = settings || {};
      const transport = settings.transport || 'none';
      if (!['none', 'play', 'timeline'].includes(transport)) throw new Error('unknown card transport ' + transport);
      const hasParams = scene.description.params.length > 0;
      container.replaceChildren();
      container.hidden = transport === 'none' && !hasParams;
      frameHook = null;
      if (transport === 'none') {
        if (hasParams) {
          const params = element('div', 'pxs-params');
          container.appendChild(params);
          renderControls(scene, params, { broadcast: false });
        }
        return;
      }

      const toolbar = element('div', 'pxs-transport');
      const play = element('button', '', scene.playing ? '暂停' : '播放');
      play.type = 'button';
      play.addEventListener('click', function () {
        setPlaying(scene, !scene.playing);
        syncPlayback();
      });
      const restartButton = element('button', '', '重启');
      restartButton.type = 'button';
      restartButton.addEventListener('click', function () {
        restart(scene);
        syncPlayback();
      });
      toolbar.appendChild(play);
      toolbar.appendChild(restartButton);

      let seekInput = null;
      let timeOutput = null;
      if (transport === 'timeline') {
        seekInput = element('input');
        seekInput.type = 'range';
        seekInput.min = '0';
        seekInput.max = String(scene.definition.seekMax || scene.loopMs || 10000);
        seekInput.step = '1';
        seekInput.setAttribute('aria-label', 'Time');
        seekInput.addEventListener('input', function () {
          seek(scene, Number(seekInput.value));
          timeOutput.textContent = (scene.timeMs / 1000).toFixed(2) + ' s';
        });
        timeOutput = element('output', 'pxs-time', '0.00 s');
        toolbar.appendChild(seekInput);
        toolbar.appendChild(timeOutput);
      }
      container.appendChild(toolbar);

      if (hasParams) {
        const params = element('div', 'pxs-params');
        container.appendChild(params);
        renderControls(scene, params, { broadcast: false });
      }

      function syncPlayback() {
        if (!scenes.includes(scene)) return;
        play.textContent = scene.playing ? '暂停' : '播放';
        play.setAttribute('aria-pressed', scene.playing ? 'true' : 'false');
        if (seekInput) {
          seekInput.max = String(scene.definition.seekMax || scene.loopMs || 10000);
          seekInput.value = String(Math.round(scene.timeMs));
        }
        if (timeOutput) timeOutput.textContent = (scene.timeMs / 1000).toFixed(2) + ' s';
      }

      syncPlayback();
      frameHook = syncPlayback;
    }

    function fit() {
      for (const scene of scenes) {
        if (window.PFBoot) window.PFBoot.fitCanvas(scene.canvas);
      }
    }

    return {
      init, paint, fit, setParam, setParamByName, setPlaying, restart, seek,
      renderControls, renderCardControls, destroy, scenes, failures,
      set onFrame(value) { frameHook = value; },
    };
  }

  window.PFPxsApp = {
    create: function (pf, options) {
      return createController(pf, options);
    },
    createLibraryCache,
    fetchText,
    control: createControl,
    hashRgba,
  };
})();

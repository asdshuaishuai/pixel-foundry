// Demo-only gallery lifecycle: bounded lazy controllers, visibility, one RAF and
// teardown. Card DOM/filtering/URL policy lives in demo-gallery-dom.js.
(function () {
  'use strict';

  window.__pfDemoGalleryModuleStarted = true;

  const PRELOAD_MARGIN = 600;
  const MAX_SCENES = 24;
  const MAX_HANDLES = 31; // Scene and library handles share the engine's <32 budget.
  const MAX_PENDING_LOADS = 8;
  const MAX_QUEUE = 8;
  const LOAD_TIMEOUT_MS = 15000;

  function createGallery(options) {
    const manifest = options.manifest;
    const boot = options.boot;
    const view = window.PFDemoGalleryDOM.create({
      manifest,
      root: options.root,
      boot,
      onCardHidden: function (card) {
        if (card.controller) evictCard(card);
      },
      onFilterChange: function () {
        refreshVisibility();
      },
      onReveal: function () {
        refreshVisibility();
      },
    });
    const cards = view.cards;
    const loadedIds = new Set();
    const queue = [];
    let engine = null;
    let libraryCache = null;
    let destroyed = false;
    let readyAnnounced = false;
    let rafId = 0;
    let visibilityDirty = true;
    let visibilityTimer = 0;
    let observer = null;
    let vfxSelection = { selected: 233, effect: 233, seed: 17 };

    function handleReserve(card) {
      const chapterCount = card.definition.sequence ? card.definition.sequence.length : 1;
      return chapterCount + ((card.definition.libraries || []).length);
    }

    function activeCards() {
      return cards.filter(function (card) { return Boolean(card.controller); });
    }

    function usedHandles() {
      return activeCards().reduce(function (total, card) { return total + handleReserve(card); }, 0);
    }

    function snapshot(card) {
      if (!card.scene) return;
      card.timeMs = card.scene.timeMs;
      card.playing = card.scene.playing;
      card.values = Object.assign({}, card.scene.values);
    }

    function setCardState(card, state) {
      view.setCardState(card, state);
    }

    function clearFrameError(card) {
      view.clearFrameError(card);
    }

    function publicCard(card) {
      return Object.freeze({
        id: card.definition.id,
        canvas: card.definition.canvas,
        category: card.definition.category,
        family: card.definition.family,
        title: card.definition.title,
        transport: card.definition.transport,
        loaded: Boolean(card.scene),
        loading: card.loading,
        active: Boolean(card.controller),
        visible: card.visible,
        near: card.near,
        hidden: card.root.hidden,
        controlsHidden: card.controls.hidden,
        error: card.error,
      });
    }

    function emitState() {
      if (destroyed || !options.onState) return;
      const active = activeCards();
      options.onState({
        total: cards.length,
        matching: view.matchingCount,
        loaded: loadedIds.size,
        active: active.length,
        loading: active.filter(function (card) { return card.loading; }).length,
        visible: cards.filter(function (card) { return card.visible && Boolean(card.scene); }).length,
        failed: cards.filter(function (card) { return card.error; }).length,
        engineReady: Boolean(engine),
      });
    }

    function announceReady() {
      if (readyAnnounced) return;
      readyAnnounced = true;
      if (options.onReady) options.onReady();
    }

    function renderCardControls(card) {
      if (!card.controller || !card.scene) return;
      card.controller.renderCardControls(card.scene, card.controls, { transport: card.definition.transport });
    }

    function syncLinkedParam(targetId, name, value) {
      const target = view.getCard(targetId);
      if (!target) return;
      target.values[name] = value;
      if (!target.controller || !target.scene) return;
      if (target.scene.values[name] === value) return;
      target.controller.setParam(target.scene, name, value);
      renderCardControls(target);
    }

    function onParamChange(card, scene, name, value) {
      card.values[name] = value;
      if (card.definition.id === 'vfxGallery') {
        if (name === 'selected') {
          vfxSelection.selected = value;
          syncLinkedParam('vfxStage', 'effect', value);
        } else if (name === 'seed') {
          vfxSelection.seed = value;
          syncLinkedParam('vfxStage', 'seed', value);
        }
      } else if (card.definition.id === 'vfxStage') {
        if (name === 'effect') {
          vfxSelection.effect = value;
          syncLinkedParam('vfxGallery', 'selected', value);
        } else if (name === 'seed') {
          vfxSelection.seed = value;
          syncLinkedParam('vfxGallery', 'seed', value);
        }
      }
      if (card.controller && card.scene) card.controller.paint(performance.now());
    }

    function definitionFor(card) {
      const definition = Object.assign({}, card.definition);
      if (card.timeMs) definition.timeMs = card.timeMs;
      if (typeof card.playing === 'boolean') definition.playing = card.playing;
      if (Object.keys(card.values).length) definition.params = Object.assign({}, card.values);
      return definition;
    }

    function failCard(card, error) {
      if (destroyed) return;
      const reason = error && error.message ? error.message : String(error);
      snapshot(card);
      card.generation += 1;
      if (card.loadTimer) clearTimeout(card.loadTimer);
      card.loadTimer = 0;
      if (card.controller) card.controller.destroy();
      card.controller = null;
      card.scene = null;
      card.loading = false;
      card.queued = false;
      card.error = reason;
      card.controls.replaceChildren();
      card.controls.hidden = true;
      setCardState(card, 'error');
      boot.markFrameFailed(card.canvas, reason);
      emitState();
    }

    function evictCard(card) {
      snapshot(card);
      card.generation += 1;
      if (card.loadTimer) clearTimeout(card.loadTimer);
      card.loadTimer = 0;
      if (card.controller) card.controller.destroy();
      card.controller = null;
      card.scene = null;
      card.loading = false;
      card.queued = false;
      card.controls.replaceChildren();
      card.controls.hidden = true;
      setCardState(card, 'idle');
    }

    function loadCard(card) {
      if (destroyed || !engine || card.controller || !card.near || card.root.hidden) return;
      const active = activeCards();
      if (active.length >= MAX_SCENES || usedHandles() + handleReserve(card) > MAX_HANDLES) return;
      const generation = ++card.generation;
      card.loading = true;
      card.error = '';
      clearFrameError(card);
      setCardState(card, 'loading');
      const controller = options.createController(engine, {
        scenes: [definitionFor(card)],
        libraryCache,
        onParamChange: function (scene, name, value) { onParamChange(card, scene, name, value); },
      });
      card.controller = controller;
      emitState();
      card.loadTimer = setTimeout(function () {
        if (generation === card.generation && card.loading) failCard(card, new Error('场景加载超时。'));
      }, LOAD_TIMEOUT_MS);

      Promise.resolve()
        .then(function () { return controller.init(); })
        .then(function (result) {
          if (destroyed || generation !== card.generation || card.controller !== controller) return;
          if (!result.loaded || result.failed) {
            const failure = controller.failures[0];
            throw new Error(failure ? failure.message : '场景未加载。');
          }
          card.loading = false;
          card.scene = controller.scenes[0];
          card.timeMs = card.scene.timeMs;
          card.playing = card.scene.playing;
          card.values = Object.assign({}, card.scene.values);
          if (card.definition.id === 'vfxGallery') {
            card.values.selected = vfxSelection.selected;
            card.values.seed = vfxSelection.seed;
            controller.setParam(card.scene, 'selected', vfxSelection.selected);
            controller.setParam(card.scene, 'seed', vfxSelection.seed);
          } else if (card.definition.id === 'vfxStage') {
            card.values.effect = vfxSelection.effect;
            card.values.seed = vfxSelection.seed;
            controller.setParam(card.scene, 'effect', vfxSelection.effect);
            controller.setParam(card.scene, 'seed', vfxSelection.seed);
          }
          renderCardControls(card);
          controller.paint(performance.now());
          if (boot.fitCanvas) boot.fitCanvas(card.canvas);
          setCardState(card, 'ready');
          loadedIds.add(card.definition.id);
          announceReady();
          emitState();
        })
        .catch(function (error) {
          if (!destroyed && generation === card.generation) failCard(card, error);
        })
        .finally(function () {
          if (generation !== card.generation || destroyed) return;
          if (card.loadTimer) clearTimeout(card.loadTimer);
          card.loadTimer = 0;
          card.loading = false;
          emitState();
          reconcile();
        });
    }

    function pumpQueue() {
      if (destroyed || !engine) return;
      while (queue.length) {
        const loading = activeCards().filter(function (card) { return card.loading; }).length;
        if (loading >= MAX_PENDING_LOADS) break;
        queue.sort(function (left, right) { return left.distance - right.distance || left.index - right.index; });
        const activeCount = activeCards().length;
        const handles = usedHandles();
        const index = queue.findIndex(function (card) {
          return card.near && !card.root.hidden && !card.controller && !card.loading
            && activeCount < MAX_SCENES && handles + handleReserve(card) <= MAX_HANDLES;
        });
        if (index < 0) break;
        const card = queue[index];
        queue.splice(index, 1);
        card.queued = false;
        loadCard(card);
      }
    }

    function enqueueCard(card) {
      if (!card.near || card.root.hidden || card.controller || card.queued || card.error || !engine) return;
      if (queue.length >= MAX_QUEUE) return;
      queue.push(card);
      card.queued = true;
    }

    function enforceCapacity() {
      let active = activeCards();
      let handles = usedHandles();
      while (active.length > MAX_SCENES || handles > MAX_HANDLES) {
        const candidates = active.slice().sort(function (left, right) {
          if (left.visible !== right.visible) return left.visible ? 1 : -1;
          return right.distance - left.distance || right.index - left.index;
        });
        const card = candidates[0];
        if (!card) break;
        evictCard(card);
        active = activeCards();
        handles = usedHandles();
      }
    }

    function reconcile() {
      if (destroyed) return;
      for (let index = queue.length - 1; index >= 0; index--) {
        const card = queue[index];
        if (!card.near || card.root.hidden || card.controller) {
          card.queued = false;
          queue.splice(index, 1);
        }
      }
      for (const card of cards) {
        if (card.controller && !card.near && !card.visible) evictCard(card);
      }
      enforceCapacity();
      const candidates = cards.filter(function (card) {
        return card.near && !card.root.hidden && !card.controller && !card.queued && !card.error;
      }).sort(function (left, right) { return left.distance - right.distance || left.index - right.index; });
      for (const card of candidates) {
        if (queue.length >= MAX_QUEUE) break;
        enqueueCard(card);
      }
      pumpQueue();
      emitState();
    }

    function updateVisibility() {
      visibilityDirty = false;
      const viewportHeight = window.innerHeight || document.documentElement.clientHeight || 0;
      for (const card of cards) {
        if (card.root.hidden) {
          card.near = false;
          card.visible = false;
          continue;
        }
        const rect = card.root.getBoundingClientRect();
        const wasNear = card.near;
        card.visible = rect.bottom > 0 && rect.top < viewportHeight;
        card.near = rect.bottom >= -PRELOAD_MARGIN && rect.top <= viewportHeight + PRELOAD_MARGIN;
        card.distance = card.visible ? 0 : rect.bottom < 0 ? -rect.bottom : Math.max(0, rect.top - viewportHeight);
        if (card.near && !wasNear) {
          card.error = '';
          clearFrameError(card);
          if (card.state === 'error') setCardState(card, 'idle');
        }
        if (!card.near && wasNear) {
          card.queued = false;
          const queuedIndex = queue.indexOf(card);
          if (queuedIndex >= 0) queue.splice(queuedIndex, 1);
        }
      }
    }

    function refreshVisibility() {
      if (destroyed) return;
      updateVisibility();
      reconcile();
    }

    function scheduleVisibility() {
      if (destroyed || visibilityTimer) return;
      visibilityTimer = setTimeout(function () {
        visibilityTimer = 0;
        refreshVisibility();
      }, 16);
    }

    function paint(now) {
      if (destroyed || document.hidden) return;
      for (const card of cards) {
        if (!card.visible || !card.controller || !card.scene) continue;
        try {
          card.controller.paint(now);
        } catch (error) {
          failCard(card, error);
        }
      }
    }

    function frame(now) {
      rafId = requestAnimationFrame(frame);
      if (destroyed || document.hidden) return;
      if (visibilityDirty) refreshVisibility();
      paint(now);
    }

    function startLoop() {
      if (!rafId && !destroyed) rafId = requestAnimationFrame(frame);
    }

    function stopLoop() {
      if (rafId) cancelAnimationFrame(rafId);
      rafId = 0;
    }

    function setupObserver() {
      if (!('IntersectionObserver' in window)) return;
      observer = new IntersectionObserver(function (entries) {
        for (const entry of entries) {
          const card = view.getCard(entry.target.dataset.id);
          if (!card) continue;
          const wasNear = card.near;
          card.near = entry.isIntersecting;
          if (card.near && !wasNear) {
            card.error = '';
            clearFrameError(card);
            if (card.state === 'error') setCardState(card, 'idle');
          }
        }
        visibilityDirty = true;
      }, { root: null, rootMargin: PRELOAD_MARGIN + 'px 0px', threshold: 0 });
      for (const card of cards) observer.observe(card.root);
    }

    function onScroll() {
      scheduleVisibility();
    }

    function onResize() {
      scheduleVisibility();
      for (const card of cards) {
        if (card.root.hidden) continue;
        if (card.controller) card.controller.fit();
        else if (boot.fitCanvas) boot.fitCanvas(card.canvas);
      }
    }

    function onVisibilityChange() {
      if (document.hidden) stopLoop();
      else {
        refreshVisibility();
        startLoop();
      }
    }

    function attachLoaderEvents() {
      window.addEventListener('scroll', onScroll, { passive: true });
      window.addEventListener('resize', onResize);
      document.addEventListener('visibilitychange', onVisibilityChange);
    }

    function detachLoaderEvents() {
      window.removeEventListener('scroll', onScroll);
      window.removeEventListener('resize', onResize);
      document.removeEventListener('visibilitychange', onVisibilityChange);
    }

    async function start() {
      if (destroyed) return;
      view.render();
      view.attachEvents();
      attachLoaderEvents();
      setupObserver();
      view.readUrlState();
      view.applyFilters(false);
      view.revealHash();
      startLoop();
      emitState();
      engine = await options.getEngine();
      if (destroyed) return;
      libraryCache = window.PFPxsApp.createLibraryCache(engine, window.PFPxsApp.fetchText);
      visibilityDirty = true;
      updateVisibility();
      reconcile();
      emitState();
    }

    function pageHide() {
      stopLoop();
      if (visibilityTimer) clearTimeout(visibilityTimer);
      visibilityTimer = 0;
      queue.length = 0;
      for (const card of cards) {
        card.queued = false;
        if (card.controller) evictCard(card);
      }
      emitState();
    }

    function pageShow() {
      if (destroyed) return;
      refreshVisibility();
      startLoop();
    }

    function destroy() {
      if (destroyed) return;
      destroyed = true;
      stopLoop();
      if (visibilityTimer) clearTimeout(visibilityTimer);
      visibilityTimer = 0;
      if (observer) observer.disconnect();
      detachLoaderEvents();
      view.destroy();
      queue.length = 0;
      for (const card of cards) {
        if (card.loadTimer) clearTimeout(card.loadTimer);
        if (card.controller) card.controller.destroy();
        card.controller = null;
        card.scene = null;
        card.loading = false;
        card.queued = false;
      }
      if (libraryCache) libraryCache.destroy();
      if (window.__pfDemoGallery === api) delete window.__pfDemoGallery;
    }

    const api = {
      start,
      pageHide,
      pageShow,
      destroy,
      setCategory: view.setCategory,
      setSearch: view.setSearch,
      getCard: function (id) {
        const card = view.getCard(id);
        return card ? publicCard(card) : null;
      },
      get cards() { return Object.freeze(cards.map(publicCard)); },
      get activeCount() { return activeCards().length; },
      get loadedCount() { return loadedIds.size; },
      get matchingCount() { return view.matchingCount; },
      get category() { return view.category; },
      get search() { return view.search; },
    };
    window.__pfDemoGallery = api;
    return api;
  }

  window.PFDemoGallery = { create: createGallery };
})();

// Demo gallery DOM, filtering and URL policy. No engine handles or RAF policy.
(function () {
  'use strict';

  window.__pfDemoGalleryDomModuleStarted = true;

  function element(tag, className, text) {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (text !== undefined) node.textContent = text;
    return node;
  }

  function normalize(text) {
    return String(text || '').trim().toLocaleLowerCase();
  }

  function createGalleryView(options) {
    const manifest = options.manifest;
    const root = options.root;
    const boot = options.boot;
    const categories = manifest.categories.slice();
    const categoryIds = categories.map(function (category) { return category.id; });
    const familyOrder = manifest.familyOrder || [];
    const definitions = manifest.scenes.map(function (definition, index) {
      return { definition, index };
    }).sort(function (left, right) {
      const categoryDelta = categoryIds.indexOf(left.definition.category) - categoryIds.indexOf(right.definition.category);
      if (categoryDelta) return categoryDelta;
      const familyDelta = familyOrder.indexOf(left.definition.family) - familyOrder.indexOf(right.definition.family);
      return familyDelta || left.index - right.index;
    });

    const cards = [];
    const cardsById = new Map();
    const headings = [];
    let activeCategory = 'all';
    let searchText = '';
    let matchingCount = definitions.length;
    let searchTimer = 0;
    let destroyed = false;

    function setCardState(card, state) {
      card.state = state;
      card.root.dataset.state = state;
      card.root.setAttribute('aria-busy', state === 'loading' ? 'true' : 'false');
    }

    function clearFrameError(card) {
      card.frame.classList.remove('pf-frame-failed');
      card.canvas.classList.remove('pf-canvas-failed');
      card.canvas.removeAttribute('data-pf-error');
      const note = card.frame.querySelector('.pf-frame-error');
      if (note) note.remove();
    }

    function createCard(entry) {
      const definition = entry.definition;
      const article = element('article', 'demo-card layout-' + (definition.layout || 'standard'));
      article.dataset.id = definition.id;
      article.dataset.category = definition.category;
      article.dataset.family = definition.family;
      article.style.setProperty('--canvas-width', String(definition.width || 320));
      article.style.setProperty('--canvas-height', String(definition.height || 180));
      const heading = element('h3');
      const link = element('a', '', definition.title);
      link.href = '#' + encodeURIComponent(definition.id);
      heading.appendChild(link);
      article.appendChild(heading);
      if (definition.summary) article.appendChild(element('p', 'demo-summary', definition.summary));
      const frameNode = element('div', 'canvas-frame');
      const canvas = document.createElement('canvas');
      canvas.id = definition.canvas;
      canvas.width = definition.width || 320;
      canvas.height = definition.height || 180;
      canvas.setAttribute('role', 'img');
      canvas.setAttribute('aria-label', definition.title);
      frameNode.appendChild(canvas);
      article.appendChild(frameNode);
      const controls = element('div', 'demo-controls pxs-controls');
      controls.hidden = true;
      article.appendChild(controls);
      root.appendChild(article);
      const card = {
        definition, index: entry.index, root: article, canvas, frame: frameNode, controls,
        values: {}, timeMs: definition.timeMs || 0, playing: definition.playing !== false,
        controller: null, scene: null, loading: false, queued: false,
        visible: false, near: false, distance: Infinity, error: '', state: 'idle', generation: 0, loadTimer: 0,
      };
      cards.push(card);
      cardsById.set(definition.id, card);
      setCardState(card, 'idle');
      if (boot.fitCanvas) boot.fitCanvas(canvas);
      return card;
    }

    function createHeadings() {
      for (const category of categories) {
        const members = cards.filter(function (card) { return card.definition.category === category.id; });
        if (!members.length) continue;
        const heading = element('h2', 'demo-category-heading');
        heading.dataset.category = category.id;
        heading.appendChild(element('span', 'demo-category-label', category.label));
        heading.appendChild(element('span', 'category-count', String(members.length)));
        root.insertBefore(heading, members[0].root);
        headings.push({ category, heading, total: members.length });
      }
    }

    function renderCategories() {
      const nav = document.getElementById('demo-categories');
      if (!nav) return;
      nav.replaceChildren();
      const all = element('button', 'category-chip', '全部');
      all.type = 'button';
      all.dataset.category = 'all';
      all.setAttribute('aria-pressed', 'true');
      all.appendChild(element('span', 'category-count', String(cards.length)));
      nav.appendChild(all);
      for (const category of categories) {
        const button = element('button', 'category-chip', category.label);
        button.type = 'button';
        button.dataset.category = category.id;
        button.setAttribute('aria-pressed', 'false');
        button.appendChild(element('span', 'category-count', String(cards.filter(function (card) {
          return card.definition.category === category.id;
        }).length)));
        nav.appendChild(button);
      }
    }

    function updateCategoryChips() {
      const nav = document.getElementById('demo-categories');
      if (!nav) return;
      for (const button of nav.querySelectorAll('[data-category]')) {
        button.setAttribute('aria-pressed', button.dataset.category === activeCategory ? 'true' : 'false');
      }
    }

    function syncUrl(clearHash) {
      const url = new URL(location.href);
      if (activeCategory === 'all') url.searchParams.delete('category');
      else url.searchParams.set('category', activeCategory);
      if (searchText) url.searchParams.set('q', searchText);
      else url.searchParams.delete('q');
      if (clearHash) url.hash = '';
      try { history.replaceState(null, '', url.href); } catch (error) { /* file:// previews */ }
    }

    function applyFilters(clearHash) {
      const query = normalize(searchText);
      const visibleByCategory = Object.fromEntries(categoryIds.map(function (id) { return [id, 0]; }));
      matchingCount = 0;
      for (const card of cards) {
        const categoryLabel = (categories.find(function (category) { return category.id === card.definition.category; }) || {}).label || '';
        const haystack = normalize([
          card.definition.title, card.definition.summary, card.definition.id, card.definition.family,
          categoryLabel, card.definition.file,
        ].join(' '));
        const matches = (activeCategory === 'all' || card.definition.category === activeCategory) && (!query || haystack.includes(query));
        const wasHidden = card.root.hidden;
        card.root.hidden = !matches;
        if (!matches) {
          card.near = false;
          card.visible = false;
          card.queued = false;
          if (options.onCardHidden) options.onCardHidden(card);
        } else {
          matchingCount += 1;
          visibleByCategory[card.definition.category] += 1;
          if (wasHidden) {
            card.error = '';
            clearFrameError(card);
            if (card.state === 'error') setCardState(card, 'idle');
          }
        }
      }
      for (const entry of headings) {
        const count = visibleByCategory[entry.category.id];
        entry.heading.hidden = activeCategory !== 'all' || count === 0;
        entry.heading.querySelector('.category-count').textContent = String(count);
      }
      const empty = document.getElementById('demo-empty');
      if (empty) empty.hidden = matchingCount !== 0;
      updateCategoryChips();
      if (clearHash) syncUrl(true);
      if (options.onFilterChange) options.onFilterChange();
    }

    function setCategory(categoryId) {
      activeCategory = categoryId === 'all' || categoryIds.includes(categoryId) ? categoryId : 'all';
      applyFilters(true);
    }

    function setSearch(text) {
      searchText = String(text || '');
      const input = document.getElementById('demo-search');
      if (input && input.value !== searchText) input.value = searchText;
      applyFilters(true);
    }

    function readUrlState() {
      const params = new URLSearchParams(location.search);
      const category = params.get('category');
      activeCategory = category === 'all' || categoryIds.includes(category) ? category : 'all';
      searchText = params.get('q') || '';
      const input = document.getElementById('demo-search');
      if (input) input.value = searchText;
    }

    function revealHash() {
      let id = '';
      try { id = decodeURIComponent(location.hash.replace(/^#/, '')); } catch (error) { return false; }
      const card = cardsById.get(id);
      if (!card) return false;
      activeCategory = 'all';
      searchText = '';
      const input = document.getElementById('demo-search');
      if (input) input.value = '';
      applyFilters(false);
      syncUrl(false);
      card.root.scrollIntoView({ block: 'center', behavior: 'auto' });
      card.root.classList.add('is-target');
      setTimeout(function () { card.root.classList.remove('is-target'); }, 1400);
      if (options.onReveal) options.onReveal(card);
      return true;
    }

    function onCategoryClick(event) {
      const button = event.target.closest('[data-category]');
      if (button) setCategory(button.dataset.category);
    }

    function onSearchInput(event) {
      clearTimeout(searchTimer);
      const value = event.target.value;
      searchTimer = setTimeout(function () { setSearch(value); }, 120);
    }

    function onHashChange() {
      revealHash();
    }

    function attachEvents() {
      const nav = document.getElementById('demo-categories');
      if (nav) nav.addEventListener('click', onCategoryClick);
      const search = document.getElementById('demo-search');
      if (search) search.addEventListener('input', onSearchInput);
      window.addEventListener('hashchange', onHashChange);
    }

    function detachEvents() {
      clearTimeout(searchTimer);
      const nav = document.getElementById('demo-categories');
      if (nav) nav.removeEventListener('click', onCategoryClick);
      const search = document.getElementById('demo-search');
      if (search) search.removeEventListener('input', onSearchInput);
      window.removeEventListener('hashchange', onHashChange);
    }

    function render() {
      for (const entry of definitions) createCard(entry);
      createHeadings();
      renderCategories();
    }

    function destroy() {
      if (destroyed) return;
      destroyed = true;
      detachEvents();
    }

    return {
      render, attachEvents, destroy, applyFilters, readUrlState, revealHash,
      setCategory, setSearch, setCardState, clearFrameError,
      getCard: function (id) { return cardsById.get(id) || null; },
      get cards() { return cards; },
      get headings() { return headings; },
      get matchingCount() { return matchingCount; },
      get category() { return activeCategory; },
      get search() { return searchText; },
    };
  }

  window.PFDemoGalleryDOM = { create: createGalleryView };
})();

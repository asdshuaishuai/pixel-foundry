// Shared classic-script bootstrap for the demo pages. The HTML loads this
// file with a cache-busting query, so engine script/WASM refreshes never get
// stuck behind a stale browser cache; no static ES module graph is required.
(function () {
  'use strict';

  var HTTP_HINT = '请使用本地 HTTP 服务打开本页：在仓库根目录执行 `npm run demo`，然后访问 http://127.0.0.1:8898/demo/index.html（不要用 file:// 或预览容器打开）。';
  var DEFAULT_WATCHDOG_MS = 8000;
  var enginePromise = null;

  function sleep(ms) {
    return new Promise(function (resolve) { setTimeout(resolve, ms); });
  }

  function setStatus(state, text) {
    var statusEl = document.getElementById('pf-status');
    if (!statusEl) return;
    statusEl.setAttribute('data-state', state);
    if (typeof text === 'string') statusEl.textContent = text;
  }

  function fitCanvas(canvas) {
    var frame = canvas && canvas.parentElement;
    if (!frame) return;
    var width = canvas.width || parseInt(canvas.getAttribute('width'), 10) || 320;
    var height = canvas.height || parseInt(canvas.getAttribute('height'), 10) || 180;
    var available = Math.max(1, frame.clientWidth - 20);
    var scale = Math.floor(available / width);
    if (scale >= 1) {
      canvas.style.width = (width * scale) + 'px';
      canvas.style.height = (height * scale) + 'px';
    } else {
      canvas.style.width = available + 'px';
      canvas.style.height = 'auto';
    }
  }

  function fitAll(canvases) {
    var list = canvases || Array.prototype.slice.call(document.querySelectorAll('canvas'));
    for (var i = 0; i < list.length; i++) fitCanvas(list[i]);
  }

  function drawErrorPlaceholder(canvas, message) {
    canvas.setAttribute('data-pf-error', 'true');
    var ctx = null;
    try { ctx = canvas.getContext('2d'); } catch (err) { ctx = null; }
    if (!ctx) return;
    var width = canvas.width;
    var height = canvas.height;
    if (!width || !height) { width = canvas.width = 320; height = canvas.height = 180; }
    ctx.save();
    ctx.imageSmoothingEnabled = false;
    ctx.fillStyle = '#2a1318';
    ctx.fillRect(0, 0, width, height);
    ctx.strokeStyle = 'rgba(239, 125, 87, 0.35)';
    ctx.lineWidth = 1;
    for (var x = -height; x < width; x += 16) {
      ctx.beginPath();
      ctx.moveTo(x, height);
      ctx.lineTo(x + height, 0);
      ctx.stroke();
    }
    ctx.strokeStyle = '#ef7d57';
    ctx.lineWidth = 2;
    ctx.strokeRect(1, 1, width - 2, height - 2);
    ctx.fillStyle = '#ffd7cc';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    var big = width >= 300 ? 16 : 12;
    ctx.font = 'bold ' + big + 'px ui-monospace, Menlo, Consolas, monospace';
    ctx.fillText('场景加载失败', width / 2, height / 2 - big);
    ctx.font = (width >= 300 ? 11 : 9) + 'px ui-monospace, Menlo, Consolas, monospace';
    ctx.fillStyle = '#ffb199';
    var text = String(message || '未知错误').replace(/\s+/g, ' ');
    var maxChars = width >= 300 ? 46 : 24;
    var lineHeight = big + 2;
    for (var i = 0; i < 3 && text.length > 0; i++) {
      var chunk = text.slice(0, maxChars);
      text = text.slice(maxChars);
      if (i === 2 && text.length > 0 && chunk.length > 1) chunk = chunk.slice(0, chunk.length - 1) + '…';
      ctx.fillText(chunk, width / 2, height / 2 + i * lineHeight + 6);
    }
    ctx.restore();
  }

  function markFrameFailed(target, message) {
    var canvas = target;
    var frame = null;
    if (canvas && canvas.tagName === 'CANVAS') {
      frame = canvas.parentElement;
    } else if (canvas && canvas.classList && canvas.classList.contains('canvas-frame')) {
      frame = canvas;
      canvas = frame.querySelector('canvas');
    } else {
      canvas = null;
    }
    if (canvas) {
      drawErrorPlaceholder(canvas, message);
      fitCanvas(canvas);
      canvas.classList.add('pf-canvas-failed');
    }
    if (frame) {
      frame.classList.add('pf-frame-failed');
      var note = frame.querySelector('.pf-frame-error');
      if (!note) {
        note = document.createElement('div');
        note.className = 'pf-frame-error';
        note.setAttribute('role', 'alert');
        frame.appendChild(note);
      }
      note.textContent = '渲染失败：' + String(message || '未知错误');
    }
  }

  function markCanvasesFailed(views, message) {
    var keys = Object.keys(views || {});
    for (var i = 0; i < keys.length; i++) {
      var view = views[keys[i]];
      if (view && view.canvas) markFrameFailed(view.canvas, message);
    }
  }

  function createWatchdog() {
    var timer = null;
    var cancelled = false;
    var fired = false;

    function clearTimer() {
      if (timer !== null) clearTimeout(timer);
      timer = null;
    }

    function cancel() {
      cancelled = true;
      clearTimer();
    }

    function arm(timeoutMs, onTimeout) {
      if (cancelled || fired) return null;
      clearTimer();
      timer = setTimeout(function () {
        timer = null;
        if (cancelled) return;
        fired = true;
        onTimeout();
      }, timeoutMs);
      return timer;
    }

    return {
      arm: arm,
      cancel: cancel,
      clearTimer: clearTimer,
      isCancelled: function () { return cancelled; },
      didFire: function () { return fired; },
    };
  }

  function loadScript(src, expectedGlobal) {
    if (expectedGlobal && window[expectedGlobal]) return Promise.resolve(window[expectedGlobal]);
    return new Promise(function (resolve, reject) {
      var script = document.createElement('script');
      var url = new URL(src, document.baseURI);
      url.searchParams.set('v', Date.now());
      script.src = url.href;
      script.onload = function () {
        if (expectedGlobal && !window[expectedGlobal]) {
          reject(new Error(src + ' 未注册 ' + expectedGlobal));
          return;
        }
        resolve(expectedGlobal ? window[expectedGlobal] : undefined);
      };
      script.onerror = function (event) {
        var cause = event && event.error ? event.error : new Error('script load failed');
        reject(new Error('无法加载脚本 ' + src, { cause: cause }));
      };
      document.head.appendChild(script);
    });
  }

  function createPageBoot(options) {
    options = options || {};
    var canvases = options.canvases || Array.prototype.slice.call(document.querySelectorAll('canvas'));
    var readyFlag = options.readyFlag || '__pf_ready';
    var errorFlag = options.errorFlag || '__pf_demo_error';
    var watchdog = createWatchdog();
    var state = { timer: null, fatal: false, partial: false };
    var httpHint = options.httpHint || HTTP_HINT;
    window[readyFlag] = false;
    if (errorFlag) window[errorFlag] = '';

    function isReady() { return Boolean(window[readyFlag]); }
    function isCancelled() { return watchdog.isCancelled(); }

    function clearWatchdog() {
      state.timer = null;
      watchdog.cancel();
    }

    function armWatchdog(message, detail) {
      if (state.fatal || isCancelled() || isReady()) return;
      state.timer = watchdog.arm(options.watchdogMs || DEFAULT_WATCHDOG_MS, function () {
        state.timer = null;
        showFatal(message, detail);
      });
    }

    function markAllFramesFailed(message) {
      for (var i = 0; i < canvases.length; i++) markFrameFailed(canvases[i], message);
    }

    function showFatal(message, detail) {
      if (state.fatal || isCancelled() || isReady()) return;
      state.fatal = true;
      state.timer = null;
      watchdog.cancel();
      var existing = errorFlag ? window[errorFlag] : '';
      if (existing) {
        // Preserve a more specific first error (file:// or a partial scene
        // failure) while still making the failure state visible.
        setStatus('error', existing);
        if (!state.partial) markAllFramesFailed(existing);
        return;
      }
      var text = String(message || '未知错误');
      if (detail) text += '\n' + String(detail);
      if (errorFlag) window[errorFlag] = text;
      setStatus('error', text);
      markAllFramesFailed(text);
    }

    function markReady() {
      if (state.fatal || isCancelled()) return;
      window[readyFlag] = true;
      clearWatchdog();
    }

    var boot = {
      HTTP_HINT: httpHint,
      get fatal() { return state.fatal; },
      get partial() { return state.partial; },
      set partial(value) { state.partial = Boolean(value); },
      get timer() { return state.timer; },
      setStatus: setStatus,
      fitAll: function () { fitAll(canvases); },
      markFrameFailed: markFrameFailed,
      markAllFramesFailed: markAllFramesFailed,
      clearWatchdog: clearWatchdog,
      armWatchdog: armWatchdog,
      showFatal: showFatal,
      markReady: markReady,
      isCancelled: isCancelled,
      isReady: isReady,
    };
    return boot;
  }

  function installErrorHandlers(boot, options) {
    options = options || {};
    var readyFlag = options.readyFlag || '__pf_ready';
    function active() {
      return !window[readyFlag] && !boot.fatal && !(boot.isCancelled && boot.isCancelled());
    }
    window.addEventListener('error', function (event) {
      if (!active()) return;
      var target = event && event.target;
      if (target && target !== window && target.tagName === 'SCRIPT') {
        var src = target.getAttribute('src') || '内联脚本';
        boot.showFatal('模块脚本加载失败：无法加载 ' + src + '。', boot.HTTP_HINT + (event.message ? '\n' + event.message : ''));
        return;
      }
      var reason = (event && event.message) || (event && event.error && event.error.message) || '未知脚本错误';
      var where = event && event.filename ? ' @ ' + event.filename + ':' + (event.lineno || 0) : '';
      boot.showFatal('页面脚本执行失败：' + reason + where, boot.HTTP_HINT);
    }, true);
    window.addEventListener('unhandledrejection', function (event) {
      if (!active()) return;
      var reasonValue = event && event.reason;
      var reason = reasonValue && (reasonValue.message || reasonValue.stack) ? (reasonValue.message || reasonValue.stack) : String(reasonValue);
      boot.showFatal('页面异步加载失败：' + reason, boot.HTTP_HINT);
    });
    document.addEventListener('DOMContentLoaded', function () {
      if (!active() || !options.moduleStartedFlag || window[options.moduleStartedFlag]) return;
      boot.showFatal(
        '模块脚本启动失败：无法加载 ' + (options.moduleLabel || options.moduleStartedFlag) + '。',
        boot.HTTP_HINT + '\n请确认相关脚本与 WASM 资源存在，并通过本地 HTTP 服务访问。'
      );
    });
  }

  async function loadEngineOnce() {
    if (location.protocol !== 'http:' && location.protocol !== 'https:') {
      throw new Error('检测到通过 ' + location.protocol + ' 方式打开页面：预览容器会拦截引擎脚本与 WASM 加载。\n' + HTTP_HINT);
    }
    setStatus('loading', '正在加载引擎脚本 engine/pkg/index.js …');
    var base = new URL('../engine/pkg/index.js', document.baseURI).href;
    var lastError = null;
    for (var attempt = 0; attempt < 2; attempt++) {
      var url = base + (base.indexOf('?') >= 0 ? '&' : '?') + 'v=' + Date.now() + '-' + attempt;
      try {
        var mod = await import(url);
        if (mod && typeof mod.loadPixelFoundry === 'function') {
          setStatus('loading', '正在加载 WASM 引擎 …');
          var wasmUrl = new URL('../engine/pkg/pixel_foundry.wasm', document.baseURI);
          wasmUrl.searchParams.set('v', Date.now() + '-' + attempt);
          return await mod.loadPixelFoundry(wasmUrl);
        }
        throw new Error('engine/pkg/index.js 未导出 loadPixelFoundry');
      } catch (err) {
        lastError = err;
        if (attempt < 1) await sleep(180);
      }
    }
    throw lastError || new Error('无法加载引擎脚本与 WASM');
  }

  function waitForEngine(pending, options) {
    return new Promise(function (resolve, reject) {
      var signal = options.signal;
      var settled = false;
      function cleanup() {
        if (signal) signal.removeEventListener('abort', onAbort);
      }
      function finish(error, value) {
        if (settled) return;
        settled = true;
        cleanup();
        if (error) reject(error);
        else resolve(value);
      }
      function cancelled() {
        return Boolean((options.isCancelled && options.isCancelled()) || (signal && signal.aborted));
      }
      function cancellationError() {
        var err = new Error('引擎加载已取消');
        err.name = 'AbortError';
        return err;
      }
      function onAbort() {
        finish(cancellationError());
      }
      if (cancelled()) {
        finish(cancellationError());
        return;
      }
      if (signal) signal.addEventListener('abort', onAbort, { once: true });
      pending.then(function (engine) {
        finish(cancelled() ? cancellationError() : null, engine);
      }, function (error) {
        finish(cancelled() ? cancellationError() : error);
      });
    });
  }

  async function loadEngine(options) {
    options = options || {};
    if (options.isCancelled && options.isCancelled()) {
      var cancelledError = new Error('引擎加载已取消');
      cancelledError.name = 'AbortError';
      throw cancelledError;
    }
    if (options.signal && options.signal.aborted) {
      var abortedError = new Error('引擎加载已取消');
      abortedError.name = 'AbortError';
      throw abortedError;
    }
    if (!enginePromise) {
      var pending = loadEngineOnce();
      enginePromise = pending;
      pending.catch(function () {
        if (enginePromise === pending) enginePromise = null;
      });
    }
    return waitForEngine(enginePromise, options);
  }

  window.PFBoot = {
    HTTP_HINT: HTTP_HINT,
    sleep: sleep,
    setStatus: setStatus,
    fitCanvas: fitCanvas,
    fitAll: fitAll,
    markFrameFailed: markFrameFailed,
    markCanvasesFailed: markCanvasesFailed,
    createWatchdog: createWatchdog,
    createPageBoot: createPageBoot,
    installErrorHandlers: installErrorHandlers,
    loadScript: loadScript,
    loadEngine: loadEngine,
  };
})();

// Thin engine/bootstrap lifecycle for the demo gallery. Presentation policy and
// scene controllers live in demo-gallery.js and pxs-app.js.
(function () {
  'use strict';

  window.__pfUnifiedStarted = true;

  const PFBoot = window.PFBoot;
  const manifest = window.PFPxsManifest;
  const Gallery = window.PFDemoGallery;
  const boot = PFBoot.createPageBoot({
    canvases: [],
    readyFlag: '__pf_app_ready',
    errorFlag: '__pf_demo_error',
    watchdogMs: 8000,
    httpHint: '请使用本地 HTTP 服务打开本页：在引擎仓库根目录执行 `npm run demo`，然后访问 http://127.0.0.1:8898/demo/index.html（不要用 file:// 或预览容器打开）。',
  });
  PFBoot.installErrorHandlers(boot, { readyFlag: '__pf_app_ready' });

  let engine = null;
  let enginePromise = null;
  let engineAbort = null;
  let gallery = null;
  let fatal = false;
  let disposed = false;
  const watchdog = PFBoot.createWatchdog();

  function updateStatus(state) {
    if (fatal || disposed) return;
    if (!state.engineReady) {
      PFBoot.setStatus('loading', '正在加载引擎与 WASM…');
      return;
    }
    if (state.failed && state.loaded === 0 && state.active === 0) {
      PFBoot.setStatus('error', '可见场景加载失败；滚动或切换分类可重试。');
      return;
    }
    const progress = '已加载 ' + state.loaded + ' / ' + state.total + ' · ' + state.active + ' 个运行中';
    if (state.loading) PFBoot.setStatus('loading', '正在加载 ' + state.loading + ' 个场景… ' + progress);
    else if (state.failed) PFBoot.setStatus('error', progress + ' · ' + state.failed + ' 个场景失败');
    else PFBoot.setStatus('ready', progress);
  }

  function fatalError(error) {
    if (fatal || disposed) return;
    fatal = true;
    watchdog.cancel();
    if (engineAbort) engineAbort.abort();
    if (gallery) gallery.destroy();
    const reason = error && error.message ? error.message : String(error);
    boot.showFatal('引擎或资源加载失败：' + reason, boot.HTTP_HINT);
    for (const canvas of document.querySelectorAll('canvas')) PFBoot.markFrameFailed(canvas, reason);
  }

  function ensureEngine() {
    if (engine) return Promise.resolve(engine);
    if (!enginePromise) {
      engineAbort = new AbortController();
      watchdog.arm(8000, function () {
        fatalError(new Error('页面加载超时（超过 8 秒）：引擎或 WASM 未完成加载。'));
      });
      enginePromise = PFBoot.loadEngine({ signal: engineAbort.signal }).then(function (pf) {
        if (disposed) throw new Error('页面已关闭。');
        engine = pf;
        watchdog.cancel();
        return pf;
      }, function (error) {
        if (!disposed) fatalError(error);
        throw error;
      });
    }
    return enginePromise;
  }

  function destroyGallery() {
    const controller = gallery;
    gallery = null;
    if (controller) controller.destroy();
  }

  function destroy() {
    if (disposed) return;
    disposed = true;
    watchdog.cancel();
    if (engineAbort) engineAbort.abort();
    destroyGallery();
  }

  if (!manifest || !Array.isArray(manifest.scenes) || !Gallery) {
    fatalError(new Error('演示画廊脚本或清单未正确加载。'));
    return;
  }

  gallery = Gallery.create({
    manifest,
    root: document.getElementById('demo-gallery'),
    boot,
    getEngine: ensureEngine,
    createController: function (pf, options) {
      return window.PFPxsApp.create(pf, options);
    },
    onState: updateStatus,
    onReady: function () { boot.markReady(); },
  });

  gallery.start().catch(function (error) {
    if (!disposed) fatalError(error);
  });

  window.addEventListener('pagehide', function (event) {
    if (gallery) gallery.pageHide();
    if (!event.persisted) destroy();
  });
  window.addEventListener('pageshow', function (event) {
    if (event.persisted && gallery) gallery.pageShow();
  });

  window.__pfUnified = {
    get gallery() { return gallery; },
    get engineReady() { return Boolean(engine); },
    destroy,
  };
})();

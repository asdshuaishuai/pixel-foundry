// Thin browser glue: all rendering happens inside the MoonBit -> WebAssembly module.
import { loadPixelFoundry } from '../pkg/index.js';

const views = {
  scene: { canvas: document.getElementById('scene'), frame: document.getElementById('scene-frame'), ctx: null },
  lab: { canvas: document.getElementById('lab'), frame: document.getElementById('lab-frame'), ctx: null },
  tokens: { canvas: document.getElementById('tokens'), frame: document.getElementById('tokens-frame'), ctx: null },
  forge: { canvas: document.getElementById('forge'), frame: document.getElementById('forge-frame'), ctx: null },
  rig: { canvas: document.getElementById('rig'), frame: document.getElementById('rig-frame'), ctx: null },
  blend: { canvas: document.getElementById('blend'), frame: document.getElementById('blend-frame'), ctx: null },
  pattern: { canvas: document.getElementById('pattern'), frame: document.getElementById('pattern-frame'), ctx: null },
  snapshot: { canvas: document.getElementById('snapshot'), frame: document.getElementById('snapshot-frame'), ctx: null },
  timeline: { canvas: document.getElementById('timeline'), frame: document.getElementById('timeline-frame'), ctx: null },
};

const pf = await loadPixelFoundry(new URL('../pkg/pixel_foundry.wasm', import.meta.url));

for (const [name, v] of Object.entries(views)) {
  const { width, height } = pf.size(name);
  v.canvas.width = width;
  v.canvas.height = height;
  v.ctx = v.canvas.getContext('2d', { alpha: false });
  v.ctx.imageSmoothingEnabled = false;
}

function fit() {
  for (const [name, v] of Object.entries(views)) {
    const { width, height } = pf.size(name);
    const avail = Math.max(1, v.frame.clientWidth - 20);
    const scale = Math.max(1, Math.floor(avail / width));
    v.canvas.style.width = `${width * scale}px`;
    v.canvas.style.height = `${height * scale}px`;
  }
}

function paint(now) {
  pf.render(now);
  for (const name of Object.keys(views)) {
    views[name].ctx.putImageData(pf.imageData(name), 0, 0);
  }
  window.__pf_ready = true;
}

function frame(now) {
  paint(now);
  requestAnimationFrame(frame);
}

fit();
window.addEventListener('resize', fit);
requestAnimationFrame(frame);

// Minimal handle SDK example. The implementation lives in pkg/index.js so this
// documentation snippet cannot drift from the public wrapper.
import { loadPixelFoundry, rgba } from '../pkg/index.js';

const pf = await loadPixelFoundry();
const surface = pf.surface.create(64, 64);
const sprite = pf.sprite.create(8, 8);

pf.surface.clear(surface, rgba(26, 28, 44));
pf.sprite.setPixel(sprite, 4, 4, rgba(255, 205, 117));
pf.sprite.draw(surface, sprite, 28, 28, { scale: 2 });

const pixels = pf.surface.pixels(surface);
console.log(pixels.length, pf.surface.size(surface));

pf.sprite.destroy(sprite);
pf.surface.destroy(surface);

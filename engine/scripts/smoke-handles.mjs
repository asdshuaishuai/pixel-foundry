// Handle-based raw SDK smoke checks: surfaces, sprites, animation and stacks.
import { rgba } from './raw-test-utils.mjs';
import { createRawHandleApis } from './raw-handle-api.mjs';

export function runHandleSmoke(instance) {
  const handles = createRawHandleApis(instance);
  // ===== Handle-based SDK smoke tests =====
  const RED = rgba(255, 0, 0);
  const GREEN = rgba(0, 255, 0);
  const BLUE = rgba(0, 0, 255);

  // Surface handles
  const s = handles.surface.create(16, 16);
  if (!s || handles.surface.width(s) !== 16 || handles.surface.height(s) !== 16) throw new Error('surface.create failed');
  if (handles.surface.pixels(s).length !== 16 * 16 * 4) throw new Error('surface.pixels length failed');
  handles.surface.clear(s, BLUE);
  handles.surface.fillRect(s, 2, 2, 4, 4, RED);
  handles.surface.setPixelMode(s, 0, 0, GREEN, 1);
  if (handles.surface.getPixel(s, 2, 2) !== RED) throw new Error('surface.fillRect failed');
  if (handles.surface.getPixel(s, 0, 0) !== rgba(0, 255, 255)) throw new Error('surface.setPixelMode ADD failed');
  handles.surface.polygon(s, [8, 8, 14, 8, 8, 14], GREEN, true);
  if (handles.surface.getPixel(s, 9, 9) !== GREEN) throw new Error('surface.polygon failed');
  const noopFill = handles.surface.create(8, 8);
  handles.surface.fillRect(noopFill, 0, 0, 8, 8, RED);
  handles.surface.floodFill(noopFill, 0, 0, rgba(0, 0, 0, 0));
  handles.surface.floodFill(noopFill, 0, 0, rgba(255, 0, 0, 1));
  if (handles.surface.getPixel(noopFill, 0, 0) !== RED) throw new Error('surface.floodFill no-op altered fill');
  handles.surface.destroy(noopFill);

  // Sprite handles + sheet slicing
  const sp = handles.sprite.create(2, 2);
  handles.sprite.setPixel(sp, 0, 0, RED);
  handles.sprite.setPixel(sp, 1, 0, GREEN);
  if (handles.sprite.getPixel(sp, 0, 0) !== RED) throw new Error('sprite.setPixel failed');
  if (handles.sprite.pixels(sp).length !== 4) throw new Error('sprite.pixels length failed');
  const dst = handles.surface.create(8, 8);
  handles.sprite.draw(dst, sp, 1, 1, { scale: 2 });
  if (handles.surface.getPixel(dst, 1, 1) !== RED || handles.surface.getPixel(dst, 3, 1) !== GREEN) throw new Error('sprite.draw failed');
  const sheet = handles.sprite.create(4, 2);
  handles.sprite.setPixel(sheet, 0, 0, RED);
  handles.sprite.setPixel(sheet, 2, 0, GREEN);
  const frame1 = handles.sprite.sheetFrame(sheet, 2, 1, 1);
  if (handles.sprite.getPixel(frame1, 0, 0) !== GREEN) throw new Error('sprite.sheetFrame failed');

  // Animation handles
  const anim = handles.anim.create([0.1, 0.2], 0);
  if (handles.anim.frameCount(anim) !== 2) throw new Error('anim.create failed');
  handles.anim.advance(anim, 0.15);
  const astate = handles.anim.state(anim);
  if (astate.index !== 1 || !astate.playing || astate.done) throw new Error('anim.advance/state failed');
  if (Math.abs(astate.totalDuration - 0.3) > 1e-9) throw new Error('anim.totalDuration failed');
  if (handles.anim.indexAt(anim, 0.05) !== 0) throw new Error('anim.indexAt failed');
  handles.anim.pause(anim);
  if (handles.anim.playing(anim)) throw new Error('anim.pause failed');
  const animOnce = handles.anim.createEqual(2, 10, 1);
  handles.anim.advance(animOnce, 0.25);
  if (!handles.anim.done(animOnce)) throw new Error('anim.createEqual ONCE failed');

  // SliceStack handles
  const stack = handles.stack.create(2, 1, 2);
  handles.stack.set(stack, 0, 0, 0, RED);
  handles.stack.set(stack, 0, 1, 0, RED);
  handles.stack.set(stack, 1, 0, 0, GREEN);
  handles.stack.set(stack, 1, 1, 0, GREEN);
  handles.stack.buildNormals(stack);
  handles.stack.setEmissive(stack, 1, 0, 0, 255);
  if (!(handles.stack.getNormal(stack, 0, 0, 0) !== 0)) throw new Error('stack.buildNormals failed');
  if (handles.stack.getEmissive(stack, 1, 0, 0) !== 255) throw new Error('stack.setEmissive failed');
  if (handles.stack.pixels(stack).length !== 2 * 1 * 2) throw new Error('stack.pixels length failed');
  const sdst = handles.surface.create(12, 12);
  handles.stack.drawLit(sdst, stack, { x: 5.5, y: 5.0, squash: 1, spacing: 1, scale: 1, lightX: 0, lightY: 0, lightZ: 1, ambient: 1 });
  if (handles.surface.getPixel(sdst, 5, 5) !== RED) throw new Error('stack.drawLit failed');
  const scratch = handles.surface.create(12, 12);
  handles.stack.drawOutlined(sdst, scratch, stack, { x: 5.5, y: 5.0, squash: 1, spacing: 1, scale: 1, outlineColor: BLUE });
  if (handles.surface.getPixel(sdst, 5, 4) !== GREEN) throw new Error('stack.drawOutlined stack pixel failed');
  if (handles.surface.getPixel(sdst, 5, 3) !== BLUE) throw new Error('stack.drawOutlined outline failed');
  handles.surface.clear(sdst, rgba(0, 0, 0, 0));
  handles.stack.drawPbrOutlined(sdst, scratch, stack, {
    x: 5.5, y: 5.0, squash: 1, spacing: 1, scale: 1,
    lightX: 0, lightY: 0, lightZ: 1, ambient: 0.5,
    metallic: 0.5, roughness: 0.3, coat: 0.25, coatRoughness: 0.1, outlineColor: BLUE,
  });
  if (((handles.surface.getPixel(sdst, 5, 4) & 0xff000000) >>> 0) !== 0xff000000) throw new Error('stack.drawPbrOutlined failed');
  handles.surface.clear(sdst, rgba(0, 0, 0, 0));
  handles.stack.drawTransmittanceOutlined(sdst, scratch, stack, {
    x: 5.5, y: 5.0, squash: 1, spacing: 1, scale: 1,
    lightX: 0, lightY: 0, lightZ: 1, ambient: 0.5,
    metallic: 0.25, roughness: 0.35, coat: 0.2, coatRoughness: 0.1, ibl: 0.2,
    atlasSize: 32, areaSamples: 4, areaRadius: 0.2, absorption: 0.25, softShadow: 0.3, outlineColor: BLUE,
  });
  if (((handles.surface.getPixel(sdst, 5, 4) & 0xff000000) >>> 0) !== 0xff000000) throw new Error('stack.drawTransmittanceOutlined failed');

  // Four-view carve via sprite handles
  const top = handles.sprite.create(2, 2), side = handles.sprite.create(2, 2), front = handles.sprite.create(2, 2), back = handles.sprite.create(2, 2);
  for (let i = 0; i < 2; i++) {
    for (let j = 0; j < 2; j++) {
      handles.sprite.setPixel(top, i, j, RED);
      handles.sprite.setPixel(side, i, j, RED);
      handles.sprite.setPixel(front, i, j, RED);
      handles.sprite.setPixel(back, i, j, RED);
    }
  }
  const carved = handles.stack.carveFourViews(top, side, front, back);
  if (handles.stack.width(carved) !== 2 || handles.stack.count(carved) !== 2) throw new Error('stack.carveFourViews failed');
  if (handles.stack.get(carved, 0, 1, 1) !== RED) throw new Error('stack.carveFourViews content failed');

  // StackClip handles
  const st2 = handles.stack.create(2, 1, 1);
  handles.stack.set(st2, 0, 0, 0, BLUE);
  handles.stack.set(st2, 0, 1, 0, BLUE);
  const clip = handles.clip.create([stack, st2], [0.1, 0.2], 0);
  if (handles.clip.frameCount(clip) !== 2) throw new Error('clip.create failed');
  if (handles.clip.indexAt(clip, 0.15) !== 1) throw new Error('clip.indexAt failed');
  const cdst = handles.surface.create(12, 12);
  handles.clip.draw(cdst, clip, 0.15, { x: 5.5, y: 5.0, squash: 1, spacing: 0, scale: 1 });
  if (handles.surface.getPixel(cdst, 5, 5) !== BLUE) throw new Error('clip.draw failed');

  // Destroy handles: invalid handles report 0 / throw for pixel access
  handles.surface.destroy(s);
  if (handles.surface.width(s) !== 0) throw new Error('surface.destroy failed');
  handles.sprite.destroy(sp);
  if (handles.sprite.width(sp) !== 0) throw new Error('sprite.destroy failed');
  handles.anim.destroy(anim);
  handles.anim.destroy(animOnce);
  if (handles.anim.frameCount(anim) !== 0) throw new Error('anim.destroy failed');
  handles.stack.destroy(stack);
  handles.stack.destroy(st2);
  handles.stack.destroy(carved);
  if (handles.stack.width(stack) !== 0) throw new Error('stack.destroy failed');
  handles.clip.destroy(clip);
  if (handles.clip.frameCount(clip) !== 0) throw new Error('clip.destroy failed');
  handles.surface.destroy(dst);
  handles.surface.destroy(sdst);
  handles.surface.destroy(cdst);
  handles.surface.destroy(scratch);
  handles.sprite.destroy(sheet);
  handles.sprite.destroy(frame1);
  handles.sprite.destroy(top);
  handles.sprite.destroy(side);
  handles.sprite.destroy(front);
  handles.sprite.destroy(back);
  console.log('SDK handles OK: surface/sprite/anim/stack/carve/clip/PBR/transmittance');
}

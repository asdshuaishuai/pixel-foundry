// Minimal PNG writer shared by acceptance tools: 8-bit RGBA, integer zoom.
import { deflateSync } from 'node:zlib';

const CRC_TABLE = Array.from({ length: 256 }, (_, n) => {
  let c = n;
  for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  return c >>> 0;
});

function crc32(bytes) {
  let crc = 0xffffffff;
  for (const byte of bytes) crc = CRC_TABLE[(crc ^ byte) & 255] ^ (crc >>> 8);
  return (crc ^ 0xffffffff) >>> 0;
}

function chunk(type, data) {
  const length = Buffer.alloc(4);
  length.writeUInt32BE(data.length);
  const body = Buffer.concat([Buffer.from(type, 'ascii'), data]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(body));
  return Buffer.concat([length, body, crc]);
}

export function encodePng(width, height, rgba, scale = 1) {
  const outWidth = width * scale;
  const outHeight = height * scale;
  const raw = Buffer.alloc((outWidth * 4 + 1) * outHeight);
  for (let y = 0; y < outHeight; y++) {
    const srcRow = ((y / scale) | 0) * width * 4;
    const rowStart = y * (outWidth * 4 + 1);
    raw[rowStart] = 0;
    for (let x = 0; x < outWidth; x++) {
      const src = srcRow + ((x / scale) | 0) * 4;
      const dst = rowStart + 1 + x * 4;
      raw[dst] = rgba[src];
      raw[dst + 1] = rgba[src + 1];
      raw[dst + 2] = rgba[src + 2];
      raw[dst + 3] = rgba[src + 3];
    }
  }
  const header = Buffer.alloc(13);
  header.writeUInt32BE(outWidth, 0);
  header.writeUInt32BE(outHeight, 4);
  header[8] = 8;
  header[9] = 6;
  return Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    chunk('IHDR', header),
    chunk('IDAT', deflateSync(raw, { level: 9 })),
    chunk('IEND', Buffer.alloc(0)),
  ]);
}

export function stack(cards, width, height, gap = 0) {
  const canvas = Buffer.alloc(width * height * 4);
  const background = [46, 42, 64, 255];
  for (let i = 0; i < width * height; i++) {
    canvas[i * 4] = background[0];
    canvas[i * 4 + 1] = background[1];
    canvas[i * 4 + 2] = background[2];
    canvas[i * 4 + 3] = background[3];
  }
  let y = 0;
  for (const card of cards) {
    for (let row = 0; row < card.height; row++) {
      card.rgba.copy(canvas, ((y + row) * width) * 4, row * card.width * 4, (row + 1) * card.width * 4);
    }
    y += card.height + gap;
  }
  return canvas;
}

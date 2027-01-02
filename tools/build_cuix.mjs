// tools/build_cuix.mjs
// Zero-dependency builder for AutoCAD partial CUIX package:
//   Railway_Alignment_Master/menu/CAD_Tools_RAM.cuix
// Generates crisp, supersampled, transparent-background AutoCAD-style 16x16 &
// 32x32 PNG icons for every command (60 commands) and builds a strictly
// column-and-row-aligned "CAD Tools" Ribbon Tab & Pull-Down Menu with FULL names.

import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';

const MENU_GROUP = 'CADTOOLS_RAM';
const OUT_FILE = path.join('Railway_Alignment_Master', 'menu', 'CAD_Tools_RAM.cuix');

// ---------------------------------------------------------------------------
// Minimal CRC32 + ZIP writer (zero external dependencies for GitHub Actions)
// ---------------------------------------------------------------------------
const CRC_TABLE = new Uint32Array(256);
for (let i = 0; i < 256; i++) {
  let c = i;
  for (let k = 0; k < 8; k++) c = (c & 1) ? (0xedb88320 ^ (c >>> 1)) : (c >>> 1);
  CRC_TABLE[i] = c >>> 0;
}

function crc32(buf) {
  let c = 0xffffffff;
  for (let i = 0; i < buf.length; i++) {
    c = CRC_TABLE[(c ^ buf[i]) & 0xff] ^ (c >>> 8);
  }
  return (c ^ 0xffffffff) >>> 0;
}

function buildZip(entries) {
  const localParts = [];
  const centralParts = [];
  let offset = 0;

  for (const { name, data } of entries) {
    const nameBuf = Buffer.from(name, 'utf8');
    const raw = Buffer.isBuffer(data) ? data : Buffer.from(data, 'utf8');
    const compressed = zlib.deflateRawSync(raw, { level: 9 });
    const crc = crc32(raw);

    const lh = Buffer.alloc(30);
    lh.writeUInt32LE(0x04034b50, 0);
    lh.writeUInt16LE(20, 4);
    lh.writeUInt16LE(0, 6);
    lh.writeUInt16LE(8, 8);
    lh.writeUInt16LE(0, 10);
    lh.writeUInt16LE(0x5421, 12);
    lh.writeUInt32LE(crc, 14);
    lh.writeUInt32LE(compressed.length, 18);
    lh.writeUInt32LE(raw.length, 22);
    lh.writeUInt16LE(nameBuf.length, 26);
    lh.writeUInt16LE(0, 28);
    localParts.push(lh, nameBuf, compressed);

    const ch = Buffer.alloc(46);
    ch.writeUInt32LE(0x02014b50, 0);
    ch.writeUInt16LE(20, 4);
    ch.writeUInt16LE(20, 6);
    ch.writeUInt16LE(0, 8);
    ch.writeUInt16LE(8, 10);
    ch.writeUInt16LE(0, 12);
    ch.writeUInt16LE(0x5421, 14);
    ch.writeUInt32LE(crc, 16);
    ch.writeUInt32LE(compressed.length, 20);
    ch.writeUInt32LE(raw.length, 24);
    ch.writeUInt16LE(nameBuf.length, 28);
    ch.writeUInt16LE(0, 30);
    ch.writeUInt16LE(0, 32);
    ch.writeUInt16LE(0, 34);
    ch.writeUInt16LE(0, 36);
    ch.writeUInt32LE(0, 38);
    ch.writeUInt32LE(offset, 42);
    centralParts.push(ch, nameBuf);

    offset += lh.length + nameBuf.length + compressed.length;
  }

  const centralBuf = Buffer.concat(centralParts);
  const eocd = Buffer.alloc(22);
  eocd.writeUInt32LE(0x06054b50, 0);
  eocd.writeUInt16LE(0, 4);
  eocd.writeUInt16LE(0, 6);
  eocd.writeUInt16LE(entries.length, 8);
  eocd.writeUInt16LE(entries.length, 10);
  eocd.writeUInt32LE(centralBuf.length, 12);
  eocd.writeUInt32LE(offset, 16);
  eocd.writeUInt16LE(0, 20);

  return Buffer.concat([...localParts, centralBuf, eocd]);
}

function pngChunk(type, data) {
  const t = Buffer.from(type, 'ascii');
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length, 0);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(Buffer.concat([t, data])), 0);
  return Buffer.concat([len, t, data, crc]);
}

// ---------------------------------------------------------------------------
// AutoCAD Style Supersampled Transparent Icon Renderer
// Renders on a 24x24 virtual coordinate space at 2x supersampling for crisp AA
// ---------------------------------------------------------------------------
const C = {
  ink:    [36,  41,  47,  255], // #24292F - AutoCAD drafting dark outline
  slate:  [100, 116, 139, 255], // #64748B - construction / grid lines
  grid:   [148, 163, 184, 210], // #94A3B8 - soft table/grid lines
  paper:  [255, 255, 255, 255], // #FFFFFF - clean sheet/document fill
  fill:   [238, 242, 246, 255], // #EEF2F6 - subtle panel/metal tint
  shade:  [203, 213, 225, 255], // #CBD5E1 - bevel / sleeper / girder shade
  blue:   [0,   120, 212, 255], // #0078D4 - AutoCAD primary action blue
  cyan:   [0,   153, 220, 255], // #0099DC - geometry cyan
  sky:    [186, 230, 253, 255], // #BAE6FD - soft cyan fill
  green:  [16,  124, 16,  255], // #107C10 - terrain / TIN / import / OK
  lime:   [74,  222, 128, 255], // #4ADE80 - soft green fill
  mint:   [187, 247, 208, 255], // #BBF7D0 - cut fill
  red:    [209, 52,  56,  255], // #D13438 - grip / PI / PVI / PDF
  orange: [216, 59,  1,   255], // #D83B01 - alignment accent / warning
  amber:  [200, 125, 0,   255], // #C87D00 - folder / cant / embankment
  gold:   [252, 211, 77,  255], // #FCD34D - warm fill
  purple: [110, 64,  201, 255], // #6E40C9 - vertical curve / RL accent
};

function makeCanvas(w, h) {
  const buf = new Float32Array(w * h * 4);
  const blendPx = (x, y, col, aScale = 1) => {
    if (x < 0 || y < 0 || x >= w || y >= h) return;
    const sa = (col[3] / 255) * aScale;
    if (sa <= 0) return;
    const idx = (y * w + x) * 4;
    const da = buf[idx + 3];
    const oa = sa + da * (1 - sa);
    if (oa <= 0) return;
    buf[idx]     = (col[0] / 255 * sa + buf[idx]     * da * (1 - sa)) / oa;
    buf[idx + 1] = (col[1] / 255 * sa + buf[idx + 1] * da * (1 - sa)) / oa;
    buf[idx + 2] = (col[2] / 255 * sa + buf[idx + 2] * da * (1 - sa)) / oa;
    buf[idx + 3] = oa;
  };
  return { w, h, buf, blendPx };
}

function makeCadIconPng(size, glyph) {
  const ss = size >= 32 ? 2 : 3; // extra supersampling for tiny 16x16 sharpness
  const W = size * ss;
  const cv = makeCanvas(W, W);
  const sc = W / 24;

  const distSeg = (px, py, x0, y0, x1, y1) => {
    const dx = x1 - x0;
    const dy = y1 - y0;
    const l2 = dx * dx + dy * dy;
    let t = l2 > 0 ? ((px - x0) * dx + (py - y0) * dy) / l2 : 0;
    t = Math.max(0, Math.min(1, t));
    return Math.hypot(px - (x0 + t * dx), py - (y0 + t * dy));
  };

  const line = (x0, y0, x1, y1, col, width = 1.6) => {
    const r = (width * sc) / 2;
    const pad = Math.ceil(r + 2);
    const minX = Math.max(0, Math.floor(Math.min(x0, x1) * sc - pad));
    const maxX = Math.min(W - 1, Math.ceil(Math.max(x0, x1) * sc + pad));
    const minY = Math.max(0, Math.floor(Math.min(y0, y1) * sc - pad));
    const maxY = Math.min(W - 1, Math.ceil(Math.max(y0, y1) * sc + pad));
    for (let y = minY; y <= maxY; y++) {
      for (let x = minX; x <= maxX; x++) {
        const d = distSeg(x + 0.5, y + 0.5, x0 * sc, y0 * sc, x1 * sc, y1 * sc);
        if (d <= r + 0.8) {
          const a = d <= r - 0.5 ? 1 : Math.max(0, Math.min(1, (r + 0.8 - d) / 1.3));
          cv.blendPx(x, y, col, a);
        }
      }
    }
  };

  const poly = (pts, col, width = 1.5, close = false) => {
    for (let i = 0; i < pts.length - 1; i++) {
      line(pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], col, width);
    }
    if (close && pts.length > 2) {
      line(pts[pts.length - 1][0], pts[pts.length - 1][1], pts[0][0], pts[0][1], col, width);
    }
  };

  const fillPoly = (pts, col) => {
    const ys = pts.map((p) => p[1] * sc);
    const minY = Math.max(0, Math.floor(Math.min(...ys)));
    const maxY = Math.min(W - 1, Math.ceil(Math.max(...ys)));
    const sPts = pts.map((p) => [p[0] * sc, p[1] * sc]);
    for (let y = minY; y <= maxY; y++) {
      const py = y + 0.5;
      const xs = [];
      for (let i = 0, j = sPts.length - 1; i < sPts.length; j = i++) {
        const [xi, yi] = sPts[i];
        const [xj, yj] = sPts[j];
        if ((yi > py) !== (yj > py)) xs.push(xi + ((py - yi) * (xj - xi)) / (yj - yi));
      }
      xs.sort((a, b) => a - b);
      for (let k = 0; k < xs.length - 1; k += 2) {
        const x0 = Math.max(0, Math.floor(xs[k]));
        const x1 = Math.min(W - 1, Math.ceil(xs[k + 1]));
        for (let x = x0; x <= x1; x++) cv.blendPx(x, y, col, 1);
      }
    }
  };

  const rect = (x, y, w, h, fillCol, strokeCol = null, sw = 1.4) => {
    if (fillCol) fillPoly([[x, y], [x + w, y], [x + w, y + h], [x, y + h]], fillCol);
    if (strokeCol) poly([[x, y], [x + w, y], [x + w, y + h], [x, y + h]], strokeCol, sw, true);
  };

  const circle = (cx, cy, rad, fillCol, strokeCol = null, sw = 1.5) => {
    const R = rad * sc;
    const hw = (sw * sc) / 2;
    const maxR = strokeCol ? R + hw + 1 : R + 1;
    const minX = Math.max(0, Math.floor(cx * sc - maxR));
    const maxX = Math.min(W - 1, Math.ceil(cx * sc + maxR));
    const minY = Math.max(0, Math.floor(cy * sc - maxR));
    const maxY = Math.min(W - 1, Math.ceil(cy * sc + maxR));
    for (let y = minY; y <= maxY; y++) {
      for (let x = minX; x <= maxX; x++) {
        const d = Math.hypot(x + 0.5 - cx * sc, y + 0.5 - cy * sc);
        if (fillCol && d <= R + 0.5) {
          cv.blendPx(x, y, fillCol, Math.min(1, Math.max(0, R + 0.5 - d)));
        }
        if (strokeCol) {
          const sd = Math.abs(d - R);
          if (sd <= hw + 0.7) {
            cv.blendPx(x, y, strokeCol, sd <= hw - 0.4 ? 1 : Math.max(0, (hw + 0.7 - sd) / 1.1));
          }
        }
      }
    }
  };

  const grip = (cx, cy, col = C.blue, sz = 3.2) => {
    rect(cx - sz / 2, cy - sz / 2, sz, sz, C.paper, col, 1.3);
  };

  switch (glyph) {
    case 'panel': // Main Control Panel: AutoCAD palette grid + railway track bar
      rect(2.5, 3, 19, 18, C.paper, C.ink, 1.4);
      rect(2.5, 3, 19, 4.5, C.blue, C.ink, 1.2);
      rect(5, 10, 6, 4, C.sky, C.blue, 1.1);
      rect(13, 10, 6, 4, C.gold, C.amber, 1.1);
      rect(5, 16, 14, 2.8, C.mint, C.green, 1.1);
      break;

    case 'project': // Classic AutoCAD Project Folder + blueprint sheet inside
      rect(7, 3, 13, 10, C.paper, C.slate, 1.2);
      line(9, 6, 17, 6, C.blue, 1.2);
      fillPoly([[2, 6], [9, 6], [11, 8.5], [22, 8.5], [22, 20.5], [2, 20.5]], C.gold);
      poly([[2, 6], [9, 6], [11, 8.5], [22, 8.5], [22, 20.5], [2, 20.5]], C.amber, 1.4, true);
      line(5, 12.5, 19, 12.5, C.paper, 1.3);
      line(5, 16, 14, 16, C.paper, 1.3);
      break;

    case 'import': // Survey CSV doc + green downward import arrow
      rect(3.5, 2.5, 13, 18, C.paper, C.ink, 1.3);
      line(6, 7, 13, 7, C.slate, 1.1);
      line(6, 10.5, 11.5, 10.5, C.slate, 1.1);
      line(6, 14, 10, 14, C.slate, 1.1);
      circle(16.5, 15.5, 5.2, C.paper, C.green, 1.4);
      line(16.5, 12.2, 16.5, 17.5, C.green, 1.8);
      poly([[14, 15.5], [16.5, 18.2], [19, 15.5]], C.green, 1.6);
      break;

    case 'points': // AutoCAD Survey Point nodes (X + circle markers)
      for (const [x, y, col] of [[6.5, 6.5, C.blue], [17.5, 7.5, C.red], [12, 13, C.green], [6.5, 18, C.red], [17.5, 18, C.blue]]) {
        circle(x, y, 2.4, C.paper, col, 1.3);
        line(x - 1.2, y, x + 1.2, y, col, 1.0);
        line(x, y - 1.2, x, y + 1.2, col, 1.0);
      }
      break;

    case 'edit': // Pick grip node + AutoCAD drafting pencil
      grip(6, 18, C.red, 5);
      fillPoly([[9.5, 15], [18.5, 4], [21.5, 7], [12.5, 18], [8, 19.5]], C.gold);
      poly([[9.5, 15], [18.5, 4], [21.5, 7], [12.5, 18], [8, 19.5]], C.ink, 1.3, true);
      line(16.5, 6, 19.5, 9, C.red, 1.5);
      break;

    case 'groups': // Stacked point group cards + blue filter funnel
      rect(2.5, 4, 12, 12, C.fill, C.slate, 1.2);
      rect(5.5, 7, 12, 12, C.paper, C.ink, 1.3);
      circle(9, 11, 1.3, C.blue, null);
      circle(14, 15, 1.3, C.green, null);
      fillPoly([[13, 3.5], [22, 3.5], [18.6, 8.2], [18.6, 13], [16.4, 11.8], [16.4, 8.2]], C.sky);
      poly([[13, 3.5], [22, 3.5], [18.6, 8.2], [18.6, 13], [16.4, 11.8], [16.4, 8.2]], C.blue, 1.2, true);
      break;

    case 'tin': // Delaunay TIN Surface Mesh
      fillPoly([[3, 18.5], [11.5, 4], [21, 17]], C.mint);
      fillPoly([[11.5, 4], [21, 17], [15, 20.5]], C.sky);
      poly([[3, 18.5], [11.5, 4], [21, 17], [15, 20.5], [3, 18.5]], C.green, 1.5);
      line(11.5, 4, 12, 13, C.green, 1.2);
      line(3, 18.5, 12, 13, C.green, 1.2);
      line(21, 17, 12, 13, C.green, 1.2);
      line(15, 20.5, 12, 13, C.green, 1.2);
      for (const [x, y] of [[3, 18.5], [11.5, 4], [21, 17], [12, 13]]) circle(x, y, 1.4, C.paper, C.ink, 1.1);
      break;

    case 'spot': // Survey Spot Elevation Target & Datum
      line(3, 19.5, 21, 19.5, C.slate, 1.4);
      line(12, 11.5, 12, 19.5, C.ink, 1.5);
      circle(12, 8.5, 5.2, C.paper, C.blue, 1.5);
      line(5.5, 8.5, 18.5, 8.5, C.blue, 1.1);
      line(12, 2.5, 12, 14.5, C.blue, 1.1);
      circle(12, 8.5, 1.6, C.red, null);
      break;

    case 'halign': // Horizontal Alignment: Tangent + Cyan Curve + Red PI Triangle
      line(2.5, 19.5, 9, 8, C.slate, 1.3);
      line(9, 8, 21.5, 8, C.slate, 1.3);
      poly([[2.5, 19.5], [7, 12.2], [10.5, 9.5], [15, 8], [21.5, 8]], C.blue, 2.2);
      fillPoly([[9, 4.5], [12, 9.8], [6, 9.8]], C.red);
      poly([[9, 4.5], [12, 9.8], [6, 9.8]], C.ink, 1.1, true);
      grip(2.5, 19.5, C.blue, 3.0);
      grip(21.5, 8, C.blue, 3.0);
      break;

    case 'track2': // Double Railway Track with Sleepers
      for (const y of [5.5, 9.8, 14.2, 18.5]) {
        line(2.5, y, 21.5, y, C.amber, 2.0);
      }
      line(5.5, 3, 4, 21, C.ink, 1.8);
      line(9.5, 3, 8, 21, C.ink, 1.8);
      line(16, 3, 14.5, 21, C.blue, 1.8);
      line(20, 3, 18.5, 21, C.blue, 1.8);
      break;

    case 'staeq': // Station Equation Back = Ahead
      line(2.5, 12, 21.5, 12, C.ink, 1.5);
      line(12, 3.5, 12, 20.5, C.red, 1.8);
      rect(6.5, 7, 11, 10, C.paper, C.blue, 1.3);
      line(9, 10.6, 15, 10.6, C.blue, 1.6);
      line(9, 13.6, 15, 13.6, C.blue, 1.6);
      break;

    case 'geom': // Geometry Editor Polyline with Grips
      poly([[3, 18], [9.5, 7], [16.5, 15], [21, 5.5]], C.ink, 1.8);
      grip(3, 18, C.blue, 3.6);
      grip(9.5, 7, C.red, 4.0);
      grip(16.5, 15, C.blue, 3.6);
      grip(21, 5.5, C.blue, 3.6);
      break;

    case 'cant': // Superelevated / Cant Tilted Rail Section on Sleeper
      line(2.5, 19, 21.5, 19, C.slate, 1.4);
      fillPoly([[3.5, 16.5], [20.5, 11], [21, 13.6], [4, 19]], C.amber);
      poly([[3.5, 16.5], [20.5, 11], [21, 13.6], [4, 19]], C.ink, 1.2, true);
      // Left & right rail heads
      rect(5.5, 12.2, 2.8, 3.5, C.ink, C.ink, 0.8);
      rect(16.5, 7.2, 2.8, 3.5, C.red, C.ink, 0.8);
      // Cant height dimension arrow
      line(21, 11.5, 21, 18.8, C.blue, 1.4);
      break;

    case 'cantdiag': // Trapezoidal Cant Runoff Diagram
      line(2.5, 18.5, 21.5, 18.5, C.ink, 1.4);
      fillPoly([[3.5, 18.5], [8, 7.5], [16, 7.5], [20.5, 18.5]], C.sky);
      poly([[3.5, 18.5], [8, 7.5], [16, 7.5], [20.5, 18.5]], C.blue, 1.8);
      line(8, 7.5, 8, 18.5, C.slate, 1.0);
      line(16, 7.5, 16, 18.5, C.slate, 1.0);
      circle(8, 7.5, 1.5, C.red, C.ink, 0.9);
      circle(16, 7.5, 1.5, C.red, C.ink, 0.9);
      break;

    case 'find': // Magnifying Glass over Chainage Crosshair
      line(2.5, 11, 16, 11, C.slate, 1.3);
      circle(10.5, 10.5, 6.2, C.paper, C.ink, 1.8);
      line(7.5, 10.5, 13.5, 10.5, C.blue, 1.4);
      line(10.5, 7.5, 10.5, 13.5, C.blue, 1.4);
      line(15.2, 15.2, 21, 21, C.blue, 2.8);
      break;

    case 'profile': // Profile View Grid + Green Ground Line
      rect(2.5, 3, 19, 17, C.paper, C.ink, 1.4);
      for (const x of [7.5, 12.5, 17.5]) line(x, 3, x, 20, C.grid, 0.9);
      for (const y of [8, 13.5]) line(2.5, y, 21.5, y, C.grid, 0.9);
      poly([[2.5, 15.5], [7, 10], [11.5, 13], [16, 7.5], [21.5, 11]], C.green, 2.0);
      line(2.5, 20, 21.5, 20, C.blue, 1.6);
      break;

    case 'valign': // Vertical Alignment Parabolic Curve + Red PVI Vertex
      rect(2.5, 3, 19, 17, C.paper, C.grid, 1.1);
      line(2.5, 18.5, 12, 5.5, C.slate, 1.3);
      line(12, 5.5, 21.5, 17, C.slate, 1.3);
      poly([[2.5, 18.5], [7, 13], [12, 10.2], [17, 12.5], [21.5, 17]], C.blue, 2.1);
      fillPoly([[12, 3.2], [15, 8], [9, 8]], C.red);
      poly([[12, 3.2], [15, 8], [9, 8]], C.ink, 1.0, true);
      break;

    case 'bands': // Stacked Profile Data Bands
      rect(2.5, 3, 19, 18, C.paper, C.ink, 1.4);
      rect(2.5, 3, 5.5, 18, C.fill, C.slate, 1.1);
      rect(2.5, 3, 19, 5.5, C.sky, C.ink, 1.2);
      rect(2.5, 9, 19, 5.5, C.mint, C.ink, 1.2);
      rect(2.5, 15, 19, 6, C.gold, C.ink, 1.2);
      line(8, 3, 8, 21, C.ink, 1.2);
      break;

    case 'table': // CAD Table + Green Excel Sheet Corner
      rect(2.5, 3.5, 18.5, 16, C.paper, C.ink, 1.4);
      rect(2.5, 3.5, 18.5, 4.5, C.green, C.ink, 1.2);
      for (const y of [12, 16]) line(2.5, y, 21, y, C.grid, 1.1);
      for (const x of [8.5, 14.5]) line(x, 8, x, 19.5, C.grid, 1.1);
      line(2.5, 8, 21, 8, C.ink, 1.2);
      break;

    case 'info': // AutoCAD ID/Inquiry Crosshair + Blue 'i' Badge
      line(2, 12, 14, 12, C.ink, 1.4);
      line(8, 6, 8, 18, C.ink, 1.4);
      rect(6.2, 10.2, 3.6, 3.6, C.paper, C.red, 1.2);
      circle(16.5, 15, 5.8, C.blue, C.ink, 1.2);
      circle(16.5, 12.1, 1.0, C.paper, null);
      line(16.5, 14.4, 16.5, 18.2, C.paper, 2.0);
      break;

    case 'xsec': // Railway Cross-Section Embankment + Cut/Fill Hatch
      rect(2, 3, 20, 18, C.paper, C.grid, 1.0);
      fillPoly([[3.5, 17], [8.5, 9], [15.5, 9], [20.5, 17]], C.gold);
      poly([[3.5, 17], [8.5, 9], [15.5, 9], [20.5, 17]], C.ink, 1.8);
      line(2, 17, 22, 17, C.green, 1.6);
      line(12, 4.5, 12, 19.5, C.red, 1.1);
      rect(9.5, 7.6, 5, 1.4, C.blue, C.ink, 0.8);
      break;

    case 'sheet': // A1 Plan & Profile Sheet with Title Block
      rect(2.5, 3, 19, 18, C.paper, C.ink, 1.5);
      rect(4.2, 4.8, 15.6, 6.8, C.sky, C.blue, 1.0);
      rect(4.2, 12.8, 10.2, 6.4, C.mint, C.green, 1.0);
      rect(15.4, 14.8, 4.4, 4.4, C.fill, C.ink, 1.1);
      line(15.4, 17, 19.8, 17, C.slate, 0.9);
      break;

    case 'xsheet': // 2x2 Cross-Section Layout Sheet
      rect(2.5, 3, 19, 18, C.paper, C.ink, 1.5);
      for (const [x, y] of [[4.2, 4.8], [13, 4.8], [4.2, 12.8], [13, 12.8]]) {
        rect(x, y, 7, 6.2, C.fill, C.blue, 1.1);
        poly([[x + 0.8, y + 4.8], [x + 2.4, y + 2.3], [x + 4.6, y + 2.3], [x + 6.2, y + 4.8]], C.ink, 1.0);
      }
      break;

    case 'mass': // Mass-Haul Cut/Fill Balance Curve
      line(2.5, 12.5, 21.5, 12.5, C.ink, 1.4);
      fillPoly([[3, 12.5], [7.5, 5], [12, 12.5]], C.mint);
      fillPoly([[12, 12.5], [16.5, 19.5], [21, 12.5]], C.gold);
      poly([[3, 12.5], [7.5, 5], [12, 12.5], [16.5, 19.5], [21, 12.5]], C.blue, 1.9);
      break;

    case 'pdf': // AutoCAD Batch Plot Printer + Red PDF Sheet
      rect(5.5, 3, 13, 6, C.paper, C.ink, 1.3);
      rect(2.5, 8.5, 19, 8.5, C.fill, C.ink, 1.5);
      rect(6, 13.5, 12, 8, C.paper, C.ink, 1.3);
      rect(6, 16, 12, 3.6, C.red, C.red, 0.8);
      circle(18.5, 11.2, 1.1, C.green, null);
      break;

    case 'layers': // Classic AutoCAD Isometric Layer Stack
      for (const [dy, fc, sc2] of [[8.5, C.mint, C.green], [4.3, C.sky, C.blue], [0, C.gold, C.amber]]) {
        fillPoly([[12, 3 + dy], [21, 7.2 + dy], [12, 11.4 + dy], [3, 7.2 + dy]], fc);
        poly([[12, 3 + dy], [21, 7.2 + dy], [12, 11.4 + dy], [3, 7.2 + dy]], sc2, 1.4, true);
      }
      break;

    case 'struct': // Railway Truss Bridge over Water
      line(2.5, 19.5, 21.5, 19.5, C.cyan, 1.8);
      rect(4.5, 11.5, 2.5, 8, C.shade, C.ink, 1.2);
      rect(17, 11.5, 2.5, 8, C.shade, C.ink, 1.2);
      poly([[2.5, 11.5], [21.5, 11.5]], C.ink, 2.0);
      poly([[4.5, 11.5], [8.5, 5.5], [15.5, 5.5], [19.5, 11.5]], C.red, 1.6);
      line(8.5, 5.5, 12, 11.5, C.red, 1.2);
      line(15.5, 5.5, 12, 11.5, C.red, 1.2);
      break;

    case 'xmlout': // LandXML Export: Document + Blue Right Arrow
      rect(3, 3, 13, 18, C.paper, C.ink, 1.4);
      poly([[9.5, 9], [6, 12], [9.5, 15]], C.slate, 1.5);
      line(12.5, 12, 21, 12, C.blue, 2.2);
      poly([[17.5, 8.2], [21.5, 12], [17.5, 15.8]], C.blue, 2.0);
      break;

    case 'xmlin': // LandXML Import: Document + Green Left Arrow
      rect(8, 3, 13, 18, C.paper, C.ink, 1.4);
      poly([[14.5, 9], [18, 12], [14.5, 15]], C.slate, 1.5);
      line(2.5, 12, 11.5, 12, C.green, 2.2);
      poly([[8, 8.2], [12, 12], [8, 15.8]], C.green, 2.0);
      break;

    case 'kml': // Google Earth Globe + Red Location Pin
      circle(10.5, 12.5, 8, C.sky, C.blue, 1.5);
      line(2.5, 12.5, 18.5, 12.5, C.blue, 1.1);
      line(10.5, 4.5, 10.5, 20.5, C.blue, 1.1);
      fillPoly([[17.5, 14.5], [14, 8], [21, 8]], C.red);
      circle(17.5, 7, 3.8, C.red, C.ink, 1.1);
      circle(17.5, 7, 1.4, C.paper, null);
      break;

    case 'demo': // Demo Corridor Play Badge
      rect(2.5, 3.5, 19, 17, C.paper, C.ink, 1.4);
      rect(2.5, 3.5, 19, 4, C.fill, C.ink, 1.1);
      fillPoly([[9.5, 9.5], [17.5, 13.8], [9.5, 18]], C.green);
      poly([[9.5, 9.5], [17.5, 13.8], [9.5, 18]], C.ink, 1.1, true);
      break;

    case 'rebuild': // AutoCAD REGEN / Rebuild Circular Arrows
      for (let a = -150; a <= 25; a += 15) {
        const r1 = (a * Math.PI) / 180;
        const r2 = ((a + 15) * Math.PI) / 180;
        line(12 + 7.2 * Math.cos(r1), 12 + 7.2 * Math.sin(r1), 12 + 7.2 * Math.cos(r2), 12 + 7.2 * Math.sin(r2), C.blue, 2.2);
      }
      poly([[15.8, 9.6], [18.8, 13.2], [21.2, 8.8]], C.blue, 1.8);
      for (let a = 35; a <= 205; a += 15) {
        const r1 = (a * Math.PI) / 180;
        const r2 = ((a + 15) * Math.PI) / 180;
        line(12 + 7.2 * Math.cos(r1), 12 + 7.2 * Math.sin(r1), 12 + 7.2 * Math.cos(r2), 12 + 7.2 * Math.sin(r2), C.green, 2.2);
      }
      poly([[8.2, 14.4], [5.2, 10.8], [2.8, 15.2]], C.green, 1.8);
      break;

    case 'valid': // Validation Blueprint Sheet + Bold Green Check
      rect(3, 3, 14, 18, C.paper, C.ink, 1.4);
      line(6, 7.5, 14, 7.5, C.slate, 1.2);
      line(6, 11.5, 11.5, 11.5, C.slate, 1.2);
      circle(16.5, 15.5, 5.5, C.green, C.ink, 1.2);
      poly([[13.8, 15.6], [15.8, 17.8], [19.4, 13.4]], C.paper, 2.0);
      break;

    case 'help': // Classic AutoCAD Blue Circular Help '?'
      circle(12, 12, 9.2, C.blue, C.ink, 1.3);
      poly([[9.3, 8.8], [10.4, 7.1], [13.6, 7.1], [14.7, 8.8], [14.2, 10.8], [12, 12.2], [12, 13.8]], C.paper, 2.1);
      circle(12, 16.9, 1.2, C.paper, null);
      break;

    case 'label': // Label Callout Tag with Leader & Vertex
      line(3.5, 19.5, 9.5, 12.5, C.ink, 1.5);
      circle(3.5, 19.5, 1.9, C.red, C.ink, 1.0);
      rect(8.5, 3.5, 13, 10, C.paper, C.blue, 1.4);
      line(10.8, 6.8, 19.2, 6.8, C.ink, 1.4);
      line(10.8, 10.2, 16.8, 10.2, C.green, 1.4);
      break;

    case 'menu': // Classic AutoCAD Ribbon & Pull-down Menu Bars
      rect(2.5, 3, 19, 18, C.paper, C.ink, 1.4);
      rect(2.5, 3, 19, 4.5, C.blue, C.ink, 1.2);
      line(5.5, 11, 18.5, 11, C.ink, 1.7);
      line(5.5, 14.5, 18.5, 14.5, C.cyan, 1.7);
      line(5.5, 18, 14.5, 18, C.ink, 1.7);
      break;

    default:
      rect(4, 4, 16, 16, C.paper, C.ink, 1.5);
  }

  // Downsample box filter ss x ss -> 1 pixel RGBA
  const raw = Buffer.alloc(size * (1 + size * 4));
  for (let y = 0; y < size; y++) {
    raw[y * (1 + size * 4)] = 0;
    for (let x = 0; x < size; x++) {
      let r = 0, g = 0, b = 0, a = 0;
      for (let sy = 0; sy < ss; sy++) {
        for (let sx = 0; sx < ss; sx++) {
          const i = ((y * ss + sy) * W + (x * ss + sx)) * 4;
          const pa = cv.buf[i + 3];
          r += cv.buf[i] * pa;
          g += cv.buf[i + 1] * pa;
          b += cv.buf[i + 2] * pa;
          a += pa;
        }
      }
      const p = y * (1 + size * 4) + 1 + x * 4;
      const outA = a / (ss * ss);
      if (outA > 0.004) {
        raw[p]     = Math.round(Math.min(1, r / a) * 255);
        raw[p + 1] = Math.round(Math.min(1, g / a) * 255);
        raw[p + 2] = Math.round(Math.min(1, b / a) * 255);
        raw[p + 3] = Math.round(Math.min(1, outA) * 255);
      }
    }
  }

  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(size, 0);
  ihdr.writeUInt32BE(size, 4);
  ihdr[8] = 8; ihdr[9] = 6; ihdr[10] = 0; ihdr[11] = 0; ihdr[12] = 0;

  return Buffer.concat([
    Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
    pngChunk('IHDR', ihdr),
    pngChunk('IDAT', zlib.deflateSync(raw, { level: 9 })),
    pngChunk('IEND', Buffer.alloc(0)),
  ]);
}

function esc(str) {
  return String(str)
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');
}

// Full command names on BOTH Ribbon Tab and Pull-Down Menu + AutoCAD-style icon glyph
const COMMANDS = [
  { id: 'MM_RAM',         label: 'Main Control Panel (RAM)',        menu: 'Main Control Panel (RAM)',        cmd: 'RAM',         help: 'Open Alignment Master v1.0 Control Panel', glyph: 'panel' },
  { id: 'MM_RAMPROJ',     label: 'Project',                         menu: 'Project',                         cmd: 'RAMPROJ',     help: 'Configure scale, gauge, criteria, title block & georef', glyph: 'project' },
  { id: 'MM_RAMIMP',      label: 'Survey Point Import',             menu: 'Survey Point Import',             cmd: 'RAMIMP',      help: 'Import PENZD CSV/TXT survey points', glyph: 'import' },
  { id: 'MM_RAMPTS',      label: 'Survey Points',                   menu: 'Survey Points',                   cmd: 'RAMPTS',      help: 'View, find, or edit survey points', glyph: 'points' },
  { id: 'MM_RAMEDITPT',   label: 'Pick & Edit Point',               menu: 'Pick & Edit Point',               cmd: 'RAMEDITPT',   help: 'Pick and edit nearest survey point Z / description', glyph: 'edit' },
  { id: 'MM_RAMGRP',      label: 'Point Groups',                    menu: 'Point Groups',                    cmd: 'RAMGRP',      help: 'Manage survey point groups', glyph: 'groups' },
  { id: 'MM_RAMSRF',      label: 'TIN Surface & Contours',          menu: 'TIN Surface & Contours',          cmd: 'RAMSRF',      help: 'Build TIN surface, breaklines & contours', glyph: 'tin' },
  { id: 'MM_RAMSRFMGR',   label: 'Multi-Surface',                   menu: 'Multi-Surface (RAMSRFMGR)',       cmd: 'RAMSRFMGR',   help: 'Manage multiple named surfaces (EG, Sub-Grade, Proposed FG)', glyph: 'tin' },
  { id: 'MM_RAMSPOT',     label: 'Spot Elevation & Slope',          menu: 'Spot Elevation & Slope',          cmd: 'RAMSPOT',     help: 'Label spot elevations & terrain slopes on TIN grid', glyph: 'spot' },
  { id: 'MM_RAMHA',       label: 'Horizontal Alignment',            menu: 'Horizontal Alignment',            cmd: 'RAMHA',       help: 'Guided PI alignment with Clothoid / Cubic transitions, 100m 2m dual-circle pegs & TS/SC/CS/ST', glyph: 'halign' },
  { id: 'MM_RAMALNMGR',   label: 'Multi-Alignment',                 menu: 'Multi-Alignment (RAMALNMGR)',     cmd: 'RAMALNMGR',   help: 'Manage multiple named alignments (Main Line, Loop, Siding, Yard)', glyph: 'halign' },
  { id: 'MM_RAMCURVETBL', label: 'Curve Data Table',                menu: 'Curve Data Table (RAMCURVETBL)',  cmd: 'RAMCURVETBL', help: 'Place Curve Data Table (LH/RH, R & Deg, Ls1/Lc/Ls2, TS/SC/CS/ST coords)', glyph: 'table' },
  { id: 'MM_RAMTRACK2',   label: 'Parallel Track-2 (Double)',       menu: 'Parallel Track-2 (Double)',       cmd: 'RAMTRACK2',   help: 'Generate parallel second-line centerline', glyph: 'track2' },
  { id: 'MM_RAMSTAEQ',    label: 'Add Station Equation',            menu: 'Add Station Equation',            cmd: 'RAMSTAEQ',    help: 'Add realignment station equation (Back = Ahead)', glyph: 'staeq' },
  { id: 'MM_RAMGEO',      label: 'Geometry Editor',                 menu: 'Geometry Editor',                 cmd: 'RAMGEO',      help: 'Edit Ls In/Out, Insert/Move/Delete PIs', glyph: 'geom' },
  { id: 'MM_RAMCANT',     label: 'Chainage & Cant',                 menu: 'Chainage & Cant',                 cmd: 'RAMCANT',     help: 'Manage chainage, cant, gauge widening & ROW offsets', glyph: 'cant' },
  { id: 'MM_RAMCANTDIAG', label: 'Cant Runoff Diagram',             menu: 'Cant Runoff Diagram',             cmd: 'RAMCANTDIAG', help: 'Draw superelevation / cant runoff diagram', glyph: 'cantdiag' },
  { id: 'MM_RAMPROF',     label: 'Ground Profile & View',           menu: 'Ground Profile & View',           cmd: 'RAMPROF',     help: 'Draw ground profile, grid, PVI tangents & RL band', glyph: 'profile' },
  { id: 'MM_RAMVA',       label: 'Vertical Alignment',              menu: 'Vertical Alignment',              cmd: 'RAMVA',       help: 'Design vertical alignment PVIs & parabolic curves', glyph: 'valign' },
  { id: 'MM_RAMPVIMOVE',  label: 'Live Move PVI',                   menu: 'Live Move PVI (RAMPVIMOVE)',      cmd: 'RAMPVIMOVE',  help: 'Pick & drag any PVI directly inside the Profile View', glyph: 'valign' },
  { id: 'MM_RAMBAND',     label: 'Profile Data Bands',              menu: 'Profile Data Bands',              cmd: 'RAMBAND',     help: 'Configure profile data bands including BG/MG RL', glyph: 'bands' },
  { id: 'MM_RAMTBL',      label: 'Tables & 21-Sheet Excel',         menu: 'Tables & 21-Sheet Excel',         cmd: 'RAMTBL',      help: 'Create CAD tables and export 21-sheet Excel workbook (+Curve, BOQ, Assemblies)', glyph: 'table' },
  { id: 'MM_RAMLBL',      label: 'Labels',                          menu: 'Labels (RAMLBL)',                 cmd: 'RAMLBL',      help: 'Manage de-overlapped labels for Points, Alignment, Profile, Surface & Structures', glyph: 'label' },
  { id: 'MM_RAMXSEC',     label: 'Cross-Sections',                  menu: 'Cross-Sections',                  cmd: 'RAMXSEC',     help: 'Generate railway cross-sections with SOD clearance envelope & Prismoidal volumes', glyph: 'xsec' },
  { id: 'MM_RAMSHEET',    label: 'Plan & Profile Layouts',          menu: 'Plan & Profile Layouts',          cmd: 'RAMSHEET',    help: 'Create framed A1/A3 Plan & Profile sheet layouts', glyph: 'sheet' },
  { id: 'MM_RAMXSHEET',   label: 'Cross-Section Layouts',           menu: 'Cross-Section Layouts',           cmd: 'RAMXSHEET',   help: 'Create synced A1/A3 Cross-Section sheet layouts', glyph: 'xsheet' },
  { id: 'MM_RAMMASS',     label: 'Mass-Haul Diagram',               menu: 'Mass-Haul Diagram',               cmd: 'RAMMASS',     help: 'Draw cumulative earthwork Mass-Haul diagram', glyph: 'mass' },
  { id: 'MM_RAMPLOT',     label: 'Batch Plot PDF Layouts',          menu: 'Batch Plot PDF Layouts',          cmd: 'RAMPLOT',     help: 'Export all RAM P&P and X-Section layouts to PDF', glyph: 'pdf' },
  { id: 'MM_RAMSTR',      label: 'Structures & Turnouts',           menu: 'Structures & Turnouts',           cmd: 'RAMSTR',      help: 'Insert bridges, culverts, parametric turnouts (1:8.5/1:12) & stations', glyph: 'struct' },
  { id: 'MM_RAMFIND',     label: 'Jump to Chainage',                menu: 'Jump to Chainage (RAMFIND)',      cmd: 'RAMFIND',     help: 'Zoom to Plan, Profile, or X-Section at chainage', glyph: 'find' },
  { id: 'MM_RAMINFO',     label: 'Live Point Inquiry',              menu: 'Live Point Inquiry (RAMINFO)',    cmd: 'RAMINFO',     help: 'Pick in Plan View for Chainage/Offset/GL/RL/Cant', glyph: 'info' },
  { id: 'MM_RAMLAY',      label: 'Layer Visibility Toggle',         menu: 'Layer Visibility Toggle (RAMLAY)',cmd: 'RAMLAY',      help: 'Quick show/hide toggle for RAM layer groups', glyph: 'layers' },
  { id: 'MM_RAMLANDXML',  label: 'Export LandXML 1.2',              menu: 'Export LandXML 1.2',              cmd: 'RAMLANDXML',  help: 'Export TIN, alignment & profile to LandXML 1.2', glyph: 'xmlout' },
  { id: 'MM_RAMXMLIN',    label: 'Import LandXML 1.2',              menu: 'Import LandXML 1.2',              cmd: 'RAMXMLIN',    help: 'Import survey points, alignment & PVIs from LandXML 1.2', glyph: 'xmlin' },
  { id: 'MM_RAMKML',      label: 'Export Google Earth KML',         menu: 'Export Google Earth KML',         cmd: 'RAMKML',      help: 'Export centerline & structure pins to KML', glyph: 'kml' },
  { id: 'MM_RAMDEMO',     label: 'Load Demo Project',               menu: 'Load Demo Project',               cmd: 'RAMDEMO',     help: 'Load sample railway corridor project', glyph: 'demo' },
  { id: 'MM_RAMBUILD',    label: 'Rebuild All',                     menu: 'Rebuild All',                     cmd: 'RAMBUILD',    help: 'Rebuild all dynamic alignment & profile layers', glyph: 'rebuild' },
  { id: 'MM_RAMAUTO',     label: 'Auto-Sync Mode (AUTO/MANUAL)',    menu: 'Auto-Sync Mode (AUTO/MANUAL)',    cmd: 'RAMAUTO',     help: 'Toggle live dynamic cascade updates (AUTO) vs batch dirty flags (MANUAL)', glyph: 'rebuild' },
  { id: 'MM_RAMSYNC',     label: 'Sync Pending Updates',            menu: 'Sync Pending Updates',            cmd: 'RAMSYNC',     help: 'Incrementally sync only dirty modules & anchored tables/diagrams/labels', glyph: 'rebuild' },
  { id: 'MM_RAMREFRESH',  label: 'Refresh Selected Object',         menu: 'Refresh Selected Object',         cmd: 'RAMREFRESH',  help: 'Refresh only the selected RAM object layer', glyph: 'rebuild' },
  { id: 'MM_RAMUPDALIGN', label: 'Update Alignment',                menu: 'Update Alignment',                cmd: 'RAMUPDALIGN', help: 'Rebuild horizontal alignment, chainage & cant', glyph: 'halign' },
  { id: 'MM_RAMUPDPROF',  label: 'Update Profile',                  menu: 'Update Profile',                  cmd: 'RAMUPDPROF',  help: 'Rebuild ground profile, vertical curves & bands', glyph: 'profile' },
  { id: 'MM_RAMLBLPT',    label: 'Apply Point Labels',              menu: 'Apply Point Labels (RAMLBLPT)',   cmd: 'RAMLBLPT',    help: 'Draw labels for all survey points', glyph: 'points' },
  { id: 'MM_RAMLBLAL',    label: 'Apply Alignment Labels',          menu: 'Apply Alignment Labels (RAMLBLAL)', cmd: 'RAMLBLAL',  help: 'Draw stations, TS/SC/CS/ST & curve data labels', glyph: 'label' },
  { id: 'MM_RAMLBLPR',    label: 'Apply Profile Labels',            menu: 'Apply Profile Labels (RAMLBLPR)', cmd: 'RAMLBLPR',    help: 'Draw PVI, grade (1:N & %), high/low & structure labels', glyph: 'valign' },
  { id: 'MM_RAMLBLCLR',   label: 'Clear RAM Labels',                menu: 'Clear RAM Labels (RAMLBLCLR)',    cmd: 'RAMLBLCLR',   help: 'Clear point, alignment & surface label layers', glyph: 'layers' },
  { id: 'MM_RAMVALID',    label: 'Run Validation',                  menu: 'Run Validation',                  cmd: 'RAMVALID',    help: 'Run engineering geometry & clearance checks', glyph: 'valid' },
  { id: 'MM_RAMBRCHECK',  label: 'BR Track Compliance',             menu: 'BR Track Compliance (RAMBRCHECK)', cmd: 'RAMBRCHECK', help: 'Print BRWWM/BRLWRM compliance summary (Eq. 4.2-4.4, LWR/SWR, Check Rail, 60E1 thermal force)', glyph: 'valid' },
  { id: 'MM_RAMLWR',      label: 'LWR & SEJ Plan',                  menu: 'LWR & SEJ Plan (RAMLWR)',          cmd: 'RAMLWR',     help: 'Plot LWR Start/End, breathing lengths, SEJ/GIRJ flags & export Destressing Schedule CSV', glyph: 'halign' },
  { id: 'MM_RAMSIGNS',    label: 'Track Signs & Boards',            menu: 'Track Signs & Boards (RAMSIGNS)',  cmd: 'RAMSIGNS',   help: 'Place KM/HM posts, gradient posts, curve boards, 10m reference posts & whistle boards', glyph: 'label' },
  { id: 'MM_RAMVERSINE',  label: 'Versine & Field Stakes',          menu: 'Versine & Field Stakes (RAMVERSINE)', cmd: 'RAMVERSINE', help: 'Export 10m/20m Versine Table & 50m/10m Setting-Out Stakes CSV (Ch. 10.1.3)', glyph: 'table' },
  { id: 'MM_RAMGIBR',     label: 'GIBR Form E-1606 Pack',           menu: 'GIBR Form E-1606 Pack (RAMGIBR)',  cmd: 'RAMGIBR',    help: 'Export Form E-1606 technical summary & Table 11.1 Track Geometry Register CSV', glyph: 'sheet' },
  { id: 'MM_RAMCORR3D',   label: '3D Corridor Polylines',           menu: '3D Corridor Polylines (RAMCORR3D)', cmd: 'RAMCORR3D', help: 'Generate true 3D polylines for L/R Rails (with cant lift) & Formation Edges', glyph: 'xsec' },
  { id: 'MM_RAMDRAIN',    label: 'Drainage & Sub-Grade Check',      menu: 'Drainage & Sub-Grade Check (RAMDRAIN)', cmd: 'RAMDRAIN', help: 'Check 1:500 side-drain longitudinal slope, culvert cover & estimate sub-ballast/blanket', glyph: 'spot' },
  { id: 'MM_RAMNOTES',    label: 'Bilingual BR Notes Box',          menu: 'Bilingual BR Notes Box (RAMNOTES)', cmd: 'RAMNOTES',  help: 'Place standard English & Bengali railway drawing notes & typical-value disclaimer box', glyph: 'table' },
  { id: 'MM_RAMTEST',     label: 'In-CAD Smoke Test',               menu: 'In-CAD Smoke Test (RAMTEST)',      cmd: 'RAMTEST',    help: 'Run automated in-CAD checks for state, layers, BR equations, versine & rail join types', glyph: 'valid' },
  { id: 'MM_RAMPIMOVE',   label: 'Live Move PI',                    menu: 'Live Move PI (RAMPIMOVE)',         cmd: 'RAMPIMOVE',  help: 'Pick any PI in Plan View and drag to a new location with full alignment rebuild', glyph: 'geom' },
  { id: 'MM_RAMCROSSOVER',label: 'Crossover Track-1/2',             menu: 'Crossover Track-1/2 (RAMCROSSOVER)', cmd: 'RAMCROSSOVER', help: 'Draw parametric S-curve crossover (1:8.5 / 1:12) between Track-1 & Track-2', glyph: 'track2' },
  { id: 'MM_RAMHELP',     label: 'Quick Help',                      menu: 'Quick Help (RAMHELP)',            cmd: 'RAMHELP',     help: 'Open workflow & command shortcut cheat-sheet', glyph: 'help' },
  { id: 'MM_RAMMENU',     label: 'Reload CAD Tools Menu',           menu: 'Reload CAD Tools Menu/Ribbon',    cmd: 'RAMMENU',     help: 'Reload CAD Tools menu bar & Ribbon tab', glyph: 'menu' },
];

// 7 Cascading Drop-Down Menus matching the 7 Ribbon Tab Panels (60 total commands)
const MENU_GROUPS = [
  {
    uid: 'CADTOOLS_SUB_FILE',
    title: 'File',
    items: ['MM_RAM', 'MM_RAMPROJ', '---', 'MM_RAMLANDXML', 'MM_RAMXMLIN', 'MM_RAMKML', '---', 'MM_RAMDEMO', 'MM_RAMAUTO', 'MM_RAMSYNC', 'MM_RAMREFRESH', 'MM_RAMBUILD', 'MM_RAMVALID', 'MM_RAMBRCHECK', 'MM_RAMTEST', '---', 'MM_RAMHELP', 'MM_RAMMENU'],
  },
  {
    uid: 'CADTOOLS_SUB_POINT',
    title: 'Points',
    items: ['MM_RAMPTS', 'MM_RAMIMP', 'MM_RAMEDITPT', 'MM_RAMGRP'],
  },
  {
    uid: 'CADTOOLS_SUB_SURF',
    title: 'Surface',
    items: ['MM_RAMSRF', 'MM_RAMSRFMGR', 'MM_RAMSPOT', 'MM_RAMDRAIN'],
  },
  {
    uid: 'CADTOOLS_SUB_ALIGN',
    title: 'Alignment',
    items: ['MM_RAMHA', 'MM_RAMALNMGR', 'MM_RAMCURVETBL', 'MM_RAMGEO', 'MM_RAMPIMOVE', 'MM_RAMTRACK2', 'MM_RAMCROSSOVER', 'MM_RAMSTAEQ', '---', 'MM_RAMCANT', 'MM_RAMCANTDIAG', 'MM_RAMSTR', 'MM_RAMLWR', 'MM_RAMSIGNS', '---', 'MM_RAMUPDALIGN'],
  },
  {
    uid: 'CADTOOLS_SUB_PROF',
    title: 'Profile',
    items: ['MM_RAMPROF', 'MM_RAMVA', 'MM_RAMPVIMOVE', 'MM_RAMBAND', 'MM_RAMMASS', 'MM_RAMCORR3D', 'MM_RAMVERSINE', '---', 'MM_RAMUPDPROF'],
  },
  {
    uid: 'CADTOOLS_SUB_SEC',
    title: 'Sections',
    items: ['MM_RAMXSEC', 'MM_RAMSHEET', 'MM_RAMXSHEET', 'MM_RAMGIBR', 'MM_RAMNOTES', 'MM_RAMPLOT'],
  },
  {
    uid: 'CADTOOLS_SUB_LABEL',
    title: 'Labels',
    items: ['MM_RAMLBL', '---', 'MM_RAMLBLPT', 'MM_RAMLBLAL', 'MM_RAMLBLPR', 'MM_RAMLBLCLR', '---', 'MM_RAMTBL', '---', 'MM_RAMFIND', 'MM_RAMINFO', 'MM_RAMLAY'],
  },
];

// 9 grouped, compact 3-row Ribbon Panels (max 2 columns each, full non-abbreviated names, 0 empty slots)
// Total: 7 + 6 + 4 + 4 + 7 + 7 + 7 + 6 + 5 = 53 unique Ribbon commands
const RIBBON_PANELS = [
  {
    id: 'RBN_PNL_FILE',
    title: 'File',
    large: ['MM_RAM'],
    rows: [
      ['MM_RAMPROJ', 'MM_RAMAUTO'],
      ['MM_RAMDEMO', 'MM_RAMSYNC'],
      ['MM_RAMHELP', 'MM_RAMBUILD'],
    ],
  },
  {
    id: 'RBN_PNL_EXCH',
    title: 'Data & QA',
    large: [],
    rows: [
      ['MM_RAMLANDXML', 'MM_RAMVALID'],
      ['MM_RAMXMLIN',   'MM_RAMTEST'],
      ['MM_RAMKML',     'MM_RAMMENU'],
    ],
  },
  {
    id: 'RBN_PNL_POINT',
    title: 'Points',
    large: ['MM_RAMPTS'],
    rows: [
      ['MM_RAMIMP'],
      ['MM_RAMEDITPT'],
      ['MM_RAMGRP'],
    ],
  },
  {
    id: 'RBN_PNL_SURF',
    title: 'Surface',
    large: ['MM_RAMSRF'],
    rows: [
      ['MM_RAMSRFMGR'],
      ['MM_RAMSPOT'],
      ['MM_RAMDRAIN'],
    ],
  },
  {
    id: 'RBN_PNL_ALIGN',
    title: 'Alignment',
    large: ['MM_RAMHA'],
    rows: [
      ['MM_RAMALNMGR', 'MM_RAMCURVETBL'],
      ['MM_RAMGEO',    'MM_RAMTRACK2'],
      ['MM_RAMPIMOVE', 'MM_RAMSTAEQ'],
    ],
  },
  {
    id: 'RBN_PNL_TRACK',
    title: 'Track & BR',
    large: ['MM_RAMSTR'],
    rows: [
      ['MM_RAMCANT',      'MM_RAMLWR'],
      ['MM_RAMCANTDIAG',  'MM_RAMSIGNS'],
      ['MM_RAMCROSSOVER', 'MM_RAMBRCHECK'],
    ],
  },
  {
    id: 'RBN_PNL_PROF',
    title: 'Profile',
    large: ['MM_RAMPROF'],
    rows: [
      ['MM_RAMVA',      'MM_RAMMASS'],
      ['MM_RAMPVIMOVE', 'MM_RAMCORR3D'],
      ['MM_RAMBAND',    'MM_RAMVERSINE'],
    ],
  },
  {
    id: 'RBN_PNL_SEC',
    title: 'Sections',
    large: [],
    rows: [
      ['MM_RAMXSEC',   'MM_RAMGIBR'],
      ['MM_RAMSHEET',  'MM_RAMNOTES'],
      ['MM_RAMXSHEET', 'MM_RAMPLOT'],
    ],
  },
  {
    id: 'RBN_PNL_LABEL',
    title: 'Labels',
    large: ['MM_RAMLBL', 'MM_RAMTBL'],
    rows: [
      ['MM_RAMFIND'],
      ['MM_RAMINFO'],
      ['MM_RAMLAY'],
    ],
  },
];

const cmdMap = new Map(COMMANDS.map((c) => [c.id, c]));

// ---------------------------------------------------------------------------
// XML Parts
// ---------------------------------------------------------------------------
const contentTypesXml = `<?xml version="1.0" encoding="utf-8"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml" />
  <Default Extension="xml" ContentType="application/xml" />
  <Default Extension="cui" ContentType="application/xml" />
  <Default Extension="png" ContentType="image/png" />
</Types>
`;

const relsXml = `<?xml version="1.0" encoding="utf-8"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Type="http://schemas.autodesk.com/autocad/cui/2008/1/header" Target="/Header.cui" Id="R_HEADER" />
  <Relationship Type="http://schemas.autodesk.com/autocad/cui/2008/1/menugroup" Target="/MenuGroup.cui" Id="R_MENUGROUP" />
  <Relationship Type="http://schemas.autodesk.com/autocad/cui/2008/1/popmenuroot" Target="/PopMenuRoot.cui" Id="R_POPMENU" />
  <Relationship Type="http://schemas.autodesk.com/autocad/cui/2008/1/ribbonroot" Target="/RibbonRoot.cui" Id="R_RIBBON" />
</Relationships>
`;

const headerCui = `<?xml version="1.0" encoding="utf-8"?>
<CustSection xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
  <FileVersion MajorVersion="24" MinorVersion="0" IncrementalVersion="0" UserVersion="1" />
  <Header>
    <CommonConfiguration>
      <CommonItems>
        <ModifiedRev MajorVersion="24" MinorVersion="0" UserVersion="1" />
      </CommonItems>
    </CommonConfiguration>
    <WorkspaceRoot />
    <MenuGroup Name="${MENU_GROUP}" />
  </Header>
</CustSection>
`;

const macroXml = COMMANDS.map((c) => {
  const iconBase = c.cmd.toLowerCase();
  return `      <MenuMacro UID="${c.id}">
        <Macro type="Any">
          <Revision MajorVersion="24" MinorVersion="0" UserVersion="1" />
          <ModifiedRev MajorVersion="24" MinorVersion="0" UserVersion="1" />
          <Name xlate="true">${esc(c.label)}</Name>
          <Command>^C^C${c.cmd} </Command>
          <HelpString xlate="true">${esc(c.help)}</HelpString>
          <SmallImage Name="ram_${iconBase}_16.png" />
          <LargeImage Name="ram_${iconBase}_32.png" />
        </Macro>
      </MenuMacro>`;
}).join('\n');

const menuGroupCui = `<?xml version="1.0" encoding="utf-8"?>
<MenuGroup xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema" Name="${MENU_GROUP}">
  <MacroGroup Name="${MENU_GROUP}_MACROS">
${macroXml}
  </MacroGroup>
</MenuGroup>
`;

let popIdx = 1;
const rootGroupRefsXml = MENU_GROUPS.map((g, gIdx) => `      <PopMenuItem IsSeparator="false" UID="PMGRP_${String(gIdx + 1).padStart(2, '0')}">
        <ModifiedRev MajorVersion="24" MinorVersion="0" UserVersion="1" />
        <Name xlate="true">${esc(g.title)}</Name>
        <MenuItem>
          <PopMenuRef PopMenuID="${g.uid}" />
        </MenuItem>
      </PopMenuItem>`).join('\n');

const subMenusXml = MENU_GROUPS.map((g) => {
  const itemsXml = g.items.map((entry) => {
    if (entry === '---') {
      return `      <PopMenuItem IsSeparator="true" UID="PMSEP_${String(popIdx++).padStart(3, '0')}">
        <ModifiedRev MajorVersion="24" MinorVersion="0" UserVersion="1" />
      </PopMenuItem>`;
    }
    const c = cmdMap.get(entry);
    return `      <PopMenuItem IsSeparator="false" UID="PMI_${String(popIdx++).padStart(3, '0')}">
        <ModifiedRev MajorVersion="24" MinorVersion="0" UserVersion="1" />
        <NameRef UID="${c.id}" xlate="true">${esc(c.menu)}</NameRef>
        <MenuItem>
          <MacroRef MenuMacroID="${c.id}" />
        </MenuItem>
      </PopMenuItem>`;
  }).join('\n');

  return `  <PopMenu hasDiesel="false" UID="${g.uid}">
    <ModifiedRev MajorVersion="24" MinorVersion="0" UserVersion="1" />
    <Name xlate="true">${esc(g.title)}</Name>
${itemsXml}
  </PopMenu>`;
}).join('\n');

const popMenuRootCui = `<?xml version="1.0" encoding="utf-8"?>
<PopMenuRoot xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
  <PopMenu hasDiesel="false" UID="CADTOOLS_POP">
    <ModifiedRev MajorVersion="24" MinorVersion="0" UserVersion="1" />
    <Alias>POP1</Alias>
    <Alias>CADTOOLS_POP</Alias>
    <Name xlate="true">&amp;CAD Tools</Name>
${rootGroupRefsXml}
  </PopMenu>
${subMenusXml}
</PopMenuRoot>
`;

const panelRefsXml = RIBBON_PANELS.map((p, idx) =>
  `        <RibbonPanelSourceReference UID="RBN_PREF_${idx + 1}" PanelId="${p.id}" ResizeStyle="Default" />`
).join('\n');

const panelSourcesXml = RIBBON_PANELS.map((p) => {
  const bigButtons = p.large.map((bigId, bIdx) => {
    const big = cmdMap.get(bigId);
    return `          <RibbonCommandButton UID="${p.id}_BIG_${bIdx}" Id="${p.id}_BIG_${bIdx}" Text="${esc(big.label)}" ButtonStyle="LargeWithText" Orientation="Vertical" ShowText="true" ShowImage="true" MenuMacroID="${big.id}" />`;
  }).join('\n');

  // Emit one RibbonRowPanel per vertical column (3 stacked RibbonRows of 1 button each)
  // so AutoCAD aligns every column sharply instead of ragged horizontal packing.
  const colCount = p.rows.length > 0 ? p.rows[0].length : 0;
  const colPanels = [];
  for (let cIdx = 0; cIdx < colCount; cIdx++) {
    const rowBlocks = p.rows.map((row, rIdx) => {
      const cmdId = row[cIdx];
      const c = cmdMap.get(cmdId);
      return `            <RibbonRow UID="${p.id}_C${cIdx}_R${rIdx}">
              <RibbonCommandButton UID="${p.id}_C${cIdx}_B${rIdx}" Id="${p.id}_C${cIdx}_B${rIdx}" Text="${esc(c.label)}" ButtonStyle="SmallWithText" ShowText="true" ShowImage="true" MenuMacroID="${c.id}" />
            </RibbonRow>`;
    }).join('\n');
    colPanels.push(`          <RibbonRowPanel UID="${p.id}_COL_${cIdx}" ResizeStyle="Default" ResizePriority="100">\n${rowBlocks}\n          </RibbonRowPanel>`);
  }

  const sepJoin = bigButtons && colPanels.length > 0 ? '\n' : '';
  return `      <RibbonPanelSource UID="${p.id}" Text="${esc(p.title)}" HiddenInEditor="false">
        <ModifiedRev MajorVersion="24" MinorVersion="0" UserVersion="1" />
        <Name xlate="true">${esc(p.title)}</Name>
        <RibbonRow UID="${p.id}_MAIN">
${bigButtons}${sepJoin}${colPanels.join('\n')}
        </RibbonRow>
      </RibbonPanelSource>`;
}).join('\n');

const ribbonRootCui = `<?xml version="1.0" encoding="utf-8"?>
<RibbonRoot xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
  <RibbonPanelSourceCollection>
${panelSourcesXml}
  </RibbonPanelSourceCollection>
  <RibbonTabSourceCollection>
    <RibbonTabSource UID="RBN_TAB_CADTOOLS" Text="CAD Tools" DefaultDisplay="AddToWorkspace" DisplayType="Full">
      <ModifiedRev MajorVersion="24" MinorVersion="0" UserVersion="1" />
      <Alias>CADTOOLS_RIBBON</Alias>
      <Name xlate="true">CAD Tools</Name>
${panelRefsXml}
    </RibbonTabSource>
  </RibbonTabSourceCollection>
  <RibbonPanelBreakCollection />
</RibbonRoot>
`;

const entries = [
  { name: '[Content_Types].xml', data: contentTypesXml },
  { name: '_rels/.rels', data: relsXml },
  { name: 'Header.cui', data: headerCui },
  { name: 'MenuGroup.cui', data: menuGroupCui },
  { name: 'PopMenuRoot.cui', data: popMenuRootCui },
  { name: 'RibbonRoot.cui', data: ribbonRootCui },
];

for (const c of COMMANDS) {
  const iconBase = c.cmd.toLowerCase();
  entries.push({ name: `ram_${iconBase}_16.png`, data: makeCadIconPng(16, c.glyph) });
  entries.push({ name: `ram_${iconBase}_32.png`, data: makeCadIconPng(32, c.glyph) });
}

fs.mkdirSync(path.dirname(OUT_FILE), { recursive: true });
const zipBuf = buildZip(entries);
fs.writeFileSync(OUT_FILE, zipBuf);
console.log(`Built ${OUT_FILE} (${zipBuf.length} bytes, ${COMMANDS.length} AutoCAD-style transparent icons x2 sizes, balanced 3-row Ribbon, ${entries.length} entries).`);

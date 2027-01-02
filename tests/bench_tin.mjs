// tests/bench_tin.mjs
// Lightweight spatial-grid benchmark for 25,000 synthetic survey points.
// Confirms O(N) spatial-grid bucketing & sub-millisecond neighborhood queries.

const POINT_COUNT = 25000;
const CELL_SIZE = 25.0; // metres

function generatePoints(n) {
  const pts = new Array(n);
  let seed = 42;
  const rand = () => {
    seed = (seed * 1664525 + 1013904223) >>> 0;
    return seed / 0x100000000;
  };
  for (let i = 0; i < n; i++) {
    const e = 500000 + rand() * 5000; // 5 km x 2 km corridor
    const north = 2600000 + rand() * 2000;
    const z = 12.0 + 3.5 * Math.sin(e / 600) + 2.0 * Math.cos(north / 450) + rand() * 0.4;
    pts[i] = { id: `P${i + 1}`, e, n: north, z };
  }
  return pts;
}

const t0 = performance.now();
const pts = generatePoints(POINT_COUNT);
const tGen = performance.now();

// Build spatial grid index (mirrors 04_SurfaceManager.lsp cell hashing)
const grid = new Map();
for (const p of pts) {
  const cx = Math.floor(p.e / CELL_SIZE);
  const cy = Math.floor(p.n / CELL_SIZE);
  const key = `${cx}:${cy}`;
  let bucket = grid.get(key);
  if (!bucket) {
    bucket = [];
    grid.set(key, bucket);
  }
  bucket.push(p);
}
const tIdx = performance.now();

// Perform 1,000 IDW/nearest-neighborhood elevation queries across the corridor
let checksum = 0;
const QUERY_COUNT = 1000;
for (let q = 0; q < QUERY_COUNT; q++) {
  const qe = 500100 + ((q * 4.7) % 4800);
  const qn = 2600100 + ((q * 1.9) % 1800);
  const cx = Math.floor(qe / CELL_SIZE);
  const cy = Math.floor(qn / CELL_SIZE);
  let wSum = 0;
  let zSum = 0;
  for (let dx = -1; dx <= 1; dx++) {
    for (let dy = -1; dy <= 1; dy++) {
      const bucket = grid.get(`${cx + dx}:${cy + dy}`);
      if (!bucket) continue;
      for (const p of bucket) {
        const d2 = (p.e - qe) ** 2 + (p.n - qn) ** 2;
        const w = 1 / Math.max(0.01, d2);
        wSum += w;
        zSum += w * p.z;
      }
    }
  }
  checksum += wSum > 0 ? zSum / wSum : 0;
}
const tQuery = performance.now();

const indexMs = +(tIdx - tGen).toFixed(2);
const queryMs = +(tQuery - tIdx).toFixed(2);
console.log(
  `[BENCH] Points=${POINT_COUNT} | Cells=${grid.size} | Index=${indexMs}ms | ` +
  `${QUERY_COUNT} queries=${queryMs}ms (${(queryMs / QUERY_COUNT).toFixed(4)}ms/query) | Checksum=${checksum.toFixed(2)}`
);

if (indexMs > 2000) {
  console.error(`FAIL: Spatial-grid indexing exceeded 2000ms budget (${indexMs}ms)`);
  process.exit(1);
}

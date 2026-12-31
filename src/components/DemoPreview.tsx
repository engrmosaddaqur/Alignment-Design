import React, { useMemo, useState } from 'react';

// Exact mirror of Railway_Alignment_Master/modules/14_DemoLoader.lsp
const DEMO_PIS = [
  { id: 'PI-1', e: 1000, n: 2080, r: 0, lsIn: 0, lsOut: 0 },
  { id: 'PI-2', e: 1480, n: 2080, r: 900, lsIn: 80, lsOut: 100 },
  { id: 'PI-3', e: 1960, n: 2220, r: 850, lsIn: 90, lsOut: 80 },
  { id: 'PI-4', e: 2450, n: 2220, r: 0, lsIn: 0, lsOut: 0 },
];

const DEMO_PVIS = [
  { id: 'PVI-1', sta: 0, elev: 11.2, L: 0 },
  { id: 'PVI-2', sta: 650, elev: 14.2, L: 180 },
  { id: 'PVI-3', sta: 1400, elev: 11.4, L: 0 },
];

const DEMO_STRUCTS = [
  { id: 'BR-01', type: 'Bridge', sta: 660, e: 1650, n: 2128 },
  { id: 'CULV-01', type: 'Culvert', sta: 1050, e: 2045, n: 2220 },
  { id: 'TO-01', type: 'Turnout', sta: 120, e: 1120, n: 2080 },
];

const DEMO_PTS = [
  [1000, 2000, 10.2], [1000, 2080, 10.6], [1000, 2160, 10.4],
  [1250, 2000, 11.0], [1250, 2080, 11.4], [1250, 2160, 11.1],
  [1450, 2020, 12.1], [1450, 2100, 12.5], [1450, 2180, 12.2],
  [1650, 2080, 12.8], [1650, 2160, 13.0], [1650, 2240, 12.6],
  [1850, 2120, 11.9], [1850, 2200, 12.1], [1850, 2280, 11.7],
  [2050, 2140, 11.2], [2050, 2220, 11.5], [2050, 2300, 11.1],
  [2250, 2140, 10.9], [2250, 2220, 11.2], [2250, 2300, 10.8],
  [2450, 2140, 10.5], [2450, 2220, 10.8], [2450, 2300, 10.4],
];

function sampleGroundZ(sta: number): number {
  const anchors: [number, number][] = [
    [0, 10.6], [250, 11.4], [450, 12.4], [650, 12.9], [850, 12.0], [1050, 11.4], [1250, 11.0], [1400, 10.7],
  ];
  for (let i = 0; i < anchors.length - 1; i++) {
    const [s0, z0] = anchors[i];
    const [s1, z1] = anchors[i + 1];
    if (sta >= s0 && sta <= s1) {
      return z0 + ((z1 - z0) * (sta - s0)) / (s1 - s0);
    }
  }
  return 10.7;
}

function sampleDesignZ(sta: number): number {
  const g1 = (14.2 - 11.2) / 650;
  const g2 = (11.4 - 14.2) / 750;
  const bvc = 650 - 90;
  const evc = 650 + 90;
  const bvcZ = 14.2 - g1 * 90;
  if (sta <= bvc) return 11.2 + g1 * sta;
  if (sta >= evc) return 14.2 + g2 * (sta - 650);
  const x = sta - bvc;
  return bvcZ + g1 * x + ((g2 - g1) / (2 * 180)) * x * x;
}

export const DemoPreview: React.FC = () => {
  const [sta, setSta] = useState(650);
  const [showTrack2, setShowTrack2] = useState(true);

  const profileSamples = useMemo(() => {
    const arr: { sta: number; gl: number; dl: number }[] = [];
    for (let s = 0; s <= 1400; s += 25) {
      arr.push({ sta: s, gl: sampleGroundZ(s), dl: sampleDesignZ(s) });
    }
    return arr;
  }, []);

  // Plan coordinate mapping: E [960..2490], N [1970..2330]
  const planX = (e: number) => 40 + ((e - 960) / 1530) * 680;
  const planY = (n: number) => 200 - ((n - 1970) / 360) * 165;

  // Profile coordinate mapping: Sta [0..1400], Z [9.5..15.2]
  const profX = (s: number) => 56 + (s / 1400) * 664;
  const profY = (z: number) => 195 - ((z - 9.5) / 5.7) * 160;

  // Selected cross-section geometry
  const gl = sampleGroundZ(sta);
  const dl = sampleDesignZ(sta);
  const halfF = 3.425;
  const isFill = dl >= gl;
  const slope = isFill ? 2.0 : 1.5;
  const catchDist = Math.min(18, Math.abs(dl - gl) * slope + halfF);
  const cantMm = sta >= 380 && sta <= 1120 ? 85 : 0;
  const xsecArea = (Math.abs(dl - gl) * (halfF * 2 + catchDist * 2)) / 2;

  const xsX = (off: number) => 220 + (off / 20) * 180;
  const xsY = (relZ: number) => 135 - relZ * 26;

  return (
    <div className="space-y-6 max-w-5xl">
      <div className="bg-white border border-slate-200 rounded-lg p-5 flex flex-wrap items-center justify-between gap-4">
        <div>
          <h2 className="text-lg font-semibold text-slate-900">
            RAMDEMO Corridor Preview (Dual Gauge BG/MG)
          </h2>
          <p className="text-xs text-slate-600 mt-0.5">
            Interactive mirror of <span className="font-mono text-slate-900">modules/14_DemoLoader.lsp</span> — inspect Plan, Profile, and Cross-Section before running <span className="font-mono font-semibold text-slate-900">RAMDEMO</span> in AutoCAD.
          </p>
        </div>
        <label className="inline-flex items-center gap-2 text-xs font-medium text-slate-700 cursor-pointer">
          <input
            type="checkbox"
            checked={showTrack2}
            onChange={(e) => setShowTrack2(e.target.checked)}
            className="accent-blue-700"
          />
          Show Parallel Track-2 (4.725 m)
        </label>
      </div>

      {/* Plan View */}
      <section className="bg-white border border-slate-200 rounded-lg p-4">
        <div className="flex items-center justify-between mb-2">
          <h3 className="text-sm font-semibold text-slate-900">Plan View (RAM-HAL-* &amp; Structures)</h3>
          <span className="text-[11px] font-mono text-slate-500">R1=900m (80/100) · R2=850m (90/80)</span>
        </div>
        <svg viewBox="0 0 760 225" className="w-full h-auto bg-[#0f172a] rounded border border-slate-800">
          {DEMO_PTS.map(([e, n], idx) => (
            <circle key={idx} cx={planX(e)} cy={planY(n)} r={2} fill="#475569" />
          ))}
          <polyline
            fill="none"
            stroke="#e879f9"
            strokeDasharray="6 4"
            strokeWidth={1.2}
            points={DEMO_PIS.map((p) => `${planX(p.e)},${planY(p.n)}`).join(' ')}
          />
          <path
            d={`M ${planX(1000)} ${planY(2080)} L ${planX(1320)} ${planY(2080)} Q ${planX(1480)} ${planY(2080)} ${planX(1635)} ${planY(2125)} L ${planX(1805)} ${planY(2175)} Q ${planX(1960)} ${planY(2220)} ${planX(2120)} ${planY(2220)} L ${planX(2450)} ${planY(2220)}`}
            fill="none"
            stroke="#38bdf8"
            strokeWidth={2.4}
          />
          {showTrack2 && (
            <path
              d={`M ${planX(1000)} ${planY(2092)} L ${planX(1320)} ${planY(2092)} Q ${planX(1480)} ${planY(2092)} ${planX(1635)} ${planY(2137)} L ${planX(1805)} ${planY(2187)} Q ${planX(1960)} ${planY(2232)} ${planX(2120)} ${planY(2232)} L ${planX(2450)} ${planY(2232)}`}
              fill="none"
              stroke="#60a5fa"
              strokeDasharray="5 3"
              strokeWidth={1.4}
            />
          )}
          {DEMO_STRUCTS.map((st) => (
            <g key={st.id}>
              <rect
                x={planX(st.e) - 4}
                y={planY(st.n) - 4}
                width={8}
                height={8}
                fill="#f59e0b"
                transform={`rotate(45 ${planX(st.e)} ${planY(st.n)})`}
              />
              <text x={planX(st.e)} y={planY(st.n) - 9} fill="#fcd34d" fontSize={10} textAnchor="middle" fontFamily="monospace">
                {st.id}
              </text>
            </g>
          ))}
          {DEMO_PIS.map((p) => (
            <text key={p.id} x={planX(p.e)} y={planY(p.n) + 18} fill="#cbd5e1" fontSize={10} textAnchor="middle" fontFamily="monospace">
              {p.id}
            </text>
          ))}
        </svg>
      </section>

      {/* Profile View */}
      <section className="bg-white border border-slate-200 rounded-lg p-4">
        <div className="flex items-center justify-between mb-2">
          <h3 className="text-sm font-semibold text-slate-900">Longitudinal Profile (GL, Formation, PVI &amp; BG Rail)</h3>
          <span className="text-[11px] font-mono text-slate-500">PVI-2: Crest L=180m · g1=+0.46% g2=-0.37%</span>
        </div>
        <svg viewBox="0 0 760 225" className="w-full h-auto bg-[#0f172a] rounded border border-slate-800">
          {[10, 11, 12, 13, 14, 15].map((z) => (
            <g key={z}>
              <line x1={56} y1={profY(z)} x2={720} y2={profY(z)} stroke="#1e293b" strokeWidth={1} />
              <text x={48} y={profY(z) + 3} fill="#94a3b8" fontSize={9} textAnchor="end" fontFamily="monospace">
                {z.toFixed(0)}m
              </text>
            </g>
          ))}
          {[0, 200, 400, 600, 800, 1000, 1200, 1400].map((s) => (
            <g key={s}>
              <line x1={profX(s)} y1={35} x2={profX(s)} y2={195} stroke="#1e293b" strokeWidth={1} />
              <text x={profX(s)} y={211} fill="#94a3b8" fontSize={9} textAnchor="middle" fontFamily="monospace">
                {`${Math.floor(s / 1000)}+${String(s % 1000).padStart(3, '0')}`}
              </text>
            </g>
          ))}
          {/* PVI tangents */}
          <polyline
            fill="none"
            stroke="#c084fc"
            strokeDasharray="4 4"
            strokeWidth={1.1}
            points={DEMO_PVIS.map((pv) => `${profX(pv.sta)},${profY(pv.elev)}`).join(' ')}
          />
          {/* Ground Profile */}
          <polyline
            fill="none"
            stroke="#4ade80"
            strokeDasharray="5 3"
            strokeWidth={2}
            points={profileSamples.map((p) => `${profX(p.sta)},${profY(p.gl)}`).join(' ')}
          />
          {/* Formation / Design Profile */}
          <polyline
            fill="none"
            stroke="#f87171"
            strokeWidth={2.2}
            points={profileSamples.map((p) => `${profX(p.sta)},${profY(p.dl)}`).join(' ')}
          />
          {/* Active station cursor */}
          <line x1={profX(sta)} y1={28} x2={profX(sta)} y2={198} stroke="#facc15" strokeWidth={1.4} />
          <text x={profX(650)} y={24} fill="#e879f9" fontSize={10} textAnchor="middle" fontFamily="monospace">
            PVI-2 (Crest L=180m)
          </text>
        </svg>
      </section>

      {/* Interactive Cross-Section */}
      <section className="bg-white border border-slate-200 rounded-lg p-4 space-y-3">
        <div className="flex flex-wrap items-center justify-between gap-4">
          <h3 className="text-sm font-semibold text-slate-900">
            Cross-Section Inspector — STA {`${Math.floor(sta / 1000)}+${String(sta % 1000).padStart(3, '0')}`}
          </h3>
          <div className="flex items-center gap-3 text-xs font-mono text-slate-600">
            <span>GL: {gl.toFixed(2)}m</span>
            <span>DL: {dl.toFixed(2)}m</span>
            <span>{isFill ? 'Fill' : 'Cut'} ≈ {xsecArea.toFixed(1)} m²</span>
            <span>Ca: {cantMm}mm</span>
          </div>
        </div>
        <input
          type="range"
          min={0}
          max={1400}
          step={25}
          value={sta}
          onChange={(e) => setSta(Number(e.target.value))}
          className="w-full accent-blue-700"
        />
        <svg viewBox="0 0 440 205" className="w-full max-w-2xl h-auto bg-[#0f172a] rounded border border-slate-800 mx-auto block">
          {/* Axes */}
          <line x1={xsX(-20)} y1={xsY(0)} x2={xsX(20)} y2={xsY(0)} stroke="#334155" strokeWidth={1} />
          <line x1={xsX(0)} y1={16} x2={xsX(0)} y2={175} stroke="#334155" strokeDasharray="3 3" strokeWidth={1} />
          {[-20, -10, 0, 10, 20].map((off) => (
            <text key={off} x={xsX(off)} y={190} fill="#94a3b8" fontSize={9} textAnchor="middle" fontFamily="monospace">
              {off === 0 ? 'CL' : off > 0 ? `+${off}` : `${off}`}
            </text>
          ))}
          {/* Fill/Cut Shaded Envelope */}
          <polygon
            points={`${xsX(-catchDist)},${xsY(0)} ${xsX(-halfF)},${xsY(dl - gl)} ${xsX(halfF)},${xsY(dl - gl)} ${xsX(catchDist)},${xsY(0)}`}
            fill={isFill ? 'rgba(59,130,246,0.28)' : 'rgba(248,113,113,0.28)'}
            stroke={isFill ? '#60a5fa' : '#f87171'}
            strokeWidth={1.8}
          />
          {/* Natural Ground */}
          <line x1={xsX(-20)} y1={xsY(0)} x2={xsX(20)} y2={xsY(0)} stroke="#4ade80" strokeDasharray="5 3" strokeWidth={2} />
          {/* Ballast Prism with Cant Tilt */}
          <polygon
            points={`${xsX(-2.3)},${xsY(dl - gl)} ${xsX(-1.75)},${xsY(dl - gl + 0.35 - cantMm / 2000)} ${xsX(1.75)},${xsY(dl - gl + 0.35 + cantMm / 2000)} ${xsX(2.3)},${xsY(dl - gl)}`}
            fill="rgba(250,204,21,0.35)"
            stroke="#facc15"
            strokeWidth={1.4}
          />
        </svg>
      </section>

      {/* Cant Diagram & Mass-Haul Curve */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        <section className="bg-white border border-slate-200 rounded-lg p-4">
          <div className="flex items-center justify-between mb-2">
            <h3 className="text-sm font-semibold text-slate-900">Superelevation / Cant Runoff (RAMCANTDIAG)</h3>
            <span className="text-[11px] font-mono text-slate-500">BG Ca=85mm · R1=900 / R2=850</span>
          </div>
          <svg viewBox="0 0 420 140" className="w-full h-auto bg-[#0f172a] rounded border border-slate-800">
            {[0, 50, 100].map((c) => {
              const y = 112 - (c / 110) * 84;
              return (
                <g key={c}>
                  <line x1={38} y1={y} x2={402} y2={y} stroke="#1e293b" strokeWidth={1} />
                  <text x={32} y={y + 3} fill="#94a3b8" fontSize={8} textAnchor="end" fontFamily="monospace">
                    {c}
                  </text>
                </g>
              );
            })}
            <polyline
              fill="none"
              stroke="#38bdf8"
              strokeWidth={2}
              points={[
                [0, 0], [320, 0], [400, 85], [580, 85], [680, 0],
                [750, 0], [840, 85], [1020, 85], [1100, 0], [1400, 0],
              ]
                .map(([s, c]) => `${38 + (s / 1400) * 364},${112 - (c / 110) * 84}`)
                .join(' ')}
            />
            <line
              x1={38 + (sta / 1400) * 364}
              y1={20}
              x2={38 + (sta / 1400) * 364}
              y2={116}
              stroke="#facc15"
              strokeWidth={1.3}
            />
            <text x={220} y={131} fill="#94a3b8" fontSize={8} textAnchor="middle" fontFamily="monospace">
              Station 0+000 → 1+400 (Cant mm)
            </text>
          </svg>
        </section>

        <section className="bg-white border border-slate-200 rounded-lg p-4">
          <div className="flex items-center justify-between mb-2">
            <h3 className="text-sm font-semibold text-slate-900">Cumulative Mass-Haul (RAMMASS)</h3>
            <span className="text-[11px] font-mono text-slate-500">Free-Haul 300 m · Balance 0 m³</span>
          </div>
          {(() => {
            let cum = 0;
            const pts = profileSamples.map((p, i) => {
              if (i > 0) {
                const diff = p.gl - p.dl; // + = cut, - = fill
                const avgArea = Math.abs(diff) * (halfF * 2 + Math.abs(diff) * (diff >= 0 ? 1.5 : 2.0));
                cum += (diff >= 0 ? avgArea * 0.9 : -avgArea * 1.1) * 25;
              }
              return { s: p.sta, v: cum };
            });
            const maxAbs = Math.max(1000, ...pts.map((x) => Math.abs(x.v)));
            const my = (v: number) => 68 - (v / maxAbs) * 44;
            return (
              <svg viewBox="0 0 420 140" className="w-full h-auto bg-[#0f172a] rounded border border-slate-800">
                <line x1={38} y1={68} x2={402} y2={68} stroke="#475569" strokeDasharray="4 3" strokeWidth={1} />
                <text x={32} y={71} fill="#94a3b8" fontSize={8} textAnchor="end" fontFamily="monospace">0</text>
                <polyline
                  fill="none"
                  stroke="#a78bfa"
                  strokeWidth={2}
                  points={pts.map((x) => `${38 + (x.s / 1400) * 364},${my(x.v)}`).join(' ')}
                />
                <line
                  x1={38 + (sta / 1400) * 364}
                  y1={20}
                  x2={38 + (sta / 1400) * 364}
                  y2={116}
                  stroke="#facc15"
                  strokeWidth={1.3}
                />
                <text x={220} y={131} fill="#94a3b8" fontSize={8} textAnchor="middle" fontFamily="monospace">
                  Net {cum >= 0 ? 'Spoil' : 'Borrow'} ≈ {Math.abs(Math.round(cum)).toLocaleString()} m³
                </text>
              </svg>
            );
          })()}
        </section>
      </div>

      {/* Live Validation Summary */}
      <section className="bg-white border border-slate-200 rounded-lg p-4">
        <div className="flex items-center justify-between mb-2.5">
          <h3 className="text-sm font-semibold text-slate-900">Engineering Validation Summary (RAMVALID)</h3>
          <span className="text-[11px] font-mono text-emerald-700 font-semibold">Mirrors core/RAM_Validation.lsp</span>
        </div>
        <div className="grid grid-cols-1 md:grid-cols-3 gap-2.5 text-xs">
          <div className="border border-emerald-200 bg-emerald-50/70 rounded p-2.5">
            <div className="font-semibold text-emerald-900">OK · Vertical K-Value</div>
            <div className="text-emerald-800 mt-0.5 font-mono">K = 216.9 ≥ min 120.0 (L=180m)</div>
          </div>
          <div className="border border-emerald-200 bg-emerald-50/70 rounded p-2.5">
            <div className="font-semibold text-emerald-900">OK · Ruling Gradient</div>
            <div className="text-emerald-800 mt-0.5 font-mono">|g| max 0.46% ≤ 0.67% (1:150)</div>
          </div>
          <div className="border border-amber-200 bg-amber-50/70 rounded p-2.5">
            <div className="font-semibold text-amber-900">INFO · Structure Check</div>
            <div className="text-amber-800 mt-0.5 font-mono">BR-01 @ 0+660 inside PVI-2 crest</div>
          </div>
        </div>
      </section>
    </div>
  );
};

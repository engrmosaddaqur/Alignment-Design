import React, { useMemo, useState } from 'react';
import { BookOpen, Calculator, CheckCircle2, AlertTriangle, Info } from 'lucide-react';

type GaugeOption = 'DG' | 'BG' | 'MG';

const TOLERANCES = [
  { item: 'Horizontal alignment vs design (mm)', mainC: '±5', mainO: '±8', otherC: '±8', otherO: '±10' },
  { item: 'Longitudinal level vs design (mm)', mainC: '±5', mainO: '±8', otherC: '±8', otherO: '±10' },
  { item: 'Gauge (mm)', mainC: '+2, −1', mainO: '+3, −2', otherC: '+3, −1', otherO: '+5, −2' },
  { item: 'Gauge variation (mm per sleeper)', mainC: '±1', mainO: '±1', otherC: '±2', otherO: '±2' },
  { item: 'Cross level or cant (mm)', mainC: '±2', mainO: '±4', otherC: '±4', otherO: '±5' },
  { item: 'Twist over 3 m (mm/m)', mainC: '±1', mainO: '±2', otherC: '±1', otherO: '±3' },
  { item: 'Versine on 10 m chord — straight (mm)', mainC: '±2', mainO: '±5', otherC: '±4', otherO: '±10' },
  { item: 'Versine 10 m — curve R ≥ 500 m (mm)', mainC: '±3', mainO: '±5', otherC: '±5', otherO: '±10' },
  { item: 'Versine 10 m — curve R < 500 m (mm)', mainC: '±5', mainO: '±10', otherC: '±5', otherO: '±15' },
  { item: 'Vertical unevenness over 20 m (mm)', mainC: '±3', mainO: '±5', otherC: '±4', otherO: '±5' },
  { item: 'Sleeper position at fish-plated joints (mm)', mainC: '±5', mainO: '±8', otherC: '±10', otherO: '±15' },
  { item: 'Sleeper position elsewhere (mm)', mainC: '±15', mainO: '±25', otherC: '±20', otherO: '±40' },
];

const RULES = [
  { topic: 'Sharpest Curve Radius', rule: 'BG: 175 m (10°) · MG: 110 m (16°) · D ≈ 1,750 / R', ref: 'Ch. 4.3.1' },
  { topic: 'Track Spacing (Straight)', rule: 'BG: min 4.267 m (14 ft) · MG: min 3.658 m (12 ft)', ref: 'Ch. 4.2' },
  { topic: 'Min Formation Width', rule: 'MG: 4.877 m (16 ft) · BG: 6.096 m (20 ft) · DG: > 6.5 m (typ. 6.85 m)', ref: 'Ch. 4.6' },
  { topic: 'Axle Load & Main Speed', rule: 'BG: 250 kN (120 design / 100 op km/h) · MG: 150 kN (100 / 80 km/h)', ref: 'Table 4.1' },
  { topic: 'Cant Rate Limit', rule: 'BG: 55 mm/s · MG: 35 mm/s · Preferred straight between reverse curves ≥ 50 m', ref: 'Ch. 4.3' },
  { topic: 'Vertical Alignment', rule: 'Max 1:200 (0.5%) desirable · 1:400 preferred · 1:100 max · BG V-curve R ≥ 3,000 m, MG ≥ 2,500 m', ref: 'Ch. 4.5' },
  { topic: 'Turnout Speeds', rule: '1 in 12: 30 km/h (running loops) · 1 in 8.5: 15 km/h (yards/shunting)', ref: 'Ch. 5.3.1' },
  { topic: 'Rail Joining System', rule: 'LWR: R ≥ 880 m · SWR (38.4 m): 440 ≤ R < 880 m · Fish-plated: R < 440 m', ref: 'Ch. 6.1' },
  { topic: 'LWR Constraints', rule: 'Reverse R ≥ 875 m · Grad ≤ 1:100 · Vert curve if Δg ≥ 0.4% · SEJ R ≥ 3,500 m (0.5°)', ref: 'Ch. 6.3.2 / 6.3.6' },
  { topic: 'Sharp Curves', rule: 'R < 438 m (~4°): wide-gauge PSC + 6/8/10 mm liners · R < 218 m (~8°): check rail (45E1)', ref: 'Ch. 11.7.3' },
  { topic: 'Bridges & Guard Rails', rule: 'Min 300 mm ballast cushion · Guard rail on through/semi-through spans ≥ 12.2 m (40 ft)', ref: 'Ch. 11.7.2' },
  { topic: 'Level Crossings', rule: 'No rail joint within crossing or ±6 m either side · Outside LWR breathing lengths', ref: 'Ch. 11.7.1 / 12.5' },
  { topic: 'Setting-Out Stakes', rule: '50 m intervals on straights · 10 m on curves/transitions (+50 m beyond)', ref: 'Ch. 10.1.3' },
];

export function BrStandardsView() {
  // Calculator 1: Cant, Safe Speed & Transition
  const [gauge, setGauge] = useState<GaugeOption>('DG');
  const [radius, setRadius] = useState<number>(880);
  const [speedOp, setSpeedOp] = useState<number>(100);
  const [speedFreight, setSpeedFreight] = useState<number>(80);
  const [appliedCa, setAppliedCa] = useState<number>(145);

  // Calculator 2: LWR Thermal Force & Destressing
  const [railArea, setRailArea] = useState<number>(7670);
  const [deltaT, setDeltaT] = useState<number>(25);
  const [destressLen, setDestressLen] = useState<number>(500);
  const [t0, setT0] = useState<number>(36);
  const [tp, setTp] = useState<number>(30);

  // Calculator 3: Superstructure BOQ
  const [boqMode, setBoqMode] = useState<'DG' | 'SG'>('DG');
  const [spacing, setSpacing] = useState<600 | 650>(600);
  const [railSection, setRailSection] = useState<'60E1' | '45E1'>('60E1');
  const [corridorKm, setCorridorKm] = useState<number>(1.0);

  const cantResult = useMemo(() => {
    const R = Math.max(1, radius);
    const isMG = gauge === 'MG';
    const isDG = gauge === 'DG';
    const gEff = isMG ? 1072 : 1750;
    const maxCa = isMG ? 90 : isDG ? 145 : 165;
    const maxCd = isMG ? 50 : 75;
    const maxCx = isMG ? 50 : 75;
    const minR = isMG ? 110 : 175;

    const degree = 1750 / R;
    const ceqOp = (gEff * speedOp * speedOp) / (127 * R);
    const ceqFreight = (gEff * speedFreight * speedFreight) / (127 * R);
    const cd = Math.max(0, ceqOp - appliedCa);
    const cx = Math.max(0, appliedCa - ceqFreight);
    const dgMgCa = (appliedCa * 1072) / 1750;
    const vSafe = (isMG ? 0.344 : 0.27) * Math.sqrt(R * (appliedCa + maxCd));
    const lsRaw = Math.max(0.008 * appliedCa * vSafe, 0.008 * cd * vSafe, 0.72 * appliedCa);
    const lsRec = lsRaw > 0 ? Math.ceil(lsRaw / 5) * 5 : 0;

    const joinType = R >= 880 ? 'LWR' : R >= 440 ? 'SWR' : 'Fish-Plated';
    const special =
      R < 218
        ? 'Check Rail (45E1/BS 90A) + Wide-Gauge PSC'
        : R < 438
        ? 'Wide-Gauge PSC + 6/8/10 mm Liners'
        : 'Standard';

    return {
      gEff,
      maxCa,
      maxCd,
      maxCx,
      minR,
      degree,
      ceqOp,
      ceqFreight,
      cd,
      cx,
      dgMgCa,
      vSafe,
      lsRaw,
      lsRec,
      joinType,
      special,
      okR: R >= minR,
      okCa: appliedCa <= maxCa,
      okCd: cd <= maxCd,
      okCx: cx <= maxCx,
      okDgMg: !isDG || dgMgCa <= 90,
      okSpeed: vSafe >= speedOp,
    };
  }, [gauge, radius, speedOp, speedFreight, appliedCa]);

  const lwrResult = useMemo(() => {
    const E = 210000; // N/mm2
    const alpha = 1.152e-5; // /degC
    const forcePerDeg = (E * Math.max(1, railArea) * alpha) / 1000; // kN/C
    const totalForce = forcePerDeg * deltaT; // kN
    const dTemp = t0 - tp;
    const extensionMm = Math.max(0, destressLen) * alpha * dTemp * 1000;
    const anchorBg = 2.5 * Math.max(0, dTemp);
    const anchorMg = 4.5 * Math.max(0, dTemp);
    return { forcePerDeg, totalForce, extensionMm, anchorBg, anchorMg, dTemp };
  }, [railArea, deltaT, destressLen, t0, tp]);

  const boqResult = useMemo(() => {
    const km = Math.max(0.01, corridorKm);
    const rails = boqMode === 'DG' ? 3 : 2;
    const slpPerKm = spacing === 600 ? 1667 : 1540;
    const kgPerM = railSection === '60E1' ? 60.21 : 45.11;

    const sleepers = Math.round(slpPerKm * km);
    const clips = sleepers * 2 * rails;
    const liners = sleepers * 2 * rails;
    const pads = sleepers * rails;
    const railTonnes = (rails * kgPerM * 1000 * km) / 1000;
    return { rails, slpPerKm, sleepers, clips, liners, pads, railTonnes, kgPerM };
  }, [boqMode, spacing, railSection, corridorKm]);

  const StatusTag = ({ ok, label }: { ok: boolean; label: string }) => (
    <span
      className={`inline-flex items-center gap-1 text-[11px] font-medium ${
        ok ? 'text-emerald-700' : 'text-red-700'
      }`}
    >
      {ok ? <CheckCircle2 className="w-3.5 h-3.5" /> : <AlertTriangle className="w-3.5 h-3.5" />}
      {label}
    </span>
  );

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div>
          <h1 className="text-lg font-semibold text-slate-900 flex items-center gap-2">
            <BookOpen className="w-5 h-5 text-blue-700" />
            BR Track Construction Guide & Calculators
          </h1>
          <p className="text-xs text-slate-600 mt-0.5">
            Integrated from <em>Conventional Railway Track Construction</em> (Md. Mosaddaqur, 2026) — BRWWM 2013, BRLWRM 2013 & EN 13674-1/13803.
          </p>
        </div>
        <div className="inline-flex items-center gap-1.5 px-3 py-1.5 text-[11px] text-slate-600 bg-white border border-slate-200 rounded-md">
          <Info className="w-3.5 h-3.5 text-blue-700 shrink-0" />
          Typical values only — project contract & latest BR circulars govern.
        </div>
      </div>

      {/* Row 1: Cant & LWR Calculators */}
      <div className="grid grid-cols-1 xl:grid-cols-2 gap-5">
        {/* Cant, Safe Speed & Transition Calculator */}
        <section className="bg-white border border-slate-200 rounded-lg overflow-hidden">
          <div className="px-4 py-3 border-b border-slate-100 flex items-center justify-between">
            <div className="flex items-center gap-2 text-sm font-semibold text-slate-900">
              <Calculator className="w-4 h-4 text-blue-700" />
              Cant, Safe Speed & Transition (Eq. 4.1–4.4)
            </div>
            <span className="text-[11px] font-mono text-slate-500">
              D = {cantResult.degree.toFixed(2)}°
            </span>
          </div>
          <div className="p-4 space-y-4">
            <div className="grid grid-cols-2 sm:grid-cols-5 gap-3 text-xs">
              <label className="space-y-1">
                <span className="text-slate-600 font-medium block">Gauge</span>
                <select
                  value={gauge}
                  onChange={(e) => {
                    const g = e.target.value as GaugeOption;
                    setGauge(g);
                    if (g === 'DG' && appliedCa > 145) setAppliedCa(145);
                    if (g === 'MG' && appliedCa > 90) setAppliedCa(90);
                  }}
                  className="w-full px-2 py-1.5 border border-slate-300 rounded-md bg-white focus:outline-none focus:border-blue-600"
                >
                  <option value="DG">Dual Gauge</option>
                  <option value="BG">BG (1676)</option>
                  <option value="MG">MG (1000)</option>
                </select>
              </label>
              <label className="space-y-1">
                <span className="text-slate-600 font-medium block">Radius R (m)</span>
                <input
                  type="number"
                  min={50}
                  step={10}
                  value={radius}
                  onChange={(e) => setRadius(Number(e.target.value) || 0)}
                  className="w-full px-2 py-1.5 border border-slate-300 rounded-md tabular-nums focus:outline-none focus:border-blue-600"
                />
              </label>
              <label className="space-y-1">
                <span className="text-slate-600 font-medium block">V_max (km/h)</span>
                <input
                  type="number"
                  min={10}
                  step={5}
                  value={speedOp}
                  onChange={(e) => setSpeedOp(Number(e.target.value) || 0)}
                  className="w-full px-2 py-1.5 border border-slate-300 rounded-md tabular-nums focus:outline-none focus:border-blue-600"
                />
              </label>
              <label className="space-y-1">
                <span className="text-slate-600 font-medium block">V_slow (km/h)</span>
                <input
                  type="number"
                  min={10}
                  step={5}
                  value={speedFreight}
                  onChange={(e) => setSpeedFreight(Number(e.target.value) || 0)}
                  className="w-full px-2 py-1.5 border border-slate-300 rounded-md tabular-nums focus:outline-none focus:border-blue-600"
                />
              </label>
              <label className="space-y-1">
                <span className="text-slate-600 font-medium block">Applied Ca (mm)</span>
                <input
                  type="number"
                  min={0}
                  max={200}
                  step={5}
                  value={appliedCa}
                  onChange={(e) => setAppliedCa(Number(e.target.value) || 0)}
                  className="w-full px-2 py-1.5 border border-slate-300 rounded-md tabular-nums focus:outline-none focus:border-blue-600"
                />
              </label>
            </div>

            <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 bg-slate-50 border border-slate-200 rounded-md p-3">
              <div>
                <div className="text-[11px] text-slate-500">Eq. Cant (V_max)</div>
                <div className="text-base font-semibold text-slate-900 tabular-nums">
                  {cantResult.ceqOp.toFixed(0)} mm
                </div>
                <div className="text-[10px] text-slate-500 font-mono">G = {cantResult.gEff} mm</div>
              </div>
              <div>
                <div className="text-[11px] text-slate-500">Safe Speed</div>
                <div className="text-base font-semibold text-blue-700 tabular-nums">
                  {cantResult.vSafe.toFixed(0)} km/h
                </div>
                <StatusTag ok={cantResult.okSpeed} label={cantResult.okSpeed ? 'OK ≥ V_max' : 'Below V_max'} />
              </div>
              <div>
                <div className="text-[11px] text-slate-500">Transition Ls (Eq. 4.4)</div>
                <div className="text-base font-semibold text-slate-900 tabular-nums">
                  {cantResult.lsRec} m
                </div>
                <div className="text-[10px] text-slate-500 tabular-nums">raw {cantResult.lsRaw.toFixed(1)} m</div>
              </div>
              <div>
                <div className="text-[11px] text-slate-500">Rail Joining</div>
                <div className="text-base font-semibold text-slate-900">{cantResult.joinType}</div>
                <div className="text-[10px] text-slate-600 leading-tight">{cantResult.special}</div>
              </div>
            </div>

            <div className="flex flex-wrap items-center gap-x-5 gap-y-1.5 text-xs pt-1 border-t border-slate-100">
              <StatusTag
                ok={cantResult.okR}
                label={`R ≥ ${cantResult.minR} m`}
              />
              <StatusTag
                ok={cantResult.okCa}
                label={`Ca ${appliedCa} / ${cantResult.maxCa} mm`}
              />
              <StatusTag
                ok={cantResult.okCd}
                label={`Cd ${cantResult.cd.toFixed(0)} / ${cantResult.maxCd} mm`}
              />
              <StatusTag
                ok={cantResult.okCx}
                label={`Cx ${cantResult.cx.toFixed(0)} / ${cantResult.maxCx} mm`}
              />
              {gauge === 'DG' && (
                <StatusTag
                  ok={cantResult.okDgMg}
                  label={`Equiv MG ${cantResult.dgMgCa.toFixed(0)} / 90 mm`}
                />
              )}
            </div>
          </div>
        </section>

        {/* LWR Thermal Force & Destressing Calculator */}
        <section className="bg-white border border-slate-200 rounded-lg overflow-hidden">
          <div className="px-4 py-3 border-b border-slate-100 flex items-center justify-between">
            <div className="flex items-center gap-2 text-sm font-semibold text-slate-900">
              <Calculator className="w-4 h-4 text-blue-700" />
              LWR Thermal Force & Destressing (Eq. 6.1–6.4)
            </div>
            <span className="text-[11px] font-mono text-slate-500">
              tm = 29.5°C · td = 34.5–39.5°C
            </span>
          </div>
          <div className="p-4 space-y-4">
            <div className="grid grid-cols-2 sm:grid-cols-5 gap-3 text-xs">
              <label className="space-y-1">
                <span className="text-slate-600 font-medium block">Rail Area (mm²)</span>
                <input
                  type="number"
                  min={3000}
                  step={10}
                  value={railArea}
                  onChange={(e) => setRailArea(Number(e.target.value) || 0)}
                  className="w-full px-2 py-1.5 border border-slate-300 rounded-md tabular-nums focus:outline-none focus:border-blue-600"
                />
              </label>
              <label className="space-y-1">
                <span className="text-slate-600 font-medium block">ΔT (°C)</span>
                <input
                  type="number"
                  min={0}
                  max={60}
                  step={1}
                  value={deltaT}
                  onChange={(e) => setDeltaT(Number(e.target.value) || 0)}
                  className="w-full px-2 py-1.5 border border-slate-300 rounded-md tabular-nums focus:outline-none focus:border-blue-600"
                />
              </label>
              <label className="space-y-1">
                <span className="text-slate-600 font-medium block">Stretch L (m)</span>
                <input
                  type="number"
                  min={0}
                  step={50}
                  value={destressLen}
                  onChange={(e) => setDestressLen(Number(e.target.value) || 0)}
                  className="w-full px-2 py-1.5 border border-slate-300 rounded-md tabular-nums focus:outline-none focus:border-blue-600"
                />
              </label>
              <label className="space-y-1">
                <span className="text-slate-600 font-medium block">Target t₀ (°C)</span>
                <input
                  type="number"
                  step={0.5}
                  value={t0}
                  onChange={(e) => setT0(Number(e.target.value) || 0)}
                  className="w-full px-2 py-1.5 border border-slate-300 rounded-md tabular-nums focus:outline-none focus:border-blue-600"
                />
              </label>
              <label className="space-y-1">
                <span className="text-slate-600 font-medium block">Prevailing tₚ (°C)</span>
                <input
                  type="number"
                  step={0.5}
                  value={tp}
                  onChange={(e) => setTp(Number(e.target.value) || 0)}
                  className="w-full px-2 py-1.5 border border-slate-300 rounded-md tabular-nums focus:outline-none focus:border-blue-600"
                />
              </label>
            </div>

            <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 bg-slate-50 border border-slate-200 rounded-md p-3">
              <div>
                <div className="text-[11px] text-slate-500">Force / °C</div>
                <div className="text-base font-semibold text-slate-900 tabular-nums">
                  {lwrResult.forcePerDeg.toFixed(2)} kN
                </div>
                <div className="text-[10px] text-slate-500 font-mono">60E1 = 7,670 mm²</div>
              </div>
              <div>
                <div className="text-[11px] text-slate-500">Total Force P</div>
                <div className="text-base font-semibold text-blue-700 tabular-nums">
                  {lwrResult.totalForce.toFixed(0)} kN
                </div>
                <div className="text-[10px] text-slate-500 tabular-nums">at ΔT = {deltaT}°C</div>
              </div>
              <div>
                <div className="text-[11px] text-slate-500">Tensor Ext. ΔL</div>
                <div className="text-base font-semibold text-slate-900 tabular-nums">
                  {lwrResult.extensionMm.toFixed(1)} mm
                </div>
                <div className="text-[10px] text-slate-500 tabular-nums">t₀ − tₚ = {lwrResult.dTemp.toFixed(1)}°C</div>
              </div>
              <div>
                <div className="text-[11px] text-slate-500">Anchor Length l₀</div>
                <div className="text-sm font-semibold text-slate-900 tabular-nums">
                  BG {lwrResult.anchorBg.toFixed(1)} m
                </div>
                <div className="text-[11px] text-slate-600 tabular-nums">MG {lwrResult.anchorMg.toFixed(1)} m</div>
              </div>
            </div>

            <div className="text-[11px] text-slate-600 pt-1 border-t border-slate-100 flex flex-wrap gap-x-5 gap-y-1">
              <span><strong>E</strong> = 2.1 × 10⁵ N/mm² · <strong>α</strong> = 1.152 × 10⁻⁵ /°C</span>
              <span><strong>Hot Patrol:</strong> Dual Gauge td + 15°C · Single Gauge td + 20°C</span>
              <span><strong>SEJ gap limit:</strong> ±10 mm (else destress)</span>
            </div>
          </div>
        </section>
      </div>

      {/* Row 2: Track Component BOQ Estimator */}
      <section className="bg-white border border-slate-200 rounded-lg overflow-hidden">
        <div className="px-4 py-3 border-b border-slate-100 flex flex-wrap items-center justify-between gap-3">
          <div className="text-sm font-semibold text-slate-900">
            Superstructure Material BOQ Estimator (Appendix A.3 & Table B.1)
          </div>
          <div className="flex flex-wrap items-center gap-3 text-xs">
            <select
              value={boqMode}
              onChange={(e) => setBoqMode(e.target.value as 'DG' | 'SG')}
              className="px-2 py-1 border border-slate-300 rounded-md bg-white"
            >
              <option value="DG">Dual Gauge (3 rails)</option>
              <option value="SG">Single Gauge (2 rails)</option>
            </select>
            <select
              value={spacing}
              onChange={(e) => setSpacing(Number(e.target.value) as 600 | 650)}
              className="px-2 py-1 border border-slate-300 rounded-md bg-white"
            >
              <option value={600}>600 mm spacing (1,667/km)</option>
              <option value={650}>650 mm spacing (1,540/km)</option>
            </select>
            <select
              value={railSection}
              onChange={(e) => setRailSection(e.target.value as '60E1' | '45E1')}
              className="px-2 py-1 border border-slate-300 rounded-md bg-white"
            >
              <option value="60E1">60E1 (60.21 kg/m)</option>
              <option value="45E1">45E1 / BS 90A (45.11 kg/m)</option>
            </select>
            <label className="inline-flex items-center gap-1.5">
              <span className="text-slate-600">Length (km)</span>
              <input
                type="number"
                min={0.1}
                step={0.5}
                value={corridorKm}
                onChange={(e) => setCorridorKm(Number(e.target.value) || 0)}
                className="w-20 px-2 py-1 border border-slate-300 rounded-md tabular-nums"
              />
            </label>
          </div>
        </div>
        <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 divide-y sm:divide-y-0 sm:divide-x divide-slate-100">
          {[
            [`${railSection} Rail (${boqResult.rails} rails)`, `${boqResult.railTonnes.toFixed(2)} t`, `${boqResult.kgPerM} kg/m`],
            ['PSC Sleepers', `${boqResult.sleepers.toLocaleString()} nos`, `${boqResult.slpPerKm}/km`],
            ['Elastic Clips (ERC)', `${boqResult.clips.toLocaleString()} nos`, `2 × ${boqResult.rails} per slp`],
            ['Insulating Liners', `${boqResult.liners.toLocaleString()} nos`, '6 / 8 / 10 mm'],
            ['Grooved Rubber Pads', `${boqResult.pads.toLocaleString()} nos`, `1 × ${boqResult.rails} per slp`],
            ['Ballast (typ.)', `${Math.round(2100 * corridorKm).toLocaleString()}–${Math.round(2400 * corridorKm).toLocaleString()} m³`, '300 mm cushion'],
          ].map(([label, val, sub]) => (
            <div key={label} className="p-3.5">
              <div className="text-[11px] text-slate-500">{label}</div>
              <div className="text-base font-semibold text-slate-900 tabular-nums mt-0.5">{val}</div>
              <div className="text-[10px] text-slate-400 mt-0.5">{sub}</div>
            </div>
          ))}
        </div>
      </section>

      {/* Row 3: BR Rules & Table 11.1 Tolerances */}
      <div className="grid grid-cols-1 xl:grid-cols-2 gap-5">
        <section className="bg-white border border-slate-200 rounded-lg overflow-hidden">
          <div className="px-4 py-3 border-b border-slate-100 text-sm font-semibold text-slate-900">
            Design & Construction Rule Matrix (BRWWM / BRLWRM)
          </div>
          <div className="overflow-x-auto">
            <table className="w-full text-xs">
              <thead className="bg-slate-50 text-slate-600 border-b border-slate-200">
                <tr>
                  <th className="text-left px-4 py-2 font-medium">Topic</th>
                  <th className="text-left px-4 py-2 font-medium">Typical Standard</th>
                  <th className="text-right px-4 py-2 font-medium whitespace-nowrap">Ref</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {RULES.map((r) => (
                  <tr key={r.topic} className="hover:bg-slate-50/70">
                    <td className="px-4 py-2 font-medium text-slate-800 whitespace-nowrap">{r.topic}</td>
                    <td className="px-4 py-2 text-slate-600">{r.rule}</td>
                    <td className="px-4 py-2 text-right font-mono text-[11px] text-slate-400 whitespace-nowrap">{r.ref}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </section>

        <section className="bg-white border border-slate-200 rounded-lg overflow-hidden">
          <div className="px-4 py-3 border-b border-slate-100 text-sm font-semibold text-slate-900">
            Geometric Tolerances — Table 11.1 (Construction vs Operation)
          </div>
          <div className="overflow-x-auto">
            <table className="w-full text-xs">
              <thead className="bg-slate-50 text-slate-600 border-b border-slate-200">
                <tr>
                  <th className="text-left px-4 py-2 font-medium">Characteristic</th>
                  <th className="text-center px-2 py-2 font-medium">Main Const.</th>
                  <th className="text-center px-2 py-2 font-medium">Main Op.</th>
                  <th className="text-center px-2 py-2 font-medium">Other Const.</th>
                  <th className="text-center px-2 py-2 font-medium">Other Op.</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100 tabular-nums">
                {TOLERANCES.map((t) => (
                  <tr key={t.item} className="hover:bg-slate-50/70">
                    <td className="px-4 py-2 text-slate-700">{t.item}</td>
                    <td className="px-2 py-2 text-center font-medium text-slate-900">{t.mainC}</td>
                    <td className="px-2 py-2 text-center text-slate-600">{t.mainO}</td>
                    <td className="px-2 py-2 text-center text-slate-700">{t.otherC}</td>
                    <td className="px-2 py-2 text-center text-slate-500">{t.otherO}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </section>
      </div>
    </div>
  );
}

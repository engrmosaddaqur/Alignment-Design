import React, { useMemo } from 'react';
import { CheckCircle2, AlertCircle } from 'lucide-react';
import type { PackageFile } from '../utils/lispBundle';

interface WorkflowViewProps {
  files: PackageFile[];
  onOpenFile: (relPath: string) => void;
}

const DEPENDENCY_ROWS = [
  { change: 'Survey Point Import (Duplicate Policy) / Pick & Edit', updates: 'TIN Surface, Spatial Grid Index, Contours, Ground Profile, Cross-Sections, Tables' },
  { change: 'Point Group Filter / Breakline Edge Flip / Boundary', updates: 'TIN Surface, Spatial Grid Index, Continuous Contours, Ground Profile, Cross-Sections' },
  { change: 'Tracked Polyline Grip-Edit (Reactor) / DWG Reopen (NOD)', updates: 'Auto-reloads linked .ram project & flags Horizontal Alignment or Surface dirty' },
  { change: 'PI Coordinate / Radius / Asymmetric Ls In & Out', updates: 'Horizontal Alignment, CS->ST Azimuth, Gauge Widening, ROW Offsets, Cant, Profile, Tables' },
  { change: 'Starting Chainage / Station Format', updates: 'All chainage stations, Cant, Structures, Profiles, Data Bands, Cross-Sections, Tables' },
  { change: 'Design Speed / Gauge Mode / Cant Gradient Limit', updates: 'Cant (BG / MG / Dual Gauge), Gauge Widening, Runoff Diagram, Rail Level Bands, Validation' },
  { change: 'PVI Elevation / Vertical Curve Length / Cut-Fill Factors', updates: 'Vertical Alignment, Formation & Rail Levels, Daylight Catch Points, Volumes, Mass-Haul' },
  { change: 'Structures & Turnouts Register (Module 13)', updates: 'Plan Diamond Markers, Profile Structure Band, Engineering Tables, Sheet 17_Structures' },
];

const EXCEL_SHEETS = [
  ['01', '01_Project_Info', 'Project metadata, version 1.0.0, scale, format, gauge, speed, rail & ROW offsets, cut/fill factors'],
  ['02', '02_Survey_Points', 'P, E, N, Z, D'],
  ['03', '03_Point_Groups', 'Group name, description filter, point filter, min/max elevation'],
  ['04', '04_Surface_Stats', 'Surface name, triangle count, breaklines, major/minor intervals, max triangle length'],
  ['05', '05_Horiz_Alignment', 'ID, element type, start/end station, length (m), radius (m), direction, transition'],
  ['06', '06_Curve_Geometry', 'PI ID, station code (TS / SC / CS / ST), chainage, E, N'],
  ['07', '07_Setting_Out', 'Chainage, CL Easting/Northing, azimuth, L/R formation offsets, L/R ROW E/N'],
  ['08', '08_Chainage', 'Formatted chainage, numeric station (m), element type, note'],
  ['09', '09_Cant_Calc', 'Chainage, gauge (BG / MG), radius, speed, Vmax, Ce, Ca, Cd, Cx, widening (mm), Grad (1:N), status'],
  ['10', '10_Ground_Profile', 'Chainage, Ground Surface Level (m)'],
  ['11', '11_Design_Profile', 'Chainage, Ground Z, Formation Z, BG Rail Z, MG Rail Z, gradient (%), VCurve, structure'],
  ['12', '12_Vertical_Align', 'PVI ID, chainage, elevation, L, g1%, g2%, A%, K, Crest/Sag, BVC, EVC'],
  ['13', '13_Cut_and_Fill', 'Chainage, Ground Z, Formation Z, Cut depth (m), Fill height (m)'],
  ['14', '14_Validation', 'Severity (OK / WARN / ERROR), module, message'],
  ['15', '15_Cross_Sections', 'Chainage, Ground Z, Formation Z, Cut Area (m²), Fill Area (m²), L-Catch (m/Z), R-Catch (m/Z)'],
  ['16', '16_Earthwork_Vol', 'From Sta, To Sta, Interval (m), Raw Cut/Fill (m³), Adj Cut/Fill (m³), Method (Prismoidal/EndArea)'],
  ['17', '17_Structures', 'ID, type, chainage, span (m), invert Z (m), skew (deg), remarks'],
  ['18', '18_Mass_Haul', 'From Sta, To Sta, Adj Cut (m³), Adj Fill (m³), cumulative Mass Ordinate (m³)'],
];

export const WorkflowView: React.FC<WorkflowViewProps> = ({ files, onOpenFile }) => {
  const checkedFiles = files.filter((f) => f.kind === 'lsp' || f.kind === 'dcl' || f.kind === 'ram');
  const passedCount = checkedFiles.filter((f) => f.validation.ok).length;
  const totalCommands = files.reduce((acc, f) => acc + f.commands.length, 0);
  const totalLines = files.reduce((acc, f) => acc + f.lines, 0);

  // Live cross-check: verify every (new_dialog "name" ...) matches a DCL dialog definition
  const dialogCrossCheck = useMemo(() => {
    const allDialogs = new Set(files.flatMap((f) => f.dialogs));
    const missing: { file: string; dialog: string }[] = [];
    for (const f of files.filter((x) => x.kind === 'lsp')) {
      const rx = /new_dialog\s+"([^"]+)"/g;
      let m: RegExpExecArray | null;
      while ((m = rx.exec(f.content)) !== null) {
        if (!allDialogs.has(m[1])) {
          missing.push({ file: f.path, dialog: m[1] });
        }
      }
    }
    return { totalDialogs: allDialogs.size, missing };
  }, [files]);

  return (
    <div className="space-y-8">
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
        <div className="bg-white border border-slate-200 rounded-lg p-4">
          <div className="text-xs text-slate-500">Total Package Files</div>
          <div className="text-2xl font-semibold text-slate-900 mt-1 tabular-nums">{files.length}</div>
        </div>
        <div className="bg-white border border-slate-200 rounded-lg p-4">
          <div className="text-xs text-slate-500">Syntax Balance Check</div>
          <div className="text-2xl font-semibold text-slate-900 mt-1 tabular-nums">
            {passedCount} / {checkedFiles.length}
          </div>
        </div>
        <div className="bg-white border border-slate-200 rounded-lg p-4">
          <div className="text-xs text-slate-500">Dialog Bindings Valid</div>
          <div className="text-2xl font-semibold text-slate-900 mt-1 tabular-nums">
            {dialogCrossCheck.totalDialogs} ({dialogCrossCheck.missing.length} err)
          </div>
        </div>
        <div className="bg-white border border-slate-200 rounded-lg p-4">
          <div className="text-xs text-slate-500">Commands / LOC</div>
          <div className="text-2xl font-semibold text-slate-900 mt-1 tabular-nums">
            {totalCommands} / {totalLines.toLocaleString()}
          </div>
        </div>
      </div>

      <section className="bg-white border border-slate-200 rounded-lg overflow-hidden">
        <div className="px-5 py-3.5 border-b border-slate-200 flex items-center justify-between gap-4">
          <div>
            <h2 className="text-base font-semibold text-slate-900">Dynamic Update & Reactor Matrix (v1.0)</h2>
            <p className="text-xs text-slate-500 mt-0.5">
              Powered by <span className="font-mono">core/RAM_DynamicUpdate.lsp</span> (1-step Undo safe) and{' '}
              <span className="font-mono">core/RAM_Reactors.lsp</span>.
            </p>
          </div>
          <button
            type="button"
            onClick={() => onOpenFile('core/RAM_DynamicUpdate.lsp')}
            className="text-xs font-medium text-blue-700 hover:underline whitespace-nowrap shrink-0 cursor-pointer"
          >
            View source
          </button>
        </div>
        <div className="overflow-x-auto">
          <table className="w-full text-sm">
            <thead>
              <tr className="bg-slate-50 border-b border-slate-200 text-left text-xs font-semibold text-slate-600">
                <th className="px-5 py-2.5">When Changed</th>
                <th className="px-5 py-2.5">Automatically Flagged for Update</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {DEPENDENCY_ROWS.map((row) => (
                <tr key={row.change} className="hover:bg-slate-50/70">
                  <td className="px-5 py-2.5 font-medium text-slate-900">{row.change}</td>
                  <td className="px-5 py-2.5 text-slate-600">{row.updates}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      <section className="bg-white border border-slate-200 rounded-lg overflow-hidden">
        <div className="px-5 py-3.5 border-b border-slate-200 flex items-center justify-between gap-4">
          <div>
            <h2 className="text-base font-semibold text-slate-900">21-Sheet Excel Workbook Structure</h2>
            <p className="text-xs text-slate-500 mt-0.5">
              Native SpreadsheetML XML export from <span className="font-mono">core/RAM_Export.lsp</span> + optional Windows <span className="font-mono">.xlsx</span> converter bridge.
            </p>
          </div>
          <button
            type="button"
            onClick={() => onOpenFile('core/RAM_Export.lsp')}
            className="text-xs font-medium text-blue-700 hover:underline whitespace-nowrap shrink-0 cursor-pointer"
          >
            View exporter
          </button>
        </div>
        <div className="overflow-x-auto">
          <table className="w-full text-sm">
            <thead>
              <tr className="bg-slate-50 border-b border-slate-200 text-left text-xs font-semibold text-slate-600">
                <th className="px-5 py-2.5 w-16">Sheet</th>
                <th className="px-5 py-2.5">Worksheet Name</th>
                <th className="px-5 py-2.5">Contents</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {EXCEL_SHEETS.map(([num, name, desc]) => (
                <tr key={num} className="hover:bg-slate-50/70">
                  <td className="px-5 py-2 font-mono text-xs text-slate-500 tabular-nums">{num}</td>
                  <td className="px-5 py-2 font-mono text-xs font-medium text-slate-900">{name}</td>
                  <td className="px-5 py-2 text-xs text-slate-600">{desc}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      <section className="bg-white border border-slate-200 rounded-lg overflow-hidden">
        <div className="px-5 py-3.5 border-b border-slate-200">
          <h2 className="text-base font-semibold text-slate-900">Live File Syntax Verification</h2>
          <p className="text-xs text-slate-500 mt-0.5">
            Real-time parenthesis check for <span className="font-mono">.lsp / .ram</span> files and brace check for <span className="font-mono">.dcl</span> dialogs.
          </p>
        </div>
        <div className="overflow-x-auto">
          <table className="w-full text-xs">
            <thead>
              <tr className="bg-slate-50 border-b border-slate-200 text-left font-semibold text-slate-600">
                <th className="px-5 py-2.5">File</th>
                <th className="px-5 py-2.5">Check</th>
                <th className="px-5 py-2.5 text-right">Lines</th>
                <th className="px-5 py-2.5">Exports</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {checkedFiles.map((f) => (
                <tr key={f.path} className="hover:bg-slate-50/70">
                  <td className="px-5 py-2">
                    <button
                      type="button"
                      onClick={() => onOpenFile(f.path)}
                      className="font-mono text-blue-700 hover:underline cursor-pointer"
                    >
                      {f.path}
                    </button>
                  </td>
                  <td className="px-5 py-2">
                    <span className={`inline-flex items-center gap-1.5 font-medium ${f.validation.ok ? 'text-emerald-700' : 'text-red-700'}`}>
                      {f.validation.ok ? (
                        <CheckCircle2 className="w-3.5 h-3.5 shrink-0" />
                      ) : (
                        <AlertCircle className="w-3.5 h-3.5 shrink-0" />
                      )}
                      {f.validation.message}
                    </span>
                  </td>
                  <td className="px-5 py-2 text-right font-mono tabular-nums text-slate-600">{f.lines}</td>
                  <td className="px-5 py-2 font-mono text-slate-500">
                    {f.commands.length > 0
                      ? f.commands.join(', ')
                      : f.dialogs.length > 0
                        ? f.dialogs.join(', ')
                        : `${f.functions.length} fn`}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>
    </div>
  );
};

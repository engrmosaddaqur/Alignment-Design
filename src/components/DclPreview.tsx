import React, { useState } from 'react';
import { Code2 } from 'lucide-react';

interface DclPreviewProps {
  onOpenFile: (relPath: string) => void;
}

interface DialogSpec {
  id: string;
  label: string;
  command: string;
  dclPath: string;
  lspPath: string;
  title: string;
  description: string;
}

const DIALOGS: DialogSpec[] = [
  {
    id: 'main',
    label: 'RAM Main Panel',
    command: 'RAM',
    dclPath: 'dcl/RAM_Main.dcl',
    lspPath: 'RAM_Loader.lsp',
    title: 'Railway Alignment Master v1.0 - Developer: Mosaddaq',
    description: 'Universal AutoCAD control panel showing scale, gauge, station format, live counts, and 1-step Undo update actions.',
  },
  {
    id: 'm01',
    label: '01 Project Manager',
    command: 'RAMPROJ',
    dclPath: 'dcl/RAM_Project.dcl',
    lspPath: 'modules/01_ProjectManager.lsp',
    title: 'Module 01 - Project Manager & Design Standards',
    description: 'Configure .ram data file, Plot Scale (1:500–1:2500), Station Format, Cant Gradient Limit, Formation Width & Side Slopes.',
  },
  {
    id: 'm02',
    label: '02 Survey Points',
    command: 'RAMPTS',
    dclPath: 'dcl/RAM_Points.dcl',
    lspPath: 'modules/02_SurveyPoints.lsp',
    title: 'Module 02 - Survey Point Import & Manager',
    description: 'Duplicate-safe PENZD CSV/TXT import (Renumber / Skip / Replace), numeric row validation, Find by Number & Zoom, and Pick & Edit Z/Desc.',
  },
  {
    id: 'm03',
    label: '03 Point Groups',
    command: 'RAMGRP',
    dclPath: 'dcl/RAM_Groups.dcl',
    lspPath: 'modules/03_PointGroups.lsp',
    title: 'Module 03 - Point Group Manager',
    description: 'Wildcard description filters (GL*, TOP*, TOE*, CL*, BR*, CULV*, LC*) linking points to surfaces.',
  },
  {
    id: 'm04',
    label: '04 Surface Manager',
    command: 'RAMSRF',
    dclPath: 'dcl/RAM_Surface.dcl',
    lspPath: 'modules/04_SurfaceManager.lsp',
    title: 'Module 04 - TIN Surface, Breaklines & Contours',
    description: 'Delaunay TIN with breakline edge flipping, spatial grid elevation index, ray-cast boundary clipping, joined contours & rotated labels.',
  },
  {
    id: 'm05',
    label: '05 Horizontal Align',
    command: 'RAMHA',
    dclPath: 'dcl/RAM_HAlign.dcl',
    lspPath: 'modules/05_HorizontalAlign.lsp',
    title: 'Module 05 - Horizontal Alignment Designer',
    description: 'PI-based or polyline-referenced alignment with asymmetric cubic parabola transitions (Ls In/Out) and Ghost Preview.',
  },
  {
    id: 'm06',
    label: '06 Geometry Editor',
    command: 'RAMGEO',
    dclPath: 'dcl/RAM_GeomEditor.dcl',
    lspPath: 'modules/06_GeometryEditor.lsp',
    title: 'Module 06 - Alignment Geometry Editor',
    description: 'Independent Ls In / Ls Out editing, Move PI in drawing, Ghost Preview, reverse alignment, and inline overlap warnings.',
  },
  {
    id: 'm07',
    label: '07 Chainage & Cant',
    command: 'RAMCANT',
    dclPath: 'dcl/RAM_ChainageCant.dcl',
    lspPath: 'modules/07_ChainageCant.lsp',
    title: 'Module 07 - Chainage, Cant, Gauge Widening & ROW (BG / MG)',
    description: 'Exact CS->ST exit-transition azimuth rotation, gauge widening, Left/Right ROW offset polylines, 1:N runoff check, and Cant Diagram.',
  },
  {
    id: 'm08',
    label: '08 Ground Profile',
    command: 'RAMPROF',
    dclPath: 'dcl/RAM_Profile.dcl',
    lspPath: 'modules/08_ProfileDesign.lsp',
    title: 'Module 08 - Ground Surface Profile Designer',
    description: 'Scale-aware profile view grid, automatic structure markers (BR*, CULV*, LC*), and Dual Gauge BG/MG cant band values.',
  },
  {
    id: 'm09',
    label: '09 Vertical Align',
    command: 'RAMVA',
    dclPath: 'dcl/RAM_VAlign.dcl',
    lspPath: 'modules/09_VerticalAlign.lsp',
    title: 'Module 09 - Vertical Alignment Designer (PVI & Parabolic Curves)',
    description: 'Add/edit PVIs, click Pick on Profile directly in AutoCAD, zero-length safety guards, and cut/fill calculation.',
  },
  {
    id: 'm10',
    label: '10 Data Bands',
    command: 'RAMBAND',
    dclPath: 'dcl/RAM_DataBands.dcl',
    lspPath: 'modules/10_DataBands.lsp',
    title: 'Module 10 - Profile Data Band Manager',
    description: 'Reorder data band rows up/down (including BG/MG Rail Level), toggle visibility, and configure decimal precision.',
  },
  {
    id: 'm11',
    label: '11 Tables & 18-Sheet',
    command: 'RAMTBL',
    dclPath: 'dcl/RAM_Tables.dcl',
    lspPath: 'modules/11_TablesReports.lsp',
    title: 'Module 11 - Engineering Tables & 18-Sheet Excel Export',
    description: 'Insert AutoCAD tables (incl. Structures & Mass-Haul), export CSV, write native 18-sheet Excel workbook, or launch Windows .xlsx bridge.',
  },
  {
    id: 'm12',
    label: '12 Cross-Sec & Sheets',
    command: 'RAMXSEC',
    dclPath: 'dcl/RAM_XSecSheets.dcl',
    lspPath: 'modules/12_CrossSectionSheets.lsp',
    title: 'Module 12 - Cross-Sections, Mass-Haul & Paper-Space Layouts',
    description: 'Daylight side-slope catch points, shrinkage/swell earthwork factors, cumulative Mass-Haul diagram, and A1/A3 Paper-Space dual viewports.',
  },
  {
    id: 'm13',
    label: '13 Structures & Turnouts',
    command: 'RAMSTR',
    dclPath: 'dcl/RAM_Structures.dcl',
    lspPath: 'modules/13_Structures.lsp',
    title: 'Module 13 - Structures & Turnouts Register',
    description: 'Manage bridges, culverts, level crossings, and turnouts with chainage, span, invert level, skew, and Plan diamond markers.',
  },
];

const DEFAULT_BANDS = [
  { key: 'CHAINAGE', label: 'Chainage', on: true, dec: 3 },
  { key: 'GL', label: 'Ground Surface Level', on: true, dec: 3 },
  { key: 'DL', label: 'Formation Level', on: true, dec: 3 },
  { key: 'RL', label: 'Rail Level (BG / MG)', on: true, dec: 3 },
  { key: 'CUT', label: 'Cut Depth', on: true, dec: 3 },
  { key: 'FILL', label: 'Fill Height', on: true, dec: 3 },
  { key: 'GRAD', label: 'Gradient (%)', on: true, dec: 3 },
  { key: 'HRAD', label: 'Horizontal Curve Radius', on: true, dec: 2 },
  { key: 'TRANS', label: 'Transition (Ls In/Out)', on: true, dec: 2 },
  { key: 'CANT', label: 'Cant (BG / MG)', on: true, dec: 1 },
  { key: 'VCURVE', label: 'Vertical Curve Information', on: true, dec: 2 },
  { key: 'STRUCT', label: 'Structure Information', on: true, dec: 0 },
  { key: 'REMARKS', label: 'Remarks', on: true, dec: 0 },
];

export const DclPreview: React.FC<DclPreviewProps> = ({ onOpenFile }) => {
  const [selectedId, setSelectedId] = useState<string>('main');
  const [bands, setBands] = useState(DEFAULT_BANDS);
  const [bandIdx, setBandIdx] = useState(0);

  const current = DIALOGS.find((d) => d.id === selectedId) ?? DIALOGS[0];

  const moveBand = (dir: -1 | 1) => {
    const target = bandIdx + dir;
    if (target < 0 || target >= bands.length) return;
    const copy = [...bands];
    const tmp = copy[bandIdx];
    copy[bandIdx] = copy[target];
    copy[target] = tmp;
    setBands(copy);
    setBandIdx(target);
  };

  const toggleBand = () => {
    setBands((prev) =>
      prev.map((b, i) => (i === bandIdx ? { ...b, on: !b.on } : b))
    );
  };

  return (
    <div className="grid grid-cols-1 lg:grid-cols-[260px_1fr] gap-6">
      <aside className="bg-white border border-slate-200 rounded-lg p-3 h-fit">
        <div className="px-2 pb-2 mb-2 border-b border-slate-100 text-xs font-semibold text-slate-500">
          AutoCAD DCL Dialogs (v1.0)
        </div>
        <div className="space-y-0.5">
          {DIALOGS.map((d) => (
            <button
              key={d.id}
              type="button"
              onClick={() => setSelectedId(d.id)}
              className={`w-full flex items-center justify-between px-2.5 py-2 text-left text-xs rounded-md transition-colors cursor-pointer ${
                selectedId === d.id
                  ? 'bg-blue-50 text-blue-800 font-semibold'
                  : 'text-slate-700 hover:bg-slate-50'
              }`}
            >
              <span className="truncate">{d.label}</span>
              <span className="font-mono text-[11px] text-slate-400 shrink-0 ml-2">{d.command}</span>
            </button>
          ))}
        </div>
      </aside>

      <div className="space-y-5 min-w-0">
        <div className="flex flex-wrap items-start justify-between gap-4">
          <div>
            <h2 className="text-lg font-semibold text-slate-900">{current.label}</h2>
            <p className="text-sm text-slate-600 mt-0.5">{current.description}</p>
            <div className="flex items-center gap-2 mt-1.5 text-xs text-slate-500 font-mono">
              <span>Command: {current.command}</span>
              <span aria-hidden="true">·</span>
              <span>{current.dclPath}</span>
            </div>
          </div>
          <div className="flex items-center gap-2 shrink-0">
            <button
              type="button"
              onClick={() => onOpenFile(current.dclPath)}
              className="inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-medium text-slate-700 bg-white border border-slate-200 rounded-md hover:bg-slate-50 transition-colors whitespace-nowrap shrink-0 cursor-pointer"
            >
              <Code2 className="w-3.5 h-3.5" />
              Open .dcl
            </button>
            <button
              type="button"
              onClick={() => onOpenFile(current.lspPath)}
              className="inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-medium text-white bg-blue-700 rounded-md hover:bg-blue-800 transition-colors whitespace-nowrap shrink-0 cursor-pointer"
            >
              <Code2 className="w-3.5 h-3.5" />
              Open .lsp
            </button>
          </div>
        </div>

        {/* Authentic AutoCAD DCL Dialog Frame */}
        <div className="bg-[#f0f0f0] border border-slate-400 rounded-sm shadow-sm overflow-hidden max-w-4xl">
          <div className="flex items-center justify-between px-3 py-1.5 bg-white border-b border-slate-300 text-xs font-medium text-slate-800">
            <span className="truncate">{current.title}</span>
            <span className="font-mono text-[11px] text-slate-400 ml-4 shrink-0">DCL Preview</span>
          </div>

          <div className="p-4 text-xs text-slate-800 space-y-3">
            {selectedId === 'main' && (
              <>
                <fieldset className="border border-slate-300 px-3 py-2.5 bg-[#f0f0f0]">
                  <legend className="px-1 text-[11px] text-slate-700">Active Project Summary</legend>
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-2">
                    <div>Project: <span className="font-medium">Railway Alignment Project</span></div>
                    <div>Alignment: <span className="font-medium">Main Line Alignment</span></div>
                  </div>
                  <div className="mt-1 font-mono text-[11px] text-slate-700 tabular-nums">
                    Scale 1:1000  |  Gauge: Dual Gauge  |  Format: 0+000.000
                  </div>
                  <div className="mt-1 font-mono text-[11px] text-slate-600 tabular-nums">
                    Points: 18  |  TIN: 26  |  Elements: 5  |  PVIs: 3  |  Structs: 4  |  XSec: 42
                  </div>
                  <div className="mt-1 text-[11px] text-slate-600">All modules up to date.</div>
                </fieldset>

                <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
                  <fieldset className="border border-slate-300 p-2.5 space-y-1.5">
                    <legend className="px-1 text-[11px] text-slate-700">Survey, Surface & Horizontal</legend>
                    {[
                      ['m01', '01  Project Manager (Scale / Units / Save)'],
                      ['m02', '02  Survey Points (PENZD / Duplicate-Safe)'],
                      ['m03', '03  Point Groups (Filter / Manage)'],
                      ['m04', '04  Surface Manager (TIN / Breaklines / Grid)'],
                      ['m05', '05  Horizontal Align (Asymmetric Cubic / Preview)'],
                      ['m06', '06  Geometry Editor (Edit PI / Move / Validate)'],
                    ].map(([id, text]) => (
                      <button
                        key={id}
                        type="button"
                        onClick={() => setSelectedId(id)}
                        className="w-full text-left px-3 py-1.5 bg-[#e1e1e1] hover:bg-[#d5e5f7] border border-slate-400 text-slate-900 rounded-[2px] transition-colors cursor-pointer"
                      >
                        {text}
                      </button>
                    ))}
                  </fieldset>
                  <fieldset className="border border-slate-300 p-2.5 space-y-1.5">
                    <legend className="px-1 text-[11px] text-slate-700">Cant, Profile, Earthwork & Structures</legend>
                    {[
                      ['m07', '07  Chainage & Cant (BG/MG / Widening / ROW)'],
                      ['m08', '08  Ground Profile & Structures'],
                      ['m09', '09  Vertical Alignment (PVI / Pick on Profile)'],
                      ['m10', '10  Profile Data Band Manager (incl. Rail Z)'],
                      ['m11', '11  Tables & 18-Sheet Excel / CSV Export'],
                      ['m12', '12  Cross-Sections, Mass-Haul & Layouts'],
                      ['m13', '13  Structures & Turnouts Register'],
                    ].map(([id, text]) => (
                      <button
                        key={id}
                        type="button"
                        onClick={() => setSelectedId(id)}
                        className="w-full text-left px-3 py-1.5 bg-[#e1e1e1] hover:bg-[#d5e5f7] border border-slate-400 text-slate-900 rounded-[2px] transition-colors cursor-pointer"
                      >
                        {text}
                      </button>
                    ))}
                  </fieldset>
                </div>

                <fieldset className="border border-slate-300 p-2.5 flex flex-wrap gap-2">
                  <legend className="px-1 text-[11px] text-slate-700">Dynamic Update & Validation (1-Step Undo Safe)</legend>
                  {['Refresh Selected', 'Update Alignment', 'Update Profile', 'Rebuild All', 'Validate'].map((lbl) => (
                    <button
                      key={lbl}
                      type="button"
                      onClick={() => onOpenFile(lbl === 'Validate' ? 'core/RAM_Validation.lsp' : 'core/RAM_DynamicUpdate.lsp')}
                      className="px-3 py-1 bg-[#e1e1e1] hover:bg-[#d5e5f7] border border-slate-400 rounded-[2px] cursor-pointer"
                    >
                      {lbl}
                    </button>
                  ))}
                </fieldset>
              </>
            )}

            {selectedId === 'm10' && (
              <div className="space-y-3">
                <div className="grid grid-cols-1 sm:grid-cols-[1fr_140px] gap-3">
                  <fieldset className="border border-slate-300 p-2.5">
                    <legend className="px-1 text-[11px] text-slate-700">Data Band Rows (Top to Bottom Order)</legend>
                    <div className="bg-white border border-slate-400 h-56 overflow-auto font-mono text-[11px]">
                      {bands.map((b, i) => (
                        <button
                          key={b.key}
                          type="button"
                          onClick={() => setBandIdx(i)}
                          className={`w-full text-left px-2 py-1 cursor-pointer ${
                            i === bandIdx ? 'bg-blue-700 text-white' : 'hover:bg-slate-100 text-slate-800'
                          }`}
                        >
                          {b.on ? '[ON]  ' : '[OFF] '} {b.label} (dec={b.dec})
                        </button>
                      ))}
                    </div>
                  </fieldset>
                  <div className="flex flex-col justify-center gap-2">
                    <button
                      type="button"
                      onClick={() => moveBand(-1)}
                      className="px-3 py-1.5 bg-[#e1e1e1] hover:bg-[#d5e5f7] border border-slate-400 rounded-[2px] cursor-pointer"
                    >
                      Move Up
                    </button>
                    <button
                      type="button"
                      onClick={() => moveBand(1)}
                      className="px-3 py-1.5 bg-[#e1e1e1] hover:bg-[#d5e5f7] border border-slate-400 rounded-[2px] cursor-pointer"
                    >
                      Move Down
                    </button>
                    <button
                      type="button"
                      onClick={toggleBand}
                      className="px-3 py-1.5 bg-[#e1e1e1] hover:bg-[#d5e5f7] border border-slate-400 rounded-[2px] cursor-pointer"
                    >
                      Toggle ON/OFF
                    </button>
                  </div>
                </div>
              </div>
            )}

            {selectedId === 'm12' && (
              <div className="space-y-3">
                <fieldset className="border border-slate-300 p-3 space-y-2 bg-[#f0f0f0]">
                  <legend className="px-1 text-[11px] text-slate-700">Cross-Section Sampling, Catch Points & Shrinkage/Swell</legend>
                  <div className="grid grid-cols-3 gap-3 font-mono text-[11px]">
                    <div className="bg-white border border-slate-400 px-2 py-1">Half-Width: 20.0 m</div>
                    <div className="bg-white border border-slate-400 px-2 py-1">Step: 2.0 m</div>
                    <div className="bg-white border border-slate-400 px-2 py-1">Formation W: 6.85 m</div>
                    <div className="bg-white border border-slate-400 px-2 py-1">Cut Slope: 1:1.5</div>
                    <div className="bg-white border border-slate-400 px-2 py-1">Fill Slope: 1:2.0</div>
                    <div className="bg-white border border-slate-400 px-2 py-1">Factors: 1.00 / 1.10</div>
                  </div>
                </fieldset>
                <fieldset className="border border-slate-300 p-3 bg-[#f0f0f0]">
                  <legend className="px-1 text-[11px] text-slate-700">Paper-Space Plan & Profile Layout Generator</legend>
                  <div className="grid grid-cols-2 gap-3 font-mono text-[11px]">
                    <div className="bg-white border border-slate-400 px-2 py-1">Layout Size: A1 (or A3)</div>
                    <div className="bg-white border border-slate-400 px-2 py-1">Station Span: 500 m</div>
                  </div>
                </fieldset>
                <div className="flex flex-wrap gap-2">
                  {['Calculate Volumes', 'Draw Cross-Sections', 'Draw Mass-Haul', 'Create Paper-Space Layouts'].map((lbl) => (
                    <button
                      key={lbl}
                      type="button"
                      onClick={() => onOpenFile('modules/12_CrossSectionSheets.lsp')}
                      className="px-3 py-1.5 bg-[#e1e1e1] hover:bg-[#d5e5f7] border border-slate-400 rounded-[2px] cursor-pointer"
                    >
                      {lbl}
                    </button>
                  ))}
                  <button
                    type="button"
                    onClick={() => setSelectedId('main')}
                    className="px-3 py-1.5 bg-[#e1e1e1] hover:bg-[#d5e5f7] border border-slate-400 rounded-[2px] cursor-pointer"
                  >
                    Back to RAM Main Panel
                  </button>
                </div>
              </div>
            )}

            {selectedId !== 'main' && selectedId !== 'm10' && selectedId !== 'm12' && (
              <div className="space-y-3">
                <fieldset className="border border-slate-300 p-3 bg-white">
                  <legend className="px-1 text-[11px] text-slate-700 bg-[#f0f0f0]">Dialog Source Definition ({current.dclPath})</legend>
                  <p className="text-slate-600 leading-relaxed mb-3">
                    This AutoCAD DCL dialog follows the v1.0 Universal UI Architecture and pairs directly with{' '}
                    <span className="font-mono text-slate-900">{current.lspPath}</span>.
                    Every tile key, status line, list box, and button action is wired in AutoLISP.
                  </p>
                  <div className="flex flex-wrap gap-2">
                    <button
                      type="button"
                      onClick={() => setSelectedId('main')}
                      className="px-3 py-1.5 bg-[#e1e1e1] hover:bg-[#d5e5f7] border border-slate-400 rounded-[2px] cursor-pointer"
                    >
                      Back to RAM Main Panel
                    </button>
                    <button
                      type="button"
                      onClick={() => onOpenFile(current.dclPath)}
                      className="px-3 py-1.5 bg-[#e1e1e1] hover:bg-[#d5e5f7] border border-slate-400 rounded-[2px] cursor-pointer"
                    >
                      Inspect {current.dclPath}
                    </button>
                    <button
                      type="button"
                      onClick={() => onOpenFile(current.lspPath)}
                      className="px-3 py-1.5 bg-[#e1e1e1] hover:bg-[#d5e5f7] border border-slate-400 rounded-[2px] cursor-pointer"
                    >
                      Inspect {current.lspPath}
                    </button>
                  </div>
                </fieldset>
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  );
};

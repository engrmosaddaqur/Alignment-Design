import React, { useMemo, useState } from 'react';
import {
  CheckCircle2,
  ChevronRight,
  ExternalLink,
  FileCode2,
  FileText,
  RefreshCw,
  Terminal,
} from 'lucide-react';
import { CadGlyph, CadIcon } from './CadIcon';

interface CadUiSimulatorProps {
  onOpenFile: (relPath: string) => void;
  onOpenDialogs: () => void;
  onOpenCorridor: () => void;
}

interface CmdDef {
  id: string;
  cmd: string;
  label: string;
  menuLabel: string;
  file: string;
  dialog?: string;
  group: 'proj' | 'surv' | 'align' | 'prof' | 'sheet' | 'tools';
  glyph: CadGlyph;
  desc: string;
  simAction?: (state: SimState) => { next: SimState; log: string };
}

interface SimState {
  points: number;
  tin: number;
  elements: number;
  pvis: number;
  structs: number;
  xsec: number;
  dirty: string[];
  menuLoaded: boolean;
}

interface RibbonPanelDef {
  id: string;
  title: string;
  large: string[];
  rows: string[][];
}

const INITIAL_STATE: SimState = {
  points: 0,
  tin: 0,
  elements: 0,
  pvis: 0,
  structs: 0,
  xsec: 0,
  dirty: [],
  menuLoaded: true,
};

const COMMANDS: CmdDef[] = [
  { id: 'RAM', cmd: 'RAM', label: 'Main Control Panel (RAM)', menuLabel: 'Main Control Panel (RAM)', file: 'RAM_Loader.lsp', dialog: 'ram_main_panel', group: 'proj', glyph: 'panel', desc: 'Opens the Universal UI Main Control Panel (alias: RM). Shows project counts, dirty status, guided Next-Step, and Quick Tools.' },
  { id: 'RAMPROJ', cmd: 'RAMPROJ', label: 'Project Manager', menuLabel: '01 Project Manager', file: 'modules/01_ProjectManager.lsp', dialog: 'ram_project_manager', group: 'proj', glyph: 'project', desc: 'Configure project name, plot scale, BG/MG/Dual Gauge, ruling gradient, min K, title block, georeference, Recent Projects (last 5), and .bak backups.' },
  { id: 'RAMIMP', cmd: 'RAMIMP', label: 'Survey Point Import', menuLabel: '02 Survey Point Import', file: 'modules/02_SurveyPoints.lsp', dialog: 'ram_survey_import', group: 'surv', glyph: 'import', desc: 'Imports duplicate-safe PENZD CSV/TXT with live preview, Sample CSV creator, and multi-line bad-row error report.', simAction: (s) => ({ next: { ...s, points: 25, dirty: Array.from(new Set([...s.dirty, 'surface', 'groundProfile'])) }, log: '[RAM] Imported 25 clean PENZD points (0 bad rows). Next: Build TIN Surface.' }) },
  { id: 'RAMPTS', cmd: 'RAMPTS', label: 'Survey Point Manager', menuLabel: '03 Survey Point Manager', file: 'modules/02_SurveyPoints.lsp', dialog: 'ram_point_manager', group: 'surv', glyph: 'points', desc: 'Search, zoom, add, delete, pick-edit, and export survey points to CSV.' },
  { id: 'RAMEDITPT', cmd: 'RAMEDITPT', label: 'Pick & Edit Point', menuLabel: '04 Pick & Edit Point', file: 'modules/02_SurveyPoints.lsp', group: 'surv', glyph: 'edit', desc: 'Pick near any survey point in Plan View to edit its Elevation (Z) and Description directly.' },
  { id: 'RAMGRP', cmd: 'RAMGRP', label: 'Point Group Manager', menuLabel: '05 Point Group Manager', file: 'modules/03_PointGroups.lsp', dialog: 'ram_point_groups', group: 'surv', glyph: 'groups', desc: 'Manage wildcard filters (GL*, CL*, TOP*, TOE*, DRAIN*, BR*, CULV*).' },
  { id: 'RAMSRF', cmd: 'RAMSRF', label: 'TIN Surface & Contours', menuLabel: '06 TIN Surface & Contours', file: 'modules/04_SurfaceManager.lsp', dialog: 'ram_surface_manager', group: 'surv', glyph: 'tin', desc: 'Builds Delaunay TIN surface with progress reporting, multi-pass breaklines, spatial grid index, and joined contours.', simAction: (s) => ({ next: { ...s, tin: Math.max(s.tin, 34), dirty: s.dirty.filter((d) => d !== 'surface') }, log: '[RAM] TIN built (34 triangles) with spatial grid & continuous contours.' }) },
  { id: 'RAMSPOT', cmd: 'RAMSPOT', label: 'Spot Elevation & Slope', menuLabel: '07 Spot Elevation & Slope', file: 'modules/04_SurfaceManager.lsp', group: 'surv', glyph: 'spot', desc: 'Labels grid spot elevations (Z) and terrain slopes (%) directly over the TIN surface.' },
  { id: 'RAMHA', cmd: 'RAMHA', label: 'Horizontal Alignment', menuLabel: '08 Horizontal Alignment', file: 'modules/05_HorizontalAlign.lsp', dialog: 'ram_halign_designer', group: 'align', glyph: 'halign', desc: 'Creates PI-based horizontal alignments with asymmetric cubic parabola transitions, exact CS->ST azimuth rotation, and ghost preview.', simAction: (s) => ({ next: { ...s, elements: Math.max(s.elements, 7), dirty: Array.from(new Set([...s.dirty, 'groundProfile', 'xsec'])) }, log: '[RAM] Horizontal alignment generated: 7 elements (Tangents + Asymmetric Cubic + Arcs).' }) },
  { id: 'RAMTRACK2', cmd: 'RAMTRACK2', label: 'Parallel Track-2 (Double)', menuLabel: '09 Parallel Track-2 (Double)', file: 'modules/05_HorizontalAlign.lsp', group: 'align', glyph: 'track2', desc: 'Draws parallel second-line centerline (default 4.725 m spacing) and auto-updates on rebuild.' },
  { id: 'RAMSTAEQ', cmd: 'RAMSTAEQ', label: 'Add Station Equation', menuLabel: '10 Add Station Equation', file: 'modules/05_HorizontalAlign.lsp', group: 'align', glyph: 'staeq', desc: 'Adds realignment station equations (Back = Ahead) propagated across labels, profile, and Excel.' },
  { id: 'RAMGEO', cmd: 'RAMGEO', label: 'Geometry Editor', menuLabel: '11 Geometry Editor', file: 'modules/06_GeometryEditor.lsp', dialog: 'ram_geom_editor', group: 'align', glyph: 'geom', desc: 'Insert, move, delete PIs and adjust Radius / Ls In / Ls Out with live validation.' },
  { id: 'RAMCANT', cmd: 'RAMCANT', label: 'Chainage & Cant', menuLabel: '12 Chainage & Cant', file: 'modules/07_ChainageCant.lsp', dialog: 'ram_chainage_cant', group: 'align', glyph: 'cant', desc: 'Calculates BG/MG cant, Vmax check, gauge widening, and full Left/Right ROW pegging E/N coordinates.' },
  { id: 'RAMCANTDIAG', cmd: 'RAMCANTDIAG', label: 'Cant Runoff Diagram', menuLabel: '13 Cant Runoff Diagram', file: 'modules/07_ChainageCant.lsp', group: 'align', glyph: 'cantdiag', desc: 'Draws superelevation / cant runoff diagram in Model Space.' },
  { id: 'RAMFIND', cmd: 'RAMFIND', label: 'Jump to Chainage', menuLabel: 'Jump to Chainage (RAMFIND)', file: 'modules/15_UserHelpers.lsp', dialog: 'ram_find_chainage', group: 'align', glyph: 'find', desc: 'Zooms directly to any typed chainage (e.g., 1+250) on Plan, Profile, or nearest Cross-Section.' },
  { id: 'RAMPROF', cmd: 'RAMPROF', label: 'Ground Profile & View', menuLabel: '14 Ground Profile & View', file: 'modules/08_ProfileDesign.lsp', dialog: 'ram_ground_profile', group: 'prof', glyph: 'profile', desc: 'Draws ground profile with horizontal gridlines, elevation labels, PVI tangents, 1:N GRAD band, RL band, and projected structures.', simAction: (s) => ({ next: { ...s, dirty: s.dirty.filter((d) => d !== 'groundProfile') }, log: '[RAM] Ground profile drawn with grid, PVI tangents, 1:N GRAD & RL band.' }) },
  { id: 'RAMVA', cmd: 'RAMVA', label: 'Vertical Alignment', menuLabel: '15 Vertical Alignment', file: 'modules/09_VerticalAlign.lsp', dialog: 'ram_valign_designer', group: 'prof', glyph: 'valign', desc: 'Designs vertical PVIs and parabolic crest/sag curves; cascades dirty flags to dataBands, xsec & tables.', simAction: (s) => ({ next: { ...s, pvis: Math.max(s.pvis, 3), dirty: Array.from(new Set([...s.dirty, 'xsec', 'tables'])) }, log: '[RAM] Vertical alignment updated: 3 PVIs, PVI-2 crest K=216.9 (OK).' }) },
  { id: 'RAMBAND', cmd: 'RAMBAND', label: 'Profile Data Bands', menuLabel: '16 Profile Data Bands', file: 'modules/10_DataBands.lsp', dialog: 'ram_data_bands', group: 'prof', glyph: 'bands', desc: 'Configures profile data bands including Chainage, GL, DL, Cut/Fill, GRAD (1:N), Cant, and BG/MG Rail Level.' },
  { id: 'RAMTBL', cmd: 'RAMTBL', label: 'Tables & 18-Sheet Excel', menuLabel: 'Tables & 18-Sheet Excel', file: 'modules/11_TablesReports.lsp', dialog: 'ram_tables_export', group: 'prof', glyph: 'table', desc: 'Generates LT-safe CAD tables and exports XML-escaped 18-sheet Excel workbook + RFC-4180 CSVs.' },
  { id: 'RAMLBL', cmd: 'RAMLBL', label: 'Civil 3D Label Manager', menuLabel: 'Civil 3D Label Manager (RAMLBL)', file: 'modules/16_LabelManager.lsp', dialog: 'ram_label_manager', group: 'prof', glyph: 'label', desc: 'Unified Civil 3D-style Label Manager for Points (P/E/N/Z/D + leader), Horizontal Alignment (Stations, TS/SC/CS/ST, Curve R/Ls, ROW), Profile (PVI, 1:N & %, High/Low, Structures), and Surface spot labels.', simAction: (s) => ({ next: s, log: `[RAM] Labels updated -> Points: ${s.points || 0} | Alignment: ${s.elements > 0 ? 'Stations + Curves' : '0'} | Profile: ${s.pvis > 0 ? 'PVI + 1:N' : '0'} | Structs: ${s.structs || 0}.` }) },
  { id: 'RAMINFO', cmd: 'RAMINFO', label: 'Live Point Inquiry', menuLabel: 'Live Point Inquiry (RAMINFO)', file: 'modules/15_UserHelpers.lsp', group: 'prof', glyph: 'info', desc: 'Click in Plan View to inspect Chainage, L/R Offset, exact Ground Z (ram:srf-get-elev), Design Z, Gradient (1:N), Cant & nearest structure.' },
  { id: 'RAMXSEC', cmd: 'RAMXSEC', label: 'Cross-Sections', menuLabel: '18 Cross-Sections', file: 'modules/12_CrossSectionSheets.lsp', dialog: 'ram_xsec_sheets', group: 'sheet', glyph: 'xsec', desc: 'Draws auto-ranged cross-sections with LT-safe cut/fill hatching, cant-tilted ballast prism, drains, and Prismoidal earthwork volumes.', simAction: (s) => ({ next: { ...s, xsec: Math.max(s.xsec, 57), dirty: s.dirty.filter((d) => d !== 'xsec') }, log: '[RAM] Generated 57 cross-sections with cut/fill hatching & Prismoidal volumes.' }) },
  { id: 'RAMSHEET', cmd: 'RAMSHEET', label: 'Plan & Profile Layouts', menuLabel: '19 Plan & Profile Layouts', file: 'modules/12_CrossSectionSheets.lsp', group: 'sheet', glyph: 'sheet', desc: 'Generates framed, rotated A1/A3 Plan & Profile layouts with Match Lines, North Arrow, Scale Bar, Title Block & Earthwork Summary box.' },
  { id: 'RAMXSHEET', cmd: 'RAMXSHEET', label: 'Cross-Section Layouts', menuLabel: '20 Cross-Section Layouts', file: 'modules/12_CrossSectionSheets.lsp', group: 'sheet', glyph: 'xsheet', desc: 'Creates A1/A3 Cross-Section layouts synced directly to the model-space viewport grid.' },
  { id: 'RAMMASS', cmd: 'RAMMASS', label: 'Mass-Haul Diagram', menuLabel: '21 Mass-Haul Diagram', file: 'modules/12_CrossSectionSheets.lsp', group: 'sheet', glyph: 'mass', desc: 'Draws cumulative Mass-Haul curve with Balance Line and Free-Haul / Overhaul summary box.' },
  { id: 'RAMPLOT', cmd: 'RAMPLOT', label: 'Batch Plot PDF Layouts', menuLabel: '22 Batch Plot PDF Layouts', file: 'modules/15_UserHelpers.lsp', group: 'sheet', glyph: 'pdf', desc: 'Exports all RAM_PP_* and RAM_XS_* layouts to paper-size-matched A1/A3 PDFs and writes RAM_Batch_Publish.dsd.' },
  { id: 'RAMLAY', cmd: 'RAMLAY', label: 'Layer Visibility Toggle', menuLabel: 'Layer Visibility Toggle (RAMLAY)', file: 'modules/15_UserHelpers.lsp', dialog: 'ram_layer_toggle', group: 'sheet', glyph: 'layers', desc: 'One-click LT-safe show/hide dialog for all 8 RAM layer groups.' },
  { id: 'RAMSTR', cmd: 'RAMSTR', label: 'Structures & Turnouts', menuLabel: '23 Structures & Turnouts', file: 'modules/13_Structures.lsp', dialog: 'ram_structures', group: 'sheet', glyph: 'struct', desc: 'Inserts attributed Bridge, Culvert, Turnout, LC, and Station blocks oriented on Plan & projected onto Profile.' },
  { id: 'RAMLANDXML', cmd: 'RAMLANDXML', label: 'Export LandXML 1.2', menuLabel: 'Export LandXML 1.2', file: 'core/RAM_Exchange.lsp', group: 'tools', glyph: 'xmlout', desc: 'Exports deduplicated TIN <Pnts>/<Faces>, real <Line>/<Spiral>/<Curve> geometry, and <Profile> PVIs.' },
  { id: 'RAMXMLIN', cmd: 'RAMXMLIN', label: 'Import LandXML 1.2', menuLabel: 'Import LandXML 1.2', file: 'core/RAM_Exchange.lsp', group: 'tools', glyph: 'xmlin', desc: 'Imports <P> points, <CoordGeom> horizontal segments, and <PVI>/<ParaCurve> grades.' },
  { id: 'RAMKML', cmd: 'RAMKML', label: 'Export Google Earth KML', menuLabel: 'Export Google Earth KML', file: 'core/RAM_Exchange.lsp', group: 'tools', glyph: 'kml', desc: 'Exports centerline & structure pins using true WGS84 UTM inverse projection (or local offset fallback).' },
  { id: 'RAMDEMO', cmd: 'RAMDEMO', label: 'Load Demo Project', menuLabel: 'Load Demo Project', file: 'modules/14_DemoLoader.lsp', group: 'tools', glyph: 'demo', desc: 'Loads instant sample corridor: 25 pts, TIN, 4 PIs (asymmetric cubic), 3 PVIs, and 3 structures.', simAction: () => ({ next: { points: 25, tin: 34, elements: 7, pvis: 3, structs: 3, xsec: 57, dirty: [], menuLoaded: true }, log: '[RAM] Demo corridor loaded: 25 pts, 34 TIN tris, 4 PIs, 3 PVIs, 3 structs, 57 xsec.' }) },
  { id: 'RAMBUILD', cmd: 'RAMBUILD', label: 'Rebuild All', menuLabel: 'Rebuild All', file: 'core/RAM_DynamicUpdate.lsp', group: 'tools', glyph: 'rebuild', desc: 'Creates .ram.bak auto-backup and rebuilds all dynamic layers + auto-updated Track-2 inside 1-step Undo.', simAction: (s) => ({ next: { ...s, dirty: [] }, log: '[RAM] Backup saved (.ram.bak). Full project rebuilt cleanly (1-step Undo ready).' }) },
  { id: 'RAMVALID', cmd: 'RAMVALID', label: 'Run Validation', menuLabel: 'Run Validation', file: 'core/RAM_Validation.lsp', group: 'tools', glyph: 'valid', desc: 'Checks duplicates, TIN, overlaps, reverse-curve straight, cant/Vmax, ruling grad, grade comp, K-value & structure conflicts with Fix hints.', simAction: (s) => ({ next: s, log: s.points === 0 ? '[WARN] Survey Points: No survey points imported yet. Fix: Run RAMIMP or RAMDEMO.' : '[OK] Vertical K=216.9 >= 120.0 | [OK] Grade 0.46% <= 0.67% | [INFO] BR-01 @ 0+660 inside PVI-2.' }) },
  { id: 'RAMHELP', cmd: 'RAMHELP', label: 'Quick Help', menuLabel: 'Quick Help (RAMHELP)', file: 'modules/15_UserHelpers.lsp', dialog: 'ram_quick_help', group: 'proj', glyph: 'help', desc: 'Opens the built-in workflow guide and productivity shortcut cheat-sheet.' },
  { id: 'RAMMENU', cmd: 'RAMMENU', label: 'Reload CAD Tools Menu', menuLabel: 'Reload CAD Tools Menu/Ribbon', file: 'RAM_Loader.lsp', group: 'tools', glyph: 'menu', desc: 'Reloads CAD_Tools_RAM.cuix (with RAM_Menu.mnu fallback), ensures MENUBAR=1 & opens Ribbon.', simAction: (s) => ({ next: { ...s, menuLoaded: true }, log: "[RAM] 'CAD Tools' Menu Bar & Ribbon Tab reloaded (CADTOOLS_RAM)." }) },
];

// 7 Manager-grouped, perfectly balanced 3-row Ribbon Panels matching tools/build_cuix.mjs
const RIBBON_PANELS: RibbonPanelDef[] = [
  {
    id: 'file',
    title: 'File Manager',
    large: ['RAM'],
    rows: [
      ['RAMPROJ', 'RAMLANDXML', 'RAMDEMO'],
      ['RAMBUILD', 'RAMXMLIN', 'RAMHELP'],
      ['RAMVALID', 'RAMKML', 'RAMMENU'],
    ],
  },
  {
    id: 'point',
    title: 'Point Manager',
    large: ['RAMPTS'],
    rows: [
      ['RAMIMP'],
      ['RAMEDITPT'],
      ['RAMGRP'],
    ],
  },
  {
    id: 'surf',
    title: 'Surface Manager',
    large: ['RAMSRF', 'RAMSPOT'],
    rows: [],
  },
  {
    id: 'align',
    title: 'Alignment Manager',
    large: ['RAMHA'],
    rows: [
      ['RAMGEO', 'RAMCANT'],
      ['RAMTRACK2', 'RAMCANTDIAG'],
      ['RAMSTAEQ', 'RAMSTR'],
    ],
  },
  {
    id: 'prof',
    title: 'Profile Manager',
    large: ['RAMPROF'],
    rows: [
      ['RAMVA'],
      ['RAMBAND'],
      ['RAMMASS'],
    ],
  },
  {
    id: 'sec',
    title: 'Section Manager',
    large: ['RAMXSEC'],
    rows: [
      ['RAMSHEET'],
      ['RAMXSHEET'],
      ['RAMPLOT'],
    ],
  },
  {
    id: 'label',
    title: 'Label Manager',
    large: ['RAMLBL', 'RAMTBL'],
    rows: [
      ['RAMFIND'],
      ['RAMINFO'],
      ['RAMLAY'],
    ],
  },
];

interface MenuGroupDef {
  id: string;
  title: string;
  icon: CadGlyph;
  items: (string | '---')[];
}

const MENU_GROUPS: MenuGroupDef[] = [
  {
    id: 'file',
    title: 'File Manager',
    icon: 'project',
    items: ['RAM', 'RAMPROJ', '---', 'RAMLANDXML', 'RAMXMLIN', 'RAMKML', '---', 'RAMDEMO', 'RAMBUILD', 'RAMVALID', '---', 'RAMHELP', 'RAMMENU'],
  },
  {
    id: 'point',
    title: 'Point Manager',
    icon: 'points',
    items: ['RAMPTS', 'RAMIMP', 'RAMEDITPT', 'RAMGRP'],
  },
  {
    id: 'surf',
    title: 'Surface Manager',
    icon: 'tin',
    items: ['RAMSRF', 'RAMSPOT'],
  },
  {
    id: 'align',
    title: 'Alignment Manager',
    icon: 'halign',
    items: ['RAMHA', 'RAMGEO', 'RAMTRACK2', 'RAMSTAEQ', '---', 'RAMCANT', 'RAMCANTDIAG', 'RAMSTR'],
  },
  {
    id: 'prof',
    title: 'Profile Manager',
    icon: 'profile',
    items: ['RAMPROF', 'RAMVA', 'RAMBAND', 'RAMMASS'],
  },
  {
    id: 'sec',
    title: 'Section Manager',
    icon: 'xsec',
    items: ['RAMXSEC', 'RAMSHEET', 'RAMXSHEET', 'RAMPLOT'],
  },
  {
    id: 'label',
    title: 'Label Manager',
    icon: 'label',
    items: ['RAMLBL', 'RAMTBL', '---', 'RAMFIND', 'RAMINFO', 'RAMLAY'],
  },
];

function groupBadge(group: CmdDef['group']) {
  if (group === 'proj') return 'bg-blue-700 text-white';
  if (group === 'surv') return 'bg-teal-700 text-white';
  if (group === 'align') return 'bg-amber-600 text-white';
  if (group === 'prof') return 'bg-violet-700 text-white';
  if (group === 'sheet') return 'bg-slate-700 text-white';
  return 'bg-emerald-700 text-white';
}

export const CadUiSimulator: React.FC<CadUiSimulatorProps> = ({
  onOpenFile,
  onOpenDialogs,
  onOpenCorridor,
}) => {
  const cmdMap = useMemo(() => new Map(COMMANDS.map((c) => [c.id, c])), []);
  const [menuOpen, setMenuOpen] = useState(false);
  const [activeMenuGrp, setActiveMenuGrp] = useState<string>('file');
  const [sim, setSim] = useState<SimState>(INITIAL_STATE);
  const [selectedCmd, setSelectedCmd] = useState<CmdDef>(cmdMap.get('RAMLBL')!);
  const [cmdInput, setCmdInput] = useState('');
  const [logs, setLogs] = useState<string[]>([
    'Railway Alignment Master v1.0 loaded successfully. Developer: Mosaddaq',
    'Menu/Tab  : CAD Tools (7 Manager groups, 36 AutoCAD-style icons incl. Civil 3D Label Manager)',
    'Tip: Click "CAD Tools" menu bar to browse all 7 cascading Manager sub-menus.',
  ]);

  const nextStep = useMemo(() => {
    if (sim.points === 0) return { text: 'Step 1: Import Survey Points (CSV) or click Load Demo.', cmd: 'RAMIMP' };
    if (sim.tin === 0) return { text: 'Step 2: Points ready -> Next: Build TIN Surface (Module 04).', cmd: 'RAMSRF' };
    if (sim.elements === 0) return { text: 'Step 3: Surface ready -> Next: Create Horizontal Alignment (Module 05).', cmd: 'RAMHA' };
    if (sim.pvis === 0) return { text: 'Step 4: Profile ready -> Next: Design Vertical PVIs (Module 09).', cmd: 'RAMVA' };
    if (sim.xsec === 0) return { text: 'Step 5: Profile designed -> Next: Generate Cross-Sections (Module 12).', cmd: 'RAMXSEC' };
    if (sim.dirty.length > 0) return { text: 'Pending edits detected -> Next: Click Rebuild All to sync drawings.', cmd: 'RAMBUILD' };
    return { text: 'Project ready -> Next: Validate, Export 18-Sheet Excel, or Batch PDF.', cmd: 'RAMVALID' };
  }, [sim]);

  const runCommand = (idOrCmd: string) => {
    const upper = idOrCmd.trim().toUpperCase();
    const resolved = upper === 'RM' ? 'RAM' : upper;
    const def = cmdMap.get(resolved);
    setMenuOpen(false);
    if (!def) {
      setLogs((prev) => [...prev.slice(-7), `Command: ${idOrCmd} -> Unknown command. Try RAM, RAMDEMO, RAMFIND, RAMINFO, RAMLAY, RAMPLOT, RAMVALID.`]);
      return;
    }
    setSelectedCmd(def);
    if (def.simAction) {
      const res = def.simAction(sim);
      setSim(res.next);
      setLogs((prev) => [...prev.slice(-7), `Command: ${def.cmd}`, res.log]);
    } else {
      setLogs((prev) => [
        ...prev.slice(-7),
        `Command: ${def.cmd}  (${def.file}${def.dialog ? ` -> ${def.dialog}` : ''})`,
      ]);
    }
  };

  return (
    <div className="space-y-4">
      <div className="rounded-lg border border-slate-400 shadow-sm overflow-hidden bg-[#2b3038]">
        {/* AutoCAD Title Bar */}
        <div className="h-8 px-3 bg-[#1f242b] text-slate-200 flex items-center justify-between text-[11px] border-b border-slate-700">
          <div className="flex items-center gap-2 min-w-0">
            <span className="w-4 h-4 rounded-sm bg-red-700 text-white font-bold flex items-center justify-center text-[10px]">
              A
            </span>
            <span className="font-medium truncate">
              AutoCAD — Railway_Corridor_v1.0.dwg · C:\CAD Tools\Alignment Design
            </span>
          </div>
          <span className="text-[10px] font-mono text-emerald-400 shrink-0">
            CADTOOLS_RAM · 36 AutoCAD Icons
          </span>
        </div>

        {/* Classic Menu Bar */}
        <div className="relative h-7 px-2 bg-[#f3f4f6] border-b border-slate-300 flex items-center gap-0.5 text-[11px] text-slate-800 select-none overflow-x-auto">
          {['File', 'Edit', 'View', 'Insert', 'Format', 'Tools', 'Draw', 'Dimension', 'Modify', 'Window'].map((item) => (
            <span key={item} className="px-2 py-1 text-slate-600 whitespace-nowrap">
              {item}
            </span>
          ))}
          <button
            type="button"
            onClick={() => setMenuOpen((o) => !o)}
            className={`px-2.5 py-0.5 rounded-sm font-semibold whitespace-nowrap cursor-pointer transition-colors ${
              menuOpen ? 'bg-[#0078d4] text-white' : 'bg-[#dbeafe] text-[#0b4f8c] hover:bg-[#bfdbfe]'
            }`}
          >
            CAD Tools ▾
          </button>
          <span className="px-2 py-1 text-slate-600 whitespace-nowrap">Help</span>
        </div>

        {/* Grouped Cascading Pull-Down Menu Overlay (7 Manager Sub-Menus) */}
        {menuOpen && (
          <div className="relative z-30">
            <div className="absolute left-40 top-0 flex items-start text-[11px] text-slate-900">
              {/* Root 7 Manager Groups */}
              <div className="w-52 bg-[#f9fafb] border border-slate-400 shadow-xl py-1">
                {MENU_GROUPS.map((grp) => {
                  const active = activeMenuGrp === grp.id;
                  return (
                    <button
                      key={grp.id}
                      type="button"
                      onMouseEnter={() => setActiveMenuGrp(grp.id)}
                      onClick={() => setActiveMenuGrp(grp.id)}
                      className={`w-full px-2.5 py-1.5 flex items-center gap-2 text-left cursor-pointer ${
                        active ? 'bg-[#cce4f7] text-[#003e73] font-semibold' : 'hover:bg-[#e5f1fb]'
                      }`}
                    >
                      <span className="w-4 h-4 flex items-center justify-center shrink-0">
                        <CadIcon glyph={grp.icon} size={16} />
                      </span>
                      <span className="flex-1 truncate">{grp.title}</span>
                      <ChevronRight className="w-3.5 h-3.5 text-slate-500 shrink-0" />
                    </button>
                  );
                })}
              </div>

              {/* Active Group Fly-out Sub-Menu */}
              {(() => {
                const grp = MENU_GROUPS.find((g) => g.id === activeMenuGrp) || MENU_GROUPS[0];
                return (
                  <div className="w-80 bg-[#f9fafb] border border-slate-400 border-l-0 shadow-xl py-1">
                    <div className="px-2.5 py-1 text-[10px] font-semibold uppercase tracking-wide text-slate-500 border-b border-slate-200 mb-0.5">
                      {grp.title}
                    </div>
                    {grp.items.map((entry, idx) => {
                      if (entry === '---') {
                        return <div key={`sep-${idx}`} className="my-1 ml-7 border-t border-slate-300" />;
                      }
                      const c = cmdMap.get(entry)!;
                      return (
                        <button
                          key={c.id}
                          type="button"
                          onClick={() => runCommand(c.id)}
                          className="w-full px-2 py-1 flex items-center gap-2 text-left hover:bg-[#cce4f7] hover:text-slate-950 cursor-pointer"
                        >
                          <span className="w-5 h-5 flex items-center justify-center shrink-0">
                            <CadIcon glyph={c.glyph} size={16} />
                          </span>
                          <span className="truncate flex-1">{c.label}</span>
                          <span className="font-mono text-[10px] text-slate-500 shrink-0">{c.cmd}</span>
                        </button>
                      );
                    })}
                  </div>
                );
              })()}
            </div>
          </div>
        )}

        {/* Ribbon Tab Strip */}
        <div className="h-7 px-3 bg-[#e5e7eb] border-b border-slate-300 flex items-end gap-1 text-[11px] select-none overflow-x-auto">
          {['Home', 'Insert', 'Annotate', 'Parametric', 'View', 'Manage', 'Output', 'Add-ins'].map((tab) => (
            <span key={tab} className="px-2.5 py-1 text-slate-600 whitespace-nowrap">
              {tab}
            </span>
          ))}
          <span className="px-3 py-1 bg-[#f5f6f8] border border-b-0 border-slate-400 text-[#005a9e] font-semibold rounded-t-sm whitespace-nowrap">
            CAD Tools
          </span>
        </div>

        {/* Authentic AutoCAD Light-Theme Ribbon — STRICT 3-Row × Equal-Column Grid Alignment */}
        <div className="bg-[#f5f6f8] border-b border-slate-300 overflow-x-auto">
          <div className="inline-flex items-stretch min-w-full">
            {RIBBON_PANELS.map((panel, pIdx) => {
              const colCount = panel.rows.length > 0 ? panel.rows[0].length : 0;
              const gridColsClass =
                colCount === 3 ? 'grid-cols-3' : colCount === 2 ? 'grid-cols-2' : 'grid-cols-1';
              return (
                <div
                  key={panel.id}
                  className={`flex flex-col justify-between shrink-0 ${
                    pIdx > 0 ? 'border-l border-slate-300' : ''
                  }`}
                >
                  {/* Panel Command Body — locked height so ALL rows & large icons line up across panels */}
                  <div className="h-[92px] px-2 pt-1.5 pb-1 flex items-start gap-1.5">
                    {/* Large 32×32 Command Slot(s) */}
                    {panel.large.map((bigId) => {
                      const big = cmdMap.get(bigId)!;
                      const isSel = selectedCmd.id === big.id;
                      return (
                        <button
                          key={big.id}
                          type="button"
                          onClick={() => runCommand(big.id)}
                          title={`${big.cmd}: ${big.desc}`}
                          className={`w-[88px] h-[82px] px-1 pt-1.5 pb-1 flex flex-col items-center justify-start gap-1 rounded-[2px] border text-center cursor-pointer transition-colors ${
                            isSel
                              ? 'border-[#0078d4] bg-[#cce4f7] text-[#003e73]'
                              : 'border-transparent hover:border-[#7eb4ea] hover:bg-[#e5f1fb] text-slate-800'
                          }`}
                        >
                          <span className="h-[34px] w-[34px] flex items-center justify-center shrink-0">
                            <CadIcon glyph={big.glyph} size={32} />
                          </span>
                          <span className="text-[10px] leading-[12px] font-medium line-clamp-3">
                            {big.label}
                          </span>
                        </button>
                      );
                    })}

                    {colCount > 0 && (
                      <>
                        {/* Subtle vertical separator between Large buttons and Small 3-row grid */}
                        <div className="w-px h-[74px] bg-slate-200 self-center mx-0.5 shrink-0" />

                        {/* Strictly Aligned 3-Row × N-Column Grid (identical column width + row height) */}
                        <div
                          className={`grid grid-rows-3 ${gridColsClass} gap-x-1 gap-y-[2px] h-[82px] items-center`}
                        >
                          {panel.rows.flatMap((row) =>
                            row.map((id) => {
                              const c = cmdMap.get(id)!;
                              const isSel = selectedCmd.id === c.id;
                              return (
                                <button
                                  key={c.id}
                                  type="button"
                                  onClick={() => runCommand(c.id)}
                                  title={`${c.cmd}: ${c.desc}`}
                                  className={`w-full h-[26px] px-1.5 rounded-[2px] border flex items-center gap-1.5 text-left whitespace-nowrap cursor-pointer transition-colors ${
                                    isSel
                                      ? 'border-[#0078d4] bg-[#cce4f7] text-[#003e73] font-semibold'
                                      : 'border-transparent hover:border-[#7eb4ea] hover:bg-[#e5f1fb] text-slate-800'
                                  }`}
                                >
                                  <span className="w-[18px] h-[18px] flex items-center justify-center shrink-0">
                                    <CadIcon glyph={c.glyph} size={16} />
                                  </span>
                                  <span className="text-[10.5px] leading-none">{c.label}</span>
                                </button>
                              );
                            })
                          )}
                        </div>
                      </>
                    )}
                  </div>

                  {/* Uniform AutoCAD Panel Footer Strip */}
                  <div className="h-[20px] px-2 bg-[#eaecf0] border-t border-slate-200 flex items-center justify-center text-[10px] text-slate-600 font-medium tracking-[0.01em] whitespace-nowrap">
                    {panel.title}
                  </div>
                </div>
              );
            })}
          </div>
        </div>

        {/* Workspace Area: Live RAM Main Control Panel + Selected Function Inspector */}
        <div className="p-4 bg-[#1c232d] grid grid-cols-1 xl:grid-cols-[1.35fr_0.9fr] gap-4 items-start">
          {/* Interactive Mirror of dcl/RAM_Main.dcl */}
          <div className="bg-[#f0f0f0] text-slate-900 rounded border border-slate-500 shadow-xl overflow-hidden text-xs">
            <div className="px-3 py-1.5 bg-white border-b border-slate-300 flex items-center justify-between font-semibold text-[11px]">
              <span>Railway Alignment Master v1.0 - Developer: Mosaddaq</span>
              <span className="font-mono text-slate-500">Command: RAM / RM</span>
            </div>

            <div className="p-3 space-y-2.5">
              <fieldset className="border border-slate-300 rounded px-2.5 py-2 bg-[#f7f7f7]">
                <legend className="px-1 text-[11px] font-semibold text-slate-700">Active Project Summary</legend>
                <div className="grid grid-cols-2 sm:grid-cols-3 gap-x-3 gap-y-0.5 text-[11px] font-mono">
                  <div>Points: <strong>{sim.points}</strong></div>
                  <div>TIN: <strong>{sim.tin}</strong></div>
                  <div>Elements: <strong>{sim.elements}</strong></div>
                  <div>PVIs: <strong>{sim.pvis}</strong></div>
                  <div>Structs: <strong>{sim.structs}</strong></div>
                  <div>XSec: <strong>{sim.xsec}</strong></div>
                </div>
                <div className="mt-1 text-[11px] text-slate-600">
                  {sim.dirty.length > 0 ? `Pending Update: ${sim.dirty.join(' ')}` : 'All modules up to date.'}
                </div>
                <div className="mt-1.5 flex flex-wrap items-center justify-between gap-2 bg-blue-50 border border-blue-200 rounded px-2 py-1">
                  <span className="text-[11px] text-blue-900 font-medium">{nextStep.text}</span>
                  <button
                    type="button"
                    onClick={() => runCommand(nextStep.cmd)}
                    className="px-2.5 py-0.5 text-[11px] font-semibold bg-[#0078d4] text-white rounded hover:bg-[#0064b4] cursor-pointer shrink-0"
                  >
                    Run Next Step
                  </button>
                </div>
              </fieldset>

              <div className="grid grid-cols-1 md:grid-cols-2 gap-2.5">
                <fieldset className="border border-slate-300 rounded p-2 space-y-1">
                  <legend className="px-1 text-[11px] font-semibold text-slate-700">Survey, Surface &amp; Horizontal</legend>
                  {['RAMPROJ', 'RAMIMP', 'RAMGRP', 'RAMSRF', 'RAMHA', 'RAMGEO', 'RAMSTR'].map((id) => {
                    const c = cmdMap.get(id)!;
                    return (
                      <button
                        key={id}
                        type="button"
                        onClick={() => runCommand(id)}
                        className={`w-full text-left px-2 py-1 text-[11px] border rounded-[2px] flex items-center gap-2 cursor-pointer transition-colors ${
                          selectedCmd.id === id
                            ? 'bg-[#cce4f7] border-[#0078d4] font-semibold'
                            : 'bg-[#e9e9e9] border-slate-400 hover:bg-white'
                        }`}
                      >
                        <CadIcon glyph={c.glyph} size={16} />
                        <span className="truncate">{c.menuLabel}</span>
                      </button>
                    );
                  })}
                </fieldset>

                <fieldset className="border border-slate-300 rounded p-2 space-y-1">
                  <legend className="px-1 text-[11px] font-semibold text-slate-700">Cant, Profile, Earthwork &amp; Export</legend>
                  {['RAMCANT', 'RAMPROF', 'RAMVA', 'RAMBAND', 'RAMTBL', 'RAMXSEC'].map((id) => {
                    const c = cmdMap.get(id)!;
                    return (
                      <button
                        key={id}
                        type="button"
                        onClick={() => runCommand(id)}
                        className={`w-full text-left px-2 py-1 text-[11px] border rounded-[2px] flex items-center gap-2 cursor-pointer transition-colors ${
                          selectedCmd.id === id
                            ? 'bg-[#cce4f7] border-[#0078d4] font-semibold'
                            : 'bg-[#e9e9e9] border-slate-400 hover:bg-white'
                        }`}
                      >
                        <CadIcon glyph={c.glyph} size={16} />
                        <span className="truncate">{c.menuLabel}</span>
                      </button>
                    );
                  })}
                </fieldset>
              </div>

              <fieldset className="border border-slate-300 rounded p-2">
                <legend className="px-1 text-[11px] font-semibold text-slate-700">Quick Tools &amp; Productivity</legend>
                <div className="grid grid-cols-2 sm:grid-cols-4 gap-1.5">
                  {['RAMDEMO', 'RAMSPOT', 'RAMLANDXML', 'RAMFIND', 'RAMINFO', 'RAMLAY', 'RAMPLOT', 'RAMHELP'].map((id) => {
                    const c = cmdMap.get(id)!;
                    return (
                      <button
                        key={id}
                        type="button"
                        onClick={() => runCommand(id)}
                        className={`px-2 py-1 text-[10.5px] border rounded-[2px] flex items-center gap-1.5 cursor-pointer text-left ${
                          selectedCmd.id === id
                            ? 'bg-[#cce4f7] border-[#0078d4] font-semibold'
                            : 'bg-[#e9e9e9] border-slate-400 hover:bg-white'
                        }`}
                      >
                        <CadIcon glyph={c.glyph} size={15} />
                        <span className="truncate">{c.label}</span>
                      </button>
                    );
                  })}
                </div>
              </fieldset>

              <fieldset className="border border-slate-300 rounded p-2">
                <legend className="px-1 text-[11px] font-semibold text-slate-700">Dynamic Update &amp; Validation (1-Step Undo Safe)</legend>
                <div className="flex flex-wrap gap-1.5">
                  {['RAMHA', 'RAMPROF', 'RAMBUILD', 'RAMVALID', 'RAMMENU'].map((id, i) => {
                    const c = cmdMap.get(id)!;
                    return (
                      <button
                        key={`${id}-${i}`}
                        type="button"
                        onClick={() => runCommand(id)}
                        className="px-2 py-1 text-[11px] bg-[#e9e9e9] border border-slate-400 rounded-[2px] hover:bg-white flex items-center gap-1.5 cursor-pointer"
                      >
                        <CadIcon glyph={c.glyph} size={15} />
                        <span>{c.label}</span>
                      </button>
                    );
                  })}
                </div>
              </fieldset>
            </div>
          </div>

          {/* Right Panel: Selected Function Inspector */}
          <div className="bg-slate-900 border border-slate-700 rounded-lg p-4 text-slate-100 space-y-3">
            <div className="flex items-start justify-between gap-2">
              <div className="flex items-start gap-2.5">
                <span className="w-11 h-11 rounded bg-[#f5f6f8] border border-slate-400 flex items-center justify-center shrink-0">
                  <CadIcon glyph={selectedCmd.glyph} size={32} />
                </span>
                <div>
                  <div className="text-[10px] uppercase tracking-wider text-slate-400">
                    Function Inspector
                  </div>
                  <div className="text-base font-mono font-bold text-white leading-tight mt-0.5">
                    {selectedCmd.cmd}
                  </div>
                  <div className="text-xs text-slate-300">{selectedCmd.label}</div>
                </div>
              </div>
              <span className={`px-2 py-0.5 rounded text-[10px] font-semibold shrink-0 ${groupBadge(selectedCmd.group)}`}>
                v1.0
              </span>
            </div>

            <p className="text-xs text-slate-300 leading-relaxed">{selectedCmd.desc}</p>

            {/* Live AutoCAD Ribbon Icon Size Preview (16x16 & 32x32) */}
            <div className="rounded border border-slate-700 bg-[#f5f6f8] text-slate-800 px-3 py-2 flex items-center justify-between gap-3">
              <div className="flex items-center gap-2">
                <CadIcon glyph={selectedCmd.glyph} size={32} />
                <div className="text-[10px] leading-tight">
                  <div className="font-semibold">32×32 Large</div>
                  <div className="text-slate-500">Ribbon Panel</div>
                </div>
              </div>
              <div className="w-px h-8 bg-slate-300" />
              <div className="flex items-center gap-2">
                <CadIcon glyph={selectedCmd.glyph} size={16} />
                <div className="text-[10px] leading-tight">
                  <div className="font-semibold">16×16 Small</div>
                  <div className="text-slate-500">Menu &amp; Rows</div>
                </div>
              </div>
            </div>

            <div className="space-y-1.5 text-xs pt-2 border-t border-slate-800">
              <div className="flex items-center justify-between gap-2">
                <span className="text-slate-400">AutoLISP Source:</span>
                <button
                  type="button"
                  onClick={() => onOpenFile(selectedCmd.file)}
                  className="inline-flex items-center gap-1 font-mono text-sky-400 hover:underline cursor-pointer"
                >
                  <FileCode2 className="w-3.5 h-3.5" />
                  {selectedCmd.file}
                </button>
              </div>
              <div className="flex items-center justify-between gap-2">
                <span className="text-slate-400">DCL Dialog:</span>
                {selectedCmd.dialog ? (
                  <button
                    type="button"
                    onClick={onOpenDialogs}
                    className="inline-flex items-center gap-1 font-mono text-amber-300 hover:underline cursor-pointer"
                  >
                    <ExternalLink className="w-3.5 h-3.5" />
                    {selectedCmd.dialog}
                  </button>
                ) : (
                  <span className="text-slate-500 font-mono">Command-line / Interactive</span>
                )}
              </div>
              <div className="flex items-center justify-between gap-2">
                <span className="text-slate-400">Embedded CUIX Icons:</span>
                <span className="font-mono text-teal-300 text-[11px]">
                  ram_{selectedCmd.cmd.toLowerCase()}_16/32.png
                </span>
              </div>
              <div className="flex items-center justify-between gap-2">
                <span className="text-slate-400">AutoCAD Menu Macro:</span>
                <span className="font-mono text-emerald-300">^C^C{selectedCmd.cmd}</span>
              </div>
            </div>

            <div className="pt-2 border-t border-slate-800 flex flex-wrap gap-2">
              <button
                type="button"
                onClick={onOpenCorridor}
                className="inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-medium bg-[#0078d4] hover:bg-[#0064b4] text-white rounded cursor-pointer"
              >
                <CadIcon glyph="profile" size={14} />
                Open Corridor Graphics
              </button>
              <button
                type="button"
                onClick={() => runCommand('RAMDEMO')}
                className="inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-medium bg-slate-800 hover:bg-slate-700 text-slate-200 border border-slate-600 rounded cursor-pointer"
              >
                <CheckCircle2 className="w-3.5 h-3.5 text-emerald-400" />
                Simulate RAMDEMO
              </button>
              <button
                type="button"
                onClick={() => {
                  setSim(INITIAL_STATE);
                  setLogs(['Simulator state reset. Click Load Demo or Import Pts to test workflow.']);
                }}
                className="inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-medium bg-slate-800 hover:bg-slate-700 text-slate-200 border border-slate-600 rounded cursor-pointer"
              >
                <RefreshCw className="w-3.5 h-3.5" />
                Reset
              </button>
            </div>

            <div className="pt-2 border-t border-slate-800 text-[11px] text-slate-400 flex items-center gap-2">
              <FileText className="w-3.5 h-3.5 text-sky-400 shrink-0" />
              <span>Transparent AutoCAD-style icons aligned in 3-row uniform columns &amp; rows.</span>
            </div>
          </div>
        </div>

        {/* Simulated AutoCAD Command Line */}
        <div className="bg-[#11151a] border-t border-slate-700 p-2.5 font-mono text-[11px] text-slate-300 space-y-1">
          <div className="max-h-24 overflow-y-auto space-y-0.5 text-slate-400">
            {logs.map((ln, idx) => (
              <div key={idx} className={ln.startsWith('[RAM]') || ln.startsWith('[OK]') ? 'text-emerald-400' : ln.startsWith('[WARN]') ? 'text-amber-300' : ''}>
                {ln}
              </div>
            ))}
          </div>
          <form
            onSubmit={(e) => {
              e.preventDefault();
              if (!cmdInput.trim()) return;
              runCommand(cmdInput);
              setCmdInput('');
            }}
            className="flex items-center gap-2 pt-1 border-t border-slate-800"
          >
            <Terminal className="w-3.5 h-3.5 text-sky-400 shrink-0" />
            <span className="text-sky-400 shrink-0">Command:</span>
            <input
              type="text"
              value={cmdInput}
              onChange={(e) => setCmdInput(e.target.value)}
              placeholder="Type RAM, RM, RAMDEMO, RAMFIND, RAMINFO, RAMLAY, RAMPLOT, RAMVALID..."
              className="flex-1 bg-transparent text-white focus:outline-none placeholder:text-slate-600"
            />
          </form>
        </div>
      </div>
    </div>
  );
};

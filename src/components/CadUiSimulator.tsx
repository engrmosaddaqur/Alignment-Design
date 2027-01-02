import React, { useEffect, useMemo, useRef, useState } from 'react';
import {
  CheckCircle2,
  ChevronRight,
  ExternalLink,
  FileCode2,
  FileText,
  RefreshCw,
  Search,
  Terminal,
  X,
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
  autoSync: boolean;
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
  autoSync: true,
  menuLoaded: true,
};

const COMMANDS: CmdDef[] = [
  { id: 'RAM', cmd: 'RAM', label: 'Main Control Panel (RAM)', menuLabel: 'Main Control Panel (RAM)', file: 'RAM_Loader.lsp', dialog: 'ram_main_panel', group: 'proj', glyph: 'panel', desc: 'Opens the Universal UI Main Control Panel (alias: RM). Shows project counts, dirty status, guided Next-Step, and Quick Tools.' },
  { id: 'RAMPROJ', cmd: 'RAMPROJ', label: 'Project', menuLabel: 'Project (RAMPROJ)', file: 'modules/01_ProjectManager.lsp', dialog: 'ram_project_manager', group: 'proj', glyph: 'project', desc: 'Configure project name, plot scale, BG/MG/Dual Gauge, ruling gradient, min K, title block, custom .dwt/.dwg template file browse, georeference, Recent Projects (last 5), and .bak backups.' },
  { id: 'RAMIMP', cmd: 'RAMIMP', label: 'Survey Point Import', menuLabel: 'Survey Point Import (RAMIMP)', file: 'modules/02_SurveyPoints.lsp', dialog: 'ram_survey_import', group: 'surv', glyph: 'import', desc: 'Imports duplicate-safe PENZD CSV/TXT with live preview, Sample CSV creator, and multi-line bad-row error report.', simAction: (s) => ({ next: { ...s, points: 25, dirty: Array.from(new Set([...s.dirty, 'surface', 'groundProfile'])) }, log: '[RAM] Imported 25 clean PENZD points (0 bad rows). Next: Build TIN Surface.' }) },
  { id: 'RAMPTS', cmd: 'RAMPTS', label: 'Survey Points', menuLabel: 'Survey Points (RAMPTS)', file: 'modules/02_SurveyPoints.lsp', dialog: 'ram_point_manager', group: 'surv', glyph: 'points', desc: 'Search, zoom, add, delete, pick-edit, and export survey points to CSV.' },
  { id: 'RAMEDITPT', cmd: 'RAMEDITPT', label: 'Pick & Edit Point', menuLabel: 'Pick & Edit Point (RAMEDITPT)', file: 'modules/02_SurveyPoints.lsp', group: 'surv', glyph: 'edit', desc: 'Pick near any survey point in Plan View to edit its Elevation (Z) and Description directly.' },
  { id: 'RAMGRP', cmd: 'RAMGRP', label: 'Point Groups', menuLabel: 'Point Groups (RAMGRP)', file: 'modules/03_PointGroups.lsp', dialog: 'ram_point_groups', group: 'surv', glyph: 'groups', desc: 'Manage wildcard filters (GL*, CL*, TOP*, TOE*, DRAIN*, BR*, CULV*).' },
  { id: 'RAMSRF', cmd: 'RAMSRF', label: 'TIN Surface & Contours', menuLabel: 'TIN Surface & Contours (RAMSRF)', file: 'modules/04_SurfaceManager.lsp', dialog: 'ram_surface_manager', group: 'surv', glyph: 'tin', desc: 'Builds Delaunay TIN surface with 4 styles (Standard 1m/5m, Detailed 0.5m/2.5m, Elevation Color Bands, Slope & Contours), breaklines, spatial grid index, and joined contours.', simAction: (s) => ({ next: { ...s, tin: Math.max(s.tin, 34), dirty: s.dirty.filter((d) => d !== 'surface') }, log: '[RAM] TIN built (34 triangles) with spatial grid & styled contours.' }) },
  { id: 'RAMSRFMGR', cmd: 'RAMSRFMGR', label: 'Multi-Surface', menuLabel: 'Multi-Surface (RAMSRFMGR)', file: 'modules/17_MultiManager.lsp', dialog: 'ram_multi_srf_mgr', group: 'surv', glyph: 'tin', desc: 'Save, clone, delete, and switch between multiple named surfaces (Existing Ground, Sub-Grade, Proposed FG).' },
  { id: 'RAMSPOT', cmd: 'RAMSPOT', label: 'Spot Elevation & Slope', menuLabel: 'Spot Elevation & Slope (RAMSPOT)', file: 'modules/04_SurfaceManager.lsp', group: 'surv', glyph: 'spot', desc: 'Labels grid spot elevations (Z) and terrain slopes (%) directly over the TIN surface.' },
  { id: 'RAMHA', cmd: 'RAMHA', label: 'Horizontal Alignment', menuLabel: 'Horizontal Alignment (RAMHA)', file: 'modules/05_HorizontalAlign.lsp', dialog: 'ram_halign_designer', group: 'align', glyph: 'halign', desc: 'Guided ordinal point prompts (1st/2nd/3rd/4th...), exact Clothoid (Euler Spiral) & Cubic Parabola transitions, default Start/100m/End 2m perpendicular pegs with 2 outer circles, and 3-decimal perpendicular TS/SC/CS/ST callouts.', simAction: (s) => ({ next: { ...s, elements: Math.max(s.elements, 7), dirty: Array.from(new Set([...s.dirty, 'groundProfile', 'xsec'])) }, log: '[RAM] Alignment drawn (Clothoid spiral) with 100m dual-circle 2m pegs & 3-dec TS/SC/CS/ST.' }) },
  { id: 'RAMALNMGR', cmd: 'RAMALNMGR', label: 'Multi-Alignment', menuLabel: 'Multi-Alignment (RAMALNMGR)', file: 'modules/17_MultiManager.lsp', dialog: 'ram_multi_align_mgr', group: 'align', glyph: 'halign', desc: 'Save, clone, delete, and switch between multiple named alignments (Main Line, Loop, Siding, Yard).' },
  { id: 'RAMCURVETBL', cmd: 'RAMCURVETBL', label: 'Curve Data Table', menuLabel: 'Curve Data Table (RAMCURVETBL)', file: 'modules/05_HorizontalAlign.lsp', group: 'align', glyph: 'table', desc: 'Places Curve Data Table at picked point: Curve No., LH/RH Direction, Radius with Degree of Curvature (1750/R), Ls1, Lc, Ls2, Total Length, and TS/SC/CS/ST Chainage + X/Y coordinates.', simAction: (s) => ({ next: s, log: '[RAM] Placed Curve Data Table (LH/RH, R & Deg, Ls1/Lc/Ls2, TS/SC/CS/ST coords).' }) },
  { id: 'RAMTRACK2', cmd: 'RAMTRACK2', label: 'Parallel Track-2 (Double)', menuLabel: 'Parallel Track-2 (RAMTRACK2)', file: 'modules/05_HorizontalAlign.lsp', group: 'align', glyph: 'track2', desc: 'Draws parallel second-line centerline (default 4.725 m spacing) and auto-updates on rebuild.' },
  { id: 'RAMSTAEQ', cmd: 'RAMSTAEQ', label: 'Add Station Equation', menuLabel: 'Add Station Equation (RAMSTAEQ)', file: 'modules/05_HorizontalAlign.lsp', group: 'align', glyph: 'staeq', desc: 'Adds realignment station equations (Back = Ahead) propagated across labels, profile, and Excel.' },
  { id: 'RAMGEO', cmd: 'RAMGEO', label: 'Geometry Editor', menuLabel: 'Geometry Editor (RAMGEO)', file: 'modules/06_GeometryEditor.lsp', dialog: 'ram_geom_editor', group: 'align', glyph: 'geom', desc: 'Insert, move, delete PIs and adjust Radius / Ls In / Ls Out with live validation.' },
  { id: 'RAMCANT', cmd: 'RAMCANT', label: 'Chainage & Cant', menuLabel: 'Chainage & Cant (RAMCANT)', file: 'modules/07_ChainageCant.lsp', dialog: 'ram_chainage_cant', group: 'align', glyph: 'cant', desc: 'Calculates BG/MG cant, Vmax check, gauge widening, and full Left/Right ROW pegging E/N coordinates.' },
  { id: 'RAMCANTDIAG', cmd: 'RAMCANTDIAG', label: 'Cant Runoff Diagram', menuLabel: 'Cant Runoff Diagram (RAMCANTDIAG)', file: 'modules/07_ChainageCant.lsp', group: 'align', glyph: 'cantdiag', desc: 'Draws superelevation / cant runoff diagram in Model Space.' },
  { id: 'RAMFIND', cmd: 'RAMFIND', label: 'Jump to Chainage', menuLabel: 'Jump to Chainage (RAMFIND)', file: 'modules/15_UserHelpers.lsp', dialog: 'ram_find_chainage', group: 'align', glyph: 'find', desc: 'Zooms directly to any typed chainage (e.g., 1+250) on Plan, Profile, or nearest Cross-Section.' },
  { id: 'RAMPROF', cmd: 'RAMPROF', label: 'Ground Profile & View', menuLabel: 'Ground Profile & View (RAMPROF)', file: 'modules/08_ProfileDesign.lsp', dialog: 'ram_ground_profile', group: 'prof', glyph: 'profile', desc: 'Draws ground profile with multi-surface overlays (Offset from EG, Constant Level, Sta/Z CSV), gridlines, PVI tangents, 1:N GRAD band, RL band, and projected structures.', simAction: (s) => ({ next: { ...s, dirty: s.dirty.filter((d) => d !== 'groundProfile') }, log: '[RAM] Ground profile drawn with overlaid surfaces, PVI tangents & RL band.' }) },
  { id: 'RAMVA', cmd: 'RAMVA', label: 'Vertical Alignment', menuLabel: 'Vertical Alignment (RAMVA)', file: 'modules/09_VerticalAlign.lsp', dialog: 'ram_valign_designer', group: 'prof', glyph: 'valign', desc: 'Designs vertical PVIs & parabolic curves with direct Radius (R -> L), Grade (%) editor, and ±0.10 m quick level nudge; cascades dirty flags.', simAction: (s) => ({ next: { ...s, pvis: Math.max(s.pvis, 3), dirty: Array.from(new Set([...s.dirty, 'xsec', 'tables'])) }, log: '[RAM] Vertical alignment updated: 3 PVIs, PVI-2 crest K=216.9 (OK).' }) },
  { id: 'RAMPVIMOVE', cmd: 'RAMPVIMOVE', label: 'Live Move PVI', menuLabel: 'Live Move PVI (RAMPVIMOVE)', file: 'modules/09_VerticalAlign.lsp', group: 'prof', glyph: 'valign', desc: 'Pick near any PVI inside the Profile View and pick its new position; updates elevation, station, grades, bands, and cross-sections live.' },
  { id: 'RAMBAND', cmd: 'RAMBAND', label: 'Profile Data Bands', menuLabel: 'Profile Data Bands (RAMBAND)', file: 'modules/10_DataBands.lsp', dialog: 'ram_data_bands', group: 'prof', glyph: 'bands', desc: 'Configures profile data bands including Chainage, GL, DL, Cut/Fill, GRAD (1:N), Cant, and BG/MG Rail Level.' },
  { id: 'RAMTBL', cmd: 'RAMTBL', label: 'Tables & 21-Sheet Excel', menuLabel: 'Tables & 21-Sheet Excel (RAMTBL)', file: 'modules/11_TablesReports.lsp', dialog: 'ram_tables_export', group: 'prof', glyph: 'table', desc: 'Generates LT-safe CAD tables and exports XML-escaped 21-sheet Excel workbook (+Curve Data Table, Materials BOQ, Assemblies) + RFC-4180 CSVs.' },
  { id: 'RAMLBL', cmd: 'RAMLBL', label: 'Labels', menuLabel: 'Labels (RAMLBL)', file: 'modules/16_LabelManager.lsp', dialog: 'ram_label_manager', group: 'prof', glyph: 'label', desc: 'Unified Labels panel with automatic collision de-overlap for Points (P/E/N/Z/D + leader), Horizontal Alignment (Stations, TS/SC/CS/ST, Curve R/Ls, ROW), Profile (PVI, 1:N & %, High/Low, Structures), and Surface spot labels. Includes All / Print Minimal / Field Survey presets and Auto-Scale.', simAction: (s) => ({ next: s, log: `[RAM] Labels updated (collision de-overlap ON) -> Points: ${s.points || 0} | Alignment: ${s.elements > 0 ? 'Stations + Curves' : '0'} | Profile: ${s.pvis > 0 ? 'PVI + 1:N' : '0'} | Structs: ${s.structs || 0}.` }) },
  { id: 'RAMINFO', cmd: 'RAMINFO', label: 'Live Point Inquiry', menuLabel: 'Live Point Inquiry (RAMINFO)', file: 'modules/15_UserHelpers.lsp', group: 'prof', glyph: 'info', desc: 'Click in Plan View to inspect Chainage, L/R Offset, exact Ground Z (ram:srf-get-elev), Design Z, Gradient (1:N), Cant & nearest structure.' },
  { id: 'RAMXSEC', cmd: 'RAMXSEC', label: 'Cross-Sections', menuLabel: 'Cross-Sections & Layouts (RAMXSEC)', file: 'modules/12_CrossSectionSheets.lsp', dialog: 'ram_xsec_sheets', group: 'sheet', glyph: 'xsec', desc: 'Auto-ranged cross-sections with Schedule of Dimensions (SOD) clearance envelope, multi-assembly chainage ranges, cut/fill hatching, Prismoidal earthwork, and Materials BOQ (Ballast, Sub-ballast, Blanket, Drain Concrete, Sleepers, Rail).', simAction: (s) => ({ next: { ...s, xsec: Math.max(s.xsec, 57), dirty: s.dirty.filter((d) => d !== 'xsec') }, log: '[RAM] Generated 57 cross-sections (SOD envelope), Prismoidal volumes & Materials BOQ.' }) },
  { id: 'RAMSHEET', cmd: 'RAMSHEET', label: 'Plan & Profile Layouts', menuLabel: 'Plan & Profile Layouts (RAMSHEET)', file: 'modules/12_CrossSectionSheets.lsp', group: 'sheet', glyph: 'sheet', desc: 'Generates framed, rotated A1/A3 Plan & Profile layouts with Match Lines, North Arrow, Scale Bar, Title Block & Earthwork Summary box.' },
  { id: 'RAMXSHEET', cmd: 'RAMXSHEET', label: 'Cross-Section Layouts', menuLabel: 'Cross-Section Layouts (RAMXSHEET)', file: 'modules/12_CrossSectionSheets.lsp', group: 'sheet', glyph: 'xsheet', desc: 'Creates A1/A3 Cross-Section layouts synced directly to the model-space viewport grid.' },
  { id: 'RAMMASS', cmd: 'RAMMASS', label: 'Mass-Haul Diagram', menuLabel: 'Mass-Haul Diagram (RAMMASS)', file: 'modules/12_CrossSectionSheets.lsp', group: 'sheet', glyph: 'mass', desc: 'Draws cumulative Mass-Haul curve with Balance Line and Free-Haul / Overhaul summary box.' },
  { id: 'RAMPLOT', cmd: 'RAMPLOT', label: 'Batch Plot PDF Layouts', menuLabel: 'Batch Plot PDF (RAMPLOT)', file: 'modules/15_UserHelpers.lsp', group: 'sheet', glyph: 'pdf', desc: 'Exports all RAM_PP_* and RAM_XS_* layouts to paper-size-matched A1/A3 PDFs and writes RAM_Batch_Publish.dsd.' },
  { id: 'RAMLAY', cmd: 'RAMLAY', label: 'Layer Visibility Toggle', menuLabel: 'Layer Visibility Toggle (RAMLAY)', file: 'modules/15_UserHelpers.lsp', dialog: 'ram_layer_toggle', group: 'sheet', glyph: 'layers', desc: 'One-click LT-safe show/hide dialog for all 8 RAM layer groups.' },
  { id: 'RAMSTR', cmd: 'RAMSTR', label: 'Structures & Turnouts', menuLabel: 'Structures & Turnouts (RAMSTR)', file: 'modules/13_Structures.lsp', dialog: 'ram_structures', group: 'sheet', glyph: 'struct', desc: 'Inserts attributed Bridge, Culvert, Turnout (1:8.5 / 1:12, DG T/D, LH/RH, fouling point), Trap Switch (10%/20m earth trap), Static Switch (fixed frog), LC, and Station blocks.' },
  { id: 'RAMCROSSOVER', cmd: 'RAMCROSSOVER', label: 'Crossover Track-1/2', menuLabel: 'Crossover Track-1/2 (RAMCROSSOVER)', file: 'modules/13_Structures.lsp', group: 'align', glyph: 'track2', desc: 'Draws parametric S-curve crossover (1:8.5 or 1:12) connecting Track-1 & Track-2 at picked chainage using double-track spacing.', simAction: (s) => ({ next: s, log: '[RAM] Crossover 1:12 drawn between Track-1 and Track-2 (L=56.7m).' }) },
  { id: 'RAMPIMOVE', cmd: 'RAMPIMOVE', label: 'Live Move PI', menuLabel: 'Live Move PI (RAMPIMOVE)', file: 'modules/05_HorizontalAlign.lsp', group: 'align', glyph: 'geom', desc: 'Pick near any PI in Plan View and pick a new point; preserves Radius / Ls In / Ls Out / transition type and rebuilds alignment & dependent outputs.', simAction: (s) => ({ next: s, log: '[RAM] Moved PI and rebuilt alignment geometry & stations.' }) },
  { id: 'RAMLWR', cmd: 'RAMLWR', label: 'LWR & SEJ Plan', menuLabel: 'LWR & SEJ Plan (RAMLWR)', file: 'modules/18_BRTrackTools.lsp', group: 'align', glyph: 'halign', desc: 'Marks LWR Start/End boards, breathing lengths, curve exclusions (R<880m), LC/turnout conflicts, GIRJ/SEJ ref pillar check (R>=3500m), and exports LWR_Destressing_Schedule.csv.', simAction: (s) => ({ next: s, log: '[RAM] LWR/SEJ plan plotted & LWR_Destressing_Schedule.csv exported.' }) },
  { id: 'RAMSIGNS', cmd: 'RAMSIGNS', label: 'Track Signs & Boards', menuLabel: 'Track Signs & Boards (RAMSIGNS)', file: 'modules/18_BRTrackTools.lsp', group: 'align', glyph: 'label', desc: 'Places KM/HM posts, gradient posts (1 in N), curve boards, 10m curve reference posts, whistle boards (±300m LC), check rail/wide-gauge notes, and bridge guard rail callouts.', simAction: (s) => ({ next: s, log: '[RAM] Track signs, curve boards, 10m ref posts & whistle boards placed.' }) },
  { id: 'RAMVERSINE', cmd: 'RAMVERSINE', label: 'Versine & Field Stakes', menuLabel: 'Versine & Field Stakes (RAMVERSINE)', file: 'modules/18_BRTrackTools.lsp', group: 'prof', glyph: 'table', desc: 'Exports Versine_Table.csv (10m/20m chords) and Setting_Out_Field_Stakes.csv (50m straight / 10m curve+transition per BR Ch. 10.1.3).', simAction: (s) => ({ next: s, log: '[RAM] Exported Versine_Table.csv & Setting_Out_Field_Stakes.csv.' }) },
  { id: 'RAMGIBR', cmd: 'RAMGIBR', label: 'GIBR Form E-1606 Pack', menuLabel: 'GIBR Form E-1606 Pack (RAMGIBR)', file: 'modules/18_BRTrackTools.lsp', group: 'sheet', glyph: 'sheet', desc: 'Exports GIBR_Form_E1606_Summary.csv and Track_Geometry_Register_T11_1.csv pre-filled with BR Table 11.1 construction/operation tolerances.', simAction: (s) => ({ next: s, log: '[RAM] Exported GIBR Form E-1606 summary & Table 11.1 Geometry Register.' }) },
  { id: 'RAMCORR3D', cmd: 'RAMCORR3D', label: '3D Corridor Polylines', menuLabel: '3D Corridor Polylines (RAMCORR3D)', file: 'modules/18_BRTrackTools.lsp', group: 'prof', glyph: 'xsec', desc: 'Generates 4 true 3D polylines on RAM-CORR-3D: Left/Right Rails (with cant lift) and Left/Right Formation Edges.', simAction: (s) => ({ next: s, log: '[RAM] Generated 4 true 3D Corridor polylines (L/R Rail & Formation).' }) },
  { id: 'RAMDRAIN', cmd: 'RAMDRAIN', label: 'Drainage & Sub-Grade Check', menuLabel: 'Drainage & Sub-Grade Check (RAMDRAIN)', file: 'modules/18_BRTrackTools.lsp', group: 'surv', glyph: 'spot', desc: 'Checks longitudinal 1:500 (0.20%) side-drain slope, culvert invert cover (<1.5m warning), and estimates sub-ballast (450mm) & blanket (300mm) volumes.', simAction: (s) => ({ next: s, log: '[RAM] Checked 1:500 drainage slope, culvert cover & sub-ballast/blanket volumes.' }) },
  { id: 'RAMNOTES', cmd: 'RAMNOTES', label: 'Bilingual BR Notes Box', menuLabel: 'Bilingual BR Notes Box (RAMNOTES)', file: 'modules/18_BRTrackTools.lsp', group: 'sheet', glyph: 'table', desc: 'Places a standard English & Bengali railway drawing notes box including the typical-values disclaimer.', simAction: (s) => ({ next: s, log: '[RAM] Placed bilingual Standard Railway Notes Box.' }) },
  { id: 'RAMTEST', cmd: 'RAMTEST', label: 'In-CAD Smoke Test', menuLabel: 'In-CAD Smoke Test (RAMTEST)', file: 'modules/18_BRTrackTools.lsp', group: 'tools', glyph: 'valid', desc: 'Runs automated in-CAD checks for state, layer creation, BR Eq. 4.2/4.4/6.1/6.4, DG MG cant, versine & rail join types.', simAction: (s) => ({ next: s, log: '[RAM] Smoke Test: 9 PASS / 0 FAIL.' }) },
  { id: 'RAMLANDXML', cmd: 'RAMLANDXML', label: 'Export LandXML 1.2', menuLabel: 'Export LandXML 1.2', file: 'core/RAM_Exchange.lsp', group: 'tools', glyph: 'xmlout', desc: 'Exports deduplicated TIN <Pnts>/<Faces>, real <Line>/<Spiral>/<Curve> geometry, and <Profile> PVIs.' },
  { id: 'RAMXMLIN', cmd: 'RAMXMLIN', label: 'Import LandXML 1.2', menuLabel: 'Import LandXML 1.2', file: 'core/RAM_Exchange.lsp', group: 'tools', glyph: 'xmlin', desc: 'Imports <P> points, <CoordGeom> horizontal segments, and <PVI>/<ParaCurve> grades.' },
  { id: 'RAMKML', cmd: 'RAMKML', label: 'Export Google Earth KML', menuLabel: 'Export Google Earth KML', file: 'core/RAM_Exchange.lsp', group: 'tools', glyph: 'kml', desc: 'Exports centerline & structure pins using BTM (Everest 1830), WGS84 UTM inverse projection, or local offset fallback.' },
  { id: 'RAMDEMO', cmd: 'RAMDEMO', label: 'Load Demo Project', menuLabel: 'Load Demo Project', file: 'modules/14_DemoLoader.lsp', group: 'tools', glyph: 'demo', desc: 'Loads instant sample corridor: 25 pts, TIN, 4 PIs (asymmetric cubic), 3 PVIs, and 3 structures.', simAction: (s) => ({ next: { points: 25, tin: 34, elements: 7, pvis: 3, structs: 3, xsec: 57, dirty: [], autoSync: s.autoSync, menuLoaded: true }, log: '[RAM] Demo corridor loaded: 25 pts, 34 TIN tris, 4 PIs, 3 PVIs, 3 structs, 57 xsec.' }) },
  { id: 'RAMAUTO', cmd: 'RAMAUTO', label: 'Auto-Sync: ON/OFF', menuLabel: 'Auto-Sync Mode (AUTO/MANUAL)', file: 'core/RAM_DynamicUpdate.lsp', group: 'tools', glyph: 'rebuild', desc: 'Toggles live dynamic cascade (AUTO) vs batched dirty flags (MANUAL). When AUTO is ON, every point, surface, PI, PVI, structure, assembly, or grip-edit automatically updates downstream layers, Track-2, Curve Table, Cant Diagram, XSec Grid, Mass-Haul, BOQ & active labels.', simAction: (s) => { const nxt = !s.autoSync; return { next: { ...s, autoSync: nxt, dirty: nxt ? [] : s.dirty }, log: `[RAM] Dynamic Auto-Sync Mode: ${nxt ? 'AUTO (live cascade ON)' : 'MANUAL (batch dirty flags)'}.` }; } },
  { id: 'RAMSYNC', cmd: 'RAMSYNC', label: 'Sync Pending', menuLabel: 'Sync Pending Updates', file: 'core/RAM_DynamicUpdate.lsp', group: 'tools', glyph: 'rebuild', desc: 'Smart incremental topological rebuild: syncs ONLY dirty modules, anchored tables/diagrams, structures & active labels inside 1-step Undo.', simAction: (s) => ({ next: { ...s, dirty: [] }, log: s.dirty.length ? `[RAM AUTO-SYNC] Synced pending: ${s.dirty.join(' ')} (1-step Undo ready).` : '[RAM] All dynamic modules are already up to date.' }) },
  { id: 'RAMBUILD', cmd: 'RAMBUILD', label: 'Rebuild All', menuLabel: 'Rebuild All', file: 'core/RAM_DynamicUpdate.lsp', group: 'tools', glyph: 'rebuild', desc: 'Creates .ram.bak auto-backup, rebuilds all dynamic layers + anchored tables/diagrams/labels, and reattaches live reactors inside 1-step Undo.', simAction: (s) => ({ next: { ...s, dirty: [] }, log: '[RAM] Backup saved (.ram.bak). Full project rebuilt & reactors attached (1-step Undo ready).' }) },
  { id: 'RAMREFRESH', cmd: 'RAMREFRESH', label: 'Refresh Selected Object', menuLabel: 'Refresh Selected Object', file: 'core/RAM_DynamicUpdate.lsp', group: 'tools', glyph: 'rebuild', desc: 'Refreshes the selected dynamic RAM layer (Surface, Alignment, Curve Table, Cant, Profile, XSec, BOQ, Mass-Haul, Structures, or Labels).', simAction: (s) => ({ next: s, log: '[RAM] Selected dynamic object layer refreshed (1-step Undo ready).' }) },
  { id: 'RAMUPDALIGN', cmd: 'RAMUPDALIGN', label: 'Update Alignment', menuLabel: 'Update Alignment', file: 'core/RAM_DynamicUpdate.lsp', group: 'align', glyph: 'halign', desc: 'Rebuilds horizontal alignment elements, chainage ticks, cant & Track-2 centerline.', simAction: (s) => ({ next: { ...s, dirty: s.dirty.filter((d) => d !== 'halign') }, log: '[RAM] Horizontal alignment, chainage & cant updated.' }) },
  { id: 'RAMUPDPROF', cmd: 'RAMUPDPROF', label: 'Update Profile', menuLabel: 'Update Profile', file: 'core/RAM_DynamicUpdate.lsp', group: 'prof', glyph: 'profile', desc: 'Rebuilds ground profile, vertical curves, RL & profile data bands.', simAction: (s) => ({ next: { ...s, dirty: s.dirty.filter((d) => d !== 'groundProfile') }, log: '[RAM] Ground profile, vertical curves & data bands updated.' }) },
  { id: 'RAMLBLPT', cmd: 'RAMLBLPT', label: 'Apply Point Labels', menuLabel: 'Apply Point Labels (RAMLBLPT)', file: 'modules/16_LabelManager.lsp', group: 'surv', glyph: 'points', desc: 'Draws labels (P/E/N/Z/D + leader tick) for all survey points.', simAction: (s) => ({ next: s, log: `[RAM] Point labels updated: ${s.points} points.` }) },
  { id: 'RAMLBLAL', cmd: 'RAMLBLAL', label: 'Apply Alignment Labels', menuLabel: 'Apply Alignment Labels (RAMLBLAL)', file: 'modules/16_LabelManager.lsp', group: 'align', glyph: 'label', desc: 'Draws stations, TS/SC/CS/ST transition points, Curve R/Ls & optional ROW callouts.', simAction: (s) => ({ next: s, log: `[RAM] Alignment labels updated (${s.elements} elements).` }) },
  { id: 'RAMLBLPR', cmd: 'RAMLBLPR', label: 'Apply Profile Labels', menuLabel: 'Apply Profile Labels (RAMLBLPR)', file: 'modules/16_LabelManager.lsp', group: 'prof', glyph: 'valign', desc: 'Draws PVI station/elevation/L, grade (1:N & %), high/low crest-sag & structure labels.', simAction: (s) => ({ next: s, log: `[RAM] Profile labels updated (${s.pvis} PVIs).` }) },
  { id: 'RAMLBLCLR', cmd: 'RAMLBLCLR', label: 'Clear RAM Labels', menuLabel: 'Clear RAM Labels (RAMLBLCLR)', file: 'modules/16_LabelManager.lsp', group: 'sheet', glyph: 'layers', desc: 'Clears Point, Alignment, and Surface label layers cleanly (1-step Undo safe).', simAction: (s) => ({ next: s, log: '[RAM] Cleared Point, Alignment & Surface label layers.' }) },
  { id: 'RAMVALID', cmd: 'RAMVALID', label: 'Run Validation', menuLabel: 'Run Validation', file: 'core/RAM_Validation.lsp', group: 'tools', glyph: 'valid', desc: 'Checks duplicates, TIN, overlaps, reverse-curve straight, cant/Vmax, ruling grad, grade comp, K-value & structure conflicts with Fix hints.', simAction: (s) => ({ next: s, log: s.points === 0 ? '[WARN] Survey Points: No survey points imported yet. Fix: Run RAMIMP or RAMDEMO.' : '[OK] Vertical K=216.9 >= 120.0 | [OK] Grade 0.46% <= 0.67% | [INFO] BR-01 @ 0+660 inside PVI-2.' }) },
  { id: 'RAMBRCHECK', cmd: 'RAMBRCHECK', label: 'BR Track Compliance', menuLabel: 'BR Track Compliance (RAMBRCHECK)', file: 'core/RAM_Validation.lsp', group: 'tools', glyph: 'valid', desc: 'Prints Bangladesh Railway (BRWWM/BRLWRM) compliance report: min radius, LWR/SWR/Fish-Plated system, Eq. 4.4 transition, Dual-Gauge cant & LWR vertical curves.', simAction: (s) => ({ next: s, log: '[BR] Checked curves vs BRWWM/BRLWRM: R>=175m(BG)/110m(MG), DG Ca<=145mm, Eq.4.4 Ls, LWR R>=880m, LC ±6m joint-free.' }) },
  { id: 'RAMHELP', cmd: 'RAMHELP', label: 'Quick Help', menuLabel: 'Quick Help (RAMHELP)', file: 'modules/15_UserHelpers.lsp', dialog: 'ram_quick_help', group: 'proj', glyph: 'help', desc: 'Opens the built-in workflow guide and productivity shortcut cheat-sheet.' },
  { id: 'RAMMENU', cmd: 'RAMMENU', label: 'Reload CAD Tools Menu', menuLabel: 'Reload CAD Tools Menu/Ribbon', file: 'RAM_Loader.lsp', group: 'tools', glyph: 'menu', desc: 'Reloads CAD_Tools_RAM.cuix (with RAM_Menu.mnu fallback), ensures MENUBAR=1 & opens Ribbon.', simAction: (s) => ({ next: { ...s, menuLoaded: true }, log: "[RAM] 'CAD Tools' Menu Bar & Ribbon Tab reloaded (CADTOOLS_RAM)." }) },
];

// 9 grouped, compact 3-row Ribbon Panels matching tools/build_cuix.mjs (max 2 columns each)
const RIBBON_PANELS: RibbonPanelDef[] = [
  {
    id: 'file',
    title: 'File',
    large: ['RAM'],
    rows: [
      ['RAMPROJ', 'RAMAUTO'],
      ['RAMDEMO', 'RAMSYNC'],
      ['RAMHELP', 'RAMBUILD'],
    ],
  },
  {
    id: 'exch',
    title: 'Data & QA',
    large: [],
    rows: [
      ['RAMLANDXML', 'RAMVALID'],
      ['RAMXMLIN', 'RAMTEST'],
      ['RAMKML', 'RAMMENU'],
    ],
  },
  {
    id: 'point',
    title: 'Points',
    large: ['RAMPTS'],
    rows: [
      ['RAMIMP'],
      ['RAMEDITPT'],
      ['RAMGRP'],
    ],
  },
  {
    id: 'surf',
    title: 'Surface',
    large: ['RAMSRF'],
    rows: [
      ['RAMSRFMGR'],
      ['RAMSPOT'],
      ['RAMDRAIN'],
    ],
  },
  {
    id: 'align',
    title: 'Alignment',
    large: ['RAMHA'],
    rows: [
      ['RAMALNMGR', 'RAMCURVETBL'],
      ['RAMGEO', 'RAMTRACK2'],
      ['RAMPIMOVE', 'RAMSTAEQ'],
    ],
  },
  {
    id: 'track',
    title: 'Track & BR',
    large: ['RAMSTR'],
    rows: [
      ['RAMCANT', 'RAMLWR'],
      ['RAMCANTDIAG', 'RAMSIGNS'],
      ['RAMCROSSOVER', 'RAMBRCHECK'],
    ],
  },
  {
    id: 'prof',
    title: 'Profile',
    large: ['RAMPROF'],
    rows: [
      ['RAMVA', 'RAMMASS'],
      ['RAMPVIMOVE', 'RAMCORR3D'],
      ['RAMBAND', 'RAMVERSINE'],
    ],
  },
  {
    id: 'sec',
    title: 'Sections',
    large: [],
    rows: [
      ['RAMXSEC', 'RAMGIBR'],
      ['RAMSHEET', 'RAMNOTES'],
      ['RAMXSHEET', 'RAMPLOT'],
    ],
  },
  {
    id: 'label',
    title: 'Labels',
    large: ['RAMLBL', 'RAMTBL'],
    rows: [
      ['RAMFIND'],
      ['RAMINFO'],
      ['RAMLAY'],
    ],
  },
];

const RIBBON_BUTTON_COUNT = RIBBON_PANELS.reduce(
  (sum, p) => sum + p.large.length + p.rows.reduce((rs, r) => rs + r.length, 0),
  0
);

interface MenuGroupDef {
  id: string;
  title: string;
  icon: CadGlyph;
  items: (string | '---')[];
}

const MENU_GROUPS: MenuGroupDef[] = [
  {
    id: 'file',
    title: 'File',
    icon: 'project',
    items: ['RAM', 'RAMPROJ', '---', 'RAMLANDXML', 'RAMXMLIN', 'RAMKML', '---', 'RAMDEMO', 'RAMAUTO', 'RAMSYNC', 'RAMREFRESH', 'RAMBUILD', 'RAMVALID', 'RAMBRCHECK', 'RAMTEST', '---', 'RAMHELP', 'RAMMENU'],
  },
  {
    id: 'point',
    title: 'Points',
    icon: 'points',
    items: ['RAMPTS', 'RAMIMP', 'RAMEDITPT', 'RAMGRP'],
  },
  {
    id: 'surf',
    title: 'Surface',
    icon: 'tin',
    items: ['RAMSRF', 'RAMSRFMGR', 'RAMSPOT', 'RAMDRAIN'],
  },
  {
    id: 'align',
    title: 'Alignment',
    icon: 'halign',
    items: ['RAMHA', 'RAMALNMGR', 'RAMCURVETBL', 'RAMGEO', 'RAMPIMOVE', 'RAMTRACK2', 'RAMCROSSOVER', 'RAMSTAEQ', '---', 'RAMCANT', 'RAMCANTDIAG', 'RAMSTR', 'RAMLWR', 'RAMSIGNS', '---', 'RAMUPDALIGN'],
  },
  {
    id: 'prof',
    title: 'Profile',
    icon: 'profile',
    items: ['RAMPROF', 'RAMVA', 'RAMPVIMOVE', 'RAMBAND', 'RAMMASS', 'RAMCORR3D', 'RAMVERSINE', '---', 'RAMUPDPROF'],
  },
  {
    id: 'sec',
    title: 'Sections',
    icon: 'xsec',
    items: ['RAMXSEC', 'RAMSHEET', 'RAMXSHEET', 'RAMGIBR', 'RAMNOTES', 'RAMPLOT'],
  },
  {
    id: 'label',
    title: 'Labels',
    icon: 'label',
    items: ['RAMLBL', '---', 'RAMLBLPT', 'RAMLBLAL', 'RAMLBLPR', 'RAMLBLCLR', '---', 'RAMTBL', '---', 'RAMFIND', 'RAMINFO', 'RAMLAY'],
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
  const menuContainerRef = useRef<HTMLDivElement | null>(null);
  const [menuOpen, setMenuOpen] = useState(false);
  const [activeMenuGrp, setActiveMenuGrp] = useState<string>('file');
  const [searchQuery, setSearchQuery] = useState('');
  const [labelPreset, setLabelPreset] = useState<'ALL' | 'PRINT' | 'SURVEY'>('ALL');
  const [sim, setSim] = useState<SimState>(INITIAL_STATE);
  const [selectedCmd, setSelectedCmd] = useState<CmdDef>(cmdMap.get('RAMLBL')!);
  const [cmdInput, setCmdInput] = useState('');
  const [logs, setLogs] = useState<string[]>([
    'Alignment Master v1.0 loaded successfully. Developer: Mosaddaq',
    `Menu/Tab  : CAD Tools (${MENU_GROUPS.length} drop-down menus, ${COMMANDS.length} commands / ${RIBBON_BUTTON_COUNT} Ribbon buttons)`,
    'Tip: Use Search or click "CAD Tools" (Esc to close, ↑/↓ arrows to switch groups).',
  ]);

  useEffect(() => {
    if (!menuOpen) return;
    const handleOutside = (e: MouseEvent) => {
      if (menuContainerRef.current && !menuContainerRef.current.contains(e.target as Node)) {
        setMenuOpen(false);
      }
    };
    const handleKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        setMenuOpen(false);
      } else if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
        e.preventDefault();
        const idx = MENU_GROUPS.findIndex((g) => g.id === activeMenuGrp);
        const delta = e.key === 'ArrowDown' ? 1 : -1;
        const nextIdx = (idx + delta + MENU_GROUPS.length) % MENU_GROUPS.length;
        setActiveMenuGrp(MENU_GROUPS[nextIdx].id);
      }
    };
    document.addEventListener('mousedown', handleOutside);
    document.addEventListener('keydown', handleKey);
    return () => {
      document.removeEventListener('mousedown', handleOutside);
      document.removeEventListener('keydown', handleKey);
    };
  }, [menuOpen, activeMenuGrp]);

  const searchResults = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    if (!q) return [];
    return COMMANDS.filter(
      (c) =>
        c.cmd.toLowerCase().includes(q) ||
        c.label.toLowerCase().includes(q) ||
        c.desc.toLowerCase().includes(q)
    ).slice(0, 8);
  }, [searchQuery]);

  const workflowSteps = useMemo(
    () => [
      { key: 'pts', label: '1. Points', cmd: 'RAMIMP', done: sim.points > 0 },
      { key: 'tin', label: '2. Surface', cmd: 'RAMSRF', done: sim.tin > 0 },
      { key: 'hal', label: '3. Alignment', cmd: 'RAMHA', done: sim.elements > 0 },
      { key: 'pvi', label: '4. Profile', cmd: 'RAMVA', done: sim.pvis > 0 },
      { key: 'xsc', label: '5. Sections', cmd: 'RAMXSEC', done: sim.xsec > 0 },
      { key: 'lbl', label: '6. Labels/PDF', cmd: 'RAMLBL', done: sim.xsec > 0 && sim.dirty.length === 0 },
    ],
    [sim]
  );

  const nextStep = useMemo(() => {
    if (sim.points === 0) return { text: 'Step 1: Import Survey Points (CSV) or click Load Demo.', cmd: 'RAMIMP' };
    if (sim.tin === 0) return { text: 'Step 2: Points ready → Next: Build TIN Surface (RAMSRF).', cmd: 'RAMSRF' };
    if (sim.elements === 0) return { text: 'Step 3: Surface ready → Next: Create Horizontal Alignment (RAMHA).', cmd: 'RAMHA' };
    if (sim.pvis === 0) return { text: 'Step 4: Profile ready → Next: Design Vertical PVIs (RAMVA).', cmd: 'RAMVA' };
    if (sim.xsec === 0) return { text: 'Step 5: Profile designed → Next: Generate Cross-Sections (RAMXSEC).', cmd: 'RAMXSEC' };
    if (sim.dirty.length > 0) return { text: 'Pending edits detected → Next: Click Rebuild All to sync drawings.', cmd: 'RAMBUILD' };
    return { text: 'Project ready → Next: Labels, Validate, 21-Sheet Excel, or Batch PDF.', cmd: 'RAMVALID' };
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
      if (
        res.next.autoSync &&
        res.next.dirty.length > 0 &&
        !['RAMAUTO', 'RAMSYNC', 'RAMBUILD'].includes(def.id)
      ) {
        const synced = res.next.dirty.join(', ');
        setSim({ ...res.next, dirty: [] });
        setLogs((prev) => [
          ...prev.slice(-6),
          `Command: ${def.cmd}`,
          res.log,
          `[RAM AUTO-SYNC] Updated downstream (${synced}) + tables/labels (1-step Undo ready).`,
        ]);
      } else {
        setSim(res.next);
        setLogs((prev) => [...prev.slice(-7), `Command: ${def.cmd}`, res.log]);
      }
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
            CADTOOLS_RAM · {COMMANDS.length} Menu / {RIBBON_BUTTON_COUNT} Ribbon
          </span>
        </div>

        <div ref={menuContainerRef}>
          {/* Classic Menu Bar + Quick Command Search */}
          <div className="relative h-8 px-2 bg-[#f3f4f6] border-b border-slate-300 flex items-center justify-between gap-2 text-[11px] text-slate-800 select-none">
            <div className="flex items-center gap-0.5 overflow-x-auto">
              {['File', 'Edit', 'View', 'Insert', 'Format', 'Tools', 'Draw', 'Dimension', 'Modify', 'Window'].map((item) => (
                <span key={item} className="px-2 py-1 text-slate-600 whitespace-nowrap hidden sm:inline">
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
              <span className="px-2 py-1 text-slate-600 whitespace-nowrap hidden sm:inline">Help</span>
            </div>

            {/* Instant Command Search Box */}
            <div className="relative shrink-0 w-44 sm:w-56">
              <Search className="w-3.5 h-3.5 text-slate-400 absolute left-2 top-1/2 -translate-y-1/2 pointer-events-none" />
              <input
                type="text"
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                onKeyDown={(e) => {
                  if (e.key === 'Escape') setSearchQuery('');
                  if (e.key === 'Enter' && searchResults.length > 0) {
                    runCommand(searchResults[0].id);
                    setSearchQuery('');
                  }
                }}
                placeholder={`Search ${COMMANDS.length} commands...`}
                className="w-full h-6 pl-7 pr-6 bg-white border border-slate-300 rounded text-[11px] text-slate-800 focus:outline-none focus:border-[#0078d4]"
              />
              {searchQuery && (
                <button
                  type="button"
                  onClick={() => setSearchQuery('')}
                  className="absolute right-1.5 top-1/2 -translate-y-1/2 text-slate-400 hover:text-slate-700 cursor-pointer"
                  aria-label="Clear search"
                >
                  <X className="w-3 h-3" />
                </button>
              )}
              {searchQuery.trim() && (
                <div className="absolute right-0 top-7 w-72 bg-white border border-slate-400 shadow-xl rounded-sm py-1 z-40">
                  {searchResults.length === 0 ? (
                    <div className="px-3 py-2 text-[11px] text-slate-500">No matching command found.</div>
                  ) : (
                    searchResults.map((c) => (
                      <button
                        key={c.id}
                        type="button"
                        onClick={() => {
                          runCommand(c.id);
                          setSearchQuery('');
                        }}
                        className="w-full px-2.5 py-1.5 flex items-center gap-2 text-left hover:bg-[#cce4f7] cursor-pointer"
                      >
                        <CadIcon glyph={c.glyph} size={16} />
                        <span className="flex-1 truncate text-[11px] text-slate-900">{c.label}</span>
                        <span className="font-mono text-[10px] text-slate-500 shrink-0">{c.cmd}</span>
                      </button>
                    ))
                  )}
                </div>
              )}
            </div>
          </div>

          {/* Grouped Cascading Pull-Down Menu Overlay (7 Drop-Down Menus) */}
          {menuOpen && (
            <div className="relative z-30">
              <div className="absolute left-2 sm:left-32 top-0 flex flex-col sm:flex-row items-start max-w-[calc(100%-1rem)] text-[11px] text-slate-900">
                {/* Root 7 Groups */}
                <div className="w-56 bg-[#f9fafb] border border-slate-400 shadow-xl py-1">
                  {MENU_GROUPS.map((grp) => {
                    const active = activeMenuGrp === grp.id;
                    const count = grp.items.filter((x) => x !== '---').length;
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
                        <span className="text-[10px] font-mono text-slate-500">{count}</span>
                        <ChevronRight className="w-3.5 h-3.5 text-slate-500 shrink-0" />
                      </button>
                    );
                  })}
                  <div className="mt-1 px-2.5 pt-1 border-t border-slate-200 text-[9.5px] text-slate-500">
                    Tip: ↑/↓ switch · Esc close
                  </div>
                </div>

                {/* Active Group Fly-out Sub-Menu */}
                {(() => {
                  const grp = MENU_GROUPS.find((g) => g.id === activeMenuGrp) || MENU_GROUPS[0];
                  return (
                    <div className="w-80 bg-[#f9fafb] border border-slate-400 sm:border-l-0 shadow-xl py-1">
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
        </div>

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
              const colCount = panel.rows.length > 0 ? Math.max(...panel.rows.map((r) => r.length)) : 0;
              const rowCount = panel.rows.length;
              const gridColsClass =
                colCount >= 4
                  ? 'grid-cols-4'
                  : colCount === 3
                  ? 'grid-cols-3'
                  : colCount === 2
                  ? 'grid-cols-2'
                  : 'grid-cols-1';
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
                        {/* Subtle vertical separator only when both Large buttons and Small grid exist */}
                        {panel.large.length > 0 && (
                          <div className="w-px h-[74px] bg-slate-200 self-center mx-0.5 shrink-0" />
                        )}

                        {/* Strictly Aligned 3-Row × N-Column Grid (column-major, mirroring CUIX RibbonRowPanels) */}
                        <div
                          className={`grid grid-flow-col grid-rows-3 ${gridColsClass} gap-x-1 gap-y-[2px] h-[82px] items-center`}
                        >
                          {Array.from({ length: colCount }, (_, cIdx) =>
                            Array.from({ length: rowCount }, (_, rIdx) => {
                              const id = panel.rows[rIdx]?.[cIdx];
                              if (!id) return <div key={`empty-${cIdx}-${rIdx}`} className="h-[26px]" />;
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
              <span>Alignment Master v1.0 - Developer: Mosaddaq</span>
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
                  Dynamic: {sim.autoSync ? 'AUTO' : 'MANUAL'}  |  {sim.dirty.length > 0 ? `Pending Update: ${sim.dirty.join(' ')}` : 'All modules up to date.'}
                </div>
                <div className="mt-1.5 grid grid-cols-3 sm:grid-cols-6 gap-1">
                  {workflowSteps.map((st) => (
                    <button
                      key={st.key}
                      type="button"
                      onClick={() => runCommand(st.cmd)}
                      className={`px-1.5 py-1 rounded border text-[10px] font-medium flex items-center justify-center gap-1 cursor-pointer transition-colors ${
                        st.done
                          ? 'bg-emerald-50 border-emerald-300 text-emerald-800'
                          : 'bg-white border-slate-300 text-slate-600 hover:border-[#0078d4] hover:text-[#005a9e]'
                      }`}
                    >
                      <CheckCircle2 className={`w-3 h-3 shrink-0 ${st.done ? 'text-emerald-600' : 'text-slate-300'}`} />
                      <span className="truncate">{st.label}</span>
                    </button>
                  ))}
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

              {/* Unified 7 Groups mirroring RAM_Main.dcl */}
              <div className="grid grid-cols-1 md:grid-cols-2 gap-2.5">
                <div className="space-y-2">
                  {[
                    { title: 'File', ids: ['RAMPROJ'] },
                    { title: 'Points', ids: ['RAMIMP', 'RAMGRP'] },
                    { title: 'Surface', ids: ['RAMSRF'] },
                    { title: 'Alignment', ids: ['RAMHA', 'RAMGEO', 'RAMCANT', 'RAMSTR'] },
                  ].map((box) => (
                    <fieldset key={box.title} className="border border-slate-300 rounded p-1.5 space-y-1">
                      <legend className="px-1 text-[10.5px] font-semibold text-slate-700">{box.title}</legend>
                      {box.ids.map((id) => {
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
                            <span className="truncate flex-1">{c.label}</span>
                            <span className="font-mono text-[9.5px] text-slate-500">{c.cmd}</span>
                          </button>
                        );
                      })}
                    </fieldset>
                  ))}
                </div>

                <div className="space-y-2">
                  {[
                    { title: 'Profile', ids: ['RAMPROF', 'RAMVA', 'RAMBAND'] },
                    { title: 'Sections', ids: ['RAMXSEC'] },
                    { title: 'Labels', ids: ['RAMLBL', 'RAMTBL'] },
                  ].map((box) => (
                    <fieldset key={box.title} className="border border-slate-300 rounded p-1.5 space-y-1">
                      <legend className="px-1 text-[10.5px] font-semibold text-slate-700">{box.title}</legend>
                      {box.ids.map((id) => {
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
                            <span className="truncate flex-1">{c.label}</span>
                            <span className="font-mono text-[9.5px] text-slate-500">{c.cmd}</span>
                          </button>
                        );
                      })}
                    </fieldset>
                  ))}
                </div>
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
                  {['RAMAUTO', 'RAMSYNC', 'RAMREFRESH', 'RAMUPDALIGN', 'RAMUPDPROF', 'RAMBUILD', 'RAMVALID'].map((id) => {
                    const c = cmdMap.get(id)!;
                    const isAutoOn = id === 'RAMAUTO' && sim.autoSync;
                    return (
                      <button
                        key={id}
                        type="button"
                        onClick={() => runCommand(id)}
                        className={`px-2 py-1 text-[11px] border rounded-[2px] hover:bg-white flex items-center gap-1.5 cursor-pointer ${
                          isAutoOn
                            ? 'bg-emerald-100 border-emerald-600 text-emerald-900 font-semibold'
                            : selectedCmd.id === id
                              ? 'bg-[#cce4f7] border-[#0078d4] font-semibold'
                              : 'bg-[#e9e9e9] border-slate-400'
                        }`}
                      >
                        <CadIcon glyph={c.glyph} size={15} />
                        <span>{id === 'RAMAUTO' ? `Auto-Sync: ${sim.autoSync ? 'AUTO' : 'MANUAL'}` : c.label}</span>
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

            {/* Quick Presets Preview when Labels (RAMLBL) is active */}
            {selectedCmd.id === 'RAMLBL' && (
              <div className="rounded border border-slate-700 bg-slate-800/80 p-2.5 space-y-2">
                <div className="text-[10px] font-semibold uppercase tracking-wider text-sky-300">
                  1-Click Label Presets (RAM_Labels.dcl)
                </div>
                <div className="grid grid-cols-2 gap-1.5">
                  {(
                    [
                      ['ALL', 'All Labels'],
                      ['PRINT', 'Print Minimal'],
                      ['SURVEY', 'Field Survey'],
                    ] as const
                  ).map(([mode, lbl]) => (
                    <button
                      key={mode}
                      type="button"
                      onClick={() => {
                        setLabelPreset(mode);
                        setLogs((prev) => [
                          ...prev.slice(-7),
                          `[RAM] Label Preset -> ${lbl} applied.`,
                        ]);
                      }}
                      className={`px-2 py-1 rounded text-[11px] border cursor-pointer transition-colors ${
                        labelPreset === mode
                          ? 'bg-[#0078d4] border-sky-400 text-white font-semibold'
                          : 'bg-slate-900 border-slate-600 text-slate-200 hover:bg-slate-700'
                      }`}
                    >
                      {lbl}
                    </button>
                  ))}
                  <button
                    type="button"
                    onClick={() =>
                      setLogs((prev) => [
                        ...prev.slice(-7),
                        '[RAM] Label Auto-Scale -> 1:1000 => 1.6mm text, 50m step.',
                      ])
                    }
                    className="px-2 py-1 rounded text-[11px] border bg-emerald-900/60 border-emerald-600 text-emerald-200 hover:bg-emerald-800/80 cursor-pointer"
                  >
                    Auto-Scale
                  </button>
                </div>
              </div>
            )}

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

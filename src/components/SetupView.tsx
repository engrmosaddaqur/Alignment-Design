import React from 'react';
import { Code2, Download, FolderCheck, Play } from 'lucide-react';

interface SetupViewProps {
  onDownloadZip: () => void;
  onOpenFile: (relPath: string) => void;
}

const COMMANDS = [
  ['RAM', 'Open Main Control Panel (v1.0 Universal UI)', 'RAM_Loader.lsp'],
  ['RAMPROJ', '01 Project (Scale, Gauge, Criteria, Title Block, BTM/UTM Georef)', 'modules/01_ProjectManager.lsp'],
  ['RAMIMP', '02 Survey Point Import (Duplicate-Safe PENZD CSV / TXT)', 'modules/02_SurveyPoints.lsp'],
  ['RAMPTS', '02 Survey Points (Find / Pick & Edit)', 'modules/02_SurveyPoints.lsp'],
  ['RAMEDITPT', 'Pick & edit nearest survey point Z / Description directly', 'modules/02_SurveyPoints.lsp'],
  ['RAMGRP', '03 Point Groups', 'modules/03_PointGroups.lsp'],
  ['RAMSRF', '04 TIN Surface, Multi-Pass Breaklines, Spatial Grid & Contours', 'modules/04_SurfaceManager.lsp'],
  ['RAMSRFMGR', '17 Multi-Surface (EG, Sub-Grade, Proposed FG)', 'modules/17_MultiManager.lsp'],
  ['RAMSPOT', '04 Spot Elevation & Terrain Slope Grid Labels on TIN Surface', 'modules/04_SurfaceManager.lsp'],
  ['RAMHA', '05 Horizontal Alignment (Clothoid / Cubic Transitions, Guided PI Pick)', 'modules/05_HorizontalAlign.lsp'],
  ['RAMALNMGR', '17 Multi-Alignment (Main Line, Loop, Siding, Yard)', 'modules/17_MultiManager.lsp'],
  ['RAMCURVETBL', '05 Place Curve Data Table (LH/RH, R & Deg, Ls1/Lc/Ls2)', 'modules/05_HorizontalAlign.lsp'],
  ['RAMPIMOVE', '05 Interactive live PI pick-and-move in Plan View', 'modules/05_HorizontalAlign.lsp'],
  ['RAMTRACK2', '05 Parallel Second-Line Track Centerline (Auto-Updates)', 'modules/05_HorizontalAlign.lsp'],
  ['RAMSTAEQ', '05 Add Realignment Station Equation (Back = Ahead)', 'modules/05_HorizontalAlign.lsp'],
  ['RAMGEO', '06 Geometry Editor (Ls In/Out, Insert/Move/Delete PI)', 'modules/06_GeometryEditor.lsp'],
  ['RAMCANT', '07 Chainage, Cant, Gauge Widening & ROW Offset', 'modules/07_ChainageCant.lsp'],
  ['RAMCANTDIAG', 'Draw Cant Runoff Diagram in AutoCAD Model Space', 'modules/07_ChainageCant.lsp'],
  ['RAMPROF', '08 Ground Profile (Grid, Elev Labels, PVI Tangents, 1:N GRAD, RL)', 'modules/08_ProfileDesign.lsp'],
  ['RAMVA', '09 Vertical Alignment Designer (PVI / Pick on Profile)', 'modules/09_VerticalAlign.lsp'],
  ['RAMPVIMOVE', '09 Interactive live PVI pick-and-move in Profile View', 'modules/09_VerticalAlign.lsp'],
  ['RAMBAND', '10 Profile Data Bands (BG/MG Rail Level, Undo-Safe)', 'modules/10_DataBands.lsp'],
  ['RAMTBL', '11 Engineering Tables, 21-Sheet Excel, LandXML & KML', 'modules/11_TablesReports.lsp'],
  ['RAMXSEC', '12 Cross-Sections (Auto-Range, Hatch, Ballast, Prismoidal)', 'modules/12_CrossSectionSheets.lsp'],
  ['RAMSHEET', 'Framed, Rotated A1/A3 P&P Layouts + Earthwork Summary Box', 'modules/12_CrossSectionSheets.lsp'],
  ['RAMXSHEET', 'Automated A1 / A3 Cross-Section Layouts (Synced Viewport Grid)', 'modules/12_CrossSectionSheets.lsp'],
  ['RAMMASS', 'Draw Cumulative Mass-Haul Diagram in Model Space', 'modules/12_CrossSectionSheets.lsp'],
  ['RAMSTR', '13 Structures, Turnouts (T/D, LH/RH), Trap & Static Switches', 'modules/13_Structures.lsp'],
  ['RAMCROSSOVER', '13 Parametric S-curve crossover between Track-1 & Track-2', 'modules/13_Structures.lsp'],
  ['RAMLWR', '18 LWR Start/End, Breathing Length, SEJ/GIRJ & Destressing CSV', 'modules/18_BRTrackTools.lsp'],
  ['RAMSIGNS', '18 KM/HM, Gradient, Curve Boards, 10m Ref & Whistle Boards', 'modules/18_BRTrackTools.lsp'],
  ['RAMVERSINE', '18 Versine Table (10m/20m) & 50m/10m Field Stakes CSV', 'modules/18_BRTrackTools.lsp'],
  ['RAMGIBR', '18 GIBR Form E-1606 Summary & Table 11.1 Register CSV', 'modules/18_BRTrackTools.lsp'],
  ['RAMCORR3D', '18 Draw 4 True 3D Corridor Polylines (L/R Rail + Formation)', 'modules/18_BRTrackTools.lsp'],
  ['RAMDRAIN', '18 1:500 Side-Drain Check, Culvert Cover & Sub-Ballast/Blanket', 'modules/18_BRTrackTools.lsp'],
  ['RAMNOTES', '18 Bilingual English / Bengali Standard Railway Notes Box', 'modules/18_BRTrackTools.lsp'],
  ['RAMTEST', '18 In-CAD Automated Smoke Test (BR Eq. 4.2-6.4 & State)', 'modules/18_BRTrackTools.lsp'],
  ['RAMBRCHECK', 'Print BRWWM/BRLWRM Compliance Summary & 60E1 Thermal Force', 'core/RAM_Validation.lsp'],
  ['RAMLANDXML', 'Export LandXML 1.2 (Deduped TIN, True Line/Spiral/Curve & PVIs)', 'core/RAM_Exchange.lsp'],
  ['RAMXMLIN', 'Import LandXML 1.2 (<P> Survey Points & <PVI>/<ParaCurve> Profile)', 'core/RAM_Exchange.lsp'],
  ['RAMKML', 'Export Google Earth KML (BTM Everest 1830 / WGS84 UTM / Local)', 'core/RAM_Exchange.lsp'],
  ['RAMDEMO', 'Load sample corridor (25 pts, TIN, PIs, PVIs, structures)', 'modules/14_DemoLoader.lsp'],
  ['RAMAUTO', 'Toggle Auto-Sync Mode (AUTO live cascade vs MANUAL)', 'core/RAM_DynamicUpdate.lsp'],
  ['RAMSYNC', 'Incrementally sync only dirty modules & anchored outputs', 'core/RAM_DynamicUpdate.lsp'],
  ['RAMREFRESH', 'Refresh only the selected RAM object layer', 'core/RAM_DynamicUpdate.lsp'],
  ['RAMUPDALIGN', 'Rebuild horizontal alignment, chainage & cant only', 'core/RAM_DynamicUpdate.lsp'],
  ['RAMUPDPROF', 'Rebuild ground profile, vertical curves & data bands only', 'core/RAM_DynamicUpdate.lsp'],
  ['RAMBUILD', 'Rebuild All dynamic layers and data (1-Step Undo Safe)', 'core/RAM_DynamicUpdate.lsp'],
  ['RAMVALID', 'Print v1.0 report (Vmax, Grade Comp, K, Overlaps + Fix hints)', 'core/RAM_Validation.lsp'],
  ['RAMLBL', '16 Labels Control Panel (De-overlapped labels)', 'modules/16_LabelManager.lsp'],
  ['RAMLBLPT', '16 Apply Survey Point Labels', 'modules/16_LabelManager.lsp'],
  ['RAMLBLAL', '16 Apply Alignment Labels (Stations, TS/SC/CS/ST, Curve)', 'modules/16_LabelManager.lsp'],
  ['RAMLBLPR', '16 Apply Profile Labels (PVI, Grade 1:N / %, Structures)', 'modules/16_LabelManager.lsp'],
  ['RAMLBLCLR', '16 Clear RAM Labels Layers', 'modules/16_LabelManager.lsp'],
  ['RAMMENU', 'Reload CAD Tools Menu Bar pull-down & Ribbon tab (.cuix/.mnu)', 'RAM_Loader.lsp'],
  ['RM', 'Short alias to open the RAM Main Control Panel', 'RAM_Loader.lsp'],
  ['RAMFIND', 'Jump/Zoom to Plan, Profile, or X-Section at entered Chainage', 'modules/15_UserHelpers.lsp'],
  ['RAMINFO', 'Click in Plan View for live Chainage/Offset/GL/RL/Cant readout', 'modules/15_UserHelpers.lsp'],
  ['RAMLAY', 'One-click show/hide Layer Visibility Toggle dialog', 'modules/15_UserHelpers.lsp'],
  ['RAMPLOT', 'Batch export all RAM_PP_* / RAM_XS_* layouts to PDF', 'modules/15_UserHelpers.lsp'],
  ['RAMHELP', 'Built-in Quick Reference & Command Cheat-Sheet dialog', 'modules/15_UserHelpers.lsp'],
];

export const SetupView: React.FC<SetupViewProps> = ({ onDownloadZip, onOpenFile }) => {
  return (
    <div className="space-y-8 max-w-4xl">
      <section className="bg-white border border-slate-200 rounded-lg p-6 space-y-5">
        <div className="flex flex-wrap items-start justify-between gap-4">
          <div>
            <h2 className="text-lg font-semibold text-slate-900">
              Windows EXE Installer & GitHub Actions (v1.0)
            </h2>
            <p className="text-sm text-slate-600 mt-0.5">
              Automated Inno Setup build with custom icon, geometry tests, AutoCAD auto-load registration, and clean uninstall.
              Extracts all files directly to <span className="font-mono text-slate-900">C:\CAD Tools\Alignment Design\</span>.
            </p>
          </div>
          <button
            type="button"
            onClick={onDownloadZip}
            className="inline-flex items-center gap-2 px-4 py-2 text-xs font-medium text-white bg-blue-700 rounded-md hover:bg-blue-800 transition-colors whitespace-nowrap shrink-0 cursor-pointer"
          >
            <Download className="w-4 h-4" />
            Download Source Bundle
          </button>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-3 text-xs">
          <button
            type="button"
            onClick={() => onOpenFile('.github/workflows/build-exe.yml')}
            className="flex items-start gap-2.5 p-3 text-left bg-slate-50 hover:bg-blue-50 border border-slate-200 rounded-md transition-colors cursor-pointer"
          >
            <Play className="w-4 h-4 text-blue-700 shrink-0 mt-0.5" />
            <div>
              <div className="font-mono font-semibold text-slate-900">build-exe.yml</div>
              <div className="text-slate-600 mt-0.5">Runs geometry tests, compiles EXE & optional Authenticode sign</div>
            </div>
          </button>
          <button
            type="button"
            onClick={() => onOpenFile('installer/RailwayAlignmentMaster.iss')}
            className="flex items-start gap-2.5 p-3 text-left bg-slate-50 hover:bg-blue-50 border border-slate-200 rounded-md transition-colors cursor-pointer"
          >
            <Code2 className="w-4 h-4 text-blue-700 shrink-0 mt-0.5" />
            <div>
              <div className="font-mono font-semibold text-slate-900">RailwayAlignmentMaster.iss</div>
              <div className="text-slate-600 mt-0.5">Custom icon, C:\CAD Tools\Alignment Design & clean uninstall</div>
            </div>
          </button>
          <button
            type="button"
            onClick={() => onOpenFile('installer/Register_AutoCAD_Paths.ps1')}
            className="flex items-start gap-2.5 p-3 text-left bg-slate-50 hover:bg-blue-50 border border-slate-200 rounded-md transition-colors cursor-pointer"
          >
            <FolderCheck className="w-4 h-4 text-blue-700 shrink-0 mt-0.5" />
            <div>
              <div className="font-mono font-semibold text-slate-900">Register_AutoCAD_Paths.ps1</div>
              <div className="text-slate-600 mt-0.5">Auto-load key + Support/Trusted Paths & -Unregister cleanup</div>
            </div>
          </button>
        </div>

        <ol className="space-y-4 text-sm text-slate-700">
          <li className="border-t border-slate-100 pt-4">
            <div className="font-semibold text-slate-900">01. Build the Windows EXE via GitHub Actions</div>
            <p className="mt-1 text-slate-600">
              Push this repository to GitHub (to <span className="font-mono text-slate-900">main</span> or a tag like <span className="font-mono text-slate-900">v1.0.0</span>),
              or trigger <strong>Build Windows EXE Installer</strong> manually from the <strong>Actions</strong> tab.
              The runner executes <span className="font-mono text-slate-900">tests/validate_geometry.mjs</span>, compiles{' '}
              <span className="font-mono text-slate-900">Railway_Alignment_Master_Setup_v1.0.exe</span>, optionally signs it if <span className="font-mono">SIGNING_CERT_PFX_BASE64</span> is set, and uploads the artifact & SHA-256 checksum.
            </p>
          </li>

          <li className="border-t border-slate-100 pt-4">
            <div className="font-semibold text-slate-900">02. Run the EXE Installer</div>
            <p className="mt-1 text-slate-600">
              All AutoLISP, DCL, menu, template, doc, and icon files extract directly into:
            </p>
            <pre className="mt-2 px-3 py-2 bg-slate-50 border border-slate-200 rounded text-xs font-mono text-slate-800 overflow-x-auto">
              C:\CAD Tools\Alignment Design\
            </pre>
          </li>

          <li className="border-t border-slate-100 pt-4">
            <div className="font-semibold text-slate-900">03. Automatic AutoCAD Registration & Demand-Load</div>
            <p className="mt-1 text-slate-600">
              The installer runs <span className="font-mono">Register_AutoCAD_Paths.ps1</span> by default (task <span className="font-mono">registeracad</span>, enabled even in <span className="font-mono">/VERYSILENT</span> deployments) to add Support/Trusted Paths and register the HKCU <span className="font-mono">Applications\RailwayAlignmentMaster</span> auto-load key (automatically cleaned up on uninstall).
            </p>
          </li>

          <li className="border-t border-slate-100 pt-4">
            <div className="font-semibold text-slate-900">04. Launch RAM, Demo Mode & Silent IT Rollout</div>
            <p className="mt-1 text-slate-600">
              Open AutoCAD — <span className="font-mono font-semibold text-slate-900">CAD Tools</span> is added automatically to both the Menu Bar and the Ribbon (<span className="font-mono text-slate-900">menu\CAD_Tools_RAM.cuix</span> with <span className="font-mono text-slate-900">RAM_Menu.mnu</span> fallback). Type <span className="font-mono font-semibold text-slate-900">RAM</span> (or <span className="font-mono font-semibold text-slate-900">RAMMENU</span> to reload the tab, or <span className="font-mono font-semibold text-slate-900">RAMDEMO</span> to load the sample corridor — also viewable interactively in the <strong>Preview</strong> tab).
            </p>
            <pre className="mt-2 px-3 py-2 bg-slate-50 border border-slate-200 rounded text-xs font-mono text-slate-800 overflow-x-auto">
              Railway_Alignment_Master_Setup_v1.0.exe /VERYSILENT /SUPPRESSMSGBOXES /NORESTART
            </pre>
            <p className="mt-1.5 text-xs text-slate-500">
              Pass <span className="font-mono">/TASKS="!registeracad"</span> if IT manages AutoCAD Support/Trusted Paths via Group Policy.
            </p>
          </li>
        </ol>
      </section>

      <section className="bg-white border border-slate-200 rounded-lg overflow-hidden">
        <div className="px-5 py-3.5 border-b border-slate-200">
          <h3 className="text-base font-semibold text-slate-900">AutoCAD Command Reference (v1.0)</h3>
        </div>
        <div className="overflow-x-auto">
          <table className="w-full text-sm">
            <thead>
              <tr className="bg-slate-50 border-b border-slate-200 text-left text-xs font-semibold text-slate-600">
                <th className="px-5 py-2.5 w-32">Command</th>
                <th className="px-5 py-2.5">Function</th>
                <th className="px-5 py-2.5">Source File</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {COMMANDS.map(([cmd, fn, src]) => (
                <tr key={cmd} className="hover:bg-slate-50/70">
                  <td className="px-5 py-2 font-mono text-xs font-semibold text-slate-900">{cmd}</td>
                  <td className="px-5 py-2 text-xs text-slate-700">{fn}</td>
                  <td className="px-5 py-2">
                    <button
                      type="button"
                      onClick={() => onOpenFile(src)}
                      className="font-mono text-xs text-blue-700 hover:underline cursor-pointer"
                    >
                      {src}
                    </button>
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

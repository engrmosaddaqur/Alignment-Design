import React from 'react';
import { Code2, Download, FolderCheck, Play } from 'lucide-react';

interface SetupViewProps {
  onDownloadZip: () => void;
  onOpenFile: (relPath: string) => void;
}

const COMMANDS = [
  ['RAM', 'Open Main Control Panel (v1.0 Universal UI)', 'RAM_Loader.lsp'],
  ['RAMPROJ', '01 Project Manager (Scale, Units, Format, Slopes, Save)', 'modules/01_ProjectManager.lsp'],
  ['RAMIMP', '02 Survey Point Import (Duplicate-Safe PENZD CSV / TXT)', 'modules/02_SurveyPoints.lsp'],
  ['RAMPTS', '02 Survey Point Manager (Find / Pick & Edit)', 'modules/02_SurveyPoints.lsp'],
  ['RAMEDITPT', 'Pick & edit nearest survey point Z / Description directly', 'modules/02_SurveyPoints.lsp'],
  ['RAMGRP', '03 Point Group Manager', 'modules/03_PointGroups.lsp'],
  ['RAMSRF', '04 TIN Surface, Breaklines, Spatial Grid & Continuous Contours', 'modules/04_SurfaceManager.lsp'],
  ['RAMHA', '05 Horizontal Alignment (Asymmetric Cubic / Ghost Preview)', 'modules/05_HorizontalAlign.lsp'],
  ['RAMGEO', '06 Geometry Editor (Ls In/Out, Move PI, Validate)', 'modules/06_GeometryEditor.lsp'],
  ['RAMCANT', '07 Chainage, Cant, Gauge Widening & ROW Offset Manager', 'modules/07_ChainageCant.lsp'],
  ['RAMCANTDIAG', 'Draw Cant Runoff Diagram in AutoCAD Model Space', 'modules/07_ChainageCant.lsp'],
  ['RAMPROF', '08 Ground Surface Profile & Auto Structure Markers', 'modules/08_ProfileDesign.lsp'],
  ['RAMVA', '09 Vertical Alignment Designer (PVI / Pick on Profile)', 'modules/09_VerticalAlign.lsp'],
  ['RAMBAND', '10 Profile Data Band Manager (incl. Rail Level)', 'modules/10_DataBands.lsp'],
  ['RAMTBL', '11 Engineering Tables & 18-Sheet Excel / .xlsx Bridge', 'modules/11_TablesReports.lsp'],
  ['RAMXSEC', '12 Cross-Sections, Catch Points, Volumes & Mass-Haul', 'modules/12_CrossSectionSheets.lsp'],
  ['RAMSHEET', 'Generate Paper-Space A1 / A3 Dual-Viewport Layout Tabs', 'modules/12_CrossSectionSheets.lsp'],
  ['RAMMASS', 'Draw Cumulative Mass-Haul Diagram in Model Space', 'modules/12_CrossSectionSheets.lsp'],
  ['RAMSTR', '13 Structures & Turnouts Register (Plan Diamond Markers)', 'modules/13_Structures.lsp'],
  ['RAMBUILD', 'Rebuild All dynamic layers and data (1-Step Undo Safe)', 'core/RAM_DynamicUpdate.lsp'],
  ['RAMVALID', 'Print full v1.0 design validation report', 'core/RAM_Validation.lsp'],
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
              Automated Inno Setup build producing <span className="font-mono text-slate-900">Railway_Alignment_Master_Setup_v1.0.exe</span>.
              Extracts all program folders and files directly to <span className="font-mono text-slate-900">C:\CAD Tools\Alignment Design\</span>.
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
              <div className="text-slate-600 mt-0.5">GitHub Actions CI workflow (validates + builds EXE)</div>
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
              <div className="text-slate-600 mt-0.5">Inno Setup script targeting C:\CAD Tools\Alignment Design</div>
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
              <div className="text-slate-600 mt-0.5">Optional helper for Support & Trusted Paths</div>
            </div>
          </button>
        </div>

        <ol className="space-y-4 text-sm text-slate-700">
          <li className="border-t border-slate-100 pt-4">
            <div className="font-semibold text-slate-900">01. Build the Windows EXE via GitHub Actions</div>
            <p className="mt-1 text-slate-600">
              Push this repository to GitHub (to <span className="font-mono text-slate-900">main</span> or a tag like <span className="font-mono text-slate-900">v1.0.0</span>),
              or trigger <strong>Build Windows EXE Installer</strong> manually from the <strong>Actions</strong> tab.
              The runner validates every <span className="font-mono">.lsp</span>/<span className="font-mono">.dcl</span> file and uploads{' '}
              <span className="font-mono text-slate-900">Railway_Alignment_Master_Setup_v1.0.exe</span> as a downloadable artifact (and Release asset on <span className="font-mono">v*</span> tags).
            </p>
          </li>

          <li className="border-t border-slate-100 pt-4">
            <div className="font-semibold text-slate-900">02. Run the EXE Installer</div>
            <p className="mt-1 text-slate-600">
              When executed on Windows, all AutoLISP, DCL, menu, template, and doc files are extracted directly into:
            </p>
            <pre className="mt-2 px-3 py-2 bg-slate-50 border border-slate-200 rounded text-xs font-mono text-slate-800 overflow-x-auto">
              C:\CAD Tools\Alignment Design\
            </pre>
          </li>

          <li className="border-t border-slate-100 pt-4">
            <div className="font-semibold text-slate-900">03. Register AutoCAD Support & Trusted Paths</div>
            <p className="mt-1 text-slate-600">
              Tick the post-install checkbox to run <span className="font-mono">Register_AutoCAD_Paths.ps1</span>, or in AutoCAD <span className="font-mono">OPTIONS</span> → <strong>Files</strong> add:
            </p>
            <ul className="mt-2 space-y-1 text-slate-600 list-disc list-inside text-xs">
              <li>
                <strong>Support File Search Path</strong>: <span className="font-mono text-slate-800">C:\CAD Tools\Alignment Design</span>
              </li>
              <li>
                <strong>Trusted Locations</strong>: <span className="font-mono text-slate-800">C:\CAD Tools\Alignment Design\...</span>
              </li>
            </ul>
          </li>

          <li className="border-t border-slate-100 pt-4">
            <div className="font-semibold text-slate-900">04. Load Entry Point & Optional Dropdown Menu</div>
            <p className="mt-1 text-slate-600">
              Run <span className="font-mono">APPLOAD</span> → load <span className="font-mono text-slate-900">C:\CAD Tools\Alignment Design\RAM_Loader.lsp</span> (add to <strong>Startup Suite</strong> for automatic loading).
              Optionally run <span className="font-mono">MENULOAD</span> → load <span className="font-mono text-slate-900">menu\RAM_Menu.mnu</span> to add the <strong>Railway Master</strong> menu bar, then type <span className="font-mono font-semibold text-slate-900">RAM</span>.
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

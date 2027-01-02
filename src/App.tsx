import React, { useMemo, useState } from 'react';
import {
  ChevronDown,
  ChevronRight,
  Download,
  FileCode2,
  FileSpreadsheet,
  FileText,
  Folder,
  FolderOpen,
  Search,
} from 'lucide-react';
import {
  downloadPackageZip,
  getFolderGroups,
  getPackageFiles,
  type PackageFile,
} from './utils/lispBundle';
import { CodeViewer } from './components/CodeViewer';
import { DclPreview } from './components/DclPreview';
import { WorkflowView } from './components/WorkflowView';
import { SetupView } from './components/SetupView';
import { DemoPreview } from './components/DemoPreview';
import { CadUiSimulator } from './components/CadUiSimulator';
import { BrStandardsView } from './components/BrStandardsView';

type TabKey = 'files' | 'dialogs' | 'preview' | 'brguide' | 'workflow' | 'setup';
type PreviewMode = 'ui' | 'corridor';

function renderFileIcon(kind: PackageFile['kind']) {
  if (kind === 'csv') return <FileSpreadsheet className="w-3.5 h-3.5 text-emerald-700 shrink-0" />;
  if (kind === 'md') return <FileText className="w-3.5 h-3.5 text-slate-500 shrink-0" />;
  if (kind === 'dcl') return <FileCode2 className="w-3.5 h-3.5 text-amber-700 shrink-0" />;
  return <FileCode2 className="w-3.5 h-3.5 text-blue-700 shrink-0" />;
}

export default function App() {
  const allFiles = useMemo(() => getPackageFiles(), []);
  const folderGroups = useMemo(() => getFolderGroups(allFiles), [allFiles]);

  const [activeTab, setActiveTab] = useState<TabKey>('preview');
  const [previewMode, setPreviewMode] = useState<PreviewMode>('ui');
  const [selectedPath, setSelectedPath] = useState<string>('RAM_Loader.lsp');
  const [query, setQuery] = useState<string>('');
  const [collapsed, setCollapsed] = useState<Record<string, boolean>>({});
  const [zipBusy, setZipBusy] = useState(false);

  const selectedFile = useMemo(
    () => allFiles.find((f) => f.path === selectedPath) ?? allFiles[0],
    [allFiles, selectedPath]
  );

  const filteredGroups = useMemo(() => {
    const q = query.trim().toLowerCase();
    if (!q) return folderGroups;
    return folderGroups
      .map((g) => ({
        ...g,
        files: g.files.filter(
          (f) =>
            f.path.toLowerCase().includes(q) ||
            f.commands.some((c) => c.toLowerCase().includes(q)) ||
            f.dialogs.some((d) => d.toLowerCase().includes(q))
        ),
      }))
      .filter((g) => g.files.length > 0);
  }, [folderGroups, query]);

  const handleOpenFile = (relPath: string) => {
    setSelectedPath(relPath);
    setActiveTab('files');
  };

  const handleDownloadZip = async () => {
    setZipBusy(true);
    try {
      await downloadPackageZip(allFiles);
    } finally {
      setZipBusy(false);
    }
  };

  const toggleFolder = (key: string) => {
    setCollapsed((prev) => ({ ...prev, [key]: !prev[key] }));
  };

  return (
    <div className="min-h-screen flex flex-col bg-[#f8fafc] text-slate-900">
      {/* Top Bar: strict 3-zone contract */}
      <header className="sticky top-0 z-20 bg-white border-b border-slate-200">
        <div className="max-w-[1440px] mx-auto px-6 h-14 flex items-center justify-between gap-8">
          <a
            href="#files"
            onClick={(e) => {
              e.preventDefault();
              setActiveTab('files');
            }}
            className="text-base font-bold tracking-tight text-slate-900 whitespace-nowrap shrink-0"
          >
            Alignment Master
          </a>

          <nav className="flex items-center gap-6 text-sm font-medium">
            {(
              [
                ['files', 'Files'],
                ['dialogs', 'Dialogs'],
                ['preview', 'Preview'],
                ['brguide', 'BR Guide'],
                ['workflow', 'Workflow'],
                ['setup', 'Setup'],
              ] as const
            ).map(([key, label]) => (
              <button
                key={key}
                type="button"
                onClick={() => setActiveTab(key)}
                className={`py-4 border-b-2 transition-colors whitespace-nowrap shrink-0 cursor-pointer ${
                  activeTab === key
                    ? 'border-blue-700 text-slate-900'
                    : 'border-transparent text-slate-500 hover:text-slate-900'
                }`}
              >
                {label}
              </button>
            ))}
          </nav>

          <button
            type="button"
            onClick={handleDownloadZip}
            disabled={zipBusy}
            className="inline-flex items-center gap-1.5 px-4 py-2 text-xs font-medium text-white bg-blue-700 rounded-md hover:bg-blue-800 disabled:opacity-60 transition-colors whitespace-nowrap shrink-0 cursor-pointer"
          >
            <Download className="w-3.5 h-3.5" />
            {zipBusy ? 'Packaging...' : 'Download Source'}
          </button>
        </div>
      </header>

      <main className="flex-1 max-w-[1440px] w-full mx-auto px-6 py-6 flex flex-col min-h-0">
        {activeTab === 'files' && selectedFile && (
          <div className="flex-1 grid grid-cols-1 lg:grid-cols-[280px_1fr] gap-5 min-h-[calc(100vh-7.5rem)]">
            <aside className="bg-white border border-slate-200 rounded-lg flex flex-col overflow-hidden max-h-[calc(100vh-7.5rem)]">
              <div className="p-3 border-b border-slate-100">
                <div className="text-xs font-semibold text-slate-800 mb-2">
                  Alignment Design Suite v1.0
                </div>
                <div className="relative">
                  <Search className="w-3.5 h-3.5 text-slate-400 absolute left-2.5 top-1/2 -translate-y-1/2 pointer-events-none" />
                  <input
                    type="text"
                    value={query}
                    onChange={(e) => setQuery(e.target.value)}
                    placeholder="Filter files or commands..."
                    className="w-full pl-8 pr-2.5 py-1.5 text-xs bg-slate-50 border border-slate-200 rounded-md focus:outline-none focus:border-blue-600 focus:bg-white"
                  />
                </div>
              </div>

              <div className="flex-1 overflow-y-auto p-2 space-y-1">
                {filteredGroups.map((group) => {
                  const isClosed = !!collapsed[group.folder] && !query.trim();
                  return (
                    <div key={group.folder || '__root'}>
                      <button
                        type="button"
                        onClick={() => toggleFolder(group.folder)}
                        className="w-full flex items-center gap-1.5 px-2 py-1.5 text-xs font-semibold text-slate-600 hover:bg-slate-50 rounded cursor-pointer"
                      >
                        {isClosed ? (
                          <ChevronRight className="w-3.5 h-3.5 text-slate-400 shrink-0" />
                        ) : (
                          <ChevronDown className="w-3.5 h-3.5 text-slate-400 shrink-0" />
                        )}
                        {isClosed ? (
                          <Folder className="w-3.5 h-3.5 text-slate-400 shrink-0" />
                        ) : (
                          <FolderOpen className="w-3.5 h-3.5 text-blue-600 shrink-0" />
                        )}
                        <span className="font-mono truncate">{group.label}</span>
                        <span className="ml-auto text-[11px] font-normal text-slate-400 tabular-nums">
                          {group.files.length}
                        </span>
                      </button>

                      {!isClosed && (
                        <div className="pl-5 mt-0.5 space-y-0.5">
                          {group.files.map((file) => {
                            const active = file.path === selectedFile.path;
                            return (
                              <button
                                key={file.path}
                                type="button"
                                onClick={() => setSelectedPath(file.path)}
                                className={`w-full flex items-center gap-2 px-2 py-1.5 text-left text-xs rounded transition-colors cursor-pointer ${
                                  active
                                    ? 'bg-blue-50 text-blue-800 font-medium'
                                    : 'text-slate-700 hover:bg-slate-50'
                                }`}
                              >
                                {renderFileIcon(file.kind)}
                                <span className="font-mono truncate flex-1">{file.name}</span>
                                {!file.validation.ok && (
                                  <span className="text-[10px] font-semibold text-red-700 shrink-0">
                                    ERR
                                  </span>
                                )}
                              </button>
                            );
                          })}
                        </div>
                      )}
                    </div>
                  );
                })}
                {filteredGroups.length === 0 && (
                  <div className="px-3 py-6 text-center text-xs text-slate-500">
                    No matching files found.
                  </div>
                )}
              </div>

              <div className="px-3 py-2.5 border-t border-slate-100 text-[11px] text-slate-500 flex items-center justify-between tabular-nums">
                <span>{allFiles.length} files</span>
                <span>v1.0 · EXE CI</span>
              </div>
            </aside>

            <section className="min-w-0 max-h-[calc(100vh-7.5rem)] flex flex-col">
              <CodeViewer file={selectedFile} />
            </section>
          </div>
        )}

        {activeTab === 'dialogs' && <DclPreview onOpenFile={handleOpenFile} />}

        {activeTab === 'preview' && (
          <div className="space-y-4">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div>
                <h1 className="text-lg font-semibold text-slate-900">
                  {previewMode === 'ui'
                    ? 'AutoCAD UI Architecture — CAD Tools Menu, Ribbon & RAM Panel'
                    : 'Interactive Corridor Preview (Plan, Profile, X-Section, Cant & Mass-Haul)'}
                </h1>
                <p className="text-xs text-slate-600 mt-0.5">
                  {previewMode === 'ui'
                    ? 'Click any menu item, Ribbon button, or dialog action to test the workflow and inspect its AutoLISP/DCL source.'
                    : 'Mirrors modules/14_DemoLoader.lsp (RAMDEMO) across all engineering views.'}
                </p>
              </div>
              <div className="inline-flex rounded-md border border-slate-300 bg-white overflow-hidden text-xs font-medium shrink-0">
                <button
                  type="button"
                  onClick={() => setPreviewMode('ui')}
                  className={`px-3.5 py-1.5 cursor-pointer transition-colors ${
                    previewMode === 'ui'
                      ? 'bg-blue-700 text-white'
                      : 'text-slate-700 hover:bg-slate-50'
                  }`}
                >
                  UI Architecture
                </button>
                <button
                  type="button"
                  onClick={() => setPreviewMode('corridor')}
                  className={`px-3.5 py-1.5 border-l border-slate-300 cursor-pointer transition-colors ${
                    previewMode === 'corridor'
                      ? 'bg-blue-700 text-white'
                      : 'text-slate-700 hover:bg-slate-50'
                  }`}
                >
                  Corridor Graphics
                </button>
              </div>
            </div>

            {previewMode === 'ui' ? (
              <CadUiSimulator
                onOpenFile={handleOpenFile}
                onOpenDialogs={() => setActiveTab('dialogs')}
                onOpenCorridor={() => setPreviewMode('corridor')}
              />
            ) : (
              <DemoPreview />
            )}
          </div>
        )}

        {activeTab === 'brguide' && <BrStandardsView />}

        {activeTab === 'workflow' && (
          <WorkflowView files={allFiles} onOpenFile={handleOpenFile} />
        )}

        {activeTab === 'setup' && (
          <SetupView onDownloadZip={handleDownloadZip} onOpenFile={handleOpenFile} />
        )}
      </main>
    </div>
  );
}

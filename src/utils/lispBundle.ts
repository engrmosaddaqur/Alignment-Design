import JSZip from 'jszip';

export type FileKind = 'lsp' | 'dcl' | 'ram' | 'csv' | 'md' | 'mnu' | 'iss' | 'ps1' | 'yml' | 'txt' | 'mjs';

export interface PackageFile {
  path: string;          // e.g. "modules/01_ProjectManager.lsp" or "installer/RailwayAlignmentMaster.iss"
  fullPath: string;      // e.g. "Railway_Alignment_Master/modules/01_ProjectManager.lsp"
  name: string;          // e.g. "01_ProjectManager.lsp"
  folder: string;        // e.g. "modules", "menu", "installer", "github", "tests"
  kind: FileKind;
  content: string;
  lines: number;
  bytes: number;
  validation: FileValidation;
  commands: string[];    // AutoCAD c: commands defined in file
  functions: string[];   // defun names defined in file
  dialogs: string[];     // DCL dialog IDs defined in file
  tileKeys: string[];    // DCL key="..." definitions
}

export interface FileValidation {
  ok: boolean;
  message: string;
}

const rawSuite = import.meta.glob<string>('/Railway_Alignment_Master/**/*', {
  query: '?raw',
  import: 'default',
  eager: true,
});

const rawInstaller = import.meta.glob<string>(['/installer/**/*', '!/installer/**/*.ico'], {
  query: '?raw',
  import: 'default',
  eager: true,
});

const rawWorkflows = import.meta.glob<string>('/.github/workflows/**/*', {
  query: '?raw',
  import: 'default',
  eager: true,
});

const rawTests = import.meta.glob<string>('/tests/**/*.mjs', {
  query: '?raw',
  import: 'default',
  eager: true,
});

function getFileKind(name: string): FileKind {
  const lower = name.toLowerCase();
  if (lower.endsWith('.lsp')) return 'lsp';
  if (lower.endsWith('.dcl')) return 'dcl';
  if (lower.endsWith('.ram')) return 'ram';
  if (lower.endsWith('.csv')) return 'csv';
  if (lower.endsWith('.mnu')) return 'mnu';
  if (lower.endsWith('.iss')) return 'iss';
  if (lower.endsWith('.ps1')) return 'ps1';
  if (lower.endsWith('.yml') || lower.endsWith('.yaml')) return 'yml';
  if (lower.endsWith('.mjs')) return 'mjs';
  if (lower.endsWith('.txt')) return 'txt';
  return 'md';
}

function checkDelimiterBalance(
  text: string,
  openCh: string,
  closeCh: string,
  commentStyle: ';' | '//'
): FileValidation {
  let balance = 0;
  let inString = false;
  let escaped = false;
  let line = 1;

  for (let i = 0; i < text.length; i++) {
    const ch = text[i];
    const next = text[i + 1];

    if (ch === '\n') {
      line++;
      continue;
    }

    if (inString) {
      if (escaped) {
        escaped = false;
      } else if (ch === '\\') {
        escaped = true;
      } else if (ch === '"') {
        inString = false;
      }
      continue;
    }

    if (commentStyle === ';' && ch === ';') {
      while (i < text.length && text[i] !== '\n') i++;
      line++;
      continue;
    }

    if (commentStyle === '//' && ch === '/' && next === '/') {
      while (i < text.length && text[i] !== '\n') i++;
      line++;
      continue;
    }

    if (ch === '"') {
      inString = true;
      continue;
    }

    if (ch === openCh) balance++;
    if (ch === closeCh) {
      balance--;
      if (balance < 0) {
        return { ok: false, message: `Unexpected '${closeCh}' at line ${line}` };
      }
    }
  }

  if (inString) {
    return { ok: false, message: 'Unclosed string literal' };
  }
  if (balance !== 0) {
    return {
      ok: false,
      message: `Unbalanced delimiters (missing ${balance} '${closeCh}')`,
    };
  }
  return { ok: true, message: commentStyle === ';' ? 'Parentheses balanced' : 'Braces balanced' };
}

function extractSymbols(content: string, kind: FileKind) {
  const commands: string[] = [];
  const functions: string[] = [];
  const dialogs: string[] = [];
  const tileKeys: string[] = [];

  if (kind === 'lsp') {
    const defunRegex = /\(\s*defun\s+([a-zA-Z0-9_:*+-]+)/gi;
    let m: RegExpExecArray | null;
    while ((m = defunRegex.exec(content)) !== null) {
      const name = m[1];
      functions.push(name);
      if (/^c:/i.test(name)) {
        commands.push(name.slice(2).toUpperCase());
      }
    }
  } else if (kind === 'dcl') {
    const dlgRegex = /^\s*([a-zA-Z0-9_]+)\s*:\s*dialog\b/gm;
    let m: RegExpExecArray | null;
    while ((m = dlgRegex.exec(content)) !== null) {
      dialogs.push(m[1]);
    }
    const keyRegex = /\bkey\s*=\s*"([^"]+)"/g;
    while ((m = keyRegex.exec(content)) !== null) {
      tileKeys.push(m[1]);
    }
  }

  return { commands, functions, dialogs, tileKeys };
}

const FOLDER_ORDER = ['', 'config', 'core', 'modules', 'dcl', 'menu', 'templates', 'docs', 'installer', 'github', 'tests'];

function buildFileEntry(rel: string, fullPath: string, folder: string, content: string): PackageFile {
  const parts = rel.split('/');
  const name = parts[parts.length - 1];
  const kind = getFileKind(name);
  const lines = content.split(/\r?\n/).length;
  const bytes = new Blob([content]).size;

  let validation: FileValidation = { ok: true, message: 'Valid text file' };
  if (kind === 'lsp' || kind === 'ram') {
    validation = checkDelimiterBalance(content, '(', ')', ';');
  } else if (kind === 'dcl') {
    validation = checkDelimiterBalance(content, '{', '}', '//');
  } else if (kind === 'iss') {
    validation = { ok: true, message: 'Inno Setup script' };
  } else if (kind === 'yml') {
    validation = { ok: true, message: 'GitHub Actions workflow' };
  } else if (kind === 'ps1') {
    validation = { ok: true, message: 'PowerShell script' };
  } else if (kind === 'mnu') {
    validation = { ok: true, message: 'AutoCAD partial menu' };
  } else if (kind === 'mjs') {
    validation = { ok: true, message: 'Node.js regression test' };
  }

  const { commands, functions, dialogs, tileKeys } = extractSymbols(content, kind);

  return {
    path: rel,
    fullPath,
    name,
    folder,
    kind,
    content,
    lines,
    bytes,
    validation,
    commands,
    functions,
    dialogs,
    tileKeys,
  };
}

export function getPackageFiles(): PackageFile[] {
  const suiteList: PackageFile[] = Object.entries(rawSuite).map(([absPath, content]) => {
    const rel = absPath.replace(/^\/Railway_Alignment_Master\//, '');
    const parts = rel.split('/');
    const folder = parts.length > 1 ? parts.slice(0, -1).join('/') : '';
    return buildFileEntry(rel, `Railway_Alignment_Master/${rel}`, folder, content);
  });

  const installerList: PackageFile[] = Object.entries(rawInstaller).map(([absPath, content]) => {
    const rel = absPath.replace(/^\//, '');
    return buildFileEntry(rel, rel, 'installer', content);
  });

  const workflowList: PackageFile[] = Object.entries(rawWorkflows).map(([absPath, content]) => {
    const rel = absPath.replace(/^\//, '');
    return buildFileEntry(rel, rel, 'github', content);
  });

  const testList: PackageFile[] = Object.entries(rawTests).map(([absPath, content]) => {
    const rel = absPath.replace(/^\//, '');
    return buildFileEntry(rel, rel, 'tests', content);
  });

  return [...suiteList, ...installerList, ...workflowList, ...testList].sort((a, b) => {
    const fa = FOLDER_ORDER.indexOf(a.folder);
    const fb = FOLDER_ORDER.indexOf(b.folder);
    if (fa !== fb) return (fa === -1 ? 99 : fa) - (fb === -1 ? 99 : fb);
    return a.name.localeCompare(b.name);
  });
}

export function getFolderGroups(files: PackageFile[]): { folder: string; label: string; files: PackageFile[] }[] {
  const labels: Record<string, string> = {
    '': 'Root Loader',
    config: 'config/',
    core: 'core/',
    modules: 'modules/',
    dcl: 'dcl/',
    menu: 'menu/',
    templates: 'templates/',
    docs: 'docs/',
    installer: 'installer/ (EXE)',
    github: '.github/workflows/',
    tests: 'tests/',
  };

  const map = new Map<string, PackageFile[]>();
  for (const f of files) {
    const arr = map.get(f.folder) ?? [];
    arr.push(f);
    map.set(f.folder, arr);
  }

  return FOLDER_ORDER.filter((k) => map.has(k)).map((folder) => ({
    folder,
    label: labels[folder] ?? `${folder}/`,
    files: map.get(folder)!,
  }));
}

export async function downloadPackageZip(files: PackageFile[]): Promise<void> {
  const zip = new JSZip();

  for (const file of files) {
    zip.file(file.fullPath, file.content);
  }

  const blob = await zip.generateAsync({ type: 'blob' });
  triggerBlobDownload(blob, 'Railway_Alignment_Master_v1.0_Source.zip');
}

export function downloadSingleFile(file: PackageFile): void {
  const blob = new Blob([file.content], { type: 'text/plain;charset=utf-8' });
  triggerBlobDownload(blob, file.name);
}

function triggerBlobDownload(blob: Blob, filename: string): void {
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  document.body.removeChild(a);
  URL.revokeObjectURL(url);
}

export function formatBytes(bytes: number): string {
  if (bytes < 1024) return `${bytes} B`;
  return `${(bytes / 1024).toFixed(1)} KB`;
}

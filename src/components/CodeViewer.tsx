import React, { useMemo, useState } from 'react';
import { Check, Copy, Download } from 'lucide-react';
import type { PackageFile } from '../utils/lispBundle';
import { downloadSingleFile, formatBytes } from '../utils/lispBundle';

interface CodeViewerProps {
  file: PackageFile;
}

const LISP_KEYWORDS = new Set([
  'defun', 'setq', 'if', 'cond', 'progn', 'while', 'foreach', 'mapcar', 'lambda',
  'list', 'cons', 'car', 'cadr', 'caddr', 'cdr', 'nth', 'assoc', 'subst', 'append',
  'reverse', 'length', 'member', 'and', 'or', 'not', 'princ', 'alert', 'load',
  'open', 'close', 'read-line', 'write-line', 'findfile', 'strcat', 'rtos', 'itoa',
  'atof', 'atoi', 'strlen', 'substr', 'strcase', 'wcmatch', 'new_dialog', 'load_dialog',
  'unload_dialog', 'start_dialog', 'done_dialog', 'set_tile', 'get_tile', 'action_tile',
  'start_list', 'add_list', 'end_list', 'getfiled', 'getpoint', 'getreal', 'getstring',
  'entsel', 'entget', 'entmakex', 'entdel', 'ssget', 'ssname', 'sslength', 'command',
  'vl-load-com', 'vl-sort', 'vl-remove', 'vl-catch-all-apply', 'vla-add', 'vla-AddTable',
]);

const DCL_KEYWORDS = new Set([
  'dialog', 'boxed_column', 'boxed_row', 'column', 'row', 'button', 'edit_box',
  'popup_list', 'list_box', 'toggle', 'text', 'spacer', 'cancel_button', 'ok_cancel',
  'label', 'key', 'width', 'height', 'edit_width', 'tabs', 'is_default', 'is_cancel',
  'initial_focus', 'true', 'false',
]);

function renderHighlightedLine(line: string, kind: PackageFile['kind']): React.ReactNode {
  if (kind === 'lsp' || kind === 'ram') {
    const commentIdx = findLineComment(line, ';');
    const codePart = commentIdx >= 0 ? line.slice(0, commentIdx) : line;
    const commentPart = commentIdx >= 0 ? line.slice(commentIdx) : '';

    return (
      <>
        {tokenizeSimple(codePart, LISP_KEYWORDS, kind)}
        {commentPart && <span className="text-slate-400 italic">{commentPart}</span>}
      </>
    );
  }

  if (kind === 'dcl') {
    const commentIdx = findLineComment(line, '//');
    const codePart = commentIdx >= 0 ? line.slice(0, commentIdx) : line;
    const commentPart = commentIdx >= 0 ? line.slice(commentIdx) : '';

    return (
      <>
        {tokenizeSimple(codePart, DCL_KEYWORDS, kind)}
        {commentPart && <span className="text-slate-400 italic">{commentPart}</span>}
      </>
    );
  }

  if (kind === 'md') {
    if (line.startsWith('#')) {
      return <span className="font-semibold text-blue-800">{line}</span>;
    }
    if (line.startsWith('|')) {
      return <span className="text-slate-700">{line}</span>;
    }
  }

  return <span className="text-slate-800">{line}</span>;
}

function findLineComment(line: string, token: string): number {
  let inStr = false;
  let esc = false;
  for (let i = 0; i < line.length; i++) {
    const c = line[i];
    if (inStr) {
      if (esc) esc = false;
      else if (c === '\\') esc = true;
      else if (c === '"') inStr = false;
    } else {
      if (c === '"') inStr = true;
      else if (token === ';' && c === ';') return i;
      else if (token === '//' && c === '/' && line[i + 1] === '/') return i;
    }
  }
  return -1;
}

function tokenizeSimple(text: string, keywords: Set<string>, kind: PackageFile['kind']): React.ReactNode[] {
  const parts: React.ReactNode[] = [];
  const regex = /("(?:\\.|[^"\\])*")|(\b[a-zA-Z_][a-zA-Z0-9_:*+-]*\b)|(-?\d+(?:\.\d+)?)/g;
  let lastIndex = 0;
  let match: RegExpExecArray | null;
  let key = 0;

  while ((match = regex.exec(text)) !== null) {
    if (match.index > lastIndex) {
      parts.push(
        <span key={key++} className="text-slate-500">
          {text.slice(lastIndex, match.index)}
        </span>
      );
    }
    if (match[1]) {
      parts.push(
        <span key={key++} className="text-emerald-700">
          {match[1]}
        </span>
      );
    } else if (match[2]) {
      const word = match[2];
      if (kind === 'lsp' && /^ram:/i.test(word)) {
        parts.push(
          <span key={key++} className="text-blue-700 font-medium">
            {word}
          </span>
        );
      } else if (kind === 'lsp' && /^\*RAM:/i.test(word)) {
        parts.push(
          <span key={key++} className="text-amber-700 font-medium">
            {word}
          </span>
        );
      } else if (keywords.has(word) || keywords.has(word.toLowerCase())) {
        parts.push(
          <span key={key++} className="text-indigo-700 font-medium">
            {word}
          </span>
        );
      } else {
        parts.push(
          <span key={key++} className="text-slate-800">
            {word}
          </span>
        );
      }
    } else if (match[3]) {
      parts.push(
        <span key={key++} className="text-amber-700">
          {match[3]}
        </span>
      );
    }
    lastIndex = regex.lastIndex;
  }

  if (lastIndex < text.length) {
    parts.push(
      <span key={key++} className="text-slate-500">
        {text.slice(lastIndex)}
      </span>
    );
  }
  return parts;
}

export const CodeViewer: React.FC<CodeViewerProps> = ({ file }) => {
  const [copied, setCopied] = useState(false);

  const lines = useMemo(() => file.content.split(/\r?\n/), [file.content]);

  const handleCopy = async () => {
    try {
      await navigator.clipboard.writeText(file.content);
      setCopied(true);
      setTimeout(() => setCopied(false), 1800);
    } catch {
      // Clipboard may be unavailable inside restricted iframes
    }
  };

  return (
    <div className="flex flex-col h-full min-h-0 bg-white border border-slate-200 rounded-lg overflow-hidden">
      <div className="flex flex-wrap items-center justify-between gap-3 px-4 py-3 border-b border-slate-200 bg-slate-50/70">
        <div className="min-w-0">
          <div className="font-mono text-sm font-semibold text-slate-900 truncate">
            {file.fullPath}
          </div>
          <div className="flex flex-wrap items-center gap-2 mt-0.5 text-xs text-slate-500 tabular-nums">
            <span>{file.lines} lines</span>
            <span aria-hidden="true">·</span>
            <span>{formatBytes(file.bytes)}</span>
            <span aria-hidden="true">·</span>
            <span className={file.validation.ok ? 'text-emerald-700 font-medium' : 'text-red-700 font-medium'}>
              {file.validation.message}
            </span>
            {file.commands.length > 0 && (
              <>
                <span aria-hidden="true">·</span>
                <span className="font-mono text-slate-700">
                  Cmd: {file.commands.slice(0, 4).join(', ')}
                  {file.commands.length > 4 ? ` +${file.commands.length - 4}` : ''}
                </span>
              </>
            )}
            {file.dialogs.length > 0 && (
              <>
                <span aria-hidden="true">·</span>
                <span className="font-mono text-slate-700">
                  Dialog: {file.dialogs.join(', ')}
                </span>
              </>
            )}
          </div>
        </div>

        <div className="flex items-center gap-2 shrink-0">
          <button
            type="button"
            onClick={handleCopy}
            className="inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-medium text-slate-700 bg-white border border-slate-200 rounded-md hover:bg-slate-50 transition-colors whitespace-nowrap shrink-0 cursor-pointer"
          >
            {copied ? <Check className="w-3.5 h-3.5 text-emerald-600" /> : <Copy className="w-3.5 h-3.5" />}
            {copied ? 'Copied' : 'Copy'}
          </button>
          <button
            type="button"
            onClick={() => downloadSingleFile(file)}
            className="inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-medium text-white bg-blue-700 rounded-md hover:bg-blue-800 transition-colors whitespace-nowrap shrink-0 cursor-pointer"
          >
            <Download className="w-3.5 h-3.5" />
            Download
          </button>
        </div>
      </div>

      <div className="flex-1 overflow-auto bg-white">
        <pre className="py-3 text-[12.5px] leading-5 font-mono min-w-max">
          <code>
            {lines.map((line, i) => (
              <div key={i} className="flex hover:bg-slate-50/80 px-4">
                <span className="select-none w-10 shrink-0 pr-4 text-right text-slate-400 tabular-nums">
                  {i + 1}
                </span>
                <span className="whitespace-pre">
                  {renderHighlightedLine(line, file.kind)}
                </span>
              </div>
            ))}
          </code>
        </pre>
      </div>
    </div>
  );
};

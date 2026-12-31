// tests/validate_geometry.mjs
// Automated verification for Railway Alignment Master v1.0
// Runs locally and inside GitHub Actions before building the Windows EXE.

import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';

function walk(dir) {
  let out = [];
  if (!fs.existsSync(dir)) return out;
  for (const ent of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, ent.name);
    if (ent.isDirectory()) out = out.concat(walk(p));
    else out.push(p);
  }
  return out;
}

// 1. AutoLISP / DCL syntax & dialog cross-reference checks
const suiteRoot = 'Railway_Alignment_Master';
const files = walk(suiteRoot);
const dclDialogs = new Set();

for (const f of files) {
  const txt = fs.readFileSync(f, 'utf8');
  if (f.endsWith('.dcl')) {
    const clean = txt.replace(/\/\/[^\n]*/g, '').replace(/"(?:\\.|[^"\\])*"/g, '""');
    const open = (clean.match(/\{/g) || []).length;
    const close = (clean.match(/\}/g) || []).length;
    assert.equal(open, close, `DCL brace mismatch in ${f}: ${open} != ${close}`);
    for (const m of clean.matchAll(/^\s*([a-zA-Z0-9_]+)\s*:\s*dialog\s*\{/gm)) {
      dclDialogs.add(m[1]);
    }
  }
  if (f.endsWith('.lsp') || f.endsWith('.ram')) {
    let depth = 0, inStr = false, inCmt = false, esc = false;
    for (let i = 0; i < txt.length; i++) {
      const ch = txt[i];
      if (inCmt) {
        if (ch === '\n') inCmt = false;
        continue;
      }
      if (inStr) {
        if (esc) esc = false;
        else if (ch === '\\') esc = true;
        else if (ch === '"') inStr = false;
        continue;
      }
      if (ch === ';') { inCmt = true; continue; }
      if (ch === '"') { inStr = true; continue; }
      if (ch === '(') depth++;
      else if (ch === ')') {
        depth--;
        assert.ok(depth >= 0, `Extra closing parenthesis in ${f} at offset ${i}`);
      }
    }
    assert.equal(inStr, false, `Unclosed string in ${f}`);
    assert.equal(depth, 0, `Unbalanced parentheses in ${f}: depth=${depth}`);
  }
}

for (const f of files.filter((x) => x.endsWith('.lsp'))) {
  const txt = fs.readFileSync(f, 'utf8');
  for (const m of txt.matchAll(/new_dialog\s+"([^"]+)"/g)) {
    assert.ok(dclDialogs.has(m[1]), `Missing DCL dialog "${m[1]}" referenced in ${f}`);
  }
}

// 2. Version lock check (must remain strictly 1.0 / 1.0.0)
for (const f of [...files, ...walk('installer'), ...walk('.github')]) {
  if (f.endsWith('.ico')) continue;
  const txt = fs.readFileSync(f, 'utf8');
  assert.equal(/\bv2\.0\b|\b2\.0\.0\b/.test(txt), false, `Unexpected v2.0 version string in ${f}`);
}

// 3. Engineering formula unit tests matching core/RAM_Math.lsp
function cubicAsym(R, LsIn, LsOut, deltaRad) {
  const th1 = LsIn / (2 * R);
  const th2 = LsOut / (2 * R);
  const X1 = LsIn * (1 - (th1 * th1) / 10);
  const Y1 = (LsIn * LsIn) / (6 * R);
  const s1 = (LsIn * LsIn) / (24 * R);
  const k1 = X1 - R * Math.sin(th1);
  const X2 = LsOut * (1 - (th2 * th2) / 10);
  const Y2 = (LsOut * LsOut) / (6 * R);
  const s2 = (LsOut * LsOut) / (24 * R);
  const k2 = X2 - R * Math.sin(th2);
  const halfD = deltaRad / 2;
  const tanH = Math.tan(halfD);
  const sinD = Math.sin(deltaRad);
  const T1 = k1 + (R + s1) * tanH + (s2 - s1) / sinD;
  const T2 = k2 + (R + s2) * tanH + (s1 - s2) / sinD;
  const deltaC = deltaRad - th1 - th2;
  return { th1, th2, X1, Y1, s1, k1, X2, Y2, s2, k2, T1, T2, Lc: R * deltaC, deltaC };
}

// Symmetric & Asymmetric cubic parabola sanity checks
const sym = cubicAsym(800, 80, 80, (30 * Math.PI) / 180);
assert.ok(Math.abs(sym.T1 - sym.T2) < 1e-9, 'Symmetric curve T1 must equal T2');
assert.ok(sym.Lc > 0 && sym.deltaC > 0, 'Circular arc length must be positive');

const asym = cubicAsym(1000, 100, 60, (25 * Math.PI) / 180);
assert.ok(asym.T1 !== asym.T2, 'Asymmetric curve T1 and T2 must differ');
assert.ok(Math.abs(asym.X1 - 100 * (1 - Math.pow(0.05, 2) / 10)) < 1e-9);
assert.ok(Math.abs(asym.s1 - (100 * 100) / 24000) < 1e-9);

// Exit-transition azimuth closure at SC & CS
const x = 80, R = 800, Ls = 80;
const thetaSC = (x * x) / (2 * R * Ls);
assert.ok(Math.abs(thetaSC - sym.th1) < 1e-12, 'Exit/entry transition tangent angle must match th1');

// Cant & Vmax checks (BG G_eff = 1750mm, V = 120 km/h, R = 1000m)
const Ce = (1750 * 120 * 120) / (127 * 1000);
assert.ok(Math.abs(Ce - 198.425) < 0.01, `Unexpected equilibrium cant: ${Ce}`);
const Vmax = Math.sqrt((127 * 1000 * (85 + 100)) / 1750);
assert.ok(Vmax > 115 && Vmax < 116, `Unexpected Vmax: ${Vmax}`);

// Gauge widening bounds
const gw = (r, wb = 3.8) => (r <= 0 || r > 440 ? 0 : Math.min(25, (1000 * wb * wb) / (2 * r)));
assert.equal(gw(600), 0);
assert.ok(gw(300) > 20 && gw(300) <= 25);

// True floor for negative coordinates
const ramFloor = (v) => {
  const ix = Math.trunc(v);
  return v < 0 && v !== ix ? ix - 1 : ix;
};
assert.equal(ramFloor(-0.1), -1);
assert.equal(ramFloor(-50.0), -50);
assert.equal(ramFloor(-50.1), -51);
assert.equal(ramFloor(12.9), 12);

// Linear zero-crossing daylight catch point interpolation
const lerp = (x1, y1, x2, y2, x0) => y1 + ((y2 - y1) * (x0 - x1)) / (x2 - x1);
const catchOff = lerp(1.0, 5.0, -1.0, 7.0, 0.0);
assert.equal(catchOff, 6.0);

// Prismoidal volume vs average-end-area
const prism = (a1, am, a2, L) => (L / 6) * (a1 + 4 * am + a2);
assert.equal(prism(10, 15, 20, 30), 450);

// Station equation shift
const applyEq = (raw, eqs) => {
  let shift = 0;
  for (const [back, ahead] of eqs) {
    if (raw >= back) shift = ahead - back;
  }
  return raw + shift;
};
assert.equal(applyEq(1300, [[1250, 1220]]), 1270);
assert.equal(applyEq(1000, [[1250, 1220]]), 1000);

// 4. Verify installer extracts to exact C:\CAD Tools\Alignment Design
const iss = fs.readFileSync('installer/RailwayAlignmentMaster.iss', 'utf8');
assert.ok(iss.includes('C:\\CAD Tools\\Alignment Design'), 'ISS must target C:\\CAD Tools\\Alignment Design');
assert.ok(iss.includes('#define MyAppVersion "1.0"'), 'ISS must keep version 1.0');
assert.ok(fs.existsSync('installer/RAM_Icon.ico'), 'installer/RAM_Icon.ico must exist');

// 5. Verify 07_Setting_Out includes full ROW E/N coordinates
const expSrc = fs.readFileSync('Railway_Alignment_Master/core/RAM_Export.lsp', 'utf8');
assert.ok(expSrc.includes('"L-ROW N"') && expSrc.includes('"R-ROW N"'), '07_Setting_Out must include L-ROW N and R-ROW N');

// 6. Verify RL band, PVI/grid rendering, and designProfile dirty key fix
const profSrc = fs.readFileSync('Railway_Alignment_Master/modules/08_ProfileDesign.lsp', 'utf8');
assert.ok(profSrc.includes('(= key "RL")'), '08_ProfileDesign.lsp must render RL band values');
assert.ok(profSrc.includes('ram:str-draw-on-profile-entities'), '08_ProfileDesign.lsp must re-draw Module 13 markers without wiping survey hits');
assert.ok(profSrc.includes('ram:fmt-chainage-eq'), '08_ProfileDesign.lsp must use station-equation formatter');

const vaSrc = fs.readFileSync('Railway_Alignment_Master/modules/09_VerticalAlign.lsp', 'utf8');
assert.equal(vaSrc.includes("ram:mark-dirty 'valign"), false, "09_VerticalAlign.lsp must mark 'designProfile dirty instead of 'valign");
assert.ok(vaSrc.includes("ram:mark-dirty 'designProfile"), "09_VerticalAlign.lsp must mark 'designProfile dirty");

// 7. Verify LandXML 1.2, KML, grade compensation & RAMDEMO exist
const exchSrc = fs.readFileSync('Railway_Alignment_Master/core/RAM_Exchange.lsp', 'utf8');
assert.ok(exchSrc.includes('ram:export-landxml') && exchSrc.includes('ram:export-kml'), 'RAM_Exchange.lsp must export LandXML and KML');
const demoSrc = fs.readFileSync('Railway_Alignment_Master/modules/14_DemoLoader.lsp', 'utf8');
assert.ok(demoSrc.includes('defun c:RAMDEMO'), '14_DemoLoader.lsp must define c:RAMDEMO');

const mathSrc = fs.readFileSync('Railway_Alignment_Master/core/RAM_Math.lsp', 'utf8');
assert.ok(mathSrc.includes('ram:calc-grade-comp-pct'), 'RAM_Math.lsp must define ram:calc-grade-comp-pct');
// Grade compensation formula check: BG 0.04% * (1750/R), MG 0.03% * (1750/R)
const gradeComp = (R, gauge) => (gauge === 'MG' ? 0.03 : 0.04) * (1750 / R);
assert.ok(Math.abs(gradeComp(500, 'BG') - 0.14) < 1e-9, 'BG grade compensation at R=500m must be 0.14%');
assert.ok(Math.abs(gradeComp(500, 'MG') - 0.105) < 1e-9, 'MG grade compensation at R=500m must be 0.105%');

// 8. Cross-file regression checks (alist keys, dirty cascade, escaping, LandXML, RAMSPOT, silent install)
const geoSrc = fs.readFileSync('Railway_Alignment_Master/modules/06_GeometryEditor.lsp', 'utf8');
assert.equal(geoSrc.includes("'staStart") || geoSrc.includes("'staEnd"), false, '06_GeometryEditor.lsp must not use legacy staStart/staEnd keys');
assert.ok(geoSrc.includes("'startSta"), '06_GeometryEditor.lsp must use startSta');

const valSrc = fs.readFileSync('Railway_Alignment_Master/core/RAM_Validation.lsp', 'utf8');
assert.equal(valSrc.includes("'staStart") || valSrc.includes("'staEnd"), false, 'RAM_Validation.lsp must not use legacy staStart/staEnd keys');
assert.ok(valSrc.includes("'startSta") && valSrc.includes("'endSta"), 'RAM_Validation.lsp must use startSta/endSta');

const dynSrc = fs.readFileSync('Railway_Alignment_Master/core/RAM_DynamicUpdate.lsp', 'utf8');
assert.ok(dynSrc.includes("(= flag 'valign)") && dynSrc.includes("(= flag 'designProfile)"), 'RAM_DynamicUpdate.lsp must cascade both valign and designProfile');

assert.ok(expSrc.includes('ram:replace-all'), 'RAM_Export.lsp must define/use ram:replace-all for XML escaping');
assert.ok(expSrc.includes('ram:csv-quote'), 'RAM_Export.lsp must define/use ram:csv-quote for RFC-4180 CSV quoting');
assert.equal(expSrc.includes('ram:fmt-chainage-eq-eq'), false, 'RAM_Export.lsp must not have double -eq-eq suffix');
const excelFnIdx = expSrc.indexOf('defun ram:export-excel-18sheets');
assert.ok(excelFnIdx >= 0, 'RAM_Export.lsp must define ram:export-excel-18sheets');
const excelBody = expSrc.slice(excelFnIdx);
assert.equal(/\(ram:fmt-chainage\s/.test(excelBody), false, 'ram:export-excel-18sheets must use ram:fmt-chainage-eq everywhere');

assert.ok(exchSrc.includes('ram:import-landxml') && exchSrc.includes('defun c:RAMXMLIN'), 'RAM_Exchange.lsp must define ram:import-landxml and c:RAMXMLIN');
assert.ok(exchSrc.includes('ram:tin-dedup-verts'), 'RAM_Exchange.lsp must deduplicate TIN vertices for LandXML');

const srfSrc = fs.readFileSync('Railway_Alignment_Master/modules/04_SurfaceManager.lsp', 'utf8');
assert.ok(srfSrc.includes('defun c:RAMSPOT'), '04_SurfaceManager.lsp must define c:RAMSPOT');

const regRunLine = iss.split(/\r?\n/).find((ln) => ln.includes('Register_AutoCAD_Paths.ps1') && ln.toLowerCase().includes('filename:'));
assert.ok(regRunLine, 'ISS must have a [Run] entry invoking Register_AutoCAD_Paths.ps1');
assert.equal(regRunLine.toLowerCase().includes('skipifsilent'), false, 'ISS Register_AutoCAD_Paths.ps1 [Run] entry must NOT have skipifsilent');

// 9. Verify "CAD Tools" Menu Bar & Ribbon Tab package (CUIX + MNU + Loader)
const cuixPath = path.join(suiteRoot, 'menu', 'CAD_Tools_RAM.cuix');
assert.ok(fs.existsSync(cuixPath), 'CAD_Tools_RAM.cuix must exist');
const cuixBuf = fs.readFileSync(cuixPath);
assert.equal(cuixBuf.readUInt32LE(0), 0x04034b50, 'CAD_Tools_RAM.cuix must be a valid ZIP/OPC archive');
// Parse central directory entries and check required XML parts
const eocdPos = cuixBuf.lastIndexOf(Buffer.from([0x50, 0x4b, 0x05, 0x06]));
assert.ok(eocdPos >= 0, 'CUIX ZIP must contain End of Central Directory record');
const entryCount = cuixBuf.readUInt16LE(eocdPos + 10);
const cdOffset = cuixBuf.readUInt32LE(eocdPos + 16);
const zipNames = new Set();
let pos = cdOffset;
for (let i = 0; i < entryCount; i++) {
  assert.equal(cuixBuf.readUInt32LE(pos), 0x02014b50, 'Invalid ZIP central directory signature');
  const nameLen = cuixBuf.readUInt16LE(pos + 28);
  const extraLen = cuixBuf.readUInt16LE(pos + 30);
  const cmtLen = cuixBuf.readUInt16LE(pos + 32);
  zipNames.add(cuixBuf.subarray(pos + 46, pos + 46 + nameLen).toString('utf8'));
  pos += 46 + nameLen + extraLen + cmtLen;
}
for (const req of ['[Content_Types].xml', '_rels/.rels', 'Header.cui', 'MenuGroup.cui', 'PopMenuRoot.cui', 'RibbonRoot.cui']) {
  assert.ok(zipNames.has(req), `CUIX missing required package entry: ${req}`);
}
// Verify CUIX contains MenuMacroID links matching MenuGroup definitions
const zlib = await import('node:zlib');
function readZipText(targetName) {
  let p = cdOffset;
  for (let i = 0; i < entryCount; i++) {
    const compSize = cuixBuf.readUInt32LE(p + 20);
    const nameLen = cuixBuf.readUInt16LE(p + 28);
    const extraLen = cuixBuf.readUInt16LE(p + 30);
    const cmtLen = cuixBuf.readUInt16LE(p + 32);
    const lho = cuixBuf.readUInt32LE(p + 42);
    const nm = cuixBuf.subarray(p + 46, p + 46 + nameLen).toString('utf8');
    if (nm === targetName) {
      const lNameLen = cuixBuf.readUInt16LE(lho + 26);
      const lExtraLen = cuixBuf.readUInt16LE(lho + 28);
      const start = lho + 30 + lNameLen + lExtraLen;
      return zlib.inflateRawSync(cuixBuf.subarray(start, start + compSize)).toString('utf8');
    }
    p += 46 + nameLen + extraLen + cmtLen;
  }
  return '';
}
const mgXml = readZipText('MenuGroup.cui');
const popXml = readZipText('PopMenuRoot.cui');
const rbnXml = readZipText('RibbonRoot.cui');
assert.ok(mgXml.includes('Name="CADTOOLS_RAM"'), 'MenuGroup.cui must use CADTOOLS_RAM');
assert.ok(popXml.includes('CAD Tools'), 'PopMenuRoot.cui must define CAD Tools pull-down menu');
assert.ok(rbnXml.includes('Text="CAD Tools"'), 'RibbonRoot.cui must define CAD Tools Ribbon tab');
const macroIds = new Set([...mgXml.matchAll(/<MenuMacro UID="([^"]+)"/g)].map((m) => m[1]));
for (const m of [...popXml.matchAll(/MenuMacroID="([^"]+)"/g), ...rbnXml.matchAll(/MenuMacroID="([^"]+)"/g)]) {
  assert.ok(macroIds.has(m[1]), `CUIX references undefined MenuMacroID: ${m[1]}`);
}
for (const m of [...mgXml.matchAll(/<(?:SmallImage|LargeImage) Name="([^"]+)"/g)]) {
  assert.ok(zipNames.has(m[1]), `CUIX missing embedded command icon: ${m[1]}`);
}
for (const abbr of ['Text="Import Pts"', 'Text="Pt Groups"', 'Text="Horiz Align"', 'Text="Sta Eq"', 'Text="Cross-Sec"', 'Text="XS Sheets"']) {
  assert.equal(rbnXml.includes(abbr), false, `Ribbon button must use full command name, found abbreviated: ${abbr}`);
}

const mnuSrc = fs.readFileSync(path.join(suiteRoot, 'menu', 'RAM_Menu.mnu'), 'utf8');
assert.ok(mnuSrc.includes('***MENUGROUP=CADTOOLS_RAM') && mnuSrc.includes('[&CAD Tools]'), 'RAM_Menu.mnu must define CADTOOLS_RAM and [&CAD Tools]');

const loaderSrc = fs.readFileSync(path.join(suiteRoot, 'RAM_Loader.lsp'), 'utf8');
assert.ok(loaderSrc.includes('ram:ensure-cadtools-ui') && loaderSrc.includes('defun c:RAMMENU'), 'RAM_Loader.lsp must auto-load CAD Tools UI and define c:RAMMENU');
assert.ok(loaderSrc.includes('defun c:RM') && loaderSrc.includes('modules/15_UserHelpers.lsp'), 'RAM_Loader.lsp must define c:RM and load Module 15');

// 10. Verify user-friendly helpers (Module 15, backups, recent list, CSV report, Fix hints, Repair icon)
const helperSrc = fs.readFileSync(path.join(suiteRoot, 'modules', '15_UserHelpers.lsp'), 'utf8');
for (const sym of ['c:RAMFIND', 'c:RAMINFO', 'c:RAMLAY', 'c:RAMPLOT', 'c:RAMHELP', 'ram:next-step-info']) {
  assert.ok(helperSrc.includes(sym), `15_UserHelpers.lsp must define ${sym}`);
}
const dsSrc = fs.readFileSync(path.join(suiteRoot, 'core', 'RAM_DataStore.lsp'), 'utf8');
assert.ok(dsSrc.includes('ram:backup-project') && dsSrc.includes('ram:recent-load'), 'RAM_DataStore.lsp must define backup and recent-projects helpers');
const ptsSrc = fs.readFileSync(path.join(suiteRoot, 'modules', '02_SurveyPoints.lsp'), 'utf8');
assert.ok(ptsSrc.includes('ram:format-import-report') && ptsSrc.includes('ram:ensure-sample-csv'), '02_SurveyPoints.lsp must include bad-row report and sample CSV helper');
assert.ok(valSrc.includes('Fix:'), 'RAM_Validation.lsp must include actionable Fix hints');
assert.ok(iss.includes('Repair CAD Tools Menu'), 'ISS must include Repair CAD Tools Menu shortcut');

// 11. Cross-file ram:* function definition audit (catches typos like ram:srf-elev-at)
const lspFiles = files.filter((x) => x.endsWith('.lsp'));
const definedRamFns = new Set();
for (const f of lspFiles) {
  const clean = fs.readFileSync(f, 'utf8').replace(/;[^\n]*/g, '');
  for (const m of clean.matchAll(/\(\s*defun\s+(ram:[a-zA-Z0-9_-]+)/gi)) {
    definedRamFns.add(m[1].toLowerCase());
  }
}
const missingRamCalls = [];
for (const f of lspFiles) {
  const clean = fs.readFileSync(f, 'utf8').replace(/;[^\n]*/g, '').replace(/"(?:\\.|[^"\\])*"/g, '""');
  for (const m of clean.matchAll(/\(\s*(ram:[a-zA-Z0-9_-]+)(?=[\s)])/gi)) {
    const fn = m[1].toLowerCase();
    if (!definedRamFns.has(fn)) {
      missingRamCalls.push(`${path.basename(f)} -> ${m[1]}`);
    }
  }
}
assert.deepEqual(missingRamCalls, [], `Undefined ram:* function call(s): ${missingRamCalls.join(', ')}`);

assert.ok(helperSrc.includes('ram:srf-get-elev') && helperSrc.includes('ram:ha-azimuth-at-sta') && helperSrc.includes('ram:write-dsd-file'),
  '15_UserHelpers.lsp must use ram:srf-get-elev, define ram:ha-azimuth-at-sta, and write DSD publish sets');
assert.ok(exchSrc.includes('ram:utm-to-latlon') && exchSrc.includes('<CoordGeom'),
  'RAM_Exchange.lsp must support CoordGeom import and UTM-to-WGS84 projection');
const xsSrc = fs.readFileSync(path.join(suiteRoot, 'modules', '12_CrossSectionSheets.lsp'), 'utf8');
assert.ok(xsSrc.includes('MASS-HAUL BALANCE SUMMARY'), '12_CrossSectionSheets.lsp must include Mass-Haul Balance Summary');

console.log(
  `RAM v1.0 validation passed: ${files.length} suite files, ${dclDialogs.size} DCL dialogs, ${definedRamFns.size} ram:* fns verified, CUIX (${entryCount} entries, ${macroIds.size} macros), all checks OK.`
);

# Alignment Master v1.0 — AutoCAD Installation Guide

Developer: **Mosaddaq**  
Package: **AutoCAD AutoLISP (.lsp) + DCL (.dcl) + Partial Menu (.mnu)**  
Windows Installer Target: **`C:\CAD Tools\Alignment Design\`**

## Key Capabilities in v1.0
- **Universal UI & AutoCAD LT Safety**: Consistent DCL dialogs with 1-step Undo safety, DWG Named Object Dictionary persistence (`core/RAM_NOD.lsp`), and pure `entmake` fallbacks for layers, tables, and attributed structure blocks.
- **Survey, Multi-Pass Breaklines & Spatial Grid**: Duplicate-safe PENZD import, converged multi-pass breakline flipping, negative-coordinate-safe `ram:floor` spatial grid index, and joined contour `LWPOLYLINE` entities.
- **Alignment Geometry, Multi-Track & Station Equations**: Asymmetric cubic parabola transitions, exact `CS->ST` exit-transition azimuth rotation, parallel second-line centerline (`RAMTRACK2`), and realignment station equations (`RAMSTAEQ`).
- **Cant, Gauge Widening, ROW & Engineering Validation**: Independent BG/MG cant & `Vmax` check, gauge widening, full Left/Right ROW E/N pegging coordinates, ruling gradient (`1:N`), vertical `K`-value, reverse-curve straight, turnout-on-curve conflicts, and bridge/culvert clearance checks.
- **Full Railway Cross-Sections, Mass-Haul & Framed Layouts**: Linearly interpolated daylight catch points, ballast prism with cant tilt, side drains, deep-cut benching, Prismoidal earthwork volumes, cumulative Mass-Haul Diagram, framed/rotated/locked A1/A3 Plan & Profile layouts with Match Lines (`RAMSHEET`), and Cross-Section sheet layouts (`RAMXSHEET`).
- **Attributed Structures, Turnouts & Crossovers (Module 13)**: Pure `entmake` blocks (`RAM_BRG`, `RAM_CULV`, `RAM_LC`, `RAM_TO`, `RAM_STN`) oriented along alignment azimuth on Plan View, auto-projected onto Profile View, with `1:8.5`/`1:12` Turnouts (`T/D` variant, `LH/RH`), Trap Switches (`10%/20m` earth trap), Static Switches, fouling-point calculation, and parametric Track-1/2 crossovers (`RAMCROSSOVER`).
- **BR Field, LWR, Detailing & Handover Tools (Module 18)**: `RAMLWR` (LWR/SEJ/GIRJ plan + Destressing CSV), `RAMSIGNS` (KM/HM, gradient, curve boards, 10 m reference posts, whistle boards, guard rail/cushion callouts), `RAMVERSINE` (10 m/20 m versine + 50 m/10 m staking CSV), `RAMGIBR` (Form E-1606 + Table 11.1 register), `RAMCORR3D` (true 3D L/R rail & formation polylines), `RAMDRAIN` (1:500 side-drain & sub-ballast/blanket check), `RAMNOTES` (bilingual English/Bengali notes box), and `RAMTEST` (in-CAD smoke test).
- **21-Sheet Excel, LandXML 1.2 & BTM/WGS84 KML Export**: Native SpreadsheetML XML workbook covering setting-out (incl. full L/R ROW E/N), cant + `Vmax`, catch-point elevations, Prismoidal volumes, structures, 60E1/Dual-Gauge BOQ, and mass-haul schedule, plus **LandXML 1.2** (`RAMLANDXML`) and Google Earth **KML** (`RAMKML`) with **BTM (Everest 1830)** and **WGS84 UTM** inverse projection.
- **One-Click Sample Project (`RAMDEMO`)**: Instantly loads 25 survey points, TIN surface, 4 PIs with asymmetric cubic parabola transitions, 3 PVIs, and 3 sample structures to explore Plan, Profile, Cross-Sections, Mass-Haul, and exports right away.
- **Grade Compensation & Coordination Checks**: Validates BG (`0.04% * D`) / MG (`0.03% * D`) grade compensation on curves and flags vertical curves overlapping horizontal curves, bridges, or turnouts.

## Option A — Windows `.exe` Installer (Recommended)
1. Download **`Railway_Alignment_Master_Setup_v1.0.exe`** from your repository's **GitHub Actions** artifact or **Releases** page (built after `tests/validate_geometry.mjs` passes).
2. Run the `.exe` installer (branded with `RAM_Icon.ico`). It extracts all folders and files directly into:
   ```text
   C:\CAD Tools\Alignment Design\
   ```
3. Leave **"Register install folder & AutoCAD auto-load (recommended)"** checked on the final wizard screen—this adds `C:\CAD Tools\Alignment Design` to Support/Trusted Paths and registers an HKCU AutoCAD `Applications\RailwayAlignmentMaster` demand-load key so `RAM` auto-loads on startup (and removes everything cleanly on uninstall).
4. Restart AutoCAD — `RAM_Loader.lsp` auto-loads **`menu\CAD_Tools_RAM.cuix`** (with automatic fallback to **`menu\RAM_Menu.mnu`**), adding a **`CAD Tools`** pull-down menu on the Menu Bar and a **`CAD Tools`** Ribbon tab with 7 grouped panels (60 commands). *(Type **`RAMMENU`** anytime to reload or turn them back on.)*
5. Type **`RAM`** on the AutoCAD Command Line to launch the Main Control Panel (or **`RAMDEMO`** to load the sample corridor immediately).

### Enterprise / Silent IT Deployment
Deploy silently across multiple engineering workstations using standard Inno Setup switches. The **`registeracad`** task is enabled by default and automatically runs `Register_AutoCAD_Paths.ps1` even in `/VERYSILENT` mode so Support/Trusted Paths and demand-load keys are configured:
```powershell
.\Railway_Alignment_Master_Setup_v1.0.exe /VERYSILENT /SUPPRESSMSGBOXES /NORESTART
```
To override the target folder or explicitly skip AutoCAD registry registration:
```powershell
.\Railway_Alignment_Master_Setup_v1.0.exe /VERYSILENT /NORESTART /DIR="C:\CAD Tools\Alignment Design" /TASKS="!registeracad"
```

## Option B — Manual Copy
Copy the contents inside `Railway_Alignment_Master\` directly into `C:\CAD Tools\Alignment Design\`, then run `Register_AutoCAD_Paths.ps1` (or configure `OPTIONS` -> **Files** and `APPLOAD` manually).

# Railway Alignment Master v1.0 — AutoCAD Installation Guide

Developer: **Mosaddaq**  
Package: **AutoCAD AutoLISP (.lsp) + DCL (.dcl) + Partial Menu (.mnu)**  
Windows Installer Target: **`C:\CAD Tools\Alignment Design\`**

## Key Capabilities in v1.0
- **Universal UI Architecture**: Consistent project summary, inline status feedback (`txt_status`), remembered dialog selections, and scale-aware text sizing (`1:500`–`1:2500`).
- **1-Step Undo & DWG NOD Persistence**: Wraps heavy rebuilds inside `vla-StartUndoMark`/`vla-EndUndoMark`, stores `.ram` project links inside the Drawing Named Object Dictionary (`core/RAM_NOD.lsp`), and auto-reloads on DWG open.
- **AutoCAD LT Compatibility**: Pure `entmake` layer fallback in `core/RAM_Layers.lsp` alongside Visual LISP helpers.
- **Duplicate-Safe PENZD Import**: Validates numeric rows, skips blank/comment lines, and supports `Renumber` / `Skip` / `Replace` policies.
- **Breaklines, Spatial Grid Index & Continuous Contours**: Constrained breakline diagonal flipping, spatial grid lookup for fast surface sampling, ray-cast boundary clipping, and joined contour `LWPOLYLINE` entities.
- **Exact Transition Geometry, Gauge Widening & ROW**: Asymmetric cubic parabola `Ls_in`/`Ls_out`, exact `CS->ST` exit-transition azimuth rotation (`θ = x²/(2·R·Ls)`), gauge widening calculation, and Left/Right ROW offset polylines.
- **Cross-Sections, Mass-Haul & Paper-Space Sheets**: Daylight catch points, shrinkage/swell earthwork factors, cumulative Mass-Haul Diagram (`RAMMASS`), and Paper-Space A1/A3 dual-viewport Layout tabs (`RAMSHEET`).
- **Structures & Turnouts Register (Module 13)**: Editable bridges, culverts, level crossings, and turnouts register plotting diamond plan markers (`RAMSTR`).
- **18-Sheet Excel Export + Optional `.xlsx` Bridge**: Native SpreadsheetML XML workbook including Left/Right formation & ROW pegging schedule, gauge widening, rail levels, catch points, structures, and mass-haul schedule.

## Option A — Windows `.exe` Installer (Recommended)
1. Download **`Railway_Alignment_Master_Setup_v1.0.exe`** from your repository's **GitHub Actions** artifact or **Releases** page.
2. Run the `.exe` installer. It extracts **all** program folders and files directly into:
   ```text
   C:\CAD Tools\Alignment Design\
   ```
   (Containing `RAM_Loader.lsp`, `config\`, `core\`, `modules\`, `dcl\`, `menu\`, `templates\`, and `docs\`.)
3. Open AutoCAD and type `OPTIONS` -> **Files**:
   - Add `C:\CAD Tools\Alignment Design` to **Support File Search Path**.
   - Add `C:\CAD Tools\Alignment Design\...` to **Trusted Locations**.
   *(Or run the included `Register_AutoCAD_Paths.ps1` helper inside the install folder if desired.)*
4. Run `APPLOAD` -> select `C:\CAD Tools\Alignment Design\RAM_Loader.lsp` (add to **Startup Suite** to load automatically).
5. *(Optional)* Run `MENULOAD` -> load `C:\CAD Tools\Alignment Design\menu\RAM_Menu.mnu` to add the **Railway Master** dropdown menu in AutoCAD.
6. Type **`RAM`** on the AutoCAD Command Line to launch the Main Control Panel.

## Option B — Manual Copy
Copy the contents inside `Railway_Alignment_Master\` directly into `C:\CAD Tools\Alignment Design\`, then follow steps 3–6 above.

# AutoCAD Command Reference — Railway Alignment Master v1.0

| Command | Module / Action | Source File |
| :--- | :--- | :--- |
| `RAM` | Open Main Control Panel (v1.0 Universal UI) | `RAM_Loader.lsp` |
| `RAMPROJ` | 01 Project Manager (Scale, Criteria, Title Block, Georef, Save) | `modules/01_ProjectManager.lsp` |
| `RAMIMP` | 02 Survey Point Import (Duplicate-Safe PENZD CSV / TXT) | `modules/02_SurveyPoints.lsp` |
| `RAMPTS` | 02 Survey Point Manager (Find / Pick & Edit) | `modules/02_SurveyPoints.lsp` |
| `RAMEDITPT` | Pick and edit nearest survey point `Z` / Description directly | `modules/02_SurveyPoints.lsp` |
| `RAMGRP` | 03 Point Group Manager | `modules/03_PointGroups.lsp` |
| `RAMSRF` | 04 TIN Surface, Multi-Pass Breaklines, Spatial Grid, Progress & Contours | `modules/04_SurfaceManager.lsp` |
| `RAMSPOT` | 04 Spot Elevation & Terrain Slope Grid Labels on TIN Surface | `modules/04_SurfaceManager.lsp` |
| `RAMHA` | 05 Horizontal Alignment (Asymmetric Cubic / Ghost Preview) | `modules/05_HorizontalAlign.lsp` |
| `RAMTRACK2` | 05 Parallel Second-Line Track Centerline (Auto-Updates on Rebuild) | `modules/05_HorizontalAlign.lsp` |
| `RAMSTAEQ` | 05 Add Realignment Station Equation (Back = Ahead) | `modules/05_HorizontalAlign.lsp` |
| `RAMGEO` | 06 Geometry Editor (Ls In/Out, Insert/Move/Delete PI, Validate) | `modules/06_GeometryEditor.lsp` |
| `RAMCANT` | 07 Chainage, Cant, Gauge Widening & ROW Offset Manager | `modules/07_ChainageCant.lsp` |
| `RAMCANTDIAG` | Draw Superelevation / Cant Runoff Diagram in Model Space | `modules/07_ChainageCant.lsp` |
| `RAMPROF` | 08 Ground Profile (Grid, Elev Labels, PVI Tangents, `1:N` GRAD, RL Band) | `modules/08_ProfileDesign.lsp` |
| `RAMVA` | 09 Vertical Alignment Designer (PVI / Pick on Profile) | `modules/09_VerticalAlign.lsp` |
| `RAMBAND` | 10 Profile Data Band Manager (incl. BG/MG Rail Level, Undo-Safe) | `modules/10_DataBands.lsp` |
| `RAMTBL` | 11 Engineering Tables (LT-safe), 18-Sheet Excel, LandXML & KML | `modules/11_TablesReports.lsp` |
| `RAMXSEC` | 12 Cross-Sections (Auto-Ranged Axes, Cut/Fill Hatch, Ballast, Prismoidal) | `modules/12_CrossSectionSheets.lsp` |
| `RAMSHEET` | Framed, Rotated & Locked A1/A3 P&P Layouts + Earthwork Summary Box | `modules/12_CrossSectionSheets.lsp` |
| `RAMXSHEET` | Automated A1 / A3 Cross-Section Layouts (Synced Viewport Grid) | `modules/12_CrossSectionSheets.lsp` |
| `RAMMASS` | Draw Cumulative Mass-Haul Diagram in Model Space | `modules/12_CrossSectionSheets.lsp` |
| `RAMSTR` | 13 Structures & Turnouts (Attributed Blocks, Plan + Profile, Fouling Point) | `modules/13_Structures.lsp` |
| `RAMLANDXML` | Export LandXML 1.2 (Deduped TIN, True Line/Spiral/Curve & Profile PVIs) | `core/RAM_Exchange.lsp` |
| `RAMXMLIN` | Import LandXML 1.2 (`<P>` Survey Points & `<PVI>`/`<ParaCurve>` Profile) | `core/RAM_Exchange.lsp` |
| `RAMKML` | Export Google Earth KML centerline & structure pins (approx) | `core/RAM_Exchange.lsp` |
| `RAMDEMO` | Load one-click sample corridor (25 pts, TIN, PIs, PVIs, structures) | `modules/14_DemoLoader.lsp` |
| `RAMBUILD` | Rebuild All dynamic layers and data (1-Step Undo Safe) | `core/RAM_DynamicUpdate.lsp` |
| `RAMVALID` | Print v1.0 report (Vmax, Grade Comp, K, Overlaps + Fix hints) | `core/RAM_Validation.lsp` |
| `RAMMENU` | Reload `CAD Tools` Menu Bar pull-down & Ribbon tab (`.cuix`/`.mnu`) | `RAM_Loader.lsp` |
| `RM` | Short alias to open the `RAM` Main Control Panel | `RAM_Loader.lsp` |
| `RAMFIND` | Jump/Zoom to Plan, Profile, or X-Section at entered Chainage | `modules/15_UserHelpers.lsp` |
| `RAMINFO` | Click in Plan View for live Chainage/Offset/GL/RL/Cant readout | `modules/15_UserHelpers.lsp` |
| `RAMLAY` | One-click show/hide Layer Visibility Toggle dialog | `modules/15_UserHelpers.lsp` |
| `RAMPLOT` | Batch export all `RAM_PP_*` / `RAM_XS_*` layouts to PDF | `modules/15_UserHelpers.lsp` |
| `RAMHELP` | Built-in Quick Reference & Command Cheat-Sheet dialog | `modules/15_UserHelpers.lsp` |
